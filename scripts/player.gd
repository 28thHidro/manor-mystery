extends CharacterBody3D
## Nhân vật: hướng đi tính theo góc camera (giống Identity V),
## tự tìm đồ vật gần nhất để tương tác.

@export var walk_speed := 2.2         # đi bộ khi khám phá (mọi mức đẩy joystick)
@export var walk_anim_speed := 1.4    # tua nhanh animation đi cho khớp tốc độ, chân không bị trượt
@export var run_speed := 4.3          # chỉ dùng trong cảnh truy đuổi (GameState.chase_mode)
@export var turn_speed := 12.0
## Nhuộm tông cho model (giữ texture gốc): trầm, cổ điển hợp Đà Lạt 1953
@export var outfit_tint := Color(0.62, 0.55, 0.5)

const ANIM_LIB := preload("res://assets/models/characters/lam/lam_anims.res")
## Mesh đã tính lại độ mịn bề mặt (Mixamo làm mất, khiến mặt lộ tam giác)
const SMOOTH_MESH := preload("res://assets/models/characters/lam/lam_mesh_smooth.res")
const ANIM_IDLE := "lam/idle"
const ANIM_WALK := "lam/walk"
const ANIM_RUN := "lam/run"
const ANIM_INTERACT := "lam/pickup"

@onready var anim: AnimationPlayer = $Model/AnimationPlayer

var _focus: Interactable = null
var _busy_anim := 0.0       # thời gian còn lại của animation tương tác

func _ready() -> void:
	add_to_group("player")
	if not anim.has_animation_library("lam"):
		anim.add_animation_library("lam", ANIM_LIB)
	var body := $Model.find_child("unamed", true, false) as MeshInstance3D
	if body:
		body.mesh = SMOOTH_MESH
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
	var strength := minf(input_dir.length(), 1.0)
	var direction := Vector3(input_dir.x, 0, input_dir.y).rotated(Vector3.UP, cam_yaw)
	if direction.length() > 0.01:
		direction = direction.normalized()
	var running := GameState.chase_mode
	var speed := run_speed if running else walk_speed

	_busy_anim = maxf(_busy_anim - delta, 0.0)
	if direction.length() > 0.01:
		_busy_anim = 0.0
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		var target_angle := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, 1.0 - exp(-turn_speed * delta))
		if running:
			_play_anim(ANIM_RUN)
		else:
			_play_anim(ANIM_WALK, walk_anim_speed)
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
		if d >= it.interact_range or d >= best_d:
			continue
		# phải cùng tầng: đồ vật nằm trong khoảng từ dưới chân tới quá đầu một chút
		var dy := p.y - global_position.y
		if dy < -0.8 or dy > 2.6:
			continue
		# và nhìn thấy được (không tương tác xuyên tường / sàn)
		if not _can_see(it, p):
			continue
		best = it
		best_d = d
	if best != _focus:
		_focus = best
		GameState.focus_changed.emit(_focus)

func _can_see(it: Interactable, p: Vector3) -> bool:
	var from := global_position + Vector3(0, 1.3, 0)
	var q := PhysicsRayQueryParameters3D.create(from, p, 1)   # chỉ tường, sàn, cửa (lớp 1)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return true
	# va vào chính món đồ đó (vd cánh cửa) thì vẫn tính là thấy
	var col: Object = hit.get("collider")
	return col is Node and (it.is_ancestor_of(col) or col == it)

func try_interact() -> void:
	if GameState.ui_blocking or _focus == null or not is_instance_valid(_focus):
		return
	# Quay mặt về phía đồ vật
	var p := _focus.focus_position()
	rotation.y = atan2(p.x - global_position.x, p.z - global_position.z)
	if anim.has_animation(ANIM_INTERACT):
		anim.play(ANIM_INTERACT, 0.15, 1.6)
		_busy_anim = 1.4
	var target := _focus
	_focus = null
	GameState.focus_changed.emit(null)
	target.interact(self)

func _play_anim(anim_name: String, speed_scale := 1.0) -> void:
	if anim.current_animation != anim_name:
		anim.play(anim_name, 0.25, speed_scale)

func _apply_tint(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in mi.get_surface_override_material_count():
			var m := mi.get_active_material(i)
			if m is BaseMaterial3D:
				var t := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
				t.albedo_color = t.albedo_color * outfit_tint
				t.metallic = 0.0                 # model AI hay bị "kim loại" sai → da, vải xám xịt
				t.metallic_texture = null
				t.roughness = 0.85
				t.metallic_specular = 0.35
				mi.set_surface_override_material(i, t)
	for c in n.get_children():
		_apply_tint(c)
