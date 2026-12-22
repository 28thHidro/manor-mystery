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
	_outside()
	_foyer()
	_drawing()
	_library()
	_dining()
	_kitchen()
	_study()
	_gallery()
	_lena_room()
	_music()
	_master()
	_guest_and_stair()
	_attic()
	_cellar()

# ============================ Công cụ ============================
func m(name: String) -> Material:
	return builder.mat(name)

func prop(id: String, pos: Vector3, yaw_deg := 0.0, scale := 1.0, solid := true) -> Node3D:
	if not _scenes.has(id):
		_scenes[id] = load(PROPS % [id, id])
	var n: Node3D = _scenes[id].instantiate()
	n.position = pos
	n.rotation.y = deg_to_rad(yaw_deg)
	n.scale = Vector3.ONE * scale
	add_child(n)
	if solid:
		var ab := AABB()
		var first := true
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (n.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
			ab = b if first else ab.merge(b)
			first = false
		var body := StaticBody3D.new()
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
	var gate := prop("large_iron_gate", Vector3(0, 0, 24.0), 0.0, 1.08, false)
	gate.name = "GateModel"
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
		var st := prop("gothic_statue", Vector3(s * 5.2, 1.2, 12.0), 90.0 * -s, 1.0, true)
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
	var ch := prop("Chandelier_01", Vector3(0, 9.0, -5.0), 0.0, 0.012, false)
	ch.rotation.x = -PI * 0.5
	var cl := OmniLight3D.new()
	cl.light_color = Color(1, 0.78, 0.5)
	cl.light_energy = 1.4
	cl.omni_range = 9.0
	cl.position = Vector3(0, 7.6, -5.0)
	add_child(cl)
	var clock := prop("vintage_grandfather_clock_01", Vector3(-3.55, 0.12, -1.8), 90.0, 1.0)
	note("Clock", Vector3(-3.4, 1.0, -1.8), "Đồng hồ quả lắc",
		"Quả lắc đứng im. Hai kim dừng ở 11 giờ 40 — và mặt kính có một vết nứt hình mạng nhện.",
		{"flag": "saw_clock", "marker": 1.4})
	painting("henri", Vector3(3.87, 2.3, -2.0), -PI * 0.5, 1.0, 1.25)
	note("HenriPortrait", Vector3(3.6, 1.0, -2.0), "Chân dung Henri Morel",
		"Tấm biển đồng dưới khung: \"Henri Morel — tự hoạ, 1941\".\nNgười hoạ sĩ không vẽ khuôn mặt mình. Chỉ có đôi bàn tay dính sơn đỏ.",
		{"marker": 1.6})
	# giá treo áo + áo choàng của Lena
	mesh_box(Vector3(3.3, 0.9, -0.7), Vector3(0.06, 1.8, 0.06), "wood")
	cbox(Vector3(3.3, 1.75, -0.7), Vector3(0.4, 0.04, 0.04), Color(0.3, 0.2, 0.1))
	var coat := cbox(Vector3(3.3, 1.25, -0.62), Vector3(0.42, 0.9, 0.14), Color(0.78, 0.72, 0.6))
	coat.rotation.y = 0.2
	note("Coat", Vector3(3.2, 0.7, -0.7), "Áo choàng nữ màu kem",
		"Áo choàng dạ của phụ nữ, kiểu may ở Sài Gòn. Trong túi áo có một tấm vé xe đã bấm lỗ.",
		{"give": "bus_ticket", "flag": "found_ticket", "marker": 1.2,
		"after": ["Leon|Vé xe ngày 2/9/1943... chị đã đến đây. Và chưa từng rời đi."]})
	prop("side_table_01", Vector3(-3.4, 0, -7.0), 90.0)
	prop("antique_ceramic_vase_01", Vector3(-3.4, 0.55, -7.0), 0.0, 1.0, false)
	prop("ornate_mirror_01", Vector3(-3.86, 1.7, -7.0), 90.0, 1.3, false)
	var ped := mesh_box(Vector3(2.9, 0.55, -8.8), Vector3(0.45, 1.1, 0.45), "stone_ext", self, true)
	ped.name = "Pedestal"
	prop("marble_bust_01", Vector3(2.9, 1.1, -8.8), -120.0, 1.2, false)
	for z in [-3.2, -8.0]:
		sconce(Vector3(-3.87, 2.5, z), PI * 0.5)
		sconce(Vector3(3.87, 2.5, z), -PI * 0.5)
	for z in [-3.2, -8.0]:
		sconce(Vector3(-3.87, 7.0, z), PI * 0.5, false)
		sconce(Vector3(3.87, 7.0, z), -PI * 0.5, false)
	painting("landscape", Vector3(-3.87, 6.6, -5.5), PI * 0.5, 2.2, 1.5)
	prop("fancy_picture_frame_01", Vector3(3.87, 6.6, -5.5), -90.0, 2.5, false)
	# hành lang sau
	prop("Rockingchair_01", Vector3(-3.2, 0, -11.4), 60.0)
	prop("vintage_oil_lamp", Vector3(3.3, 0, -11.6), 0.0, 1.0, true)

func _drawing() -> void:
	prop("Sofa_01", Vector3(-9.0, 0, -0.75), 180.0, 1.15)
	prop("ArmChair_01", Vector3(-11.4, 0, -3.7), 90.0)
	prop("ArmChair_01", Vector3(-6.6, 0, -3.7), -90.0)
	prop("chinese_tea_table", Vector3(-9.0, 0, -3.7), 0.0, 1.25)
	prop("tea_set_01", Vector3(-8.8, 0.62, -3.6), 30.0, 1.1, false)
	# hộp trà sơn mài
	var caddy := Node3D.new()
	caddy.position = Vector3(-9.35, 0.63, -3.85)
	caddy.rotation.y = 0.4
	add_child(caddy)
	cbox(Vector3(0, 0.06, 0), Vector3(0.18, 0.12, 0.13), Color(0.45, 0.05, 0.04), caddy)
	cbox(Vector3(0, 0.125, 0), Vector3(0.19, 0.02, 0.14), Color(0.7, 0.5, 0.18), caddy)
	pickup("TeaCaddy", Vector3(-9.35, 0.63, -3.85), "key_brass",
		"Dưới lớp trà ướp sen đã khô quắt là một chiếc chìa đồng. Đầu chìa khắc chữ \"L\".",
		{"prompt": "Mở hộp trà", "after": ["Leon|Đúng như chị viết. Chìa phòng của chị..."]})
	# lò sưởi tường bắc
	var fx := -12.0
	var fz := -8.0 + W
	mesh_box(Vector3(fx, 0.6, fz + 0.3), Vector3(2.0, 1.2, 0.6), "stone_ext", self, true)
	cbox(Vector3(fx, 0.5, fz + 0.61), Vector3(1.0, 0.8, 0.02), Color(0.03, 0.025, 0.02))
	mesh_box(Vector3(fx, 1.25, fz + 0.36), Vector3(2.3, 0.1, 0.72), "wood")
	cbox(Vector3(fx, 0.14, fz + 0.45), Vector3(0.7, 0.06, 0.25), Color(0.6, 0.2, 0.05), self, 1.6)
	var ember := OmniLight3D.new()
	ember.set_script(FLICKER)
	ember.light_color = Color(1, 0.4, 0.15)
	ember.light_energy = 0.7
	ember.omni_range = 3.0
	ember.position = Vector3(fx, 0.4, fz + 0.9)
	add_child(ember)
	prop("mantel_clock_01", Vector3(fx - 0.5, 1.3, fz + 0.36), 0.0, 1.2, false)
	candle(Vector3(fx + 0.7, 1.3, fz + 0.36), false)
	painting("landscape", Vector3(fx, 2.4, fz + 0.01), 0.0, 1.5, 1.0)
	note("BurntLetter", Vector3(fx, 0.25, fz + 0.75), "Mẩu thư cháy dở",
		"Chỉ còn đọc được vài dòng, nét chữ đàn ông:\n\"...đừng để thằng bé tìm đến đây. Bức tranh vẫn chưa xong, và tôi không thể...\"\nPhần còn lại đã thành tro.",
		{"flag": "read_burnt", "marker": 0.7})
	prop("Rockingchair_01", Vector3(-13.0, 0, -1.2), 135.0)
	prop("side_table_01", Vector3(-4.7, 0, -7.2), 0.0)
	prop("vintage_oil_lamp", Vector3(-4.7, 0.55, -7.2), 0.0, 0.8, false)
	painting("model_4", Vector3(-13.87, 2.2, -5.5), PI * 0.5, 0.7, 0.9)

func _library() -> void:
	for i in 4:
		bookshelf(Vector3(-13.55, 0, -16.6 + i * 1.45), PI * 0.5, 10 + i)
	for i in 3:
		bookshelf(Vector3(-11.3 + i * 1.45, 0, -17.55), 0.0, 20 + i)
	bookshelf(Vector3(-4.45, 0, -15.0), -PI * 0.5, 31)
	note("ShelfGap", Vector3(-9.85, 1.1, -17.4), "Kệ sách",
		"Một khoảng trống giữa hàng sách hoạ cụ. Vệt bụi quanh đó còn mới — cuốn sách vừa bị lấy đi gần đây.",
		{"marker": 0.7})
	prop("ClassicConsole_01", Vector3(-9.0, 0, -12.0), 0.0)
	prop("painted_wooden_chair_01", Vector3(-9.0, 0, -11.2), 180.0)
	prop("vintage_oil_lamp", Vector3(-9.6, 0.95, -12.1), 0.0, 0.7, false)
	var l := OmniLight3D.new()
	l.set_script(FLICKER)
	l.light_color = Color(1, 0.7, 0.4)
	l.light_energy = 0.9
	l.omni_range = 4.0
	l.position = Vector3(-9.6, 1.6, -12.0)
	add_child(l)
	cbox(Vector3(-8.8, 0.97, -12.0), Vector3(0.32, 0.04, 0.24), Color(0.3, 0.12, 0.08))
	note("HenriJournal", Vector3(-8.8, 1.0, -12.0), "Nhật ký của Henri Morel",
		"\"Tháng 8, 1943. Năm người mẫu, năm bức tranh — bức nào cũng thiếu một thứ gì đó. Chúng đẹp, nhưng chúng không sống.\n\nCô gái Sài Gòn có đôi mắt biết nói. Lần này, bức tranh sẽ sống. Dù phải trả bằng gì.\"",
		{"flag": "read_henri", "marker": 0.6})
	prop("ArmChair_01", Vector3(-6.0, 0, -9.3), -135.0)
	prop("side_table_01", Vector3(-5.0, 0, -9.0), 0.0)
	candle(Vector3(-5.0, 0.55, -9.0))

func _dining() -> void:
	table(Vector3(9.0, 0, -4.0), Vector3(4.6, 0.78, 1.5))
	cbox(Vector3(9.0, 0.785, -4.0), Vector3(4.3, 0.01, 0.4), Color(0.6, 0.55, 0.45))
	for i in 3:
		var x := 7.4 + i * 1.6
		prop("painted_wooden_chair_01", Vector3(x, 0, -3.0), 180.0, 1.0, false)
		prop("painted_wooden_chair_01", Vector3(x, 0, -5.0), 0.0, 1.0, false)
	prop("painted_wooden_chair_01", Vector3(11.8, 0, -4.0), -90.0, 1.0, false)
	prop("painted_wooden_chair_01", Vector3(6.2, 0, -4.0), 90.0, 1.0, false)
	# ba bộ đĩa — một bộ có khoen khăn ăn khắc chữ L
	for p in [Vector3(7.4, 0.79, -3.45), Vector3(9.0, 0.79, -4.55), Vector3(10.6, 0.79, -3.45)]:
		var plate := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.13
		cy.bottom_radius = 0.1
		cy.height = 0.02
		cy.radial_segments = 16
		plate.mesh = cy
		plate.material_override = color_mat(Color(0.88, 0.87, 0.82), 0.3)
		plate.position = p
		add_child(plate)
	cbox(Vector3(10.6, 0.82, -3.2), Vector3(0.05, 0.05, 0.05), Color(0.75, 0.6, 0.3))
	note("NapkinRing", Vector3(10.6, 0.85, -3.3), "Bàn ăn bày sẵn ba bộ",
		"Ba bộ đĩa sứ đặt sẵn, phủ một lớp bụi mỏng. Chiếc khoen khăn ăn bằng bạc ở bộ thứ ba khắc chữ \"L\".\nAi đó vẫn dọn chỗ cho chị Lena suốt mười năm.",
		{"flag": "saw_table", "marker": 0.6})
	for x in [8.2, 9.8]:
		candle(Vector3(x, 0.79, -4.0), x < 9.0, 0.8, 4.5)
	prop("GothicCabinet_01", Vector3(11.0, 0.45, -7.4), 0.0)
	painting("model_2", Vector3(13.87, 2.2, -1.5), -PI * 0.5, 0.7, 0.9)
	sconce(Vector3(4.13, 2.4, -1.5), PI * 0.5)

func _kitchen() -> void:
	prop("scandinavian_masonry_heater", Vector3(5.3, 0, -16.6), 90.0)
	var fire := OmniLight3D.new()
	fire.set_script(FLICKER)
	fire.light_color = Color(1, 0.45, 0.2)
	fire.light_energy = 0.5
	fire.omni_range = 3.0
	fire.position = Vector3(6.3, 0.6, -16.6)
	add_child(fire)
	prop("wooden_display_shelves_01", Vector3(4.35, 0, -12.5), 90.0)
	table(Vector3(8.0, 0, -13.0), Vector3(2.2, 0.85, 1.0))
	prop("wooden_cutting_board", Vector3(7.6, 0.85, -13.0), 15.0, 1.0, false)
	prop("pot_enamel_01", Vector3(8.5, 0.85, -12.8), 0.0, 1.2, false)
	prop("wicker_basket_01", Vector3(8.4, 0.85, -13.3), 40.0, 1.0, false)
	prop("wooden_bucket_01", Vector3(6.6, 0, -14.0), 0.0)
	prop("wine_barrel_01", Vector3(9.8, 0, -17.3), 0.0)
	prop("wooden_crate_01", Vector3(8.3, 0, -17.4), 10.0)
	candle(Vector3(8.9, 0.85, -13.3))
	cbox(Vector3(7.0, 2.0, -18.0 + W + 0.006), Vector3(0.36, 0.5, 0.01), Color(0.82, 0.76, 0.62))
	cbox(Vector3(7.0, 2.13, -18.0 + W + 0.012), Vector3(0.3, 0.12, 0.004), Color(0.55, 0.15, 0.12))
	note("Calendar", Vector3(7.0, 1.4, -17.6), "Lịch treo tường",
		"Tờ lịch dừng ở tháng 10 năm 1943. Ngày 14 bị khoanh đỏ, bên cạnh ghi bằng bút chì: \"Bức tranh cuối.\"",
		{"flag": "saw_calendar", "marker": 0.8})
	locked_door("CellarDoor", Vector3(11.65, 0, -9.45), true, 1.9, 2.3,
		{"required_item": "key_cellar", "door_title": "Cửa xuống hầm",
		"locked_text": "Cửa hầm khoá bằng một ổ khoá to, mới tinh — lạ lùng giữa căn bếp cũ kỹ này.\nTừ khe cửa thoảng lên mùi hoá chất tráng ảnh."})

func _study() -> void:
	table(Vector3(0, 0, -16.2), Vector3(2.0, 0.78, 0.9))
	prop("painted_wooden_chair_01", Vector3(0, 0, -15.4), 180.0)
	prop("standing_picture_frame_01", Vector3(0.6, 0.78, -16.4), -20.0, 1.0, false)
	note("StudyPhoto", Vector3(0.6, 0.9, -16.3), "Khung ảnh trên bàn",
		"Ảnh Henri đứng cạnh một cô gái mặc áo dài trắng. Khuôn mặt cô gái đã bị ai đó cào xước đến mất hẳn.",
		{"marker": 0.6})
	for i in 4:
		cbox(Vector3(-0.5 + i * 0.12, 0.79, -16.2), Vector3(0.22, 0.01, 0.3), Color(0.85, 0.8, 0.68)).rotation.y = i * 0.3
	note("GalleryLetters", Vector3(-0.4, 0.85, -16.2), "Thư từ Paris",
		"Thư của một phòng tranh ở Paris, năm 1942:\n\"Thưa ông Morel, bộ chân dung không mặt của ông khiến khách xem bất an. Có người nói họ thấy những bức tranh... nhìn theo mình.\"",
		{"marker": 0.6})
	candle(Vector3(-0.8, 0.78, -16.5))
	mesh_box(Vector3(3.4, 0.5, -17.4), Vector3(0.8, 1.0, 0.7), "iron", self, true)
	cbox(Vector3(3.4, 0.6, -17.04), Vector3(0.18, 0.18, 0.02), Color(0.7, 0.55, 0.3))
	note("Safe", Vector3(3.4, 0.6, -16.8), "Két sắt",
		"Két sắt khoá bằng mặt số. Mặt số có bốn vòng. Chưa phải lúc.", {"marker": 0.8})
	bookshelf(Vector3(-3.55, 0, -14.5), PI * 0.5, 41)
	painting("model_1", Vector3(3.87, 2.3, -14.8), -PI * 0.5, 0.7, 0.9)

# ============================ Lầu 1 ============================
func _gallery() -> void:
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
	prop("painted_wooden_bench", Vector3(-7.0, F1, -11.3), 0.0, 1.0)
	prop("antique_ceramic_vase_01", Vector3(13.4, F1, -11.7), 0.0, 1.4)
	zone(Vector3(0, F1 + 1, -11.7), Vector3(3, 2, 2), [
		"Người kể chuyện|Dọc hành lang là những bức chân dung phụ nữ. Không bức nào có khuôn mặt."], "entered_gallery")

func _lena_room() -> void:
	locked_door("LenaDoor", Vector3(-9.6, F1, -10.5), true, 1.2, 2.6,
		{"required_item": "key_brass", "door_title": "Phòng của Lena", "open_flag": "lena_door_open",
		"locked_text": "Cửa khoá. Tấm biển nhỏ trên cửa viết nắn nót: \"Lena\".",
		"unlock_text": "Chiếc chìa khắc chữ L vừa khít ổ khoá. Cánh cửa mở ra với tiếng kẽo kẹt dài."})
	prop("GothicBed_01", Vector3(-12.8, F1, -5.5), 90.0)
	prop("ClassicNightstand_01", Vector3(-13.5, F1, -3.6), 90.0)
	prop("standing_picture_frame_01", Vector3(-13.5, F1 + 0.7, -3.6), 70.0, 1.0, false)
	note("SiblingsPhoto", Vector3(-13.4, F1 + 0.8, -3.6), "Ảnh trên tủ đầu giường",
		"Ảnh hai chị em ở bến Nhà Rồng năm 1938. Leon mới tám tuổi, nắm vạt áo chị không chịu buông.",
		{"marker": 0.6})
	candle(Vector3(-13.5, F1 + 0.7, -3.3))
	prop("vintage_wooden_drawer_01", Vector3(-4.6, F1, -5.5), -90.0)
	prop("ornate_mirror_01", Vector3(-4.13, F1 + 1.7, -5.5), -90.0, 1.4, false)
	pickup("Hairpin", Vector3(-4.75, F1 + 1.1, -5.0), "hairpin", "",
		{"after": ["Leon|Kẹp tóc của chị... chị chưa bao giờ ra khỏi nhà mà không cài nó."]})
	cbox(Vector3(-4.75, F1 + 1.1, -5.95), Vector3(0.2, 0.04, 0.26), Color(0.22, 0.15, 0.25))
	note("LenaDiary", Vector3(-4.75, F1 + 1.15, -5.95), "Nhật ký của Lena",
		"\"Ngày 9 tháng 10. Ông Henri bắt mình ngồi làm mẫu mỗi đêm trên gác mái. Bức tranh gần xong rồi.\n\nLạ lắm. Mỗi lần nhìn vào nó, mình thấy mình mờ đi một chút, còn cô gái trong tranh thì rõ hơn.\n\nCửa gác mái luôn khoá. Ông ấy giữ chìa. Nhưng ổ khoá cũ lắm rồi — một chiếc kẹp tóc là đủ.\"",
		{"flag": "read_diary", "marker": 0.6})
	prop("vintage_suitcase", Vector3(-10.0, F1 + 0.34, -9.6), 10.0)
	note("Suitcase", Vector3(-10.0, F1 + 0.3, -9.4), "Chiếc vali",
		"Vali đã xếp sẵn quần áo, buộc dây cẩn thận. Trên nắp dán nhãn: \"Về Sài Gòn — 15/10/1943\".\nChị ấy đã định về nhà.",
		{"flag": "saw_suitcase", "marker": 0.6})
	prop("ArmChair_01", Vector3(-6.0, F1, -1.2), 160.0)
	painting("model_5", Vector3(-13.87, F1 + 2.2, -8.0), PI * 0.5, 0.6, 0.75)
	zone(Vector3(-9, F1 + 1, -8.5), Vector3(4, 2, 2), [
		"Người kể chuyện|Căn phòng sạch sẽ như vừa có người ở. Chiếc giường còn hằn vết lưng ai đó vừa nằm."],
		"entered_lena", "lena_door_open")

func _music() -> void:
	# đàn piano đứng (tự dựng)
	var p := Node3D.new()
	p.position = Vector3(13.4, F1, -6.0)
	p.rotation.y = -PI * 0.5
	add_child(p)
	cbox(Vector3(0, 0.65, 0), Vector3(1.5, 1.3, 0.55), Color(0.03, 0.025, 0.025), p)
	cbox(Vector3(0, 0.76, 0.38), Vector3(1.4, 0.06, 0.24), Color(0.9, 0.88, 0.82), p)
	for k in 20:
		if k % 7 == 2 or k % 7 == 6:
			continue
		cbox(Vector3(-0.66 + k * 0.07, 0.8, 0.33), Vector3(0.035, 0.04, 0.14), Color(0.02, 0.02, 0.02), p)
	cbox(Vector3(0, 1.0, 0.31), Vector3(0.5, 0.3, 0.02), Color(0.85, 0.8, 0.68), p)
	var pb := StaticBody3D.new()
	var pcs := CollisionShape3D.new()
	var psh := BoxShape3D.new()
	psh.size = Vector3(1.5, 1.3, 0.7)
	pcs.shape = psh
	pcs.position = Vector3(0, 0.65, 0.05)
	pb.add_child(pcs)
	p.add_child(pb)
	cbox(Vector3(12.5, F1 + 0.25, -6.0), Vector3(0.4, 0.5, 0.9), Color(0.05, 0.04, 0.04))
	candle(Vector3(13.3, F1 + 1.3, -5.4))
	note("Piano", Vector3(12.9, F1 + 0.9, -6.0), "Cây đàn piano",
		"Cây đàn phủ bụi, trừ những phím đàn — sạch bóng, không một vết tay. Trên giá nhạc là bản \"Đêm Đà Lạt\", dưới góc ký tên: Hazel.",
		{"flag": "saw_piano", "marker": 0.6})
	prop("side_table_01", Vector3(5.0, F1, -1.0), 0.0)
	var horn := MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = 0.22
	hc.bottom_radius = 0.02
	hc.height = 0.4
	horn.mesh = hc
	horn.material_override = m("gold")
	horn.position = Vector3(5.0, F1 + 0.95, -1.05)
	horn.rotation.x = 0.9
	add_child(horn)
	cbox(Vector3(5.0, F1 + 0.62, -1.0), Vector3(0.36, 0.14, 0.36), Color(0.2, 0.1, 0.06))
	note("Gramophone", Vector3(5.0, F1 + 0.8, -1.0), "Máy hát",
		"Đĩa hát vẫn nằm trên mâm. Nhãn đĩa: \"Hazel — Đêm Đà Lạt, phòng trà Le Lido, 1943\".",
		{"marker": 0.7})
	prop("Sofa_01", Vector3(8.5, F1, -1.0), 180.0)
	prop("ArmChair_01", Vector3(6.0, F1, -6.0), 120.0)
	painting("model_3", Vector3(4.13, F1 + 2.2, -6.5), PI * 0.5, 0.7, 0.9)

func _master() -> void:
	prop("GothicBed_01", Vector3(-10.0, F1, -16.7), 0.0, 1.1)
	prop("ClassicNightstand_01", Vector3(-11.4, F1, -17.5), 0.0)
	prop("ClassicNightstand_01", Vector3(-8.6, F1, -17.5), 0.0)
	candle(Vector3(-8.6, F1 + 0.7, -17.5))
	prop("GothicCabinet_01", Vector3(-3.0, F1 + 0.45, -15.5), -90.0)
	prop("ornate_mirror_01", Vector3(-13.87, F1 + 1.7, -15.5), 90.0, 1.5, false)
	cbox(Vector3(-13.8, F1 + 1.55, -15.5), Vector3(0.04, 1.4, 0.95), Color(0.03, 0.03, 0.03))
	note("CoveredMirror", Vector3(-13.5, F1 + 1.0, -15.5), "Chiếc gương bị phủ",
		"Tấm vải đen trùm kín mặt gương, ghim chặt bốn góc. Người ta chỉ phủ gương khi trong nhà có người chết.",
		{"marker": 0.9})
	note("MasterBed", Vector3(-10.0, F1 + 0.6, -15.4), "Giường của Henri",
		"Chăn gối phẳng phiu, thơm mùi xà phòng. Bà Martha vẫn dọn phòng cho một người đã biệt tích mười năm.",
		{"marker": 0.6})

func _guest_and_stair() -> void:
	prop("GothicBed_01", Vector3(12.5, F1, -16.2), -90.0)
	prop("ClassicNightstand_01", Vector3(13.5, F1, -14.0), -90.0)
	candle(Vector3(13.5, F1 + 0.7, -14.0))
	note("GuestBed", Vector3(11.5, F1 + 0.6, -16.2), "Phòng khách trọ",
		"Giường đã trải ga mới, khăn tắm gấp sẵn. Như thể bà Martha biết tối nay sẽ có khách.",
		{"marker": 0.6})
	# chân cầu thang gác mái: thùng gỗ, thang
	prop("wooden_crate_01", Vector3(4.8, F1, -14.0), 30.0)
	prop("wooden_ladder", Vector3(-1.6, F1 + 1.1, -14.0), 90.0, 1.0, false)
	locked_door("AtticDoor", Vector3(-0.6, F1, -13.0), true, 1.2, 2.6,
		{"lockpick_tool": "hairpin", "lockpick_pins": 3, "door_title": "Cửa lên gác mái", "open_flag": "attic_open",
		"locked_text": "Cửa gác mái. Ổ khoá cũ gỉ sét, chìa không có ở đây.",
		"no_tool_text": "Ổ khoá cũ gỉ sét. Nếu có thứ gì thật mảnh, có lẽ mở được."})

# ============================ Gác mái ============================
func _attic() -> void:
	# đồ đạc phủ vải, thùng, vali
	for s in [[Vector3(-11, AT, -14), Vector3(1.6, 1.0, 0.9)], [Vector3(-12, AT, -5), Vector3(1.0, 1.4, 1.0)],
			[Vector3(-8, AT, -3), Vector3(2.0, 0.8, 1.0)], [Vector3(-6, AT, -15), Vector3(1.2, 1.6, 0.8)]]:
		sheet(s[0], s[1])
	for c in [[Vector3(-12.6, AT, -9), 20.0], [Vector3(-12.4, AT + 0.35, -9.2), 50.0], [Vector3(-3.5, AT, -2.0), -15.0], [Vector3(2.0, AT, -1.5), 5.0]]:
		prop("wooden_crate_01", c[0], c[1], 1.0, true)
	prop("vintage_suitcase", Vector3(-9.5, AT + 0.34, -9.0), 80.0)
	prop("wine_barrel_01", Vector3(12.6, AT, -16.5), 0.0)
	# những bức tranh úp mặt vào tường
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
	for cpos in [Vector3(8.6, AT, -7.4), Vector3(10.4, AT, -7.0), Vector3(9.0, AT, -9.0), Vector3(10.6, AT, -8.6)]:
		candle(cpos, cpos.x > 10.0, 1.0, 5.0)
	table(Vector3(11.5, AT, -10.2), Vector3(1.2, 0.8, 0.6))
	for k in 5:
		cbox(Vector3(11.1 + k * 0.18, AT + 0.85, -10.2), Vector3(0.05, 0.1, 0.05), Color(0.6 - k * 0.1, 0.1 + k * 0.08, 0.1 + k * 0.05))
	note("Portrait", Vector3(9.4, AT + 1.0, -7.8), "Bức chân dung",
		"Chị Lena. Chiếc áo dài trắng, mái tóc đen, nụ cười chị vẫn cười khi xoa đầu Leon.\nĐây là bức tranh duy nhất trong căn nhà có khuôn mặt.\n\nLớp sơn vẫn còn ướt.",
		{"flag": "saw_portrait", "marker": 1.9, "range": 2.0})
	# tủ nhỏ cạnh giá vẽ (phá khoá, phần thưởng thêm)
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
	var body := mesh_box(Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.5), "wood", cab, true)
	body.name = "Body"
	var lid := Node3D.new()
	lid.name = "Lid"
	lid.position = Vector3(-0.45, 0, 0.26)
	cab.add_child(lid)
	cbox(Vector3(0.45, 0.45, 0), Vector3(0.88, 0.86, 0.03), Color(0.25, 0.15, 0.08), lid)
	add_child(cab)
	zone(Vector3(2.5, AT + 1, -15.0), Vector3(5, 2, 3), [
		"Người kể chuyện|Mùi dầu lanh và nhựa thông nồng nặc. Ở cuối gác mái, có ánh nến."], "entered_attic")

# ============================ Hầm (chương sau) ============================
func _cellar() -> void:
	var y := -4.0
	for i in 4:
		prop("wine_barrel_01", Vector3(5.0, y, -17.2 + i * 0.85), 90.0)
	prop("wooden_barrels_01", Vector3(9.0, y, -17.3), 0.0)
	# phòng tráng ảnh: bàn, khay, đèn đỏ
	table(Vector3(8.0, y, -9.0), Vector3(2.2, 0.85, 0.8))
	for k in 3:
		cbox(Vector3(7.3 + k * 0.7, y + 0.88, -9.0), Vector3(0.5, 0.05, 0.4), Color(0.15, 0.15, 0.15))
	var red := OmniLight3D.new()
	red.light_color = Color(1, 0.1, 0.05)
	red.light_energy = 1.2
	red.omni_range = 6.0
	red.position = Vector3(8.0, y + 2.6, -9.5)
	add_child(red)
