extends "res://scripts/world/vn/vn_house.gd"
## Khu tập thể cũ (nhà C4) — cảnh mẫu: sân, cầu thang, hành lang tầng 2, căn hộ 204.
## Trục: x dọc dãy nhà, z dương = phía sân, y lên. Mặt tiền (hành lang) ở z = 0..1.6.

const SPIN := preload("res://scripts/world/vn/spin.gd")
const NEON := preload("res://scripts/world/vn/neon.gd")
const FONT := preload("res://assets/fonts/Lora.ttf")
const FH := 3.0          # chiều cao tầng
const BL := 12.0         # nửa chiều dài dãy nhà
const BD := -9.0         # mặt sau dãy nhà
const CW := 1.6          # bề rộng hành lang

func _ready() -> void:
	_wall_body = StaticBody3D.new()
	_wall_body.name = "BlockCollision"
	add_child(_wall_body)
	_furn_body2 = StaticBody3D.new()
	_furn_body2.name = "FurnitureCollision"
	_furn_body2.collision_layer = 2
	_furn_body2.collision_mask = 0
	add_child(_furn_body2)
	_courtyard()
	_shell()
	_ground_shops()
	_stair()
	_corridor()
	_apartment()
	_kitchen()
	_upper_floors()
	_backdrop()
	_commit_meshes()
	for c in get_children():
		_stylize_tree(c)

func m(name: String) -> Material:
	if _mats.has(name):
		return _mats[name]
	var tex := {"gach_hoa": [0.8, 0.8], "tuong_cu": [2.5, 3.0], "son_tuong": [1.5, 1.5], "be_tong": [3.0, 3.0],
		"da_mai": [1.2, 1.2], "cua_cuon": [2.0, 2.0], "nen_san": [3.0, 3.0], "go_xanh": [1.2, 1.2], "chan_hoa": [0.8, 0.8]}
	if not tex.has(name):
		var extra := {"sat": Color(0.2, 0.26, 0.22), "ri": Color(0.36, 0.2, 0.12), "nhua_do": Color(0.72, 0.1, 0.08),
			"nhua_xanh": Color(0.12, 0.36, 0.6), "inox": Color(0.62, 0.64, 0.66), "day_dien": Color(0.05, 0.05, 0.05),
			"vai1": Color(0.55, 0.6, 0.7), "vai2": Color(0.75, 0.68, 0.5), "vai3": Color(0.5, 0.18, 0.2),
			"kinh": Color(0.12, 0.16, 0.2), "toi": Color(0.03, 0.03, 0.035), "go_toi": Color(0.25, 0.16, 0.1)}
		if extra.has(name):
			var e := StandardMaterial3D.new()
			e.albedo_color = extra[name]
			e.roughness = 0.6 if name in ["inox", "kinh", "nhua_do", "nhua_xanh"] else 0.85
			if name == "inox":
				e.metallic = 0.6
			BUILDER.stylize(e)
			_mats[name] = e
			return e
		return super.m(name)
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = load(VT % name)
	mt.uv1_triplanar = true
	mt.uv1_world_triplanar = true
	mt.uv1_triplanar_sharpness = 8.0
	var sc: Array = tex[name]
	mt.uv1_scale = Vector3(1.0 / sc[0], 1.0 / sc[1], 1.0 / sc[0])
	mt.roughness = 0.9
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if name == "gach_hoa":
		mt.roughness = 0.5
	BUILDER.stylize(mt)
	_mats[name] = mt
	return mt

# ---------------- tiện ích ----------------
func col_only(xf: Transform3D, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.transform = xf
	_wall_body.add_child(cs)

func _commit_meshes() -> void:
	for k in _st:
		var s: SurfaceTool = _st[k]
		s.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.name = "Mesh_" + k
		mi.mesh = s.commit()
		mi.material_override = m(k)
		if k in ["day_dien", "sat", "ri", "net", "vai1", "vai2", "vai3", "chan_hoa"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_st.clear()

func label(text: String, pos: Vector3, yaw: float, size := 48, col := Color(0.1, 0.1, 0.1), outline := 0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = FONT
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = col
	l.outline_size = outline
	l.position = pos
	l.rotation.y = yaw
	l.shaded = true
	l.double_sided = false
	add_child(l)
	return l

func bulb(pos: Vector3, energy := 0.8, rng := 5.0, col := Color(1, 0.72, 0.42), flicker := false) -> void:
	cy(pos + Vector3(0, 0.08, 0), 0.004, 0.5, "day_dien", 0, 4)
	var b := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.05
	s.height = 0.12
	b.mesh = s
	b.material_override = color_mat(col, 0.4, 4.0)
	b.position = pos
	add_child(b)
	var l := OmniLight3D.new()
	if flicker:
		l.set_script(FLICKER)
		l.set("flicker_amount", 0.12)
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = true
	l.position = pos - Vector3(0, 0.12, 0)
	add_child(l)

func neon(pos: Vector3, yaw: float, energy := 1.0) -> void:
	var tube := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.018
	c.bottom_radius = 0.018
	c.height = 1.2
	c.radial_segments = 8
	tube.mesh = c
	var mt := color_mat(Color(0.85, 0.95, 0.92), 0.3, 2.5)
	tube.material_override = mt
	tube.position = pos
	tube.rotation = Vector3(0, yaw, PI * 0.5)
	tube.name = "NeonTube"
	add_child(tube)
	var bs := Basis(Vector3.UP, yaw)
	bxf(Transform3D(bs, pos + bs * Vector3(0, 0.03, -0.03)), Vector3(1.25, 0.05, 0.04), "inox")
	var l := OmniLight3D.new()
	l.set_script(NEON)
	l.light_color = Color(0.78, 0.92, 0.88)
	l.light_energy = energy
	l.omni_range = 6.5
	l.shadow_enabled = true
	l.position = pos + bs * Vector3(0, -0.1, 0.25)
	add_child(l)
	l.tube_path = l.get_path_to(tube)

## cầu thang: các bậc nhìn thấy + một dốc va chạm vô hình
func flight(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, mat_name := "da_mai") -> void:
	var n := int(round((y1 - y0) / 0.17))
	for i in n:
		var za := lerpf(z0, z1, float(i) / n)
		var zb := lerpf(z0, z1, float(i + 1) / n)
		var top := y0 + (y1 - y0) * (i + 1) / n
		bx(Vector3(x0, top - 0.17, minf(za, zb)), Vector3(x1, top, maxf(za, zb)), mat_name)
		bx(Vector3(x0, top - 0.02, minf(za, zb) - 0.005), Vector3(x1, top + 0.005, maxf(za, zb) + 0.005), "be_tong")
	# mặt dưới bản thang
	var a := Vector3((x0 + x1) * 0.5, y0, z0)
	var b := Vector3((x0 + x1) * 0.5, y1, z1)
	var d := b - a
	var ang := atan2(d.y, absf(d.z))
	var bs := Basis(Vector3.RIGHT, ang if d.z < 0 else -ang)
	col_only(Transform3D(bs, (a + b) * 0.5 + Vector3(0, -0.02, 0)), Vector3(x1 - x0, 0.06, d.length() + 0.3))
	bxf(Transform3D(bs, (a + b) * 0.5 + Vector3(0, -0.24, 0)), Vector3(x1 - x0, 0.12, d.length()), "be_tong")

func railing(a: Vector3, b: Vector3, h := 0.9) -> void:
	var d := b - a
	var n := int(d.length() / 0.12)
	for i in n + 1:
		var p := a + d * (float(i) / maxf(n, 1))
		bx(p + Vector3(-0.01, 0, -0.01), p + Vector3(0.01, h, 0.01), "sat")
	var mid := (a + b) * 0.5 + Vector3(0, h, 0)
	var yaw := atan2(d.x, d.z)
	var pitch := atan2(d.y, Vector2(d.x, d.z).length())
	var bs := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)
	bxf(Transform3D(bs, mid), Vector3(0.05, 0.05, d.length()), "sat")
	col_only(Transform3D(bs, mid - Vector3(0, h * 0.5, 0)), Vector3(0.06, h, d.length()))

## khung chuồng cọp sắt nhô ra ngoài cửa sổ (dir: hướng nhô ra)
func cage(center: Vector3, w: float, h: float, depth: float, dir: float) -> void:
	var z0 := center.z
	var z1 := center.z + dir * depth
	var x0 := center.x - w * 0.5
	var x1 := center.x + w * 0.5
	var y0 := center.y
	var y1 := center.y + h
	bx(Vector3(x0, y0 - 0.05, minf(z0, z1)), Vector3(x1, y0, maxf(z0, z1)), "ri")
	bx(Vector3(x0, y1, minf(z0, z1)), Vector3(x1, y1 + 0.04, maxf(z0, z1)), "ri")
	var n := int(w / 0.13)
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		bx(Vector3(x - 0.01, y0, z1 - 0.01), Vector3(x + 0.01, y1, z1 + 0.01), "ri")
	for k in int(depth / 0.13) + 1:
		var z := lerpf(z0, z1, float(k) / int(depth / 0.13))
		for x in [x0, x1]:
			bx(Vector3(x - 0.01, y0, z - 0.01), Vector3(x + 0.01, y1, z + 0.01), "ri")
	for yy in [y0 + h * 0.33, y0 + h * 0.66]:
		bx(Vector3(x0, yy, z1 - 0.015), Vector3(x1, yy + 0.02, z1 + 0.015), "ri")

func plastic_chair(p: Vector3, yaw: float, mat_name := "nhua_do") -> void:
	var bs := Basis(Vector3.UP, yaw)
	bxf(Transform3D(bs, p + bs * Vector3(0, 0.44, 0)), Vector3(0.42, 0.04, 0.42), mat_name, 2)
	bxf(Transform3D(bs * Basis(Vector3.RIGHT, -0.15), p + bs * Vector3(0, 0.68, -0.2)), Vector3(0.42, 0.45, 0.03), mat_name)
	for sx: float in [-0.18, 0.18]:
		for sz: float in [-0.18, 0.18]:
			bxf(Transform3D(bs, p + bs * Vector3(sx, 0.22, sz)), Vector3(0.04, 0.44, 0.04), mat_name)

func bicycle(p: Vector3, yaw: float) -> void:
	var bs := Basis(Vector3.UP, yaw)
	for k: float in [-0.55, 0.55]:
		var t := TorusMesh.new()
		t.inner_radius = 0.3
		t.outer_radius = 0.34
		t.rings = 16
		t.ring_segments = 6
		add(t, Transform3D(bs * Basis(Vector3.FORWARD, PI * 0.5), p + bs * Vector3(k, 0.34, 0)), "toi")
	bxf(Transform3D(bs * Basis(Vector3.BACK, 0.35), p + bs * Vector3(0, 0.6, 0)), Vector3(1.0, 0.04, 0.04), "nhua_xanh")
	bxf(Transform3D(bs, p + bs * Vector3(-0.25, 0.55, 0)), Vector3(0.04, 0.45, 0.04), "nhua_xanh")
	bxf(Transform3D(bs, p + bs * Vector3(-0.3, 0.8, 0)), Vector3(0.22, 0.05, 0.1), "toi")
	bxf(Transform3D(bs, p + bs * Vector3(0.5, 0.95, 0)), Vector3(0.04, 0.04, 0.5), "inox")
	bxf(Transform3D(bs, p + bs * Vector3(0.48, 0.65, 0)), Vector3(0.04, 0.6, 0.04), "inox")

func laundry(a: Vector3, b: Vector3, seed_ := 1) -> void:
	var d := b - a
	var yaw := atan2(d.x, d.z)
	bxf(Transform3D(Basis(Vector3.UP, yaw), (a + b) * 0.5), Vector3(0.008, 0.008, d.length()), "day_dien")
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var t := 0.08
	while t < 0.92:
		var w := r.randf_range(0.3, 0.6)
		var h := r.randf_range(0.4, 0.8)
		var p := a + d * t
		var mat_name: String = ["vai1", "vai2", "vai3", "chan_hoa"][r.randi() % 4]
		bxf(Transform3D(Basis(Vector3.UP, yaw), p - Vector3(0, h * 0.5, 0)), Vector3(0.01, h, w), mat_name)
		t += (w + r.randf_range(0.1, 0.35)) / d.length()

func wires(a: Vector3, b: Vector3, count := 4, sag := 0.5) -> void:
	for k in count:
		var off := Vector3(0, k * 0.07, k * 0.05)
		var seg := 10
		for i in seg:
			var t0 := float(i) / seg
			var t1 := float(i + 1) / seg
			var p0 := a.lerp(b, t0) + off - Vector3(0, sin(t0 * PI) * (sag + k * 0.12), 0)
			var p1 := a.lerp(b, t1) + off - Vector3(0, sin(t1 * PI) * (sag + k * 0.12), 0)
			var d := p1 - p0
			var bs := Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
			bxf(Transform3D(bs, (p0 + p1) * 0.5), Vector3(0.012, 0.012, d.length()), "day_dien")

# ============================ sân ============================
func _courtyard() -> void:
	bx(Vector3(-20, -0.3, 0), Vector3(17, 0, 34), "nen_san", 1)
	# cột điện + bó dây chằng chịt vào nhà
	var pole := Vector3(4.5, 0, 6.5)
	bx(pole + Vector3(-0.15, 0, -0.15), pole + Vector3(0.15, 8.5, 0.15), "be_tong", 2)
	bx(pole + Vector3(-0.9, 7.6, -0.05), pole + Vector3(0.9, 7.7, 0.05), "be_tong")
	for zz: float in [0.5, 1.3]:
		wires(pole + Vector3(0, 7.7, 0), Vector3(-3.0 + zz * 4.0, 5.4, 1.5), 3, 0.6)
		wires(pole + Vector3(0, 7.5, 0), Vector3(8.0 + zz, 8.2, 1.5), 3, 0.5)
	wires(pole + Vector3(0, 7.7, 0), pole + Vector3(14, 7.4, 6), 4, 0.8)
	cy(pole + Vector3(0.3, 6.6, 0.0), 0.18, 0.45, "inox", 0, 10)   # hộp công tơ / biến áp nhỏ
	# đèn đường vàng
	prop("street_lamp_02", Vector3(9.5, 0, 9.0), -150.0, 1.0)
	var sl := OmniLight3D.new()
	sl.light_color = Color(1.0, 0.62, 0.3)
	sl.light_energy = 1.4
	sl.omni_range = 11.0
	sl.shadow_enabled = true
	sl.position = Vector3(9.0, 4.3, 8.4)
	add_child(sl)
	# bể nước, ghế nhựa, xe đạp
	bx(Vector3(-11.5, 0, 2.2), Vector3(-9.5, 0.9, 3.6), "be_tong", 2)
	bx(Vector3(-11.35, 0.7, 2.35), Vector3(-9.65, 0.75, 3.45), "kinh")
	plastic_chair(Vector3(-4.8, 0, 7.2), 0.7)
	plastic_chair(Vector3(-5.6, 0, 6.4), 2.4, "nhua_xanh")
	bicycle(Vector3(2.6, 0, 2.3), 0.15)
	bicycle(Vector3(-3.0, 0, 2.2), -0.1)
	# biển tên nhà
	label("NHÀ C4", Vector3(-6.0, 7.55, CW + 0.02), 0.0, 110, Color(0.75, 0.15, 0.1), 0)
	label("KHU TẬP THỂ — XÂY NĂM 1976", Vector3(-6.0, 7.2, CW + 0.02), 0.0, 36, Color(0.25, 0.22, 0.2))

# ============================ vỏ dãy nhà ============================
func _shell() -> void:
	var top := FH * 4.0
	# tường đầu hồi, tường sau
	bx(Vector3(-BL - 0.3, 0, BD), Vector3(-BL, top, CW), "tuong_cu", 1)
	bx(Vector3(BL, 0, BD), Vector3(BL + 0.3, top, CW), "tuong_cu", 1)
	bx(Vector3(-BL, 0, BD - 0.3), Vector3(BL, top, BD), "tuong_cu", 1)
	# mái bằng + bồn nước inox, ăng-ten
	bx(Vector3(-BL - 0.4, top, BD - 0.4), Vector3(BL + 0.4, top + 0.25, CW + 0.3), "be_tong", 1)
	bx(Vector3(-BL - 0.4, top + 0.25, CW + 0.15), Vector3(BL + 0.4, top + 0.9, CW + 0.3), "tuong_cu")
	for x: float in [-8.0, -1.0, 7.0]:
		var p := Vector3(x, top + 0.25, -3.0)
		bx(p + Vector3(-0.5, 0, -0.5), p + Vector3(0.5, 0.6, 0.5), "sat")
		var tank := CylinderMesh.new()
		tank.top_radius = 0.55
		tank.bottom_radius = 0.55
		tank.height = 1.6
		tank.radial_segments = 14
		add(tank, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), p + Vector3(0, 1.2, 0)), "inox")
	for x: float in [-4.0, 3.0]:
		bx(Vector3(x - 0.02, top + 0.25, -1.0), Vector3(x + 0.02, top + 3.0, -0.96), "inox")
		bx(Vector3(x - 0.6, top + 2.6, -1.0), Vector3(x + 0.6, top + 2.63, -0.96), "inox")
		bx(Vector3(x - 0.4, top + 2.2, -1.0), Vector3(x + 0.4, top + 2.23, -0.96), "inox")
	# cột hành lang chạy suốt các tầng
	var x := -BL
	while x <= BL + 0.01:
		bx(Vector3(x - 0.15, 0, CW - 0.15), Vector3(x + 0.15, top, CW + 0.15), "tuong_cu", 1)
		x += 4.0

# ============================ tầng trệt: ki-ốt, cửa cuốn ============================
func _ground_shops() -> void:
	# mặt tường tầng 1 (z = 0) trừ lối vào cầu thang x -1.6..1.6
	for seg in [[-BL, -1.6], [1.6, BL]]:
		bx(Vector3(seg[0], 0, -0.25), Vector3(seg[1], FH, 0), "tuong_cu", 1)
		bx(Vector3(seg[0], 0, -0.01), Vector3(seg[1], 0.9, 0.02), "son_tuong")
	var shops := [[-10.5, -7.0, "TẠP HOÁ BÀ TƯ"], [-6.0, -2.6, "CẮT TÓC"], [2.6, 6.0, "SỬA XE ĐẠP"], [7.0, 10.6, ""]]
	for s in shops:
		var x0: float = s[0]
		var x1: float = s[1]
		bx(Vector3(x0, 0.0, 0.0), Vector3(x1, 2.5, 0.06), "cua_cuon", 1)
		bx(Vector3(x0 - 0.05, 2.5, 0.0), Vector3(x1 + 0.05, 2.75, 0.22), "inox")
		if s[2] != "":
			bx(Vector3(x0, 2.8, 0.02), Vector3(x1, 3.25, 0.08), "nhua_xanh" if x0 < 0 else "nhua_do")
			label(s[2], Vector3((x0 + x1) * 0.5, 3.03, 0.09), 0.0, 60, Color(1, 0.95, 0.85))
	# giấy dán quảng cáo, bảng thông báo cạnh cầu thang
	label("KHOAN CẮT BÊ TÔNG\nTHÔNG TẮC CỐNG\n09xx.xxx.xxx", Vector3(-2.1, 1.6, 0.02), 0.0, 22, Color(0.1, 0.1, 0.4))
	bx(Vector3(2.0, 1.2, 0.0), Vector3(3.0, 2.0, 0.03), "go_toi")
	bx(Vector3(2.05, 1.25, 0.03), Vector3(2.95, 1.95, 0.035), "vai2")
	label("THÔNG BÁO\nCắt nước từ 22h\nngày 23/11.\nBan quản lý C4", Vector3(2.5, 1.6, 0.04), 0.0, 16, Color(0.15, 0.1, 0.1))
	label("C4 — CẦU THANG", Vector3(0, 2.75, 0.02), 0.0, 40, Color(0.2, 0.2, 0.2))
	bulb(Vector3(0, 2.6, 0.7), 0.6, 5.0, Color(1, 0.72, 0.42), true)

# ============================ cầu thang ============================
func _stair() -> void:
	var z0 := -0.4
	var zl := -4.6
	# tường lồng cầu thang
	bx(Vector3(-1.9, 0, BD), Vector3(-1.6, FH * 2, 0), "tuong_cu", 1)
	bx(Vector3(1.6, 0, -6.2), Vector3(2.0, FH, 0), "tuong_cu", 1)
	bx(Vector3(-1.6, 0, -6.2), Vector3(1.6, FH * 2, -5.9), "tuong_cu", 1)
	for side: float in [-1.0, 1.0]:
		bx(Vector3(-1.6 if side < 0 else 1.55, 0, -5.9), Vector3(-1.55 if side < 0 else 1.6, 1.0, 0), "son_tuong")
	# ô thoáng hoa gió trên tường cuối
	for i in 4:
		for j in 2:
			bx(Vector3(-0.8 + i * 0.4, 3.7 + j * 0.4, -5.95), Vector3(-0.5 + i * 0.4, 4.0 + j * 0.4, -5.9), "toi")
	flight(-1.55, -0.03, z0, zl, 0.0, 1.5)
	bx(Vector3(-1.55, 1.35, -5.9), Vector3(1.55, 1.5, zl), "da_mai", 1)        # chiếu nghỉ
	flight(0.03, 1.55, zl, z0, 1.5, 3.0)
	bx(Vector3(0.0, 0, zl), Vector3(1.55, 1.48, z0), "tuong_cu", 1)             # gầm thang
	bx(Vector3(0.0, 2.8, z0), Vector3(1.6, 3.0, 0.0), "da_mai", 1)              # đầu thang tầng 2
	# lan can sắt sơn xanh + tay vịn gỗ
	railing(Vector3(-0.03, 0.15, z0), Vector3(-0.03, 1.65, zl))
	railing(Vector3(-0.03, 1.65, zl), Vector3(-0.03, 3.15, z0))
	railing(Vector3(-1.55, 3.0, 0.0), Vector3(-0.03, 3.0, 0.0))
	# trần lồng thang
	bx(Vector3(-1.6, FH * 2 - 0.15, -6.0), Vector3(1.6, FH * 2, 0), "be_tong", 1)
	bulb(Vector3(0.0, 2.6, -5.3), 0.45, 4.5, Color(1, 0.7, 0.4), true)
	# dép, xe đạp trẻ con dưới gầm thang
	bx(Vector3(-1.4, 0, -0.35), Vector3(-1.15, 0.03, -0.25), "nhua_xanh")
	label("Cấm đổ rác\ncầu thang!", Vector3(-1.59, 1.7, -2.6), PI * 0.5, 26, Color(0.5, 0.1, 0.1))

# ============================ hành lang tầng 2 ============================
func _corridor() -> void:
	var y := FH
	bx(Vector3(-BL, y - 0.2, 0), Vector3(BL, y, CW), "be_tong", 1)
	bx(Vector3(-BL, y, 0.0), Vector3(BL, y + 0.01, CW - 0.1), "da_mai")
	# lan can xây + hoa sắt
	bx(Vector3(-BL, y, CW - 0.12), Vector3(BL, y + 0.55, CW), "tuong_cu", 1)
	bx(Vector3(-BL, y + 0.55, CW - 0.14), Vector3(BL, y + 0.6, CW + 0.02), "be_tong")
	var x := -BL
	while x < BL:
		bx(Vector3(x, y + 0.6, CW - 0.07), Vector3(x + 0.02, y + 1.05, CW - 0.05), "sat")
		x += 0.15
	bx(Vector3(-BL, y + 1.05, CW - 0.09), Vector3(BL, y + 1.09, CW - 0.03), "sat")
	col_only(Transform3D(Basis(), Vector3(0, y + 0.9, CW - 0.06)), Vector3(2 * BL, 0.5, 0.1))
	# mặt tường tầng 2 (z = 0) có cửa căn hộ 203/204/205, chừa lối từ thang (x 0..1.6)
	var holes := [[-BL, -0.0], [1.6, 3.0], [3.9, 5.6], [7.0, BL]]
	bx(Vector3(-BL, y, -0.25), Vector3(0.0, y + FH, 0), "tuong_cu", 1)
	bx(Vector3(1.6, y, -0.25), Vector3(3.0, y + FH, 0), "tuong_cu", 1)
	bx(Vector3(3.0, y + 2.2, -0.25), Vector3(3.9, y + FH, 0), "tuong_cu", 1)
	bx(Vector3(3.9, y, -0.25), Vector3(5.6, y + FH, 0), "tuong_cu", 1)
	bx(Vector3(5.6, y, -0.25), Vector3(7.0, y + 1.0, 0), "tuong_cu", 1)
	bx(Vector3(5.6, y + 2.2, -0.25), Vector3(7.0, y + FH, 0), "tuong_cu", 1)
	bx(Vector3(7.0, y, -0.25), Vector3(BL, y + FH, 0), "tuong_cu", 1)
	bx(Vector3(1.6, y + 2.3, -0.25), Vector3(1.6 + 0.001, y + FH, 0), "tuong_cu")
	bx(Vector3(0.0, y + 2.3, -0.25), Vector3(1.6, y + FH, 0), "tuong_cu", 1)
	bx(Vector3(-BL, y, -0.01), Vector3(BL, y + 1.0, 0.012), "son_tuong")
	# cửa sổ 204 ra hành lang: song sắt + cánh chớp gỗ xanh mở
	for i in 9:
		var bxp := 5.65 + i * 0.16
		bx(Vector3(bxp, y + 1.0, -0.15), Vector3(bxp + 0.02, y + 2.2, -0.13), "sat")
	for sg: float in [0, 1]:
		var hx := 5.6 if sg == 0 else 7.0
		var dir := -1.0 if sg == 0 else 1.0
		bx(Vector3(minf(hx, hx + dir * 0.7), y + 1.0, 0.0), Vector3(maxf(hx, hx + dir * 0.7), y + 2.2, 0.04), "go_xanh")
		for k in 8:
			bx(Vector3(minf(hx, hx + dir * 0.7) + 0.05, y + 1.1 + k * 0.13, 0.04), Vector3(maxf(hx, hx + dir * 0.7) - 0.05, y + 1.15 + k * 0.13, 0.07), "go_xanh")
	# cửa 203, 205 đóng, có cửa xếp sắt; 204 mở hé
	_door_flat(-6.2, y, "203", true)
	_door_flat(9.0, y, "205", false)
	var dl := y
	bx(Vector3(3.0, dl, -0.2), Vector3(3.06, dl + 2.2, -0.05), "go_toi")
	bxf(Transform3D(Basis(Vector3.UP, -1.1), Vector3(3.0, dl + 1.1, -0.2) + Basis(Vector3.UP, -1.1) * Vector3(0.43, 0, 0)), Vector3(0.86, 2.15, 0.05), "go_xanh", 2)
	label("204", Vector3(3.45, dl + 2.4, 0.01), 0.0, 44, Color(0.9, 0.9, 0.85))
	bx(Vector3(3.2, dl + 2.28, 0.0), Vector3(3.7, dl + 2.52, 0.008), "nhua_xanh")
	# đồ đạc trên hành lang
	bicycle(Vector3(-3.0, y, 0.8), 0.0)
	for k in 3:
		cy(Vector3(-9.5 + k * 0.55, y, 1.2), 0.17, 0.3, "be_tong", 2, 10, 0.21)
		sph(Vector3(-9.5 + k * 0.55, y + 0.45, 1.2), 0.25, "leaf", 0.9)
	bx(Vector3(7.3, y, -0.45), Vector3(8.2, y + 0.4, -0.2), "go_toi")    # kệ dép
	for k in 4:
		bx(Vector3(7.35 + k * 0.2, y + 0.4, 0.05), Vector3(7.5 + k * 0.2, y + 0.43, 0.32), "nhua_do" if k % 2 else "nhua_xanh")
	laundry(Vector3(-11.8, y + 2.5, 1.2), Vector3(-4.0, y + 2.45, 1.2), 3)
	prop("plastic_crate_02", Vector3(-7.5, y, 0.35), 10.0, 0.9)
	prop("plastic_crate_02", Vector3(-7.5, y + 0.3, 0.35), 35.0, 0.9)
	prop("wooden_broom", Vector3(2.2, y, 0.1), 0.0, 1.0, false)
	prop("trashbag", Vector3(-5.6, y, 0.4), 0.0, 0.8)
	prop("potted_plant_04", Vector3(10.5, y, 1.1), 0.0, 0.8)
	prop("SchoolChair_01", Vector3(-1.0, y, 0.9), 70.0, 1.0)
	laundry(Vector3(4.0, y + 2.5, 1.25), Vector3(11.8, y + 2.5, 1.25), 7)
	# công tơ điện + dây
	for k in 3:
		bx(Vector3(0.4 + k * 0.32, y + 2.0, 0.0), Vector3(0.66 + k * 0.32, y + 2.35, 0.12), "inox")
	wires(Vector3(0.0, y + 2.55, 0.05), Vector3(-BL, y + 2.6, 0.05), 3, 0.1)
	wires(Vector3(1.6, y + 2.55, 0.05), Vector3(BL, y + 2.6, 0.05), 3, 0.08)
	bulb(Vector3(-5.0, y + 2.7, 0.8), 0.55, 6.0)
	bulb(Vector3(6.3, y + 2.7, 0.8), 0.6, 6.0, Color(1, 0.72, 0.42), true)
	# trần hành lang = sàn tầng 3
	bx(Vector3(-BL, y + FH - 0.2, -0.25), Vector3(BL, y + FH, CW), "be_tong", 1)

func _door_flat(cx: float, y: float, num: String, gate: bool) -> void:
	bx(Vector3(cx - 0.5, y, -0.02), Vector3(cx + 0.5, y + 2.2, 0.03), "go_xanh", 1)
	bx(Vector3(cx - 0.55, y + 2.2, -0.02), Vector3(cx + 0.55, y + 2.28, 0.05), "go_toi")
	sph(Vector3(cx + 0.38, y + 1.05, 0.05), 0.03, "inox")
	label(num, Vector3(cx, y + 2.4, 0.01), 0.0, 44, Color(0.85, 0.85, 0.8))
	if gate:
		for i in 9:
			var xx := cx - 0.5 + i * 0.125
			bx(Vector3(xx - 0.012, y, 0.12), Vector3(xx + 0.012, y + 2.2, 0.14), "ri")
		for yy in [y + 0.1, y + 1.1, y + 2.1]:
			bx(Vector3(cx - 0.52, yy, 0.11), Vector3(cx + 0.52, yy + 0.04, 0.15), "ri")
		bx(Vector3(cx + 0.2, y + 1.0, 0.15), Vector3(cx + 0.3, y + 1.1, 0.19), "inox")   # ổ khoá

# ============================ căn hộ 204 ============================
const AX0 := 2.0
const AX1 := 8.0
const AZK := -5.6        # vách ngăn bếp

func _apartment() -> void:
	var y := FH
	bx(Vector3(AX0, y - 0.2, BD), Vector3(AX1, y, -0.25), "be_tong", 1)
	bx(Vector3(AX0, y, BD), Vector3(AX1, y + 0.01, -0.25), "gach_hoa")
	bx(Vector3(AX1, y, BD), Vector3(AX1 + 0.3, y + FH, -0.25), "tuong_cu", 1)
	bx(Vector3(AX0 - 0.4, y, -6.2), Vector3(AX0, y + FH, BD), "tuong_cu", 1)
	# sơn chân tường xanh
	for seg in [[Vector3(AX0, y, -0.27), Vector3(AX1, y + 1.2, -0.25)], [Vector3(AX0, y, BD), Vector3(AX0 + 0.012, y + 1.2, -0.25)],
			[Vector3(AX1 - 0.012, y, BD), Vector3(AX1, y + 1.2, -0.25)]]:
		bx(seg[0], seg[1], "son_tuong")
	bx(Vector3(AX0, y + 1.2, -0.27), Vector3(AX1, y + 1.23, -0.255), "go_toi")
	# vách ngăn bếp, cửa thông có rèm hạt
	bx(Vector3(AX0, y, AZK - 0.12), Vector3(2.7, y + FH, AZK), "tuong_cu", 1)
	bx(Vector3(3.5, y, AZK - 0.12), Vector3(AX1, y + FH, AZK), "tuong_cu", 1)
	bx(Vector3(2.7, y + 2.2, AZK - 0.12), Vector3(3.5, y + FH, AZK), "tuong_cu", 1)
	bx(Vector3(3.5, y, AZK - 0.001), Vector3(AX1, y + 1.2, AZK + 0.012), "son_tuong")
	for k in 12:
		var xs := 2.73 + k * 0.065
		bx(Vector3(xs, y + 0.6, AZK - 0.06), Vector3(xs + 0.012, y + 2.2, AZK - 0.05), "vai3" if k % 3 else "vai2")
	# trần + quạt trần + đèn tuýp
	bx(Vector3(AX0, y + FH - 0.2, BD), Vector3(AX1, y + FH, -0.25), "be_tong", 1)
	var fan := Node3D.new()
	fan.set_script(SPIN)
	fan.position = Vector3(5.0, y + FH - 0.2, -2.8)
	add_child(fan)
	var fm := prop("ceiling_fan", Vector3.ZERO, 0.0, 1.0, false, false)
	remove_child(fm)
	fan.add_child(fm)
	var fab := AABB()
	for mi in fm.find_children("*", "MeshInstance3D", true, false):
		fab = fab.merge((mi as MeshInstance3D).get_aabb())
	fm.position.y = -fab.end.y
	neon(Vector3(5.0, y + 2.3, AZK + 0.05), 0.0, 1.1)
	# giường gỗ, chiếu, chăn hoa, màn
	var g := Vector3(AX0 + 1.0, y, -4.3)
	bx(g + Vector3(-0.85, 0, -0.95), g + Vector3(0.85, 0.45, 1.05), "go_toi", 2)
	bx(g + Vector3(-0.8, 0.45, -0.9), g + Vector3(0.8, 0.46, 1.0), "chieu")
	bx(g + Vector3(-0.75, 0.46, 0.0), g + Vector3(0.75, 0.56, 0.95), "chan_hoa")
	bx(g + Vector3(-0.55, 0.46, -0.85), g + Vector3(0.55, 0.58, -0.55), "pillow")
	bx(g + Vector3(-0.88, 0.45, -1.0), g + Vector3(0.88, 1.0, -0.94), "go_toi")
	for sx: float in [-0.85, 0.85]:
		for sz: float in [-0.95, 1.05]:
			bx(g + Vector3(sx - 0.01, 0.45, sz - 0.01), g + Vector3(sx + 0.01, 2.1, sz + 0.01), "day_dien")
	bx(g + Vector3(-0.85, 2.08, -0.95), g + Vector3(0.85, 2.1, 1.05), "net")
	bx(g + Vector3(0.84, 0.6, -0.95), g + Vector3(0.85, 2.08, 1.05), "net")
	bx(g + Vector3(-0.85, 0.6, 1.04), g + Vector3(0.85, 2.08, 1.05), "net")
	# tủ gỗ, ti vi đen trắng, bàn học, ghế nhựa
	prop("painted_wooden_cabinet", Vector3(AX1 - 0.35, y, -4.6), -90.0, 0.95)
	var tv := Vector3(AX1 - 0.45, y, -2.4)
	bx(tv + Vector3(-0.3, 0, -0.55), tv + Vector3(0.3, 0.75, 0.55), "go_toi", 2)
	prop("television_02", tv + Vector3(0, 0.75, 0), -90.0, 1.0, false)
	prop("cassette_player", tv + Vector3(0.05, 0.75, -0.42), -90.0, 1.0, false)
	bx(Vector3(4.0, y + 0.74, -1.05), Vector3(5.2, y + 0.79, -0.45), "go_toi", 2)
	for sx: float in [4.05, 5.15]:
		for sz: float in [-1.0, -0.5]:
			bx(Vector3(sx - 0.025, y, sz - 0.025), Vector3(sx + 0.025, y + 0.74, sz + 0.025), "go_toi")
	bx(Vector3(4.05, y + 0.6, -1.0), Vector3(5.15, y + 0.74, -0.98), "go_toi")
	plastic_chair(Vector3(4.6, y, -1.35), PI)
	prop("vintage_oil_lamp", Vector3(4.2, y + 0.79, -0.7), 0.0, 0.6, false)
	for k in 5:
		bx(Vector3(4.85 + k * 0.05, y + 0.79, -0.8), Vector3(4.89 + k * 0.05, y + 1.05, -0.6), ["vai1", "vai3", "vai2", "nhua_xanh", "vai3"][k])
	# trang thờ treo tường
	var tt := Vector3(AX1 - 0.01, y + 1.9, -1.0)
	bx(tt + Vector3(-0.35, 0, -0.45), tt + Vector3(0, 0.05, 0.45), "son")
	bx(tt + Vector3(-0.35, -0.2, -0.42), tt + Vector3(-0.3, 0.0, 0.42), "son")
	cy(tt + Vector3(-0.17, 0.05, 0.0), 0.07, 0.1, "porcelain", 0, 12, 0.08)
	for k in 3:
		bx(tt + Vector3(-0.18, 0.15, -0.02 + k * 0.02), tt + Vector3(-0.175, 0.4, -0.015 + k * 0.02), "pillow")
	board("anh_tho", tt + Vector3(-0.02, 0.36, 0.28), -PI * 0.5, 0.2, 0.26)
	candle(tt + Vector3(-0.17, 0.05, -0.3), true, 0.35, 3.0)
	# lịch, đồng hồ, phích nước
	board("lich", Vector3(AX0 + 0.013, y + 1.8, -2.0), PI * 0.5, 0.26, 0.36)
	prop("wall_clock", Vector3(AX0 + 0.03, y + 2.3, -1.2), 90.0, 1.0, false, false)
	prop("alarm_clock_01", Vector3(4.3, y + 0.79, -0.9), 20.0, 1.0, false)
	prop("binder_notebook", Vector3(4.6, y + 0.79, -0.75), 80.0, 1.0, false)
	prop("vintage_electric_kettle", Vector3(AX1 - 0.4, y + 0.75, -1.9), 0.0, 1.0, false)
	prop("plastic_monobloc_chair_01", Vector3(3.4, y, -1.6), 130.0, 1.0)
	prop("wooden_stool_01", Vector3(6.6, y, -3.4), 0.0, 1.0)
	prop("plastic_crate_01", Vector3(AX0 + 0.35, y, -1.0), 0.0, 0.9)
	prop("vintage_suitcase", Vector3(AX0 + 0.5, y + 2.0, -4.3), 90.0, 0.9, false)
	bx(Vector3(AX0, y + 1.98, -5.4), Vector3(AX0 + 0.45, y + 2.02, -3.2), "go_toi")

	cy(Vector3(5.3, y + 0.79, -0.7), 0.06, 0.34, "nhua_do", 0, 12, 0.055)
	cy(Vector3(5.3, y + 1.13, -0.7), 0.035, 0.06, "inox", 0, 10)
	_dust(Vector3(5.0, y + 1.5, -2.8), Vector3(5.0, 2.4, 4.5))

func _kitchen() -> void:
	var y := FH
	# tường hậu có cửa sổ + chuồng cọp nhô ra sau
	var wz := BD
	bx(Vector3(AX0, y, wz - 0.01), Vector3(AX1, y + 1.0, wz + 0.01), "tuong_cu")
	bx(Vector3(4.2, y + 1.0, wz - 0.3), Vector3(5.6, y + 2.3, wz), "toi")   # khoảng tối ngoài cửa sổ (che bằng backdrop)
	cage(Vector3(4.9, y + 0.95, wz - 0.3), 1.6, 1.5, 0.6, -1.0)
	for k in 6:
		bx(Vector3(4.25 + k * 0.24, y + 1.0, wz + 0.02), Vector3(4.27 + k * 0.24, y + 2.3, wz + 0.04), "sat")
	# bàn bếp xây, bếp dầu, nồi, chạn bát
	bx(Vector3(AX0, y, BD), Vector3(AX0 + 0.6, y + 0.8, AZK - 0.15), "be_tong", 2)
	bx(Vector3(AX0, y + 0.8, BD), Vector3(AX0 + 0.62, y + 0.84, AZK - 0.15), "da_mai")
	cy(Vector3(AX0 + 0.3, y + 0.84, -7.6), 0.15, 0.22, "sat", 0, 10, 0.12)
	prop("pot_enamel_01", Vector3(AX0 + 0.3, y + 1.06, -7.6), 0.0, 1.0, false)
	prop("wooden_cutting_board", Vector3(AX0 + 0.3, y + 0.84, -6.8), 90.0, 1.0, false)
	prop("wooden_bucket_01", Vector3(6.8, y, -8.5), 0.0, 1.0)
	prop("small_lpg_tank", Vector3(AX0 + 0.3, y, -6.2), 0.0, 0.9)
	prop("jug_01", Vector3(AX0 + 0.3, y + 0.84, -8.2), 0.0, 1.0, false)
	prop("painted_wooden_shelves", Vector3(5.5, y, -8.6), 0.0, 0.9)
	prop("plastic_broom", Vector3(AX1 - 0.15, y, -5.9), 0.0, 1.0, false)
	prop("dustpan", Vector3(AX1 - 0.4, y, -5.95), 0.0, 1.0, false)
	prop("plastic_jerrycan", Vector3(6.0, y, -8.5), 30.0, 0.9)
	cy(Vector3(7.4, y, -8.4), 0.26, 0.5, "nhua_xanh", 2, 14, 0.3)
	bx(Vector3(AX1 - 0.5, y, -7.2), Vector3(AX1, y + 1.6, -6.2), "go_toi", 2)          # chạn bát
	for k in 3:
		bx(Vector3(AX1 - 0.52, y + 0.5 + k * 0.4, -7.15), Vector3(AX1 - 0.5, y + 0.52 + k * 0.4, -6.25), "inox")
	bulb(Vector3(4.0, y + 2.5, -7.3), 0.4, 4.0, Color(1, 0.7, 0.4), true)
	bx(Vector3(AX0, y + FH - 0.2, BD), Vector3(AX1, y + FH, AZK), "be_tong", 1)

# ============================ tầng 3, 4 (chỉ mặt ngoài) ============================
func _upper_floors() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for f: float in [2, 3]:
		var y := FH * f
		bx(Vector3(-BL, y - 0.2, 0), Vector3(BL, y, CW), "be_tong", 1)
		bx(Vector3(-BL, y, CW - 0.12), Vector3(BL, y + 0.55, CW), "tuong_cu")
		var x := -BL
		while x < BL:
			bx(Vector3(x, y + 0.6, CW - 0.07), Vector3(x + 0.02, y + 1.05, CW - 0.05), "sat")
			x += 0.15
		bx(Vector3(-BL, y + 1.05, CW - 0.09), Vector3(BL, y + 1.09, CW - 0.03), "sat")
		bx(Vector3(-BL, y, -0.25), Vector3(BL, y + FH, 0), "tuong_cu", 1)
		var cx := -10.0
		while cx < BL - 1.0:
			_door_flat(cx, y, "%d%02d" % [f + 1, int((cx + 12.0) / 4.0) + 1], r.randf() < 0.3)
			var lit := r.randf() < 0.4
			var wx := cx + 1.8
			bx(Vector3(wx - 0.6, y + 1.0, -0.02), Vector3(wx + 0.6, y + 2.1, 0.01), "toi")
			if lit:
				var w := MeshInstance3D.new()
				var q := QuadMesh.new()
				q.size = Vector2(1.1, 1.0)
				w.mesh = q
				w.material_override = color_mat(Color(1.0, 0.75, 0.45) if r.randf() < 0.6 else Color(0.7, 0.85, 0.9), 0.5, 1.4)
				w.position = Vector3(wx, y + 1.55, 0.015)
				add_child(w)
			for i in 8:
				bx(Vector3(wx - 0.55 + i * 0.15, y + 1.0, 0.02), Vector3(wx - 0.53 + i * 0.15, y + 2.1, 0.04), "sat")
			cx += 4.0
		laundry(Vector3(-BL + 0.2, y + 2.5, 1.2), Vector3(BL - 0.2, y + 2.5, 1.2), 11 + f)
		if f == 3:
			# chuồng cọp cơi nới ra phía sân ở tầng 4
			cage(Vector3(-8.0, y + 0.0, CW), 3.0, 2.6, 0.9, 1.0)
			cage(Vector3(6.0, y + 0.0, CW), 3.0, 2.6, 0.9, 1.0)
	# tầng 1 bên trong hành lang: trần = sàn tầng 2 ở phía ngoài đã có
	bulb(Vector3(-5.0, 2.6, 0.8), 0.4, 5.0)

# ============================ nhà đối diện (nhìn qua cửa sổ sau) ============================
func _backdrop() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for blk in [[-22.0, 22.0, -22.0], [-30.0, -14.0, 24.0]]:
		var x0: float = blk[0]
		var x1: float = blk[1]
		var z: float = blk[2]
		var face := 1.0 if z < 0 else -1.0
		bx(Vector3(x0, 0, z - 3.0 if z < 0 else z), Vector3(x1, 15.0, z if z < 0 else z + 3.0), "tuong_cu")
		var yy := 1.2
		while yy < 14.0:
			var xx := x0 + 1.5
			while xx < x1 - 1.0:
				var lit := r.randf() < 0.25
				var w := MeshInstance3D.new()
				var q := QuadMesh.new()
				q.size = Vector2(1.0, 1.0)
				w.mesh = q
				w.material_override = color_mat(Color(1.0, 0.72, 0.42), 0.5, 1.5) if lit else m("toi")
				w.position = Vector3(xx, yy, z + face * 0.02)
				w.rotation.y = 0.0 if face > 0 else PI
				add_child(w)
				xx += 2.2
			yy += 3.0
