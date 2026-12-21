@tool
extends MultiMeshInstance3D
## Tự xếp sách lên các tầng kệ (màu gáy, độ cao, độ nghiêng ngẫu nhiên nhưng cố định).

@export var width := 1.7
@export var shelf_heights := PackedFloat32Array([0.12, 0.62, 1.12, 1.62])
@export var depth := 0.3
@export var seed := 3

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, 1)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.8
	box.material = mat
	mm.mesh = box
	var xforms := []
	var cols := []
	var palette := [Color(0.35, 0.08, 0.07), Color(0.12, 0.2, 0.14), Color(0.16, 0.14, 0.24),
		Color(0.42, 0.3, 0.14), Color(0.25, 0.18, 0.12), Color(0.5, 0.42, 0.3)]
	for sh in shelf_heights:
		var x := -width * 0.5
		while x < width * 0.5 - 0.05:
			var w := rng.randf_range(0.035, 0.07)
			var h := rng.randf_range(0.28, 0.42)
			if rng.randf() < 0.08:
				x += rng.randf_range(0.05, 0.15)   # chừa khoảng trống
				continue
			var t := Transform3D(Basis().scaled(Vector3(w, h, depth * rng.randf_range(0.75, 0.95))), Vector3(x + w * 0.5, sh + h * 0.5, 0))
			if rng.randf() < 0.07:
				t = Transform3D(Basis(Vector3.BACK, rng.randf_range(0.15, 0.3)) * t.basis, t.origin + Vector3(0.02, -0.01, 0))
			xforms.append(t)
			var c: Color = palette[rng.randi() % palette.size()]
			cols.append(c.darkened(rng.randf_range(0.0, 0.35)))
			x += w + 0.004
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, cols[i])
	multimesh = mm
