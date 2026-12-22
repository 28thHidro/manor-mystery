extends SceneTree
# Tính lại pháp tuyến mượt (gộp theo vị trí, bỏ qua đường nối UV) cho mesh của bà Sáu.
func _initialize():
	var sc = load("res://assets/models/characters/sau/Sau.fbx").instantiate()
	var mi: MeshInstance3D = sc.find_child("unamed", true, false)
	var src: ArrayMesh = mi.mesh
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var arr: Array = src.surface_get_arrays(si)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var n_old: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var key_of := PackedInt32Array(); key_of.resize(verts.size())
		var keys := {}
		var acc := PackedVector3Array()
		var q := 1e6
		for i in verts.size():
			var v := verts[i]
			var k := Vector3i(roundi(v.x * q), roundi(v.y * q), roundi(v.z * q))
			if not keys.has(k):
				keys[k] = acc.size(); acc.append(Vector3.ZERO)
			key_of[i] = keys[k]
		for t in range(0, idx.size(), 3):
			var a := verts[idx[t]]; var b := verts[idx[t + 1]]; var c := verts[idx[t + 2]]
			var fn := (c - a).cross(b - a)
			# Mesh AI hay có mặt bị lật chiều: lấy pháp tuyến cũ (phẳng) làm chuẩn hướng
			if n_old.size() == verts.size():
				var ref := n_old[idx[t]] + n_old[idx[t + 1]] + n_old[idx[t + 2]]
				if fn.dot(ref) < 0.0:
					fn = -fn
			for j in 3:
				acc[key_of[idx[t + j]]] += fn
		# Làm mịn pháp tuyến theo các đỉnh lân cận (không đổi hình dáng, chỉ đổi cách bắt sáng)
		var nb := []
		nb.resize(acc.size())
		for i in acc.size(): nb[i] = PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var ka := key_of[idx[t]]; var kb := key_of[idx[t + 1]]; var kc := key_of[idx[t + 2]]
			nb[ka].append(kb); nb[ka].append(kc)
			nb[kb].append(ka); nb[kb].append(kc)
			nb[kc].append(ka); nb[kc].append(kb)
		for i in acc.size(): acc[i] = acc[i].normalized()
		for it in 6:
			var nxt := PackedVector3Array(); nxt.resize(acc.size())
			for i in acc.size():
				var sum := acc[i] * 2.0
				for j in nb[i]: sum += acc[j]
				nxt[i] = sum.normalized()
			acc = nxt
		var n_new := PackedVector3Array(); n_new.resize(verts.size())
		var flipped := 0
		for i in verts.size():
			var n := acc[key_of[i]].normalized()
			# chỗ nào lệch hẳn so với pháp tuyến gốc (mặt lật, nếp gấp) thì giữ bản gốc
			if n_old.size() == verts.size() and n.dot(n_old[i]) < 0.2:
				flipped += 1
				n = n_old[i]
			n_new[i] = n
		arr[Mesh.ARRAY_NORMAL] = n_new
		arr[Mesh.ARRAY_TANGENT] = null
		var fmt := src.surface_get_format(si)
		var flags := fmt & (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
		out.surface_set_material(si, src.surface_get_material(si))
		print("surface ", si, " verts=", verts.size(), " unique pos=", acc.size(), " flipped_vs_old=", flipped)
	print(ResourceSaver.save(out, "res://assets/models/characters/sau/sau_mesh_smooth.res"))
	quit()
