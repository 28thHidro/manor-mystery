extends CharacterBody3D
## Nhân vật: hướng đi luôn tính theo góc camera (giống Identity V).

@export var speed := 4.0
@export var turn_speed := 12.0

const ANIM_IDLE := "Idle"
const ANIM_WALK := "Walking_A"

@onready var anim: AnimationPlayer = $Model/AnimationPlayer

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")

	# "Phía trước" = hướng camera đang nhìn (chỉ lấy góc ngang)
	var cam_yaw := 0.0
	var cam := get_viewport().get_camera_3d()
	if cam:
		cam_yaw = cam.global_rotation.y
	var direction := Vector3(input_dir.x, 0, input_dir.y).rotated(Vector3.UP, cam_yaw)
	if direction.length() > 1.0:
		direction = direction.normalized()

	if direction.length() > 0.01:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		var target_angle := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, 1.0 - exp(-turn_speed * delta))
		_play_anim(ANIM_WALK)
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
		_play_anim(ANIM_IDLE)

	# Lỡ rơi khỏi bản đồ thì đưa về giữa phòng
	if global_position.y < -10:
		global_position = Vector3(0, 1, 0)
		velocity = Vector3.ZERO
		reset_physics_interpolation()

	move_and_slide()

func _play_anim(anim_name: String) -> void:
	if anim.current_animation != anim_name:
		anim.play(anim_name, 0.2)
