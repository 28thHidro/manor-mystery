extends Node3D
## Giá đỡ camera: bám theo nhân vật mượt (không giật), kéo nửa phải màn hình để xoay.

@export var target: CharacterBody3D
@export var height := 1.0             # điểm nhìn: ngang ngực nhân vật
@export var rotate_speed := 0.006     # độ nhạy xoay (radian mỗi pixel)
@export var rotate_smooth := 18.0     # độ mượt khi xoay (lớn = bám tay hơn)

@onready var arm: SpringArm3D = $SpringArm3D

var _touch_index := -1
var _target_yaw := 0.0

func _ready() -> void:
	# Nội suy vật lý được bật trong Project Settings (physics/common/physics_interpolation).
	# Camera tự lo việc bám theo trong _process nên tắt nội suy cho riêng nó
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_target_yaw = rotation.y
	if target:
		arm.add_excluded_object(target.get_rid())
		global_position = target.global_position + Vector3.UP * height

func _process(delta: float) -> void:
	if target == null:
		return
	# Lấy vị trí ĐÃ NỘI SUY của nhân vật để khớp đúng khung hình đang vẽ
	var pos := target.get_global_transform_interpolated().origin
	global_position = pos + Vector3.UP * height
	# Xoay mượt về góc mà ngón tay đã kéo tới
	rotation.y = lerp_angle(rotation.y, _target_yaw, 1.0 - exp(-rotate_smooth * delta))

func _unhandled_input(event: InputEvent) -> void:
	if GameState.ui_blocking:
		_touch_index = -1
		return
	var half := get_viewport().get_visible_rect().size.x * 0.5
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1 and event.position.x >= half:
			_touch_index = event.index
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_target_yaw -= event.relative.x * rotate_speed
