extends SceneTree
## Tạo <tên>_model.scn: model Mixamo + mesh đã làm mịn, lưu nén.
## Game dùng file này thay cho FBX (FBX bị loại khỏi bản xuất web để nhẹ hơn).
## Chạy: godot --headless --path . -s characters_raw/bake_model_scenes.gd  (chép ra ngoài characters_raw trước vì .gdignore)
const LIST := {
	"lam": ["res://assets/models/characters/lam/Lam.fbx", "res://assets/models/characters/lam/lam_mesh_smooth.res"],
	"sau": ["res://assets/models/characters/sau/Sau.fbx", "res://assets/models/characters/sau/sau_mesh_smooth.res"],
}
func _own(n: Node, root_: Node) -> void:
	for c in n.get_children():
		c.owner = root_
		c.scene_file_path = ""
		_own(c, root_)
func _initialize():
	for k in LIST:
		var s: Node = load(LIST[k][0]).instantiate()
		s.scene_file_path = ""
		_own(s, s)
		var mi := s.find_child("unamed", true, false) as MeshInstance3D
		mi.mesh = load(LIST[k][1])
		var ps := PackedScene.new()
		ps.pack(s)
		var out := "res://assets/models/characters/%s/%s_model.scn" % [k, k]
		print(out, " ", ResourceSaver.save(ps, out, ResourceSaver.FLAG_COMPRESS))
	quit()
