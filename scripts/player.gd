extends CharacterBody3D

@export var speed := 4.0
@export var turn_speed := 10.0

# ⚠️ Đổi 2 tên này cho đúng với tên bạn thấy ở Phần C
const ANIM_IDLE := "Idle"
const ANIM_WALK := "Walking_A"

@onready var anim: AnimationPlayer = $Model/AnimationPlayer

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var direction := Vector3(input_dir.x, 0, input_dir.y).normalized()

	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		var target_angle := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, turn_speed * delta)
		_play_anim(ANIM_WALK)
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
		_play_anim(ANIM_IDLE)
	# Lỡ rơi khỏi bản đồ thì đưa về giữa phòng
	if global_position.y < -10:
		global_position = Vector3(0, 1, 0)
		velocity = Vector3.ZERO
	move_and_slide()

# Chỉ đổi animation khi khác cái đang chạy, chuyển mượt trong 0.2 giây
func _play_anim(anim_name: String) -> void:
	if anim.current_animation != anim_name:
		anim.play(anim_name, 0.2)
