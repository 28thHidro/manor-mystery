extends Control
## Joystick ảo: chạm nửa trái màn hình để hiện joystick, kéo để di chuyển.

@export var radius := 110.0        # bán kính vòng ngoài
@export var knob_radius := 45.0    # bán kính núm
@export var deadzone := 0.15       # kéo quá ít thì không tính
@export var margin := 70.0         # khoảng cách vị trí nghỉ tới mép màn hình

const ACTIONS := ["move_up", "move_down", "move_left", "move_right"]

var _touch_index := -1             # ngón tay nào đang điều khiển (-1 = không có)
var _center := Vector2.ZERO
var _knob := Vector2.ZERO

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE   # không chặn chạm vào các nút UI khác
	get_viewport().size_changed.connect(_reset)
	_reset()

func _rest_position() -> Vector2:
	var size_vp := get_viewport_rect().size
	return Vector2(margin + radius, size_vp.y - margin - radius)

func _reset() -> void:
	_center = _rest_position()
	_knob = _center
	for a in ACTIONS:
		Input.action_release(a)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var half := get_viewport_rect().size.x * 0.5
		if event.pressed and _touch_index == -1 and event.position.x < half:
			_touch_index = event.index
			_center = event.position
			_knob = _center
			queue_redraw()
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			_reset()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var offset: Vector2 = (event.position - _center).limit_length(radius)
		_knob = _center + offset
		_apply(offset / radius)
		queue_redraw()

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

func _draw() -> void:
	var active := _touch_index != -1
	var alpha := 0.55 if active else 0.25
	draw_circle(_center, radius, Color(0, 0, 0, alpha * 0.5))
	draw_arc(_center, radius, 0.0, TAU, 64, Color(1, 1, 1, alpha), 3.0, true)
	draw_circle(_knob, knob_radius, Color(1, 1, 1, alpha + 0.2))
