extends Node3D
## Đàn mòng biển lượn vòng trên bến cảng: thân + hai cánh, vỗ cánh rồi lượn.

@export var count := 11
@export var area_center := Vector3(56, 0, 4)

var _birds: Array = []
var _t := 0.0

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	var white := _mat(Color(0.93, 0.92, 0.9))
	var grey := _mat(Color(0.55, 0.57, 0.6))
	var tip := _mat(Color(0.12, 0.12, 0.13))
	for i in count:
		var b := Node3D.new()
		add_child(b)
		var body := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.11
		s.height = 0.22
		s.radial_segments = 8
		s.rings = 4
		body.mesh = s
		body.scale = Vector3(1, 0.9, 2.4)
		body.material_override = white
		b.add_child(body)
		var head := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radius = 0.07
		hs.height = 0.14
		hs.radial_segments = 8
		hs.rings = 4
		head.mesh = hs
		head.position = Vector3(0, 0.05, -0.28)
		head.material_override = white
		b.add_child(head)
		var wings := []
		for side in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(side * 0.06, 0.03, -0.02)
			b.add_child(pivot)
			var w := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.55, 0.015, 0.2)
			w.mesh = bm
			w.position = Vector3(side * 0.28, 0, 0)
			w.material_override = grey
			pivot.add_child(w)
			var t := MeshInstance3D.new()
			var tm := BoxMesh.new()
			tm.size = Vector3(0.14, 0.016, 0.16)
			t.mesh = tm
			t.position = Vector3(side * 0.6, 0, 0.01)
			t.material_override = tip
			pivot.add_child(t)
			wings.append([pivot, side])
		var scale_k := rng.randf_range(0.9, 1.15)
		b.scale = Vector3.ONE * scale_k
		_birds.append({
			"node": b, "wings": wings,
			"c": area_center + Vector3(rng.randf_range(-14, 14), 0, rng.randf_range(-22, 22)),
			"r": rng.randf_range(5, 13), "h": rng.randf_range(8, 17),
			"w": rng.randf_range(0.16, 0.3) * (1 if rng.randf() < 0.5 else -1),
			"ph": rng.randf() * TAU, "flap": rng.randf_range(7.0, 9.0), "glide": rng.randf() * 10.0,
		})

func _process(delta: float) -> void:
	_t += delta
	for d in _birds:
		var a: float = d["ph"] + _t * d["w"]
		var c: Vector3 = d["c"]
		var r: float = d["r"]
		var pos := c + Vector3(cos(a) * r, d["h"] + sin(_t * 0.4 + d["ph"]) * 0.8, sin(a) * r)
		var n: Node3D = d["node"]
		var vel := Vector3(-sin(a), 0, cos(a)) * signf(float(d["w"]))
		n.position = pos
		n.look_at(pos + vel, Vector3.UP)
		n.rotate_object_local(Vector3.BACK, -0.35 * signf(float(d["w"])))   # nghiêng khi lượn vòng
		# vỗ cánh vài nhịp rồi dang cánh lượn
		var cyc := fmod(_t + d["glide"], 6.0)
		var flap := sin(_t * d["flap"]) * 0.55 if cyc < 2.2 else 0.08 + sin(_t * 1.3) * 0.04
		for wg in d["wings"]:
			(wg[0] as Node3D).rotation.z = flap * wg[1]
