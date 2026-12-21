extends CharacterBody3D
## Nhân vật: hướng đi tính theo góc camera (giống Identity V),
## tự tìm đồ vật gần nhất để tương tác.

@export var speed := 4.0
@export var turn_speed := 12.0
## Nhuộm tông cho model (giữ texture gốc): trầm, cổ điển hợp Đà Lạt 1953
@export var outfit_tint := Color(0.62, 0.55, 0.5)

const ANIM_IDLE := "Idle"
const ANIM_WALK := "Walking_A"
const ANIM_INTERACT := "Interact"

@onready var anim: AnimationPlayer = $Model/AnimationPlayer

var _focus: Interactable = null
var _busy_anim := 0.0       # thời gian còn lại của animation tương tác

func _ready() -> void:
	add_to_group("player")
	_apply_tint($Model)
	GameState.interact_requested.connect(try_interact)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if GameState.ui_blocking:
		input_dir = Vector2.ZERO

	# "Phía trước" = hướng camera đang nhìn (chỉ lấy góc ngang)
	var cam_yaw := 0.0
	var cam := get_viewport().get_camera_3d()
	if cam:
		cam_yaw = cam.global_rotation.y
	var direction := Vector3(input_dir.x, 0, input_dir.y).rotated(Vector3.UP, cam_yaw)
	if direction.length() > 1.0:
		direction = direction.normalized()

	_busy_anim = maxf(_busy_anim - delta, 0.0)
	if direction.length() > 0.01:
		_busy_anim = 0.0
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		var target_angle := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, 1.0 - exp(-turn_speed * delta))
		_play_anim(ANIM_WALK)
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
		if _busy_anim <= 0.0:
			_play_anim(ANIM_IDLE)

	# Lỡ rơi khỏi bản đồ thì đưa về giữa phòng
	if global_position.y < -10:
		global_position = Vector3(0, 1, 0)
		velocity = Vector3.ZERO
		reset_physics_interpolation()

	move_and_slide()
	_update_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		try_interact()

# Tìm đồ vật gần nhất trong tầm với
func _update_focus() -> void:
	var best: Interactable = null
	var best_d := INF
	var me := Vector2(global_position.x, global_position.z)
	for n in get_tree().get_nodes_in_group("interactable"):
		var it := n as Interactable
		if it == null or not it.enabled or it.is_queued_for_deletion():
			continue
		var p := it.focus_position()
		var d := me.distance_to(Vector2(p.x, p.z))
		if d < it.interact_range and d < best_d:
			best = it
			best_d = d
	if best != _focus:
		_focus = best
		GameState.focus_changed.emit(_focus)

func try_interact() -> void:
	if GameState.ui_blocking or _focus == null or not is_instance_valid(_focus):
		return
	# Quay mặt về phía đồ vật
	var p := _focus.focus_position()
	rotation.y = atan2(p.x - global_position.x, p.z - global_position.z)
	if anim.has_animation(ANIM_INTERACT):
		anim.play(ANIM_INTERACT, 0.15)
		_busy_anim = 0.8
	var target := _focus
	_focus = null
	GameState.focus_changed.emit(null)
	target.interact(self)

func _play_anim(anim_name: String) -> void:
	if anim.current_animation != anim_name:
		anim.play(anim_name, 0.2)

func _apply_tint(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in mi.get_surface_override_material_count():
			var m := mi.get_active_material(i)
			if m is StandardMaterial3D:
				var t := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
				t.albedo_color = t.albedo_color * outfit_tint
				mi.set_surface_override_material(i, t)
	for c in n.get_children():
		_apply_tint(c)
