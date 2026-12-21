extends Control
## Joystick kiểu Identity V: chạm nửa trái mới hiện, buông tay thì mờ dần rồi ẩn.

@export var radius := 70.0          # bán kính vòng ngoài
@export var knob_radius := 26.0     # bán kính núm
@export var deadzone := 0.12        # kéo quá ít thì không tính
@export var fade_speed := 10.0      # tốc độ hiện/ẩn
@export var follow_finger := false  # true: kéo quá vòng ngoài thì joystick trượt theo ngón tay

const ACTIONS := ["move_up", "move_down", "move_left", "move_right"]
const ACCENT := Color(1.0, 0.82, 0.55)   # màu vàng ấm như ánh đèn dầu

var _touch_index := -1
var _last_pos := Vector2.ZERO        # vị trí ngón trái lần cuối (để lọc nhầm ngón)
const MAX_JUMP := 160.0             # 1 khung hình mà ngón "nhảy" xa hơn mức này = ngón khác
var _center := Vector2.ZERO
var _knob := Vector2.ZERO
var _alpha := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_release_actions()

func _process(delta: float) -> void:
	var target := 1.0 if _touch_index != -1 else 0.0
	var new_alpha := move_toward(_alpha, target, fade_speed * delta)
	if new_alpha != _alpha:
		_alpha = new_alpha
		queue_redraw()

func _input(event: InputEvent) -> void:
	# Đang đọc thoại / mở túi đồ: thả joystick, không nhận chạm mới
	if GameState.ui_blocking:
		if _touch_index != -1:
			_touch_index = -1
			_knob = _center
			_release_actions()
			queue_redraw()
		return
	if event is InputEventScreenTouch:
		var half := get_viewport_rect().size.x * 0.5
		if event.pressed and _touch_index == -1 and event.position.x < half:
			_touch_index = event.index
			_center = event.position
			_knob = _center
			_last_pos = event.position
			queue_redraw()
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			_knob = _center
			_release_actions()
			queue_redraw()
	elif event is InputEventScreenDrag and _touch_index != -1 and _is_my_finger(event):
		_last_pos = event.position
		var offset: Vector2 = event.position - _center
		if follow_finger and offset.length() > radius:
			_center = event.position - offset.normalized() * radius
			offset = event.position - _center
		offset = offset.limit_length(radius)
		_knob = _center + offset
		_apply(offset / radius)
		queue_redraw()

# Chỉ nhận đúng ngón đang giữ joystick: cùng số thứ tự VÀ không nhảy vọt sang chỗ khác.
# (Trên Safari đôi khi số thứ tự ngón bị lẫn khi chạm 2 tay.)
func _is_my_finger(event: InputEvent) -> bool:
	if event.index != _touch_index:
		return false
	return event.position.distance_to(_last_pos) <= MAX_JUMP

func _apply(v: Vector2) -> void:
	if v.length() < deadzone:
		v = Vector2.ZERO
	_set_action("move_right", maxf(v.x, 0.0))
	_set_action("move_left", maxf(-v.x, 0.0))
	_set_action("move_down", maxf(v.y, 0.0))
	_set_action("move_up", maxf(-v.y, 0.0))

func _set_action(action: String, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)

func _release_actions() -> void:
	for a in ACTIONS:
		Input.action_release(a)

func _draw() -> void:
	if _alpha <= 0.01:
		return
	var a := _alpha
	# Vòng ngoài: nền tối trong suốt + viền mảnh
	draw_circle(_center, radius, Color(0, 0, 0, 0.25 * a))
	draw_arc(_center, radius, 0.0, TAU, 64, Color(1, 1, 1, 0.3 * a), 1.5, true)
	# Vệt sáng chỉ hướng đang đi
	var off := _knob - _center
	if off.length() > radius * deadzone:
		var ang := off.angle()
		draw_arc(_center, radius, ang - 0.5, ang + 0.5, 24, Color(ACCENT, 0.9 * a), 3.5, true)
	# Núm: lõi mờ + viền sáng
	draw_circle(_knob, knob_radius, Color(1, 1, 1, 0.35 * a))
	draw_arc(_knob, knob_radius, 0.0, TAU, 48, Color(1, 1, 1, 0.8 * a), 2.0, true)
