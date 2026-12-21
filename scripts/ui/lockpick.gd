extends Control
## Mini-game phá khoá: kim xoay quanh vòng tròn, chạm đúng lúc kim đi qua vùng sáng
## để gạt từng chốt. Chạm trượt thì tụt một chốt.

signal finished(success: bool)

const ACCENT := Color(1.0, 0.82, 0.55)
const RING := Color(0.75, 0.82, 0.95)

var pins_total := 3
var pins_done := 0
var radius := 130.0
var _needle := 0.0
var _speed := 2.2           # radian / giây
var _spot := 0.0            # tâm vùng sáng
var _spot_width := 0.6      # độ rộng vùng sáng (radian)
var _flash := 0.0
var _flash_color := ACCENT
var _shake := 0.0
var _cancel_rect := Rect2()
var _active := false
var _t := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

func open(pins: int) -> void:
	pins_total = maxi(pins, 1)
	pins_done = 0
	_speed = 2.2
	_spot_width = 0.62
	_needle = 0.0
	_new_spot()
	_active = true
	visible = true

func _new_spot() -> void:
	# vùng sáng mới cách kim một khoảng để không "ăn sẵn"
	_spot = wrapf(_needle + randf_range(1.6, 4.6), 0.0, TAU)

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if _active:
		_needle = wrapf(_needle + _speed * delta, 0.0, TAU)
	_flash = maxf(_flash - delta * 3.0, 0.0)
	_shake = maxf(_shake - delta * 4.0, 0.0)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible or not _active:
		return
	var tap: bool = (event is InputEventScreenTouch and event.pressed) \
		or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	if not tap:
		if event is InputEventScreenTouch or event is InputEventScreenDrag:
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch and _cancel_rect.has_point(event.position):
		_close(false)
		return
	var diff := absf(angle_difference(_needle, _spot))
	if diff <= _spot_width * 0.5:
		pins_done += 1
		_flash = 1.0
		_flash_color = ACCENT
		if pins_done >= pins_total:
			_active = false
			get_tree().create_timer(0.5).timeout.connect(func(): _close(true))
		else:
			_speed *= 1.25
			_spot_width *= 0.82
			_new_spot()
	else:
		pins_done = maxi(pins_done - 1, 0)
		_flash = 1.0
		_flash_color = Color(0.9, 0.3, 0.25)
		_shake = 1.0
		_new_spot()

func _close(success: bool) -> void:
	_active = false
	visible = false
	finished.emit(success)

func _draw() -> void:
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.55))
	var c := vp * 0.5 + Vector2(sin(_t * 60.0) * 8.0 * _shake, 0)
	# vòng ngoài
	draw_arc(c, radius, 0.0, TAU, 96, Color(RING, 0.45), 2.0, true)
	draw_arc(c, radius - 22.0, 0.0, TAU, 96, Color(RING, 0.15), 1.0, true)
	# vùng sáng
	draw_arc(c, radius, _spot - _spot_width * 0.5, _spot + _spot_width * 0.5, 24, Color(ACCENT, 0.95), 8.0, true)
	# ổ khoá ở giữa
	draw_circle(c, 46.0, Color(0.12, 0.08, 0.06, 0.95))
	draw_arc(c, 46.0, 0.0, TAU, 48, Color(ACCENT, 0.6), 2.0, true)
	draw_rect(Rect2(c + Vector2(-5, -18), Vector2(10, 36)), Color(0.02, 0.02, 0.02))
	# chốt đã gạt
	for i in pins_total:
		var a := -PI * 0.5 + (i - (pins_total - 1) * 0.5) * 0.35
		var p := c + Vector2.from_angle(a) * 64.0
		var done := i < pins_done
		draw_circle(p, 7.0, Color(ACCENT, 1.0) if done else Color(RING, 0.25))
	# kim
	var tip := c + Vector2.from_angle(_needle) * (radius + 14.0)
	draw_line(c + Vector2.from_angle(_needle) * 50.0, tip, Color(0.85, 0.88, 0.95), 3.0, true)
	draw_circle(tip, 9.0, Color(0.92, 0.95, 1.0, 0.9))
	if _flash > 0.0:
		draw_arc(c, radius + 6.0, 0.0, TAU, 96, Color(_flash_color, _flash * 0.8), 6.0, true)
	# chữ hướng dẫn + nút bỏ cuộc
	var font := get_theme_default_font()
	var guide := "Chạm khi kim đi qua vùng sáng  (%d/%d chốt)" % [pins_done, pins_total]
	var gs := font.get_string_size(guide, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	draw_string(font, Vector2(c.x - gs.x * 0.5, c.y + radius + 60), guide, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.94, 0.85))
	var cancel := "Bỏ cuộc"
	var cs := font.get_string_size(cancel, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	_cancel_rect = Rect2(Vector2(vp.x - cs.x - 70, 26), cs + Vector2(32, 18))
	draw_rect(_cancel_rect, Color(0, 0, 0, 0.5))
	draw_rect(_cancel_rect, Color(ACCENT, 0.7), false, 1.0)
	draw_string(font, _cancel_rect.position + Vector2(16, 23), cancel, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.94, 0.85))
