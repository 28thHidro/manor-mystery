class_name Interactable
extends Node3D
## Vật tương tác được. Nhân vật đứng gần thì HUD hiện nút với chữ `prompt`.
## Kế thừa script này và viết lại hàm interact().

@export var prompt := "Xem"
@export var interact_range := 1.8
@export var focus_offset := Vector3.ZERO     # điểm "tâm" của vật (tính theo toạ độ của node)
@export var show_marker := true
@export var marker_height := 1.2

var enabled := true:
	set(v):
		enabled = v
		if _marker:
			_marker.visible = v

var _marker: MeshInstance3D
var _marker_mat: StandardMaterial3D
var _t := 0.0

func _ready() -> void:
	add_to_group("interactable")
	_t = randf() * 10.0
	if show_marker:
		_make_marker()

func focus_position() -> Vector3:
	return global_transform * focus_offset

func interact(_player: Node) -> void:
	pass

# Đốm sáng vàng lơ lửng báo hiệu "ở đây có thứ để xem" (giống Identity V)
func _make_marker() -> void:
	_marker = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.05
	mesh.height = 0.1
	mesh.radial_segments = 12
	mesh.rings = 6
	_marker_mat = StandardMaterial3D.new()
	_marker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_marker_mat.albedo_color = Color(1.0, 0.85, 0.55, 1.0)
	mesh.material = _marker_mat
	_marker.mesh = mesh
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.top_level = true
	add_child(_marker)

func _process(delta: float) -> void:
	if _marker == null or not enabled:
		return
	_marker.visible = not GameState.cinematic      # ẩn đốm sáng trong lúc chiếu cảnh cắt
	_t += delta
	var base := focus_position()
	_marker.global_position = base + Vector3(0, marker_height + sin(_t * 2.2) * 0.05, 0)
	_marker_mat.albedo_color.a = 0.55 + 0.45 * sin(_t * 3.0)
