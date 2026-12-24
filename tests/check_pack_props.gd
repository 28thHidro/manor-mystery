extends SceneTree
func _initialize():
	for id in FileAccess.get_file_as_string("/tmp/pcktest/ids.txt").split("\n"):
		if id == "": continue
		var r = load("res://assets/models/props/%s/%s.gltf" % [id, id])
		if r == null: print("MISSING ", id)
	quit()
