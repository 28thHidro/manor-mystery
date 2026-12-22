extends SceneTree
# Gộp animation Mixamo của Lâm vào một AnimationLibrary.
const SRC := {"idle": "Idle", "walk": "Walk", "run": "Run", "talk": "Talk", "pickup": "Pickup", "look": "Look"}
const LOOP := ["idle", "walk", "run", "talk", "look"]
func _initialize():
	var lib := AnimationLibrary.new()
	for key in SRC:
		var s = load("res://_animsrc/Lam_%s.fbx" % SRC[key]).instantiate()
		var ap: AnimationPlayer = s.find_child("AnimationPlayer", true, false)
		var a: Animation = ap.get_animation(ap.get_animation_list()[0]).duplicate(true)
		a.loop_mode = Animation.LOOP_LINEAR if key in LOOP else Animation.LOOP_NONE
		# Bỏ di chuyển ngang của xương hông (giữ nhấp nhô lên xuống) để nhân vật không trôi
		for t in a.get_track_count():
			if a.track_get_type(t) == Animation.TYPE_POSITION_3D and str(a.track_get_path(t)).ends_with("mixamorig_Hips"):
				var first: Vector3 = a.track_get_key_value(t, 0)
				for k in a.track_get_key_count(t):
					var v: Vector3 = a.track_get_key_value(t, k)
					a.track_set_key_value(t, k, Vector3(first.x, v.y, first.z))
		lib.add_animation(key, a)
		print(key, " len=", snappedf(a.length, 0.01), " tracks=", a.get_track_count())
		s.free()
	print(ResourceSaver.save(lib, "res://assets/models/characters/lam/lam_anims.res"))
	# đo chiều cao
	var c = load("res://assets/models/characters/lam/Lam.fbx").instantiate()
	root.add_child(c)
	var sk: Skeleton3D = c.find_child("Skeleton3D", true, false)
	var top := 0.0
	for b in sk.get_bone_count():
		var p := (sk.global_transform * sk.get_bone_global_rest(b)).origin
		top = maxf(top, p.y)
	print("highest bone y=", top, " head idx=", sk.find_bone("mixamorig_Head"), " head y=", (sk.global_transform * sk.get_bone_global_rest(sk.find_bone("mixamorig_Head"))).origin.y)
	quit()
