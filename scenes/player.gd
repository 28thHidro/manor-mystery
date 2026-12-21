extends CharacterBody3D

@export var speed := 4.0        # tốc độ đi
@export var turn_speed := 10.0  # tốc độ quay người

func _physics_process(delta: float) -> void:
	# Trọng lực: nếu không đứng trên sàn thì rơi xuống
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Đọc phím WASD thành một hướng 2D
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var direction := Vector3(input_dir.x, 0, input_dir.y).normalized()

	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		# Quay người mượt mà về hướng đang đi
		var target_angle := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, turn_speed * delta)
	else:
		# Thả phím thì dừng lại
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	move_and_slide()
