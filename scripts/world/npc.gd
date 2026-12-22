class_name NPC
extends Interactable
## Nhân vật nói chuyện được. Model Mixamo là con tên "Model".
## Cốt truyện (chapter_director) nghe tín hiệu `talked` rồi quyết định nói gì.

signal talked(player: Node)

@export var display_name := ""
@export var anim_lib: AnimationLibrary
@export var lib_name := "npc"
## Mesh đã làm mịn bề mặt (thay cho mesh "unamed" của Mixamo)
@export var smooth_mesh: Mesh
@export var tint := Color(1, 1, 1)
@export var turn_to_player := true

var anim: AnimationPlayer
var _home_yaw := 0.0

func _ready() -> void:
	if prompt == "Xem":
		prompt = "Nói chuyện"
	super._ready()
	_home_yaw = rotation.y
	anim = $Model.find_child("AnimationPlayer", true, false)
	if anim and anim_lib and not anim.has_animation_library(lib_name):
		anim.add_animation_library(lib_name, anim_lib)
	if smooth_mesh:
		var body := $Model.find_child("unamed", true, false) as MeshInstance3D
		if body:
			body.mesh = smooth_mesh
	_fix_materials($Model)
	play("idle")

## Diễn một animation trong thư viện (idle, talk, point, look...). Không lặp thì xong tự về idle.
func play(anim_name: String) -> void:
	if anim == null:
		return
	var full := "%s/%s" % [lib_name, anim_name]
	if not anim.has_animation(full):
		return
	anim.play(full, 0.35)
	var a := anim.get_animation(full)
	if a.loop_mode == Animation.LOOP_NONE and not anim.animation_finished.is_connected(_on_anim_done):
		anim.animation_finished.connect(_on_anim_done, CONNECT_ONE_SHOT)

func _on_anim_done(_n: StringName) -> void:
	play("idle")

func face(pos: Vector3, time := 0.4) -> void:
	var yaw := atan2(pos.x - global_position.x, pos.z - global_position.z)
	var tw := create_tween()
	tw.tween_property(self, "rotation:y", rotation.y + wrapf(yaw - rotation.y, -PI, PI), time).set_trans(Tween.TRANS_SINE)

func face_home() -> void:
	var tw := create_tween()
	tw.tween_property(self, "rotation:y", rotation.y + wrapf(_home_yaw - rotation.y, -PI, PI), 0.8).set_trans(Tween.TRANS_SINE)

func interact(player: Node) -> void:
	if turn_to_player and player is Node3D:
		face((player as Node3D).global_position)
	talked.emit(player)

## Dùng làm on_line cho GameState.start_dialogue: câu của NPC thì diễn theo "anim" (mặc định talk)
func on_dialogue_line(node: Dictionary) -> void:
	if node.get("speaker", "") == display_name:
		play(node.get("anim", "talk"))
	elif node.has("anim"):
		play(node["anim"])
	elif anim and anim.current_animation.ends_with("talk"):
		play("idle")

func _fix_materials(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in mi.get_surface_override_material_count():
			var m := mi.get_active_material(i)
			if m is BaseMaterial3D:
				var t := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
				t.albedo_color = t.albedo_color * tint
				t.metallic = 0.0
				t.metallic_texture = null
				t.roughness = 0.85
				t.metallic_specular = 0.35
				mi.set_surface_override_material(i, t)
	for c in n.get_children():
		_fix_materials(c)
