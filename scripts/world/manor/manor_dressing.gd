extends Node3D
## Nội thất + đồ vật cốt truyện của biệt thự Lumière (chương 1).
## Mỗi phòng một hàm. Đồ tương tác được đặt tên rõ ràng để Director tìm (find_child).

const L = preload("res://scripts/data/manor_layout.gd")
const NOTE := preload("res://scripts/world/note.gd")
const PICKUP := preload("res://scripts/world/pickup_item.gd")
const DOOR := preload("res://scripts/world/locked_door.gd")
const CONTAINER := preload("res://scripts/world/locked_container.gd")
const FLICKER := preload("res://scripts/world/flicker_light.gd")
const BOOKS := preload("res://scripts/world/bookshelf_books.gd")
const ZONE := preload("res://scripts/world/narration_zone.gd")
const TRIGGER := preload("res://scripts/world/trigger.gd")
const PROPS := "res://assets/models/props/%s/%s.gltf"
const F1 := 4.6
const AT := 9.2
const W := 0.125          # mặt trong của tường cách đường tim tường

var builder: Node      # manor_builder (để mượn vật liệu)
var _scenes := {}

func _ready() -> void:
	builder = get_parent().get_node("Architecture")
	var before := get_child_count()
	_outside()
	# đồ ngoài trời thuộc lớp 2 để được ánh trăng chiếu; hạ xuống mặt vườn (thấp hơn nền nhà)
	for i in range(before, get_child_count()):
		var c := get_child(i)
		_set_layers(c, 3)
		if c is Node3D and not (c.name in ["FrontDoorLeaves", "FrontDoor"]) and (c as Node3D).position.z > 1.5:
			(c as Node3D).position.y += builder.GY
	var before_plants := get_child_count()
	_garden_plants()
	for i in range(before_plants, get_child_count()):
		_set_layers(get_child(i), 3)
	_foyer()
	_drawing()
	_library()
	_dining()
	_kitchen()
	_study()
	_gallery()
	var before_lena := get_child_count()
	_lena_room()
	_lena_room_detail()
	for i in range(before_lena, get_child_count()):
		_stylize_tree(get_child(i))
	_music()
	_master()
	_guest_and_stair()
	_attic()
	_cellar()
	_house_doors()
	builder._commit()    # gộp đồ nội thất tự dựng thành mesh theo từng phòng

## Mọi cửa thường trong nhà: đóng sẵn, bấm "Mở cửa" mới mở, bấm lần nữa thì đóng
func _house_doors() -> void:
	var i := 0
	for d in L.DOORS:
		if d[5] != "open":
			continue
		var y: float = L.floor_y(d[0])
		var x: float = d[1]
		var z: float = d[2]
		var w: float = d[3] - 0.04
		var on_x_line := false
		for r in L.ROOMS:
			if r.get("outdoor", false) or r["floor"] != d[0]:
				continue
			var rc: Array = r["rect"]
			if (absf(rc[0] - x) < 0.05 or absf(rc[2] - x) < 0.05) and z > rc[1] and z < rc[3]:
				on_x_line = true
		var hinge := Vector3(x, y, z - w * 0.5) if on_x_line else Vector3(x - w * 0.5, y, z)
		var dr := locked_door("HouseDoor%d" % i, hinge, not on_x_line, w, d[4] - 0.03, {"plain": true, "door_title": "Cánh cửa", "show_marker": false, "prompt": "Mở cửa"})
		i += 1

func _set_layers(nd: Node, l: int) -> void:
	if nd is VisualInstance3D:
		(nd as VisualInstance3D).layers = l
	for c in nd.get_children():
		_set_layers(c, l)

# ---------- nội thất tự dựng, gộp vào mesh của phòng ----------
func room(id: String) -> void:
	builder._group = "furn_" + id

## hộp trong hệ toạ độ riêng của món đồ: gốc `o`, xoay `yaw` độ, tâm cục bộ `c`
func lbox(o: Vector3, yaw: float, c: Vector3, size: Vector3, mat_name: String, solid := false) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), o) * Transform3D(Basis(), c)
	builder.box_xf(xf, size, mat_name, solid)

func lmesh(o: Vector3, yaw: float, c: Vector3, prim: PrimitiveMesh, mat_name: String) -> void:
	builder.add_mesh(prim, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), o) * Transform3D(Basis(), c), mat_name)

func cyl(r: float, h: float, seg := 10) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

func rug(c: Vector3, sx: float, sz: float, mat_name := "rug_red") -> void:
	builder.box(c + Vector3(-sx * 0.5, 0.0, -sz * 0.5), c + Vector3(sx * 0.5, 0.014, sz * 0.5), mat_name, false)
	builder.box(c + Vector3(-sx * 0.5 - 0.05, 0.0, -sz * 0.5 - 0.05), c + Vector3(sx * 0.5 + 0.05, 0.01, sz * 0.5 + 0.05), "linen", false)

## Tủ bếp + mặt đá: chạy dọc trục X cục bộ, lưng áp tường (−Z cục bộ)
func counter(o: Vector3, yaw: float, length: float, sink_at := -1.0) -> void:
	lbox(o, yaw, Vector3(length * 0.5, 0.44, 0.3), Vector3(length, 0.88, 0.6), "oak", true)
	lbox(o, yaw, Vector3(length * 0.5, 0.9, 0.31), Vector3(length + 0.04, 0.04, 0.64), "counter_top")
	lbox(o, yaw, Vector3(length * 0.5, 0.05, 0.58), Vector3(length, 0.1, 0.06), "walnut")
	var k := 0.3
	while k < length:
		lbox(o, yaw, Vector3(k, 0.48, 0.605), Vector3(0.54, 0.72, 0.02), "walnut")
		lbox(o, yaw, Vector3(k + 0.18, 0.7, 0.625), Vector3(0.03, 0.12, 0.025), "brass")
		k += 0.6
	if sink_at >= 0.0:
		lbox(o, yaw, Vector3(sink_at, 0.86, 0.32), Vector3(0.7, 0.12, 0.46), "porcelain")
		lbox(o, yaw, Vector3(sink_at, 0.9, 0.32), Vector3(0.6, 0.02, 0.36), "black")
		lbox(o, yaw, Vector3(sink_at, 1.08, 0.08), Vector3(0.04, 0.34, 0.04), "brass")
		lbox(o, yaw, Vector3(sink_at, 1.24, 0.17), Vector3(0.04, 0.04, 0.2), "brass")

## Kệ treo tường có lọ, đĩa
func wall_shelf(o: Vector3, yaw: float, length: float, seed_ := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	lbox(o, yaw, Vector3(length * 0.5, 0.0, 0.14), Vector3(length, 0.04, 0.26), "oak")
	for bx in [0.1, length - 0.1]:
		lbox(o, yaw, Vector3(bx, -0.12, 0.06), Vector3(0.04, 0.22, 0.1), "oak")
	var x := 0.12
	while x < length - 0.1:
		var kind := rng.randi() % 3
		if kind == 0:
			var hh := rng.randf_range(0.14, 0.26)
			lmesh(o, yaw, Vector3(x, 0.02 + hh * 0.5, 0.14), cyl(rng.randf_range(0.04, 0.06), hh), "glass_jar")
			x += 0.14
		elif kind == 1:
			lbox(o, yaw, Vector3(x, 0.15, 0.06), Vector3(0.02, 0.26, 0.26), "porcelain")
			x += 0.08
		else:
			lmesh(o, yaw, Vector3(x + 0.04, 0.1, 0.14), cyl(0.08, 0.16), "copper")
			x += 0.2

func pot_rack(o: Vector3, yaw: float, length: float) -> void:
	lbox(o, yaw, Vector3(length * 0.5, 0, 0.25), Vector3(length, 0.03, 0.03), "black")
	for bx in [0.05, length - 0.05]:
		lbox(o, yaw, Vector3(bx, 0, 0.12), Vector3(0.03, 0.03, 0.26), "black")
	var x := 0.2
	while x < length - 0.1:
		lbox(o, yaw, Vector3(x, -0.1, 0.25), Vector3(0.01, 0.2, 0.01), "black")
		lmesh(o, yaw, Vector3(x, -0.28, 0.25), cyl(0.09 + fmod(x, 0.05), 0.16), "copper")
		x += 0.3

func chest(o: Vector3, yaw: float) -> void:
	lbox(o, yaw, Vector3(0, 0.25, 0), Vector3(0.95, 0.5, 0.5), "leather", true)
	lbox(o, yaw, Vector3(0, 0.53, 0), Vector3(0.97, 0.06, 0.52), "walnut")
	for bx in [-0.3, 0.3]:
		lbox(o, yaw, Vector3(bx, 0.28, 0), Vector3(0.05, 0.56, 0.53), "brass")

func globe(o: Vector3) -> void:
	lmesh(o, 0, Vector3(0, 0.02, 0), cyl(0.22, 0.04, 12), "walnut")
	lmesh(o, 0, Vector3(0, 0.45, 0), cyl(0.025, 0.86, 6), "walnut")
	var sp := SphereMesh.new()
	sp.radius = 0.26
	sp.height = 0.52
	sp.radial_segments = 16
	sp.rings = 8
	lmesh(o, 0, Vector3(0, 1.0, 0), sp, "paper")
	var ring := TorusMesh.new()
	ring.inner_radius = 0.27
	ring.outer_radius = 0.29
	ring.rings = 16
	builder.add_mesh(ring, Transform3D(Basis(Vector3.RIGHT, PI * 0.5).rotated(Vector3.UP, 0.4), o + Vector3(0, 1.0, 0)), "brass")

func music_stand(o: Vector3, yaw: float) -> void:
	lmesh(o, yaw, Vector3(0, 0.55, 0), cyl(0.012, 1.1, 6), "black")
	lbox(o, yaw, Vector3(0, 0.02, 0), Vector3(0.36, 0.02, 0.36), "black")
	lbox(o, yaw, Vector3(0, 1.15, 0.03), Vector3(0.5, 0.36, 0.01), "black")
	lbox(o, yaw, Vector3(0, 1.16, 0.04), Vector3(0.42, 0.28, 0.005), "paper")

## Bàn làm việc có hộc kéo (mặt bàn quay về +Z cục bộ)
func desk(o: Vector3, yaw: float, w := 1.4, d := 0.7) -> void:
	lbox(o, yaw, Vector3(0, 0.76, 0), Vector3(w, 0.05, d), "walnut", true)
	lbox(o, yaw, Vector3(w * 0.5 - 0.22, 0.37, 0), Vector3(0.42, 0.74, d - 0.04), "walnut")
	lbox(o, yaw, Vector3(-w * 0.5 + 0.04, 0.37, 0), Vector3(0.06, 0.74, d - 0.04), "walnut")
	for dy in [0.2, 0.45, 0.65]:
		lbox(o, yaw, Vector3(w * 0.5 - 0.22, dy, d * 0.5 - 0.01), Vector3(0.36, 0.18, 0.02), "oak")
		lbox(o, yaw, Vector3(w * 0.5 - 0.22, dy, d * 0.5 + 0.01), Vector3(0.08, 0.02, 0.02), "brass")

# ============================ Công cụ ============================
func m(name: String) -> Material:
	return builder.mat(name)

func prop(id: String, pos: Vector3, yaw_deg := 0.0, scale := 1.0, solid := true, ground := true) -> Node3D:
	if not _scenes.has(id):
		_scenes[id] = load(PROPS % [id, id])
	var n: Node3D = _scenes[id].instantiate()
	n.position = pos
	n.rotation.y = deg_to_rad(yaw_deg)
	n.scale = Vector3.ONE * scale
	add_child(n)
	var ab := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (n.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		ab = b if first else ab.merge(b)
		first = false
	if ground:
		n.position.y = pos.y - ab.position.y * scale     # đáy món đồ chạm đúng mặt sàn/mặt bàn
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = 2      # camera không va vào bàn ghế
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = ab.size
		cs.shape = sh
		cs.position = ab.get_center()
		body.add_child(cs)
		n.add_child(body)
	return n

func mesh_box(pos: Vector3, size: Vector3, mat_name: String, parent: Node = self, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m(mat_name)
	mi.position = pos
	parent.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(cs)
		mi.add_child(body)
	return mi

func color_mat(c: Color, rough := 0.8, emit := 0.0) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	mt.roughness = rough
	if emit > 0.0:
		mt.emission_enabled = true
		mt.emission = c
		mt.emission_energy_multiplier = emit
	return mt

func cbox(pos: Vector3, size: Vector3, c: Color, parent: Node = self, emit := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = color_mat(c, 0.8, emit)
	mi.position = pos
	parent.add_child(mi)
	return mi

## Tranh treo tường. yaw: hướng mặt tranh nhìn ra (0 = nhìn về nam/+Z)
func painting(tex: String, pos: Vector3, yaw: float, w := 0.8, h := 1.0, frame_col := Color(0.42, 0.3, 0.14)) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	add_child(root)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(w, h)
	q.mesh = qm
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = load("res://assets/paintings/%s.png" % tex)
	mt.roughness = 0.6
	q.material_override = mt
	q.position.z = 0.03
	root.add_child(q)
	var fm := color_mat(frame_col, 0.45)
	fm.metallic = 0.5
	for s in [[Vector3(0, h * 0.5 + 0.05, 0.03), Vector3(w + 0.2, 0.1, 0.06)], [Vector3(0, -h * 0.5 - 0.05, 0.03), Vector3(w + 0.2, 0.1, 0.06)],
			[Vector3(-w * 0.5 - 0.05, 0, 0.03), Vector3(0.1, h, 0.06)], [Vector3(w * 0.5 + 0.05, 0, 0.03), Vector3(0.1, h, 0.06)]]:
		var fb := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = s[1]
		fb.mesh = bm
		fb.material_override = fm
		fb.position = s[0]
		root.add_child(fb)
	return root

func note(name: String, pos: Vector3, title: String, text: String, opts := {}) -> Node3D:
	var n := Node3D.new()
	n.set_script(NOTE)
	n.name = name
	n.position = pos
	n.title = title
	n.text = text
	n.prompt = opts.get("prompt", "Xem")
	n.flag_on_read = opts.get("flag", "")
	n.give_item = opts.get("give", "")
	n.remove_after = opts.get("remove", false)
	n.interact_range = opts.get("range", 1.7)
	n.marker_height = opts.get("marker", 0.5)
	if opts.has("after"):
		n.after_narration = PackedStringArray(opts["after"])
	add_child(n)
	return n

func trigger(name: String, pos: Vector3, prompt: String, marker := 1.0) -> Node3D:
	var n := Node3D.new()
	n.set_script(TRIGGER)
	n.name = name
	n.position = pos
	n.prompt = prompt
	n.marker_height = marker
	n.interact_range = 2.2
	add_child(n)
	return n

func pickup(name: String, pos: Vector3, item: String, text := "", opts := {}) -> Node3D:
	var n := Node3D.new()
	n.set_script(PICKUP)
	n.name = name
	n.position = pos
	n.item_id = item
	n.pickup_text = text
	n.prompt = opts.get("prompt", "Nhặt")
	n.marker_height = opts.get("marker", 0.4)
	if opts.has("after"):
		n.after_narration = PackedStringArray(opts["after"])
	add_child(n)
	return n

func candle(pos: Vector3, light := true, energy := 0.9, rng := 4.0) -> void:
	var c := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.022
	cy.bottom_radius = 0.025
	cy.height = 0.16
	cy.radial_segments = 8
	c.mesh = cy
	c.material_override = color_mat(Color(0.9, 0.86, 0.76))
	c.position = pos + Vector3(0, 0.08, 0)
	add_child(c)
	var f := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.018
	sm.height = 0.05
	sm.radial_segments = 6
	sm.rings = 3
	f.mesh = sm
	var fmat := color_mat(Color(1, 0.75, 0.4), 0.5, 5.0)
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f.material_override = fmat
	f.position = pos + Vector3(0, 0.19, 0)
	add_child(f)
	if light:
		var l := OmniLight3D.new()
		l.set_script(FLICKER)
		l.light_color = Color(1, 0.7, 0.4)
		l.light_energy = energy
		l.omni_range = rng
		l.light_specular = 0.2
		l.position = pos + Vector3(0, 0.35, 0)
		add_child(l)

## Đèn tường (cây nến trong chao kính) — yaw: hướng ra phòng
func sconce(pos: Vector3, yaw: float, light := true) -> void:
	var r := Node3D.new()
	r.position = pos
	r.rotation.y = yaw
	add_child(r)
	cbox(Vector3(0, 0, 0.04), Vector3(0.12, 0.22, 0.06), Color(0.55, 0.4, 0.2), r)
	cbox(Vector3(0, -0.05, 0.14), Vector3(0.04, 0.04, 0.2), Color(0.55, 0.4, 0.2), r)
	cbox(Vector3(0, 0.08, 0.22), Vector3(0.1, 0.18, 0.1), Color(1, 0.8, 0.5), r, 2.5)
	if light:
		var l := OmniLight3D.new()
		l.set_script(FLICKER)
		l.light_color = Color(1, 0.72, 0.42)
		l.light_energy = 1.1
		l.omni_range = 4.5
		l.light_specular = 0.2
		l.flicker_amount = 0.12
		l.position = Vector3(0, 0.1, 0.45)
		r.add_child(l)

func bookshelf(pos: Vector3, yaw: float, seed_ := 1) -> void:
	var s := prop("wooden_bookshelf_worn", pos, rad_to_deg(yaw))
	var b := MultiMeshInstance3D.new()
	b.set_script(BOOKS)
	b.width = 1.2
	b.depth = 0.26
	b.seed = seed_
	b.shelf_heights = PackedFloat32Array([0.1, 0.56, 1.02, 1.5])
	b.position = Vector3(0, 0.05, 0.0)
	s.add_child(b)

## Cổng sắt hai cánh (bản lề ở hai trụ đá), mở vào trong vườn
func _iron_gate() -> void:
	var iron := m("iron")
	for side in [-1, 1]:
		var hinge := Node3D.new()
		hinge.name = "GateLeafL" if side < 0 else "GateLeafR"
		hinge.position = Vector3(side * 1.58, 0, 24.0)
		add_child(hinge)
		var w := 1.56
		var dirx: float = -side    # cánh trái mọc sang phải, cánh phải mọc sang trái
		var put := func(c: Vector3, size: Vector3) -> void:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = size
			mi.mesh = bm
			mi.material_override = iron
			mi.position = c
			hinge.add_child(mi)
		# khung + thanh ngang
		put.call(Vector3(dirx * 0.03, 1.35, 0), Vector3(0.07, 2.7, 0.07))
		put.call(Vector3(dirx * (w - 0.03), 1.25, 0), Vector3(0.06, 2.5, 0.06))
		for yy in [0.18, 1.0, 2.2]:
			put.call(Vector3(dirx * w * 0.5, yy, 0), Vector3(w, 0.06, 0.05))
		# song sắt đầu nhọn, cao dần về phía bản lề tạo vòm
		var k := 0.14
		while k < w - 0.08:
			var hh := 2.3 + 0.35 * cos((k / w) * PI * 0.5)
			put.call(Vector3(dirx * k, hh * 0.5, 0), Vector3(0.025, hh, 0.025))
			var tip := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.07, 0.12, 0.03)
			tip.mesh = pm
			tip.material_override = iron
			tip.position = Vector3(dirx * k, hh + 0.06, 0)
			hinge.add_child(tip)
			k += 0.13
		# hoa văn tròn giữa cánh
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.17
		tm.outer_radius = 0.2
		ring.mesh = tm
		ring.material_override = iron
		ring.rotation.x = PI * 0.5
		ring.position = Vector3(dirx * w * 0.5, 1.6, 0)
		hinge.add_child(ring)
	# xích + ổ khoá gỉ quấn giữa hai cánh
	var lock := Node3D.new()
	lock.name = "GateChain"
	lock.position = Vector3(0, 1.0, 24.06)
	add_child(lock)
	for i in 6:
		var l := MeshInstance3D.new()
		var t2 := TorusMesh.new()
		t2.inner_radius = 0.025
		t2.outer_radius = 0.04
		l.mesh = t2
		l.material_override = color_mat(Color(0.25, 0.14, 0.08), 0.6)
		l.position = Vector3(-0.15 + i * 0.06, 0.05 * sin(i * 1.3), 0)
		l.rotation = Vector3(PI * 0.5 * (i % 2), 0, 0.3)
		lock.add_child(l)
	cbox(Vector3(0.05, -0.12, 0.02), Vector3(0.1, 0.12, 0.05), Color(0.3, 0.17, 0.08), lock)

# ---------- cây cối ngoài vườn (gộp vào mesh vườn cho nhẹ) ----------
func _garden_plants() -> void:
	builder._group = "garden_plants"
	var gy: float = builder.GY
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var sph := func(c: Vector3, r: Vector3, mat_name: String) -> void:
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 10
		sm.rings = 6
		builder.add_mesh(sm, Transform3D(Basis().scaled(r * 2.0), c), mat_name)
	# hàng cây bách (cypress) cao dọc hàng rào hai bên
	for side in [-1.0, 1.0]:
		var z := 3.0
		while z < 23.0:
			var x: float = side * (14.4 + rng.randf_range(-0.2, 0.2))
			var h := rng.randf_range(3.6, 5.2)
			lmesh(Vector3(x, gy, z), 0, Vector3(0, 0.4, 0), cyl(0.1, 0.8, 6), "walnut")
			for k in 4:
				var f := 1.0 - k * 0.18
				sph.call(Vector3(x, gy + 0.8 + h * (0.18 + k * 0.2), z), Vector3(0.55 * f, h * 0.24, 0.55 * f), "pine")
			z += rng.randf_range(2.2, 2.8)
	# bồn hoa có viền đá: hoa hồng trắng / đỏ thẫm + lá
	var beds := [[Vector3(-5.5, 0, 7.0), Vector3(3.0, 0, 1.4)], [Vector3(5.5, 0, 7.0), Vector3(3.0, 0, 1.4)],
		[Vector3(-5.5, 0, 17.5), Vector3(3.0, 0, 1.4)], [Vector3(5.5, 0, 17.5), Vector3(3.0, 0, 1.4)],
		[Vector3(-8.5, 0, 1.6), Vector3(4.0, 0, 1.0)], [Vector3(8.5, 0, 1.6), Vector3(4.0, 0, 1.0)]]
	for b in beds:
		var c: Vector3 = b[0] + Vector3(0, gy, 0)
		var sz: Vector3 = b[1]
		builder.box(c + Vector3(-sz.x * 0.5 - 0.1, 0, -sz.z * 0.5 - 0.1), c + Vector3(sz.x * 0.5 + 0.1, 0.22, sz.z * 0.5 + 0.1), "stone_trim", true)
		builder.box(c + Vector3(-sz.x * 0.5, 0.18, -sz.z * 0.5), c + Vector3(sz.x * 0.5, 0.24, sz.z * 0.5), "cellar", false)
		for k in int(sz.x * sz.z * 6):
			var p := c + Vector3(rng.randf_range(-sz.x * 0.45, sz.x * 0.45), 0.24, rng.randf_range(-sz.z * 0.42, sz.z * 0.42))
			var bh := rng.randf_range(0.25, 0.5)
			sph.call(p + Vector3(0, bh * 0.5, 0), Vector3(0.22, bh * 0.5, 0.22), "hedge")
			if rng.randf() < 0.55:
				var rose := "porcelain" if rng.randf() < 0.6 else "curtain_red"
				sph.call(p + Vector3(rng.randf_range(-0.08, 0.08), bh + 0.02, rng.randf_range(-0.08, 0.08)), Vector3(0.06, 0.05, 0.06), rose)
	# bụi cây tròn quanh tượng + sát hiên
	for p in [Vector3(-6.3, 0, 11.0), Vector3(-6.3, 0, 13.0), Vector3(6.3, 0, 11.0), Vector3(6.3, 0, 13.0), Vector3(-3.9, 0, 1.0), Vector3(3.9, 0, 1.0)]:
		sph.call(p + Vector3(0, gy + 0.45, 0), Vector3(0.6, 0.5, 0.6), "hedge")
	# thêm vài cây khô cao, cây thông lớn sau vườn
	for t in [[Vector3(-12.0, gy, 14.0), 7.0, 21], [Vector3(12.2, gy, 9.5), 6.5, 23], [Vector3(-3.5, gy, 22.0), 5.0, 27]]:
		dead_tree(t[0], t[1], t[2])
	for t in [Vector3(11.5, gy, 21.5), Vector3(-11.8, gy, 7.5)]:
		lmesh(t, 0, Vector3(0, 0.6, 0), cyl(0.18, 1.2, 8), "walnut")
		for k in 5:
			var f := 1.0 - k * 0.17
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 1.8 * f
			cone.height = 2.2
			cone.radial_segments = 10
			builder.add_mesh(cone, Transform3D(Basis(Vector3.UP, k * 0.6), t + Vector3(0, 1.6 + k * 1.05, 0)), "pine")

func zone(pos: Vector3, size: Vector3, lines: Array, flag := "", required := "") -> void:
	var a := Area3D.new()
	a.set_script(ZONE)
	a.position = pos
	a.lines = PackedStringArray(lines)
	a.set_flag_on_enter = flag
	a.required_flag = required
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	a.add_child(cs)
	add_child(a)

## Cửa có khoá: hinge = mép bản lề, `along_x` = cánh cửa nằm dọc trục X
func locked_door(name: String, hinge: Vector3, along_x: bool, w: float, h: float, cfg: Dictionary) -> Node3D:
	var d := Node3D.new()
	d.set_script(DOOR)
	d.name = name
	d.position = hinge
	if not along_x:
		d.rotation.y = -PI * 0.5
	var p := CSGBox3D.new()
	p.name = "Panel"
	p.size = Vector3(w, h, 0.08)
	p.position = Vector3(w * 0.5, h * 0.5, 0)
	p.use_collision = true
	p.material = m("door")
	d.add_child(p)
	# núm cửa + 2 ô pa-nô chìm cho đỡ phẳng
	var knob := MeshInstance3D.new()
	var ks := SphereMesh.new()
	ks.radius = 0.04
	ks.height = 0.08
	knob.mesh = ks
	knob.material_override = m("gold")
	knob.position = Vector3(w * 0.85, h * 0.42, 0.07)
	d.add_child(knob)
	for py in [h * 0.27, h * 0.7]:
		cbox(Vector3(w * 0.5, py, 0.045), Vector3(w * 0.7, h * 0.3, 0.02), Color(0.16, 0.09, 0.05), d)
		cbox(Vector3(w * 0.5, py, -0.045), Vector3(w * 0.7, h * 0.3, 0.02), Color(0.16, 0.09, 0.05), d)
	for k in cfg:
		d.set(k, cfg[k])
	d.focus_offset = Vector3(w * 0.5, 1.2, 0)
	d.interact_range = 1.9
	add_child(d)
	return d

func dead_tree(pos: Vector3, h := 5.0, seed_ := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	_branch(pos, Vector3.UP, h * 0.45, 0.22, 0, rng)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.3
	sh.height = 3.0
	cs.shape = sh
	cs.position = pos + Vector3(0, 1.5, 0)
	body.add_child(cs)
	add_child(body)

func _branch(p: Vector3, dir: Vector3, length: float, radius: float, depth: int, rng: RandomNumberGenerator) -> void:
	var c := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = radius * 0.6
	cy.bottom_radius = radius
	cy.height = length
	cy.radial_segments = 6
	cy.rings = 1
	c.mesh = cy
	c.material_override = color_mat(Color(0.09, 0.08, 0.075), 1.0)
	var up := dir.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.y) > 0.9 else Vector3.UP).normalized()
	c.transform = Transform3D(Basis(side, up, side.cross(up)).orthonormalized(), p + up * length * 0.5)
	add_child(c)
	if depth >= 3:
		return
	var tip := p + up * length
	for i in (2 if depth > 0 else 3):
		var nd := (up + Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(0.1, 0.5), rng.randf_range(-0.9, 0.9))).normalized()
		_branch(tip - up * 0.05, nd, length * rng.randf_range(0.55, 0.75), radius * 0.6, depth + 1, rng)

func lamp_post(pos: Vector3) -> void:
	var iron := m("iron")
	var pole := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.05
	cy.bottom_radius = 0.09
	cy.height = 3.2
	pole.mesh = cy
	pole.material_override = iron
	pole.position = pos + Vector3(0, 1.6, 0)
	add_child(pole)
	cbox(pos + Vector3(0, 3.35, 0), Vector3(0.32, 0.4, 0.32), Color(0.06, 0.06, 0.07))
	cbox(pos + Vector3(0, 3.35, 0), Vector3(0.26, 0.34, 0.34), Color(1, 0.82, 0.55), self, 3.0)
	cbox(pos + Vector3(0, 3.6, 0), Vector3(0.4, 0.06, 0.4), Color(0.06, 0.06, 0.07))
	var l := OmniLight3D.new()
	l.set_script(FLICKER)
	l.flicker_amount = 0.06
	l.light_color = Color(1, 0.78, 0.5)
	l.light_energy = 1.6
	l.omni_range = 7.0
	l.position = pos + Vector3(0, 3.2, 0)
	add_child(l)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.12
	sh.height = 3.2
	cs.shape = sh
	cs.position = pos + Vector3(0, 1.6, 0)
	body.add_child(cs)
	add_child(body)

func table(center: Vector3, size: Vector3, legs := true) -> void:
	mesh_box(center + Vector3(0, size.y - 0.03, 0), Vector3(size.x, 0.06, size.z), "wood", self, false)
	if legs:
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				mesh_box(center + Vector3(sx * (size.x * 0.5 - 0.08), (size.y - 0.06) * 0.5, sz * (size.z * 0.5 - 0.08)), Vector3(0.07, size.y - 0.06, 0.07), "wood")
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = center + Vector3(0, size.y * 0.5, 0)
	body.add_child(cs)
	add_child(body)

func sheet(pos: Vector3, size: Vector3) -> void:
	# đồ đạc phủ vải trắng (gác mái, phòng bỏ hoang)
	var mi := mesh_box(pos + Vector3(0, size.y * 0.5, 0), size, "plaster", self, true)
	mi.material_override = color_mat(Color(0.72, 0.7, 0.66), 1.0)
	var top := cbox(pos + Vector3(0, size.y + 0.02, 0), Vector3(size.x * 0.8, 0.06, size.z * 0.8), Color(0.75, 0.73, 0.69))
	top.rotation.y = 0.1

# ============================ Ngoài trời ============================
func _outside() -> void:
	# hộp thư ở cổng
	var mb := Node3D.new()
	mb.position = Vector3(2.7, 0, 24.9)
	add_child(mb)
	mesh_box(Vector3(0, 0.6, 0), Vector3(0.09, 1.2, 0.09), "iron", mb)
	cbox(Vector3(0, 1.32, 0), Vector3(0.36, 0.3, 0.26), Color(0.22, 0.09, 0.07), mb)
	cbox(Vector3(0, 1.32, 0.135), Vector3(0.2, 0.03, 0.01), Color(0.05, 0.05, 0.05), mb)
	cbox(Vector3(0, 1.52, 0), Vector3(0.4, 0.08, 0.3), Color(0.15, 0.06, 0.05), mb)
	note("Mailbox", Vector3(2.7, 0.8, 24.9), "Hộp thư biệt thự Lumière",
		"Hộp thư đầy ắp. Giữa đống báo cũ là một xấp thư buộc dây đỏ, dán tem sẵn, đề tên người nhận:\n\"LEON — 14 phố Catinat, Sài Gòn.\"\n\nNét chữ của chị Lena. Chưa lá nào được gửi đi.",
		{"give": "lena_letters", "flag": "got_letters", "prompt": "Mở hộp thư", "marker": 0.8,
		"after": ["Leon|Thư của chị... gửi cho mình? Sao lại nằm ở đây suốt mười năm?",
			"Người kể chuyện|Có ai đó đã giữ chúng lại. Và cũng chính người đó vừa muốn Leon tìm thấy."]})
	# cổng sắt
	_iron_gate()
	var gb := StaticBody3D.new()
	gb.name = "GateBody"
	var gcs := CollisionShape3D.new()
	var gsh := BoxShape3D.new()
	gsh.size = Vector3(3.3, 3.0, 0.3)
	gcs.shape = gsh
	gcs.position = Vector3(0, 1.5, 24.0)
	gb.add_child(gcs)
	add_child(gb)
	trigger("Gate", Vector3(0, 0.6, 24.6), "Đẩy cổng", 1.0)
	for x in [-2.6, 2.6]:
		lamp_post(Vector3(x, 0, 26.2))
	for z in [5.5, 19.0]:
		for x in [-2.6, 2.6]:
			lamp_post(Vector3(x, 0, z))
	# vườn
	for s in [-1.0, 1.0]:
		var st := prop("gothic_statue", Vector3(s * 5.2, 0.0, 12.0), 90.0 * -s, 1.0, true)
		st.name = "Statue"
	note("Fountain", Vector3(0, 0.6, 9.6), "Đài phun nước",
		"Nước đọng đen ngòm. Trên mặt nước nổi mấy cánh hồng trắng — còn tươi, như vừa mới rắc tối nay.",
		{"marker": 0.6})
	note("StatueNote", Vector3(-4.4, 0.5, 12.0), "Tượng thiên thần",
		"Bức tượng đá đưa hai tay che mặt. Rêu mọc kín vai, nhưng riêng đôi bàn tay thì sạch trơn — như có ai thường xuyên lau.",
		{"marker": 1.6})
	prop("painted_wooden_bench", Vector3(-6.5, 0, 5.4), 90.0)
	for t in [[Vector3(-9.5, 0, 16.5), 6.0, 3], [Vector3(9.2, 0, 7.5), 5.0, 7], [Vector3(-11.0, 0, 4.0), 4.5, 11], [Vector3(10.5, 0, 19.5), 5.5, 5], [Vector3(-8.0, 0, 26.8), 6.5, 9]]:
		dead_tree(t[0], t[1], t[2])
	for p in [Vector3(-12, 0, 10), Vector3(12, 0, 13), Vector3(-6.5, 0, 21), Vector3(6.5, 0, 2.2), Vector3(12.5, 0, 3.5), Vector3(-13, 0, 20)]:
		prop("shrub_02", p, fmod(p.x * 37.0, 360.0), 0.8, false)
	# đèn trên hiên + cửa chính
	sconce(Vector3(-1.6, 2.6, 0.32), 0.0)
	sconce(Vector3(1.6, 2.6, 0.32), 0.0)
	var fd := Node3D.new()
	fd.name = "FrontDoorLeaves"
	add_child(fd)
	for sx in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.name = "LeafL" if sx < 0 else "LeafR"
		hinge.position = Vector3(sx * 1.0, 0, 0.15)
		fd.add_child(hinge)
		var p := CSGBox3D.new()
		p.size = Vector3(1.0, 3.2, 0.1)
		p.position = Vector3(-sx * 0.5, 1.6, 0)
		p.use_collision = true
		p.material = m("door")
		hinge.add_child(p)
		for py in [0.8, 2.2]:
			cbox(Vector3(-sx * 0.5, py, 0.06), Vector3(0.7, 1.0, 0.02), Color(0.15, 0.08, 0.05), hinge)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.07
		tm.outer_radius = 0.1
		ring.mesh = tm
		ring.material_override = m("gold")
		ring.rotation.x = PI * 0.5
		ring.position = Vector3(-sx * 0.2, 1.5, 0.08)
		hinge.add_child(ring)
	trigger("FrontDoor", Vector3(0, 0.4, 0.7), "Gõ cửa", 1.4)
	zone(Vector3(0, 1, 21.5), Vector3(6, 2, 2), [
		"Người kể chuyện|Sương phủ kín khu vườn. Ô cửa sổ lầu một vẫn sáng đèn, dù biệt thự đã đóng cửa từ năm 1943.",
		"Leon|Có người ở trong đó."], "entered_garden")

# ============================ Tầng trệt ============================
func _foyer() -> void:
	room("foyer")
	var ch := prop("Chandelier_01", Vector3(0, 9.0, -5.0), 0.0, 0.012, false, false)
	ch.rotation.x = -PI * 0.5
	var cl := OmniLight3D.new()
	cl.light_color = Color(1, 0.78, 0.5)
	cl.light_energy = 1.6
	cl.omni_range = 10.0
	cl.position = Vector3(0, 7.4, -5.0)
	add_child(cl)
	# hai bên cửa chính: đồng hồ quả lắc (tây) — giá áo + ghế chờ (đông)
	prop("vintage_grandfather_clock_01", Vector3(-3.6, 0, -1.6), 90.0)
	note("Clock", Vector3(-3.4, 1.0, -1.6), "Đồng hồ quả lắc",
		"Quả lắc đứng im. Hai kim dừng ở 11 giờ 40 — và mặt kính có một vết nứt hình mạng nhện.",
		{"flag": "saw_clock", "marker": 1.4})
	lbox(Vector3(3.4, 0, -0.8), 0, Vector3(0, 0.9, 0), Vector3(0.06, 1.8, 0.06), "walnut", true)
	lbox(Vector3(3.4, 0, -0.8), 0, Vector3(0, 0.02, 0), Vector3(0.4, 0.04, 0.4), "walnut")
	for hy in [0.0, 1.5]:
		lbox(Vector3(3.4, 0, -0.8), hy * 60.0, Vector3(0, 1.72, 0), Vector3(0.44, 0.03, 0.03), "brass")
	var coat := cbox(Vector3(3.36, 1.22, -0.74), Vector3(0.4, 0.95, 0.16), Color(0.72, 0.66, 0.54))
	coat.rotation.y = 0.25
	cbox(Vector3(3.5, 1.58, -0.9), Vector3(0.26, 0.12, 0.26), Color(0.2, 0.14, 0.1))   # mũ dạ
	note("Coat", Vector3(3.2, 0.7, -0.8), "Áo choàng nữ màu kem",
		"Áo choàng dạ của phụ nữ, kiểu may ở Sài Gòn. Trong túi áo có một tấm vé xe đã bấm lỗ.",
		{"give": "bus_ticket", "flag": "found_ticket", "marker": 1.2,
		"after": ["Leon|Vé xe ngày 2/9/1943... chị đã đến đây. Và chưa từng rời đi."]})
	lmesh(Vector3(2.9, 0, -0.5), 0, Vector3(0, 0.3, 0), cyl(0.13, 0.6, 12), "porcelain")    # ống cắm ô
	lbox(Vector3(2.95, 0, -0.45), 0, Vector3(0, 0.55, 0), Vector3(0.03, 0.9, 0.03), "black")
	prop("painted_wooden_bench", Vector3(3.55, 0, -6.4), -90.0)
	# tường tây: bàn console + gương + bình hoa
	prop("chinese_console_table", Vector3(-3.7, 0, -6.4), 90.0)
	prop("ceramic_vase_02", Vector3(-3.72, 0.66, -6.9), 0.0, 1.3, false)
	prop("brass_vase_01", Vector3(-3.72, 0.66, -5.9), 0.0, 0.8, false)
	prop("ornate_mirror_01", Vector3(-3.86, 1.8, -6.4), 90.0, 1.3, false, false)
	painting("henri", Vector3(3.87, 2.4, -3.2), -PI * 0.5, 1.0, 1.25)
	note("HenriPortrait", Vector3(3.6, 1.0, -3.2), "Chân dung Henri Morel",
		"Tấm biển đồng dưới khung: \"Henri Morel — tự hoạ, 1941\".\nNgười hoạ sĩ không vẽ khuôn mặt mình. Chỉ có đôi bàn tay dính sơn đỏ.",
		{"marker": 1.6})
	# chân cầu thang: hai trụ đèn + tượng bán thân
	for px in [-1.45, 1.45]:
		lbox(Vector3(px, 0, -2.5), 0, Vector3(0, 0.55, 0), Vector3(0.22, 1.1, 0.22), "walnut", true)
		candle(Vector3(px, 1.1, -2.5), px > 0, 0.8, 4.0)
	lbox(Vector3(-2.9, 0, -9.0), 0, Vector3(0, 0.55, 0), Vector3(0.45, 1.1, 0.45), "stone_ext", true)
	prop("marble_bust_01", Vector3(-2.9, 1.1, -9.0), 60.0, 1.2, false)
	prop("planter_pot_clay", Vector3(3.3, 0, -9.6), 0.0, 2.0)
	prop("fern_02", Vector3(3.3, 0.44, -9.6), 0.0, 0.8, false)
	rug(Vector3(0, 0, -1.3), 2.2, 1.6, "rug_red")
	for z in [-3.2, -8.0]:
		sconce(Vector3(-3.87, 2.5, z), PI * 0.5)
		sconce(Vector3(3.87, 2.5, z), -PI * 0.5)
		sconce(Vector3(-3.87, 7.0, z), PI * 0.5, false)
		sconce(Vector3(3.87, 7.0, z), -PI * 0.5, false)
	painting("landscape", Vector3(-3.87, 6.6, -5.5), PI * 0.5, 2.2, 1.5)
	painting("model_4", Vector3(3.87, 6.6, -5.5), -PI * 0.5, 1.2, 1.5)
	# hành lang sau (dưới ban công)
	room("hall_back")
	prop("side_table_tall_01", Vector3(3.4, 0, -11.6), 0.0)
	prop("vintage_oil_lamp", Vector3(3.4, 0.76, -11.6), 0.0, 0.8, false)
	prop("vintage_telephone_wall_clock", Vector3(1.0, 1.6, -11.87), 0.0, 1.0, false, false)

func _drawing() -> void:
	room("drawing")
	# nhóm ghế quây quanh lò sưởi (tường bắc)
	var fx := -12.0
	var fz := -8.0 + W
	lbox(Vector3(fx, 0, fz), 0, Vector3(0, 0.6, 0.3), Vector3(2.0, 1.2, 0.6), "stone_ext", true)
	lbox(Vector3(fx, 0, fz), 0, Vector3(0, 0.45, 0.61), Vector3(1.0, 0.8, 0.02), "black")
	lbox(Vector3(fx, 0, fz), 0, Vector3(0, 1.25, 0.36), Vector3(2.3, 0.1, 0.72), "walnut")
	lbox(Vector3(fx, 0, fz), 0, Vector3(0, 0.03, 0.9), Vector3(2.2, 0.06, 0.6), "stone_ext")
	cbox(Vector3(fx, 0.14, fz + 0.45), Vector3(0.7, 0.06, 0.25), Color(0.6, 0.2, 0.05), self, 1.6)
	var ember := OmniLight3D.new()
	ember.set_script(FLICKER)
	ember.light_color = Color(1, 0.4, 0.15)
	ember.light_energy = 0.9
	ember.omni_range = 4.0
	ember.position = Vector3(fx, 0.5, fz + 1.0)
	add_child(ember)
	prop("mantel_clock_01", Vector3(fx - 0.5, 1.3, fz + 0.36), 0.0, 1.2, false)
	candle(Vector3(fx + 0.7, 1.3, fz + 0.36), false)
	prop("brass_vase_01", Vector3(fx + 0.35, 1.3, fz + 0.36), 0.0, 0.5, false)
	painting("landscape", Vector3(fx, 2.5, fz + 0.01), 0.0, 1.5, 1.0)
	note("BurntLetter", Vector3(fx, 0.25, fz + 0.75), "Mẩu thư cháy dở",
		"Chỉ còn đọc được vài dòng, nét chữ đàn ông:\n\"...đừng để thằng bé tìm đến đây. Bức tranh vẫn chưa xong, và tôi không thể...\"\nPhần còn lại đã thành tro.",
		{"flag": "read_burnt", "marker": 0.7})
	rug(Vector3(fx, 0, -5.2), 3.4, 2.8, "rug_red")
	prop("Sofa_01", Vector3(fx, 0, -3.9), 180.0, 1.1)
	prop("ArmChair_01", Vector3(fx - 1.6, 0, -5.6), 90.0)
	prop("ArmChair_01", Vector3(fx + 1.6, 0, -5.6), -90.0)
	prop("chinese_tea_table", Vector3(fx, 0, -5.4), 0.0, 1.25)
	prop("tea_set_01", Vector3(fx + 0.2, 0.62, -5.3), 30.0, 1.1, false)
	var caddy := Node3D.new()
	caddy.position = Vector3(fx - 0.35, 0.63, -5.55)
	caddy.rotation.y = 0.4
	add_child(caddy)
	cbox(Vector3(0, 0.06, 0), Vector3(0.18, 0.12, 0.13), Color(0.45, 0.05, 0.04), caddy)
	var clid := Node3D.new()
	clid.name = "CaddyLid"
	clid.position = Vector3(0, 0.12, -0.065)     # bản lề ở mép sau
	caddy.add_child(clid)
	cbox(Vector3(0, 0.01, 0.07), Vector3(0.19, 0.02, 0.14), Color(0.7, 0.5, 0.18), clid)
	var tc := pickup("TeaCaddy", Vector3(fx - 0.35, 0.63, -5.55), "key_brass",
		"Dưới lớp trà ướp sen đã khô quắt là một chiếc chìa đồng. Đầu chìa khắc chữ \"L\".",
		{"prompt": "Mở hộp trà", "after": ["Leon|Đúng như chị viết. Chìa phòng của chị..."]})
	tc.reveal = true
	tc.lid_path = tc.get_path_to(clid)
	# góc đọc sách cạnh cửa sổ tây
	prop("Rockingchair_01", Vector3(-13.1, 0, -2.3), 120.0)
	prop("side_table_01", Vector3(-13.4, 0, -1.2), 0.0)
	prop("vintage_oil_lamp", Vector3(-13.4, 0.55, -1.2), 0.0, 0.8, false)
	# tường nam giữa 2 cửa sổ: tủ sách; tường đông: bàn console + tranh
	bookshelf(Vector3(-9.0, 0, -0.35), PI, 5)
	prop("chinese_console_table", Vector3(-4.3, 0, -1.6), -90.0)
	prop("ceramic_vase_02", Vector3(-4.3, 0.66, -1.9), 0.0, 1.2, false)
	prop("standing_picture_frame_02", Vector3(-4.3, 0.66, -1.2), -100.0, 1.2, false)
	painting("model_4", Vector3(-4.13, 2.2, -1.6), -PI * 0.5, 0.7, 0.9)
	prop("chinese_armchair", Vector3(-6.0, 0, -1.0), 180.0)
	prop("chinese_armchair", Vector3(-7.3, 0, -1.0), 180.0)
	prop("planter_pot_clay", Vector3(-4.6, 0, -7.4), 0.0, 2.0)
	prop("fern_02", Vector3(-4.6, 0.44, -7.4), 40.0, 0.7, false)
	painting("model_2", Vector3(-13.87, 2.2, -6.0), PI * 0.5, 0.6, 0.75)

func _library() -> void:
	room("library")
	for x in [-12.9, -11.5, -6.5, -5.1]:
		bookshelf(Vector3(x, 0, -17.55), 0.0, int(x * 7))
	for z in [-16.4, -15.0, -11.0, -9.6]:
		bookshelf(Vector3(-13.55, 0, z), PI * 0.5, int(z * 5))
	prop("wooden_ladder", Vector3(-13.3, 0, -12.6), 90.0, 1.0, false)
	note("ShelfGap", Vector3(-11.5, 1.1, -17.4), "Kệ sách",
		"Một khoảng trống giữa hàng sách hoạ cụ. Vệt bụi quanh đó còn mới — cuốn sách vừa bị lấy đi gần đây.",
		{"marker": 0.7})
	rug(Vector3(-9.0, 0, -13.0), 4.0, 3.0, "rug_green")
	desk(Vector3(-9.0, 0, -13.4), 180.0, 1.6, 0.8)
	prop("painted_wooden_chair_01", Vector3(-9.0, 0, -14.2), 0.0)
	prop("vintage_oil_lamp", Vector3(-9.55, 0.79, -13.4), 0.0, 0.7, false)
	var l := OmniLight3D.new()
	l.set_script(FLICKER)
	l.light_color = Color(1, 0.7, 0.4)
	l.light_energy = 1.0
	l.omni_range = 4.5
	l.position = Vector3(-9.55, 1.5, -13.4)
	add_child(l)
	cbox(Vector3(-8.75, 0.8, -13.4), Vector3(0.32, 0.04, 0.24), Color(0.3, 0.12, 0.08))
	for k in 3:
		cbox(Vector3(-8.3, 0.81 + k * 0.05, -13.6), Vector3(0.22, 0.05, 0.3), Color(0.2 + k * 0.1, 0.1, 0.08))
	note("HenriJournal", Vector3(-8.75, 0.85, -13.4), "Nhật ký của Henri Morel",
		"\"Tháng 8, 1943. Năm người mẫu, năm bức tranh — bức nào cũng thiếu một thứ gì đó. Chúng đẹp, nhưng chúng không sống.\n\nCô gái Sài Gòn có đôi mắt biết nói. Lần này, bức tranh sẽ sống. Dù phải trả bằng gì.\"",
		{"flag": "read_henri", "marker": 0.6})
	globe(Vector3(-7.4, 0, -12.2))
	prop("ArmChair_01", Vector3(-5.2, 0, -15.6), -120.0)
	prop("ArmChair_01", Vector3(-5.2, 0, -13.8), -60.0)
	prop("round_wooden_table_01", Vector3(-4.95, 0, -14.7), 0.0, 0.55)
	candle(Vector3(-4.95, 0.56, -14.7))
	prop("side_table_tall_01", Vector3(-4.5, 0, -9.0), 0.0)
	prop("brass_vase_01", Vector3(-4.5, 0.76, -9.0), 0.0, 0.6, false)

func _dining() -> void:
	room("dining")
	rug(Vector3(9.0, 0, -4.0), 5.0, 3.0, "rug_red")
	prop("dining_table", Vector3(9.0, 0, -4.0), 0.0, 1.35)
	for i in 3:
		var x := 7.6 + i * 1.4
		prop("painted_wooden_chair_01", Vector3(x, 0, -2.9), 180.0, 1.0, false)
		prop("painted_wooden_chair_01", Vector3(x, 0, -5.1), 0.0, 1.0, false)
	prop("painted_wooden_chair_01", Vector3(11.0, 0, -4.0), -90.0, 1.0, false)
	prop("painted_wooden_chair_01", Vector3(7.0, 0, -4.0), 90.0, 1.0, false)
	var ty := 0.88 * 1.35 + 0.005
	lbox(Vector3(9.0, ty, -4.0), 0, Vector3(0, 0.003, 0), Vector3(2.6, 0.006, 0.5), "linen")
	for p in [Vector3(7.6, ty, -3.45), Vector3(9.0, ty, -4.55), Vector3(10.4, ty, -3.45)]:
		lmesh(p, 0, Vector3(0, 0.01, 0), cyl(0.13, 0.02, 16), "porcelain")
		lbox(p, 0, Vector3(-0.2, 0.005, 0), Vector3(0.02, 0.01, 0.2), "brass")
		lbox(p, 0, Vector3(0.2, 0.005, 0), Vector3(0.02, 0.01, 0.2), "brass")
	lmesh(Vector3(10.4, ty, -3.15), 0, Vector3(0, 0.025, 0), cyl(0.03, 0.05, 10), "brass")
	note("NapkinRing", Vector3(10.4, ty + 0.05, -3.3), "Bàn ăn bày sẵn ba bộ",
		"Ba bộ đĩa sứ đặt sẵn, phủ một lớp bụi mỏng. Chiếc khoen khăn ăn bằng bạc ở bộ thứ ba khắc chữ \"L\".\nAi đó vẫn dọn chỗ cho chị Lena suốt mười năm.",
		{"flag": "saw_table", "marker": 0.6})
	for x in [8.3, 9.7]:
		candle(Vector3(x, ty, -4.0), x < 9.0, 0.9, 5.0)
	var cdl := prop("Chandelier_01", Vector3(9.0, 4.4, -4.0), 0.0, 0.008, false, false)
	cdl.rotation.x = -PI * 0.5
	prop("painted_wooden_cabinet", Vector3(11.2, 0, -7.55), 0.0, 1.1)
	prop("tea_set_01", Vector3(11.2, 1.25, -7.6), 0.0, 0.9, false)
	prop("GothicCabinet_01", Vector3(4.6, 0, -1.6), 90.0, 0.85)
	painting("model_2", Vector3(13.87, 2.3, -6.6), -PI * 0.5, 0.7, 0.9)
	painting("landscape", Vector3(9.0, 2.5, -8.0 + W + 0.01), 0.0, 1.6, 1.05)
	sconce(Vector3(4.13, 2.4, -6.6), PI * 0.5)
	prop("planter_pot_clay", Vector3(13.4, 0, -0.6), 0.0, 2.0)
	prop("fern_02", Vector3(13.4, 0.44, -0.6), 10.0, 0.7, false)

func _kitchen() -> void:
	room("kitchen")
	# dãy tủ bếp + bồn rửa dưới cửa sổ tường bắc (cửa sổ ở x = 7)
	counter(Vector3(4.2, 0, -18.0 + W), 0.0, 6.0, 2.8)
	wall_shelf(Vector3(4.3, 1.75, -18.0 + W), 0.0, 1.7, 3)
	wall_shelf(Vector3(8.0, 1.75, -18.0 + W), 0.0, 2.0, 4)
	prop("wooden_cutting_board", Vector3(5.2, 0.92, -17.6), 10.0, 1.0, false)
	prop("wicker_basket_02", Vector3(9.4, 0.92, -17.6), 0.0, 1.4, false)
	prop("brass_pot_01", Vector3(4.8, 0.92, -17.6), 0.0, 1.0, false)
	# bếp lò sưởi kiểu Âu ở góc đông bắc + giá treo nồi
	prop("scandinavian_masonry_heater", Vector3(11.0, 0, -17.2), 0.0)
	pot_rack(Vector3(9.8, 2.1, -18.0 + W), 0.0, 1.0)
	var fire := OmniLight3D.new()
	fire.set_script(FLICKER)
	fire.light_color = Color(1, 0.45, 0.2)
	fire.light_energy = 0.6
	fire.omni_range = 3.0
	fire.position = Vector3(11.0, 0.6, -16.4)
	add_child(fire)
	# tường tây: tủ chạn + kệ đồ khô
	prop("painted_wooden_cabinet_02", Vector3(4.4, 0, -14.8), 90.0, 0.75)
	prop("wooden_display_shelves_01", Vector3(4.3, 0, -12.6), 90.0)
	wall_shelf(Vector3(4.0 + W, 1.9, -9.2), 90.0, 1.6, 9)
	# bàn sơ chế giữa bếp
	table(Vector3(8.2, 0, -13.2), Vector3(2.2, 0.85, 1.0))
	prop("pot_enamel_01", Vector3(8.6, 0.85, -13.0), 0.0, 1.2, false)
	prop("wicker_basket_01", Vector3(7.6, 0.85, -13.4), 40.0, 1.0, false)
	for k in 5:
		lmesh(Vector3(7.9 + k * 0.08, 0.85, -12.9), 0, Vector3(0, 0.03, 0), cyl(0.035, 0.06, 8), "glass_jar" if k % 2 else "porcelain")
	candle(Vector3(9.0, 0.85, -13.5))
	prop("painted_wooden_chair_01", Vector3(8.2, 0, -12.2), 180.0, 1.0, false)
	# góc cửa hầm: thùng, bao, giỏ
	prop("wine_barrel_01", Vector3(10.9, 0, -9.0), 0.0)
	prop("wooden_crate_01", Vector3(10.6, 0, -10.2), 15.0)
	prop("wooden_bucket_01", Vector3(6.0, 0, -11.0), 0.0)
	cbox(Vector3(13.6, 1.8, -12.4), Vector3(0.36, 0.5, 0.01), Color(0.82, 0.76, 0.62)).rotation.y = PI * 0.5
	note("Calendar", Vector3(13.4, 1.4, -12.4), "Lịch treo tường",
		"Tờ lịch dừng ở tháng 10 năm 1943. Ngày 14 bị khoanh đỏ, bên cạnh ghi bằng bút chì: \"Bức tranh cuối.\"",
		{"flag": "saw_calendar", "marker": 0.8})
	locked_door("CellarDoor", Vector3(11.65, 0, -9.45), true, 1.9, 2.3,
		{"required_item": "key_cellar", "door_title": "Cửa xuống hầm",
		"locked_text": "Cửa hầm khoá bằng một ổ khoá to, mới tinh — lạ lùng giữa căn bếp cũ kỹ này.\nTừ khe cửa thoảng lên mùi hoá chất tráng ảnh."})

func _study() -> void:
	room("study")
	rug(Vector3(0, 0, -15.6), 3.0, 2.2, "rug_blue")
	desk(Vector3(0, 0, -17.0), 0.0, 1.8, 0.8)
	prop("chinese_armchair", Vector3(0, 0, -16.2), 180.0, 0.95)
	prop("standing_picture_frame_01", Vector3(0.6, 0.79, -17.2), -20.0, 1.0, false)
	note("StudyPhoto", Vector3(0.6, 0.9, -17.1), "Khung ảnh trên bàn",
		"Ảnh Henri đứng cạnh một cô gái mặc áo dài trắng. Khuôn mặt cô gái đã bị ai đó cào xước đến mất hẳn.",
		{"marker": 0.6})
	for i in 4:
		cbox(Vector3(-0.5 + i * 0.12, 0.8, -17.0), Vector3(0.22, 0.01, 0.3), Color(0.85, 0.8, 0.68)).rotation.y = i * 0.3
	note("GalleryLetters", Vector3(-0.4, 0.85, -17.0), "Thư từ Paris",
		"Thư của một phòng tranh ở Paris, năm 1942:\n\"Thưa ông Morel, bộ chân dung không mặt của ông khiến khách xem bất an. Có người nói họ thấy những bức tranh... nhìn theo mình.\"",
		{"marker": 0.6})
	prop("vintage_oil_lamp", Vector3(-0.75, 0.79, -17.2), 0.0, 0.7, false)
	var l := OmniLight3D.new()
	l.set_script(FLICKER)
	l.light_color = Color(1, 0.7, 0.4)
	l.light_energy = 0.9
	l.omni_range = 4.0
	l.position = Vector3(-0.75, 1.5, -17.0)
	add_child(l)
	lbox(Vector3(3.3, 0, -17.4), 0, Vector3(0, 0.5, 0), Vector3(0.8, 1.0, 0.7), "black", true)
	lbox(Vector3(3.3, 0, -17.4), 0, Vector3(0, 0.6, 0.36), Vector3(0.18, 0.18, 0.02), "brass")
	note("Safe", Vector3(3.3, 0.6, -16.8), "Két sắt",
		"Két sắt khoá bằng mặt số. Mặt số có bốn vòng. Chưa phải lúc.", {"marker": 0.8})
	bookshelf(Vector3(-3.55, 0, -16.6), PI * 0.5, 41)
	bookshelf(Vector3(-3.55, 0, -15.2), PI * 0.5, 42)
	prop("drawer_cabinet", Vector3(3.7, 0, -14.6), -90.0, 0.9)
	globe(Vector3(2.8, 0, -13.0))
	painting("model_1", Vector3(3.87, 2.4, -14.6), -PI * 0.5, 0.7, 0.9)
	painting("landscape", Vector3(-1.8, 2.3, -12.0 - W - 0.01), PI, 1.2, 0.8)

# ============================ Lầu 1 ============================
func _gallery() -> void:
	room("gallery")
	var plaques := [
		["model_1", -12.5, "Marie — 1931"], ["model_2", -10.4, "Hélène — 1934"], ["model_3", -5.6, "Thu — 1936"],
		["model_4", -3.0, "Camille — 1938"], ["model_5", 3.0, "Mai — 1941"], ["blank", 6.2, "Lena — 1943"],
	]
	var i := 0
	for p in plaques:
		painting(p[0], Vector3(p[1], F1 + 2.0, -13.0 + W + 0.01), 0.0, 0.9, 1.15)
		cbox(Vector3(p[1], F1 + 1.25, -13.0 + W + 0.02), Vector3(0.36, 0.08, 0.02), Color(0.7, 0.55, 0.28))
		var txt := "Tấm biển đồng: \"%s\".\nCô gái trong tranh không có khuôn mặt." % p[2]
		if p[0] == "blank":
			txt = "Tấm biển đồng: \"Lena — 1943\".\nKhung tranh trống trơn. Chỉ còn vài nét than chì phác một bóng người — như thể người trong tranh đã bước ra ngoài."
		note("Plaque%d" % i, Vector3(p[1], F1 + 1.0, -12.5), "Bức tranh số %d" % (i + 1), txt,
			{"flag": "saw_blank" if p[0] == "blank" else "", "marker": 0.9,
			"after": ["Leon|Năm cô gái... năm bức tranh. Và một khung trống mang tên chị."] if p[0] == "blank" else []})
		i += 1
	for x in [-11.5, -6.5, 1.5, 7.5, 12.5]:
		sconce(Vector3(x, F1 + 2.5, -13.0 + W), 0.0)
	# phía nam hành lang: bàn console + bình hoa, ghế băng ngồi ngắm tranh
	for x in [-12.0, 12.0]:
		prop("chinese_console_table", Vector3(x, F1, -10.5 - W - 0.18), 180.0)
		prop("ceramic_vase_02", Vector3(x - 0.4, F1 + 0.66, -10.75), 0.0, 1.2, false)
		candle(Vector3(x + 0.4, F1 + 0.66, -10.75), false)
	prop("painted_wooden_bench", Vector3(-7.6, F1, -11.2), 0.0)
	prop("painted_wooden_bench", Vector3(4.6, F1, -11.2), 0.0)
	for x in [-13.5, 13.5]:
		prop("planter_pot_clay", Vector3(x, F1, -12.6), 0.0, 2.0)
		prop("fern_02", Vector3(x, F1 + 0.44, -12.6), 30.0, 0.7, false)
	zone(Vector3(0, F1 + 1, -11.7), Vector3(3, 2, 2), [
		"Người kể chuyện|Dọc hành lang là những bức chân dung phụ nữ. Không bức nào có khuôn mặt."], "entered_gallery")

func _lena_room() -> void:
	room("lena_room")
	locked_door("LenaDoor", Vector3(-9.6, F1, -10.5), true, 1.2, 2.6,
		{"required_item": "key_brass", "door_title": "Phòng của Lena", "open_flag": "lena_door_open",
		"locked_text": "Cửa khoá. Tấm biển nhỏ trên cửa viết nắn nót: \"Lena\".",
		"unlock_text": "Chiếc chìa khắc chữ L vừa khít ổ khoá. Cánh cửa mở ra với tiếng kẽo kẹt dài."})
	# giường: đầu giường áp tường đông, hai tủ đầu giường hai bên, rương ở chân giường
	rug(Vector3(-5.9, F1, -5.0), 2.8, 2.6, "rug_blue")
	prop("GothicBed_01", Vector3(-5.15, F1, -5.0), -90.0)
	prop("ClassicNightstand_01", Vector3(-4.45, F1, -3.45), -90.0)
	prop("ClassicNightstand_01", Vector3(-4.45, F1, -6.55), -90.0)
	candle(Vector3(-4.45, F1 + 0.66, -6.55))
	prop("standing_picture_frame_01", Vector3(-4.45, F1 + 0.66, -3.45), -110.0, 1.0, false)
	note("SiblingsPhoto", Vector3(-4.5, F1 + 0.8, -3.45), "Ảnh trên tủ đầu giường",
		"Ảnh hai chị em ở bến Nhà Rồng năm 1938. Leon mới tám tuổi, nắm vạt áo chị không chịu buông.",
		{"marker": 0.6})
	chest(Vector3(-7.0, F1, -5.0), 90.0)
	painting("model_5", Vector3(-4.13, F1 + 2.4, -5.0), -PI * 0.5, 0.7, 0.9)
	# bàn trang điểm (tường tây, giữa góc và cửa sổ) + gương
	prop("vintage_wooden_drawer_01", Vector3(-13.5, F1, -8.4), 90.0, 0.85)
	prop("ornate_mirror_01", Vector3(-13.87, F1 + 1.75, -8.4), 90.0, 1.2, false, false)
	prop("brass_vase_01", Vector3(-13.5, F1 + 0.93, -9.0), 0.0, 0.4, false)
	pickup("Hairpin", Vector3(-13.45, F1 + 0.93, -8.1), "hairpin", "",
		{"after": ["Leon|Kẹp tóc của chị... chị chưa bao giờ ra khỏi nhà mà không cài nó."]})
	# bàn viết dưới cửa sổ nam + nhật ký
	desk(Vector3(-11.0, F1, -0.55), 180.0, 1.2, 0.6)
	prop("painted_wooden_chair_01", Vector3(-11.0, F1, -1.35), 0.0)
	cbox(Vector3(-10.8, F1 + 0.8, -0.6), Vector3(0.2, 0.04, 0.26), Color(0.22, 0.15, 0.25))
	candle(Vector3(-11.4, F1 + 0.79, -0.5))
	note("LenaDiary", Vector3(-10.8, F1 + 0.85, -0.6), "Nhật ký của Lena",
		"\"Ngày 9 tháng 10. Ông Henri bắt mình ngồi làm mẫu mỗi đêm trên gác mái. Bức tranh gần xong rồi.\n\nLạ lắm. Mỗi lần nhìn vào nó, mình thấy mình mờ đi một chút, còn cô gái trong tranh thì rõ hơn.\n\nCửa gác mái luôn khoá. Ông ấy giữ chìa. Nhưng ổ khoá cũ lắm rồi — một chiếc kẹp tóc là đủ.\"",
		{"flag": "read_diary", "marker": 0.6})
	# tủ quần áo (tường bắc, sát góc tây) + vali đã xếp sẵn cạnh cửa
	prop("painted_wooden_cabinet_02", Vector3(-12.6, F1, -10.5 + W + 0.33), 0.0, 0.75)
	prop("vintage_suitcase", Vector3(-8.0, F1, -9.95), 0.0)
	note("Suitcase", Vector3(-8.0, F1 + 0.3, -9.8), "Chiếc vali",
		"Vali đã xếp sẵn quần áo, buộc dây cẩn thận. Trên nắp dán nhãn: \"Về Sài Gòn — 15/10/1943\".\nChị ấy đã định về nhà.",
		{"flag": "saw_suitcase", "marker": 0.6})
	prop("ArmChair_01", Vector3(-13.2, F1, -1.2), 135.0)
	zone(Vector3(-9, F1 + 1, -8.5), Vector3(4, 2, 2), [
		"Người kể chuyện|Căn phòng sạch sẽ như vừa có người ở. Chiếc giường còn hằn vết lưng ai đó vừa nằm."],
		"entered_lena", "lena_door_open")

func _music() -> void:
	room("music")
	rug(Vector3(7.8, F1, -5.0), 4.0, 3.2, "rug_green")
	# đàn piano đứng áp tường tây
	var p := Node3D.new()
	p.position = Vector3(4.45, F1, -5.0)
	p.rotation.y = PI * 0.5
	add_child(p)
	cbox(Vector3(0, 0.65, 0), Vector3(1.5, 1.3, 0.55), Color(0.03, 0.025, 0.025), p)
	cbox(Vector3(0, 0.76, 0.38), Vector3(1.4, 0.06, 0.24), Color(0.9, 0.88, 0.82), p)
	for k in 20:
		if k % 7 == 2 or k % 7 == 6:
			continue
		cbox(Vector3(-0.66 + k * 0.07, 0.8, 0.33), Vector3(0.035, 0.04, 0.14), Color(0.02, 0.02, 0.02), p)
	cbox(Vector3(0, 1.0, 0.31), Vector3(0.5, 0.3, 0.02), Color(0.85, 0.8, 0.68), p)
	for lx in [-0.65, 0.65]:
		cbox(Vector3(lx, 0.3, 0.42), Vector3(0.08, 0.6, 0.08), Color(0.03, 0.025, 0.025), p)
	var pb := StaticBody3D.new()
	var pcs := CollisionShape3D.new()
	var psh := BoxShape3D.new()
	psh.size = Vector3(1.5, 1.3, 0.75)
	pcs.shape = psh
	pcs.position = Vector3(0, 0.65, 0.1)
	pb.add_child(pcs)
	p.add_child(pb)
	lbox(Vector3(5.4, F1, -5.0), 90.0, Vector3(0, 0.25, 0), Vector3(0.9, 0.5, 0.4), "leather", true)
	candle(Vector3(4.5, F1 + 1.3, -4.4))
	note("Piano", Vector3(5.0, F1 + 0.9, -5.0), "Cây đàn piano",
		"Cây đàn phủ bụi, trừ những phím đàn — sạch bóng, không một vết tay. Trên giá nhạc là bản \"Đêm Đà Lạt\", dưới góc ký tên: Hazel.",
		{"flag": "saw_piano", "marker": 0.6})
	music_stand(Vector3(6.6, F1, -3.4), -120.0)
	music_stand(Vector3(6.9, F1, -6.6), -60.0)
	# ghế khách nghe đàn
	prop("sofa_02", Vector3(10.8, F1, -5.0), -90.0)
	prop("chinese_armchair", Vector3(9.6, F1, -2.6), -150.0)
	prop("chinese_armchair", Vector3(9.6, F1, -7.4), -30.0)
	prop("round_wooden_table_01", Vector3(12.8, F1, -1.2), 0.0, 0.5)
	var horn := MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = 0.22
	hc.bottom_radius = 0.02
	hc.height = 0.4
	horn.mesh = hc
	horn.material_override = m("gold")
	horn.position = Vector3(12.8, F1 + 0.9, -1.25)
	horn.rotation.x = 0.9
	add_child(horn)
	cbox(Vector3(12.8, F1 + 0.58, -1.2), Vector3(0.36, 0.14, 0.36), Color(0.2, 0.1, 0.06))
	note("Gramophone", Vector3(12.8, F1 + 0.8, -1.2), "Máy hát",
		"Đĩa hát vẫn nằm trên mâm. Nhãn đĩa: \"Hazel — Đêm Đà Lạt, phòng trà Le Lido, 1943\".",
		{"marker": 0.7})
	painting("model_3", Vector3(13.87, F1 + 2.2, -8.5), -PI * 0.5, 0.7, 0.9)
	prop("planter_pot_clay", Vector3(4.6, F1, -9.8), 0.0, 2.0)
	prop("fern_02", Vector3(4.6, F1 + 0.44, -9.8), 0.0, 0.7, false)

func _master() -> void:
	room("master")
	rug(Vector3(-4.4, F1, -15.5), 3.0, 3.4, "rug_red")
	prop("GothicBed_01", Vector3(-3.1, F1, -15.5), -90.0, 1.1)
	prop("ClassicNightstand_01", Vector3(-2.45, F1, -13.75), -90.0)
	prop("ClassicNightstand_01", Vector3(-2.45, F1, -17.3), -90.0)
	candle(Vector3(-2.45, F1 + 0.66, -17.3))
	note("MasterBed", Vector3(-3.6, F1 + 0.6, -15.5), "Giường của Henri",
		"Chăn gối phẳng phiu, thơm mùi xà phòng. Bà Martha vẫn dọn phòng cho một người đã biệt tích mười năm.",
		{"marker": 0.6})
	chest(Vector3(-5.6, F1, -15.5), 90.0)
	prop("GothicCabinet_01", Vector3(-7.0, F1, -17.45), 0.0, 0.9)
	# bàn trang điểm tường nam có gương bị phủ vải đen
	prop("vintage_wooden_drawer_01", Vector3(-12.0, F1, -13.5), 180.0, 0.85)
	prop("ornate_mirror_01", Vector3(-12.0, F1 + 1.75, -13.0 - W - 0.01), 180.0, 1.2, false, false)
	cbox(Vector3(-12.0, F1 + 1.75, -13.18), Vector3(0.95, 1.3, 0.04), Color(0.03, 0.03, 0.03))
	note("CoveredMirror", Vector3(-12.0, F1 + 1.0, -13.8), "Chiếc gương bị phủ",
		"Tấm vải đen trùm kín mặt gương, ghim chặt bốn góc. Người ta chỉ phủ gương khi trong nhà có người chết.",
		{"marker": 0.9})
	prop("ArmChair_01", Vector3(-12.9, F1, -17.0), 45.0)
	prop("side_table_01", Vector3(-13.5, F1, -16.1), 0.0)
	prop("vintage_oil_lamp", Vector3(-13.5, F1 + 0.55, -16.1), 0.0, 0.8, false)
	painting("henri", Vector3(-8.0, F1 + 2.3, -18.0 + W + 0.01), 0.0, 0.8, 1.0)

func _guest_and_stair() -> void:
	room("guest")
	prop("GothicBed_01", Vector3(13.0, F1, -15.6), -90.0)
	prop("ClassicNightstand_01", Vector3(13.55, F1, -13.9), -90.0)
	candle(Vector3(13.55, F1 + 0.66, -13.9))
	note("GuestBed", Vector3(12.4, F1 + 0.6, -15.6), "Phòng khách trọ",
		"Giường đã trải ga mới, khăn tắm gấp sẵn. Như thể bà Martha biết tối nay sẽ có khách.",
		{"marker": 0.6})
	prop("painted_wooden_cabinet_02", Vector3(6.45, F1, -15.6), 90.0, 0.75)
	desk(Vector3(9.4, F1, -17.45), 0.0, 1.2, 0.6)
	prop("painted_wooden_chair_01", Vector3(9.4, F1, -16.7), 180.0)
	cbox(Vector3(9.4, F1 + 0.79, -17.5), Vector3(0.3, 0.01, 0.22), Color(0.85, 0.8, 0.68))
	rug(Vector3(10.6, F1, -15.4), 2.4, 2.0, "rug_green")
	# phòng cầu thang gác mái: kho đồ cũ
	room("attic_stair")
	prop("wooden_crate_01", Vector3(4.8, F1, -14.0), 30.0)
	prop("wooden_crate_01", Vector3(5.5, F1, -14.6), -10.0)
	prop("vintage_suitcase", Vector3(3.6, F1, -13.5), 80.0)
	prop("wooden_ladder", Vector3(-1.6, F1, -14.4), 90.0, 1.0, false)
	for k in 3:
		lbox(Vector3(-1.85, F1 + 1.7, -13.6 - k * 0.4), 0, Vector3(0, 0, 0), Vector3(0.12, 0.03, 0.03), "black")
	cbox(Vector3(-1.75, F1 + 1.2, -14.0), Vector3(0.12, 0.9, 0.4), Color(0.22, 0.2, 0.18))
	locked_door("AtticDoor", Vector3(-0.6, F1, -13.0), true, 1.2, 2.6,
		{"lockpick_tool": "hairpin", "lockpick_pins": 3, "door_title": "Cửa lên gác mái", "open_flag": "attic_open",
		"locked_text": "Cửa gác mái. Ổ khoá cũ gỉ sét, chìa không có ở đây.",
		"no_tool_text": "Ổ khoá cũ gỉ sét. Nếu có thứ gì thật mảnh, có lẽ mở được."})

# ============================ Gác mái ============================
func _attic() -> void:
	room("attic")
	for sv in [[Vector3(-11, AT, -14), Vector3(1.6, 1.0, 0.9)], [Vector3(-12, AT, -5), Vector3(1.0, 1.4, 1.0)],
			[Vector3(-8, AT, -3), Vector3(2.0, 0.8, 1.0)], [Vector3(-6, AT, -15), Vector3(1.2, 1.6, 0.8)],
			[Vector3(-3, AT, -6), Vector3(1.4, 0.9, 0.9)]]:
		sheet(sv[0], sv[1])
	for c in [[Vector3(-12.6, AT, -9), 20.0], [Vector3(-3.5, AT, -2.0), -15.0], [Vector3(2.0, AT, -1.5), 5.0], [Vector3(-9.0, AT, -16.8), 40.0]]:
		prop("wooden_crate_01", c[0], c[1])
	prop("vintage_suitcase", Vector3(-9.5, AT, -9.0), 80.0)
	prop("vintage_day_bed", Vector3(-6.5, AT, -9.0), 30.0)
	chest(Vector3(-11.5, AT, -11.5), 70.0)
	prop("wine_barrel_01", Vector3(12.6, AT, -16.5), 0.0)
	prop("wooden_lantern_01", Vector3(-12.6, AT + 0.62, -9.0), 0.0, 1.0, false)
	for i in 6:
		var cv := cbox(Vector3(-13.4, AT + 0.5, -12.0 + i * 0.25), Vector3(0.05, 1.0, 0.8), Color(0.36, 0.3, 0.24))
		cv.rotation.z = 0.15
	# xưởng vẽ bí mật: giá vẽ + chân dung Lena
	var e := Node3D.new()
	e.name = "Easel"
	e.position = Vector3(9.5, AT, -8.0)
	e.rotation.y = deg_to_rad(-120)
	add_child(e)
	for lx in [-0.35, 0.35]:
		var leg := cbox(Vector3(lx, 0.9, 0), Vector3(0.05, 1.9, 0.05), Color(0.3, 0.2, 0.12), e)
		leg.rotation.z = -lx * 0.3
	cbox(Vector3(0, 0.9, -0.3), Vector3(0.05, 1.8, 0.05), Color(0.3, 0.2, 0.12), e).rotation.x = -0.35
	cbox(Vector3(0, 0.75, 0.04), Vector3(1.0, 0.05, 0.12), Color(0.3, 0.2, 0.12), e)
	var pt := painting("lena", Vector3(0, 1.4, 0.05), 0.0, 0.9, 1.15, Color(0.3, 0.2, 0.1))
	remove_child(pt)
	e.add_child(pt)
	pt.position = Vector3(0, 1.4, 0.05)
	pt.rotation = Vector3.ZERO
	lbox(Vector3(8.4, AT, -6.9), 20, Vector3(0, 0.25, 0), Vector3(0.4, 0.5, 0.4), "walnut", true)
	for cpos in [Vector3(8.6, AT, -7.4), Vector3(10.4, AT, -7.0), Vector3(9.0, AT, -9.0), Vector3(10.6, AT, -8.6)]:
		candle(cpos, cpos.x > 10.0, 1.0, 5.0)
	table(Vector3(11.5, AT, -10.2), Vector3(1.2, 0.8, 0.6))
	for k in 5:
		cbox(Vector3(11.1 + k * 0.18, AT + 0.85, -10.2), Vector3(0.05, 0.1, 0.05), Color(0.6 - k * 0.1, 0.1 + k * 0.08, 0.1 + k * 0.05))
	rug(Vector3(9.6, AT, -8.0), 2.6, 2.6, "rug_red")
	note("Portrait", Vector3(9.4, AT + 1.0, -7.8), "Bức chân dung",
		"Chị Lena. Chiếc áo dài trắng, mái tóc đen, nụ cười chị vẫn cười khi xoa đầu Leon.\nĐây là bức tranh duy nhất trong căn nhà có khuôn mặt.\n\nLớp sơn vẫn còn ướt.",
		{"flag": "saw_portrait", "marker": 1.9, "range": 2.0})
	var cab := Node3D.new()
	cab.set_script(CONTAINER)
	cab.name = "AtticCabinet"
	cab.position = Vector3(12.6, AT, -12.6)
	cab.reward_item = "photo_old"
	cab.title = "Ngăn kéo hoạ cụ"
	cab.open_flag = "cabinet_open"
	cab.opened_text = "Bên trong là một tấm ảnh cũ, và một nắm cánh hồng trắng đã khô."
	cab.focus_offset = Vector3(0, 0.6, 0)
	cab.marker_height = 0.5
	# tủ hoạ cụ nhỏ: thân gỗ, mặt đá, chân tiện, cánh pa-nô có ổ khoá đồng
	# thân tủ rỗng: hai vách, lưng, đáy (để mở cánh ra thấy được lòng tủ)
	var body := mesh_box(Vector3(0, 0.5, -0.23), Vector3(0.9, 0.82, 0.04), "walnut", cab, true)
	body.name = "Body"
	for sx in [-0.43, 0.43]:
		mesh_box(Vector3(sx, 0.5, 0), Vector3(0.04, 0.82, 0.5), "walnut", cab)
	mesh_box(Vector3(0, 0.15, 0), Vector3(0.9, 0.04, 0.5), "walnut", cab)
	mesh_box(Vector3(0, 0.5, 0), Vector3(0.82, 0.03, 0.44), "walnut", cab)      # ngăn giữa
	mesh_box(Vector3(0, 0.93, 0), Vector3(0.98, 0.05, 0.56), "walnut", cab)
	mesh_box(Vector3(0, 0.12, 0), Vector3(0.96, 0.05, 0.54), "walnut", cab)
	for lx in [-0.42, 0.42]:
		for lz in [-0.2, 0.2]:
			mesh_box(Vector3(lx, 0.05, lz), Vector3(0.06, 0.1, 0.06), "walnut", cab)
	mesh_box(Vector3(0, 0.5, -0.205), Vector3(0.82, 0.74, 0.01), "black", cab)       # lòng tủ tối
	for k in 3:   # đồ bên trong: lọ màu, cọ, cuộn vải
		mesh_box(Vector3(-0.25 + k * 0.2, 0.24, 0.0), Vector3(0.08, 0.14, 0.08), "glass_jar", cab)
	mesh_box(Vector3(0.1, 0.56, -0.05), Vector3(0.5, 0.06, 0.18), "linen", cab)
	mesh_box(Vector3(-0.15, 0.58, 0.05), Vector3(0.14, 0.01, 0.1), "paper", cab)    # tấm ảnh
	var lid := Node3D.new()
	lid.name = "Lid"
	lid.position = Vector3(-0.44, 0, 0.26)
	cab.add_child(lid)
	mesh_box(Vector3(0.44, 0.5, 0), Vector3(0.86, 0.74, 0.04), "walnut", lid)
	mesh_box(Vector3(0.44, 0.5, 0.025), Vector3(0.66, 0.54, 0.015), "painted_wood_dark", lid)
	mesh_box(Vector3(0.44, 0.5, 0.034), Vector3(0.56, 0.44, 0.01), "walnut", lid)
	mesh_box(Vector3(0.8, 0.52, 0.035), Vector3(0.07, 0.13, 0.012), "brass", lid)    # tấm ổ khoá
	mesh_box(Vector3(0.8, 0.53, 0.042), Vector3(0.012, 0.035, 0.004), "black", lid)  # lỗ khoá
	var knob := MeshInstance3D.new()
	var ks := SphereMesh.new()
	ks.radius = 0.025
	ks.height = 0.05
	knob.mesh = ks
	knob.material_override = m("brass")
	knob.position = Vector3(0.8, 0.43, 0.045)
	lid.add_child(knob)
	add_child(cab)
	candle(Vector3(12.85, AT + 0.96, -12.55), true, 0.7, 3.0)
	zone(Vector3(2.5, AT + 1, -15.0), Vector3(5, 2, 3), [
		"Người kể chuyện|Mùi dầu lanh và nhựa thông nồng nặc. Ở cuối gác mái, có ánh nến."], "entered_attic")

# ============================ Hầm (chương sau) ============================
func _cellar() -> void:
	room("cellar")
	var y := -4.0
	for i in 4:
		prop("wine_barrel_01", Vector3(5.0, y, -17.2 + i * 0.85), 90.0)
	prop("wooden_barrels_01", Vector3(9.0, y, -17.3), 0.0)
	table(Vector3(8.0, y, -9.0), Vector3(2.2, 0.85, 0.8))
	for k in 3:
		cbox(Vector3(7.3 + k * 0.7, y + 0.88, -9.0), Vector3(0.5, 0.05, 0.4), Color(0.15, 0.15, 0.15))
	var red := OmniLight3D.new()
	red.light_color = Color(1, 0.1, 0.05)
	red.light_energy = 1.2
	red.omni_range = 6.0
	red.position = Vector3(8.0, y + 2.6, -9.5)
	add_child(red)

# ============================ Phòng mẫu: Lena (chi tiết kiểu vẽ tay) ============================
func _stylize_tree(nd: Node) -> void:
	if nd is MeshInstance3D:
		var mi := nd as MeshInstance3D
		if mi.material_override is BaseMaterial3D:
			var mo := (mi.material_override as BaseMaterial3D).duplicate() as BaseMaterial3D
			builder.stylize(mo)
			mi.material_override = mo
		elif mi.mesh:
			for i in mi.mesh.get_surface_count():
				var mt := mi.get_active_material(i)
				if mt is BaseMaterial3D:
					var d := (mt as BaseMaterial3D).duplicate() as BaseMaterial3D
					builder.stylize(d)
					d.metallic = minf(d.metallic, 0.3)
					mi.set_surface_override_material(i, d)
	for c in nd.get_children():
		_stylize_tree(c)

## Ốp gỗ chia ô, phào trần, gờ treo tranh — chạy dọc một bức tường, chừa chỗ cửa
func _paneled_wall(a: Vector2, b: Vector2, n: Vector2, y: float, h: float, gaps: Array) -> void:
	var along_x := absf(b.x - a.x) > 0.01
	var lo := a.x if along_x else a.y
	var hi := b.x if along_x else b.y
	var line := a.y if along_x else a.x
	var face := line + (n.y if along_x else n.x) * 0.12
	var sg := n.y if along_x else n.x
	var segs := []
	var cur := lo
	gaps.sort_custom(func(p, q): return p[0] < q[0])
	for g in gaps:
		if g[0] > cur:
			segs.append([cur, g[0]])
		cur = maxf(cur, g[1])
	if cur < hi:
		segs.append([cur, hi])
	var put := func(c0: float, c1: float, y0: float, y1: float, d0: float, d1: float, mat_name: String) -> void:
		var f0 := face + sg * d0
		var f1 := face + sg * d1
		if along_x:
			builder.box(Vector3(c0, y0, minf(f0, f1)), Vector3(c1, y1, maxf(f0, f1)), mat_name, false)
		else:
			builder.box(Vector3(minf(f0, f1), y0, c0), Vector3(maxf(f0, f1), y1, c1), mat_name, false)
	for sgm in segs:
		var s0: float = sgm[0]
		var s1: float = sgm[1]
		if s1 - s0 < 0.2:
			continue
		put.call(s0, s1, y, y + 1.05, 0.0, 0.012, "painted_wood")                 # mặt ván
		put.call(s0, s1, y, y + 0.2, 0.0, 0.035, "painted_wood_dark")              # len chân tường
		put.call(s0, s1, y + 0.2, y + 0.23, 0.0, 0.045, "painted_wood_dark")
		put.call(s0, s1, y + 1.0, y + 1.05, 0.0, 0.05, "painted_wood_dark")        # nẹp trên
		put.call(s0, s1, y + 1.05, y + 1.08, 0.0, 0.07, "painted_wood_dark")
		# các ô ván nổi
		var count := maxi(1, int((s1 - s0) / 0.85))
		var pw := (s1 - s0) / count
		for k in count:
			var c0 := s0 + k * pw + 0.09
			var c1 := s0 + (k + 1) * pw - 0.09
			put.call(c0, c1, y + 0.32, y + 0.36, 0.012, 0.03, "painted_wood_dark")
			put.call(c0, c1, y + 0.88, y + 0.92, 0.012, 0.03, "painted_wood_dark")
			put.call(c0, c0 + 0.04, y + 0.32, y + 0.92, 0.012, 0.03, "painted_wood_dark")
			put.call(c1 - 0.04, c1, y + 0.32, y + 0.92, 0.012, 0.03, "painted_wood_dark")
		# gờ treo tranh + phào trần ba lớp
		put.call(s0, s1, y + 3.1, y + 3.14, 0.0, 0.03, "painted_wood_dark")
	put.call(lo, hi, y + h - 0.42, y + h - 0.32, 0.0, 0.05, "cream_paint")
	put.call(lo, hi, y + h - 0.32, y + h - 0.2, 0.0, 0.1, "cream_paint")
	put.call(lo, hi, y + h - 0.2, y + h - 0.0, 0.0, 0.16, "cream_paint")

func _lena_room_detail() -> void:
	room("lena_room")
	var y := F1
	var h := 4.6 - 0.32
	# ---- tường: ốp ván, phào (chừa cửa ra hành lang)
	_paneled_wall(Vector2(-14, -10.5), Vector2(-4, -10.5), Vector2(0, 1), y, h, [[-9.6 - 0.15, -8.4 + 0.15]])
	_paneled_wall(Vector2(-14, 0), Vector2(-4, 0), Vector2(0, -1), y, h, [])
	_paneled_wall(Vector2(-14, -10.5), Vector2(-14, 0), Vector2(1, 0), y, h, [])
	_paneled_wall(Vector2(-4, -10.5), Vector2(-4, 0), Vector2(-1, 0), y, h, [])
	# khung cửa dày có mũ cửa
	var fz := -10.5 + 0.12
	builder.box(Vector3(-9.85, y, fz), Vector3(-9.6, y + 2.75, fz + 0.06), "painted_wood_dark", false)
	builder.box(Vector3(-8.4, y, fz), Vector3(-8.15, y + 2.75, fz + 0.06), "painted_wood_dark", false)
	builder.box(Vector3(-9.95, y + 2.75, fz), Vector3(-8.05, y + 2.9, fz + 0.09), "painted_wood_dark", false)
	builder.box(Vector3(-10.05, y + 2.9, fz), Vector3(-7.95, y + 2.96, fz + 0.13), "cream_paint", false)
	# ---- trần: bông hoa thạch cao + đèn chùm nhỏ + dầm viền
	var top := y + h
	lmesh(Vector3(-9.0, top, -5.25), 0, Vector3(0, -0.03, 0), cyl(0.55, 0.06, 24), "cream_paint")
	lmesh(Vector3(-9.0, top, -5.25), 0, Vector3(0, -0.08, 0), cyl(0.32, 0.06, 20), "cream_paint")
	var ch := prop("Chandelier_01", Vector3(-9.0, top - 0.05, -5.25), 0.0, 0.006, false, false)
	ch.rotation.x = -PI * 0.5
	# ---- ánh sáng: nến ấm (có bóng đổ) + trăng xanh xiên qua cửa sổ
	var warm := OmniLight3D.new()
	warm.set_script(FLICKER)
	warm.light_color = Color(1.0, 0.66, 0.38)
	warm.light_energy = 1.6
	warm.omni_range = 6.5
	warm.shadow_enabled = true
	warm.position = Vector3(-4.6, y + 1.05, -6.55)
	add_child(warm)
	var desk_l := OmniLight3D.new()
	desk_l.set_script(FLICKER)
	desk_l.light_color = Color(1.0, 0.7, 0.42)
	desk_l.light_energy = 1.1
	desk_l.omni_range = 4.5
	desk_l.position = Vector3(-11.4, y + 1.15, -0.7)
	add_child(desk_l)
	for wx in [-11.0, -7.0]:
		var sp := SpotLight3D.new()
		sp.light_color = Color(0.55, 0.68, 1.0)
		sp.light_energy = 3.0
		sp.spot_range = 12.0
		sp.spot_angle = 14.0
		sp.spot_attenuation = 0.6
		sp.shadow_enabled = wx < -9.0
		sp.position = Vector3(wx + 0.6, y + 5.2, 3.0)
		add_child(sp)
		sp.look_at(Vector3(wx - 0.4, y, -3.2))
		_light_beam(Vector3(wx, y + 2.1, -0.1), Vector3(wx - 0.4, y, -3.2), 1.2)
	_dust(Vector3(-9.0, y + 1.4, -1.8), Vector3(5.0, 2.4, 2.6))
	# ---- bàn trang điểm: lược, hộp trang sức, chai nước hoa
	var vy := y + 0.93
	for k in 3:
		var px := -13.45 + 0.02 * k
		var pz := -8.75 + k * 0.12
		lmesh(Vector3(px, vy, pz), 0, Vector3(0, 0.05 + k * 0.01, 0), cyl(0.028, 0.1 + k * 0.02, 10), "glass_jar")
		var stop := SphereMesh.new()
		stop.radius = 0.02
		stop.height = 0.04
		stop.radial_segments = 8
		stop.rings = 4
		lmesh(Vector3(px, vy, pz), 0, Vector3(0, 0.12 + k * 0.02, 0), stop, "brass")
	lbox(Vector3(-13.5, vy, -7.75), 10, Vector3(0, 0.05, 0), Vector3(0.16, 0.1, 0.12), "leather")
	lbox(Vector3(-13.5, vy, -7.75), 10, Vector3(0, 0.105, 0), Vector3(0.17, 0.012, 0.13), "brass")
	lbox(Vector3(-13.35, vy, -8.35), 70, Vector3(0, 0.015, 0), Vector3(0.22, 0.03, 0.06), "painted_wood_dark")
	# ---- bàn viết: lọ mực, bút lông, xấp thư buộc dây
	var dy := y + 0.79
	lmesh(Vector3(-10.5, dy, -0.45), 0, Vector3(0, 0.03, 0), cyl(0.035, 0.06, 10), "black")
	lbox(Vector3(-10.5, dy, -0.45), 25, Vector3(0.0, 0.14, 0.02), Vector3(0.012, 0.26, 0.04), "linen")
	for k in 4:
		lbox(Vector3(-11.6, dy + k * 0.012, -0.55), k * 7.0, Vector3(0, 0.006, 0), Vector3(0.22, 0.01, 0.15), "paper")
	lbox(Vector3(-11.6, dy + 0.05, -0.55), 0, Vector3(0, 0, 0), Vector3(0.24, 0.005, 0.012), "curtain_red")
	# ---- ma-nơ-canh mặc áo dài trắng (góc tây bắc, cạnh tủ áo)
	var mq := Vector3(-13.3, y, -9.3)
	lmesh(mq, 0, Vector3(0, 0.02, 0), cyl(0.2, 0.04, 12), "painted_wood_dark")
	lmesh(mq, 0, Vector3(0, 0.55, 0), cyl(0.02, 1.1, 6), "painted_wood_dark")
	var torso := CapsuleMesh.new()
	torso.radius = 0.15
	torso.height = 0.62
	lmesh(mq, 30, Vector3(0, 1.32, 0), torso, "linen")
	var skirt := CylinderMesh.new()
	skirt.top_radius = 0.14
	skirt.bottom_radius = 0.3
	skirt.height = 0.85
	skirt.radial_segments = 14
	lmesh(mq, 30, Vector3(0, 0.62, 0), skirt, "linen")
	lmesh(mq, 30, Vector3(0, 1.66, 0), cyl(0.05, 0.08, 10), "linen")
	note("Mannequin", mq + Vector3(0.3, 1.0, 0.3), "Chiếc áo dài trắng",
		"Áo dài lụa trắng mặc trên ma-nơ-canh, đúng chiếc chị Lena mặc trong bức ảnh gửi Leon. Đường may còn dang dở ở tà áo, kim chỉ vẫn găm nguyên.",
		{"marker": 1.3})
	# ---- khăn choàng vắt trên ghế bành, hoa khô trên tủ đầu giường
	lbox(Vector3(-13.2, y + 0.75, -1.2), 135, Vector3(0, 0, 0), Vector3(0.6, 0.03, 0.35), "curtain_red")
	for k in 5:
		lbox(Vector3(-4.45, y + 0.66, -6.3), k * 36.0, Vector3(0.02, 0.22 + 0.02 * k, 0), Vector3(0.008, 0.3, 0.008), "painted_wood_dark")
		lbox(Vector3(-4.45, y + 0.66, -6.3), k * 36.0, Vector3(0.04, 0.38 + 0.02 * k, 0), Vector3(0.04, 0.03, 0.04), "curtain_red")
	prop("brass_vase_01", Vector3(-4.45, y + 0.66, -6.3), 0.0, 0.32, false)
	# ---- tranh nhỏ trên bàn viết + chân dung nhỏ cạnh cửa
	painting("landscape", Vector3(-12.55, y + 1.8, -0.13), PI, 0.42, 0.3)
	painting("model_5", Vector3(-9.45, y + 1.85, -0.13), PI, 0.3, 0.38)
	# ---- góc ngồi giữa phòng, ngăn với giường bằng bình phong sơn mài
	rug(Vector3(-9.2, y, -3.2), 2.6, 2.0, "rug_red")
	prop("sofa_02", Vector3(-9.2, y, -2.2), 180.0, 0.85)
	prop("round_wooden_table_01", Vector3(-9.2, y, -3.4), 0.0, 0.45)
	prop("tea_set_01", Vector3(-9.2, y + 0.46, -3.4), 15.0, 0.8, false)
	prop("chinese_armchair", Vector3(-10.4, y, -4.1), 60.0, 0.95)
	var scr := Vector3(-7.6, y, -5.2)
	for k in 4:
		var ang := 90.0 + (18.0 if k % 2 == 0 else -18.0)
		var o := scr + Vector3(0, 0, -1.5 + k * 0.52)
		lbox(o, ang, Vector3(0, 0.9, 0), Vector3(0.5, 1.8, 0.04), "black", k == 0)
		lbox(o, ang, Vector3(0, 0.9, 0.022), Vector3(0.42, 1.6, 0.005), "curtain_red")
		lbox(o, ang, Vector3(0, 1.25, 0.026), Vector3(0.3, 0.3, 0.004), "brass")
	# kệ sách nhỏ cạnh cửa
	bookshelf(Vector3(-6.2, y, -10.5 + 0.4), 0.0, 77)

## Luồng sáng trăng giả (mặt phẳng cộng sáng, mờ dần)
func _light_beam(from: Vector3, to: Vector3, width: float) -> void:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	var len := from.distance_to(to)
	qm.size = Vector2(width, len)
	mi.mesh = qm
	var sh := ShaderMaterial.new()
	sh.shader = BEAM_SHADER
	mi.material_override = sh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var dir := (to - from).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var nrm := side.cross(dir).normalized()
	mi.global_transform = Transform3D(Basis(side, -dir, nrm), (from + to) * 0.5)
	var mi2 := mi.duplicate() as MeshInstance3D
	add_child(mi2)
	mi2.global_transform = Transform3D(Basis(nrm, -dir, -side), (from + to) * 0.5)

const BEAM_SHADER := preload("res://scripts/world/manor/light_beam.gdshader")

func _dust(center: Vector3, size: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 60
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = size * 0.5
	p.direction = Vector3(0.2, 0.1, 0)
	p.spread = 180.0
	p.gravity = Vector3(0, -0.01, 0)
	p.initial_velocity_min = 0.02
	p.initial_velocity_max = 0.06
	var qm := QuadMesh.new()
	qm.size = Vector2(0.012, 0.012)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(0.85, 0.9, 1.0, 0.55)
	qm.material = mt
	p.mesh = qm
	p.position = center
	add_child(p)
