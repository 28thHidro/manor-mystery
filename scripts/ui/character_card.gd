extends Control
## Thẻ giới thiệu nhân vật kiểu Identity V: màn hình tối lại, tên viết tay lớn,
## các ghi chú chỉ vào từng chi tiết trên người nhân vật.

signal closed

const ACCENT := Color(1.0, 0.86, 0.62)
const HAND_FONT := preload("res://assets/fonts/DancingScript.ttf")

var _card := {}
var _t := 0.0
var _ready_to_close := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

func open(card: Dictionary) -> void:
	_card = card
	_t = 0.0
	_ready_to_close = false
	visible = true

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var notes: Array = _card.get("notes", [])
	if _t > 1.2 + notes.size() * 0.5:
		_ready_to_close = true
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var tap: bool = (event is InputEventScreenTouch and event.pressed) \
		or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	if event is InputEventScreenTouch or event is InputEventScreenDrag or tap:
		get_viewport().set_input_as_handled()
	if tap:
		if _ready_to_close:
			visible = false
			closed.emit()
		else:
			_t = 99.0   # chạm sớm thì hiện hết ghi chú ngay

func _draw() -> void:
	var vp := get_viewport_rect().size
	var fade := clampf(_t / 0.5, 0.0, 1.0)
	# viền tối hai bên như phim
	draw_rect(Rect2(Vector2.ZERO, Vector2(vp.x, 54)), Color(0, 0, 0, 0.85 * fade))
	draw_rect(Rect2(Vector2(0, vp.y - 54), Vector2(vp.x, 54)), Color(0, 0, 0, 0.85 * fade))
	var cam := get_viewport().get_camera_3d()
	var target: Node3D = _card.get("target")
	# Tên + phụ đề
	var name_a := clampf((_t - 0.3) / 0.6, 0.0, 1.0)
	draw_string(HAND_FONT, Vector2(70, vp.y * 0.36), _card.get("name", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color(ACCENT, name_a))
	draw_string(get_theme_default_font(), Vector2(76, vp.y * 0.36 + 36), _card.get("subtitle", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.75 * name_a))
	if target == null or cam == null:
		return
	var notes: Array = _card.get("notes", [])
	for i in notes.size():
		var n: Dictionary = notes[i]
		var a := clampf((_t - 1.0 - i * 0.5) / 0.4, 0.0, 1.0)
		if a <= 0.0:
			continue
		var world: Vector3 = target.global_transform * n.get("anchor", Vector3.ZERO)
		if cam.is_position_behind(world):
			continue
		var p := cam.unproject_position(world)
		var side: int = n.get("side", 1)
		var elbow := p + Vector2(60 * side, -30)
		var end := elbow + Vector2(90 * side, 0)
		draw_circle(p, 3.0, Color(1, 1, 1, a))
		draw_line(p, p.lerp(elbow, a), Color(1, 1, 1, 0.8 * a), 1.2, true)
		if a > 0.5:
			draw_line(elbow, elbow.lerp(end, (a - 0.5) * 2.0), Color(1, 1, 1, 0.8 * a), 1.2, true)
		var txt: String = n.get("text", "")
		var size := 26
		var ts := HAND_FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
		var tp := end + Vector2(10 if side > 0 else -ts.x - 10, 8)
		draw_string(HAND_FONT, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, a))
	if _ready_to_close:
		var hint := "Chạm để tiếp tục"
		var f := get_theme_default_font()
		var hs := f.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		draw_string(f, Vector2(vp.x - hs.x - 30, vp.y - 22), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.5 + 0.3 * sin(_t * 3.0)))
