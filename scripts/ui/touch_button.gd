extends Control
## Nút tròn cảm ứng, bấm được bằng nhiều ngón cùng lúc
## (ngón trái vẫn giữ joystick, ngón phải bấm nút).

signal pressed

@export var text := "Nhặt":
	set(v):
		text = v
		queue_redraw()
@export var radius := 46.0
## Biểu tượng vẽ giữa nút (có thì không vẽ chữ, chữ chỉ hiện nhỏ phía dưới nếu caption = true)
@export var icon: Texture2D:
	set(v):
		icon = v
		queue_redraw()
@export var caption := false
@export var font_size := 20

const ACCENT := Color(1.0, 0.82, 0.55)

var _down_index := -1
var _pop := 0.0     # hiệu ứng phóng to nhẹ khi mới hiện

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(radius, radius) * 2.0
	size = custom_minimum_size
	visibility_changed.connect(func(): _pop = 1.0)

func _process(delta: float) -> void:
	if _pop > 0.0:
		_pop = maxf(_pop - delta * 5.0, 0.0)
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		_down_index = -1
		return
	if event is InputEventScreenTouch:
		var inside := _hit(event.position)
		if event.pressed and inside and _down_index == -1:
			_down_index = event.index
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == _down_index:
			_down_index = -1
			queue_redraw()
			get_viewport().set_input_as_handled()
			if inside:
				pressed.emit()
	elif event is InputEventScreenDrag and event.index == _down_index:
		get_viewport().set_input_as_handled()

func _hit(p: Vector2) -> bool:
	var c := get_global_rect().get_center()
	return p.distance_to(c) <= radius + 12.0

func _draw() -> void:
	var c := size * 0.5
	var down := _down_index != -1
	var r := radius * (1.0 + 0.12 * _pop) * (0.94 if down else 1.0)
	draw_circle(c, r, Color(0.02, 0.02, 0.04, 0.62 if down else 0.45))
	draw_arc(c, r, 0.0, TAU, 64, Color(ACCENT, 0.95), 2.0, true)
	draw_arc(c, r - 5.0, 0.0, TAU, 64, Color(ACCENT, 0.25), 1.0, true)
	var font := get_theme_default_font()
	if icon:
		var isz := r * 1.25
		draw_texture_rect(icon, Rect2(c - Vector2(isz, isz) * 0.5 - Vector2(0, 2 if caption else 0), Vector2(isz, isz)), false)
		if caption and text != "":
			var cs := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			draw_string(font, Vector2(c.x - cs.x * 0.5, c.y + r + 16), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.93, 0.82, 0.85))
		return
	var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, Vector2(c.x - ts.x * 0.5, c.y + font_size * 0.35), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 0.93, 0.82))
