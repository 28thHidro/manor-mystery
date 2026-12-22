extends Node3D
## Camera kiểu Identity V (chế độ cốt truyện): đặt thấp sau lưng nhân vật.
## Kéo nửa phải màn hình: ngang = xoay quanh nhân vật, dọc = ngẩng / cúi.

@export var target: CharacterBody3D
@export var height := 1.6             # điểm nhìn: ngang đầu → nhân vật nằm nửa dưới màn hình
@export var distance := 3.7           # khoảng cách camera sau lưng
@export var pitch_deg := -17.0        # góc cúi mặc định
@export var pitch_min := -42.0
@export var pitch_max := -6.0
@export var rotate_speed := 0.006     # độ nhạy xoay ngang (radian mỗi pixel)
@export var pitch_speed := 0.004      # độ nhạy ngẩng / cúi
@export var invert_x := false         # đảo chiều xoay ngang
@export var rotate_smooth := 18.0     # độ mượt khi xoay (lớn = bám tay hơn)

@onready var arm: SpringArm3D = $SpringArm3D

var _touch_index := -1
var _last_pos := Vector2.ZERO
var _target_yaw := 0.0
var _target_pitch := 0.0
const MAX_JUMP := 160.0

func _ready() -> void:
	# Nội suy vật lý bật trong Project Settings; camera tự bám theo trong _process
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_target_yaw = rotation.y
	_target_pitch = deg_to_rad(pitch_deg)
	arm.spring_length = distance
	arm.rotation = Vector3(_target_pitch, 0, 0)
	if target:
		arm.add_excluded_object(target.get_rid())
		global_position = target.global_position + Vector3.UP * height

func _process(delta: float) -> void:
	if target == null:
		return
	var pos := target.get_global_transform_interpolated().origin
	global_position = pos + Vector3.UP * height
	var k := 1.0 - exp(-rotate_smooth * delta)
	rotation.y = lerp_angle(rotation.y, _target_yaw, k)
	arm.rotation.x = lerp_angle(arm.rotation.x, _target_pitch, k)

## Đổi khoảng cách camera mượt (vd: zoom sát khi giới thiệu nhân vật). Truyền -1 để về mặc định.
func zoom_to(dist: float, time := 0.8) -> void:
	var d := distance if dist < 0.0 else dist
	create_tween().tween_property(arm, "spring_length", d, time).set_trans(Tween.TRANS_SINE)

## Quay camera tới một góc (dùng cho cảnh giới thiệu nhân vật)
func look_from(yaw: float, pitch: float = INF, instant := false) -> void:
	_target_yaw = yaw
	if pitch != INF:
		_target_pitch = pitch
	if instant:
		rotation.y = yaw
		arm.rotation.x = _target_pitch

func _unhandled_input(event: InputEvent) -> void:
	if GameState.ui_blocking:
		_touch_index = -1
		return
	var half := get_viewport().get_visible_rect().size.x * 0.5
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1 and event.position.x >= half:
			_touch_index = event.index
			_last_pos = event.position
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var d: Vector2 = event.position - _last_pos
		if d.length() > MAX_JUMP:
			return     # vị trí nhảy vọt = nhầm sang ngón trái, bỏ qua
		_last_pos = event.position
		var sx := -1.0 if invert_x else 1.0
		_target_yaw -= d.x * rotate_speed * sx
		_target_pitch = clampf(_target_pitch - d.y * pitch_speed,
			deg_to_rad(pitch_min), deg_to_rad(pitch_max))
