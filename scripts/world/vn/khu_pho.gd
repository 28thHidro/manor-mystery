extends "res://scripts/world/vn/tapthe.gd"
## Khu phố quanh nhà C4: dãy C3 đối diện, phố nhà ống phía đông, lán xe + ki-ốt phía tây,
## quán trà đá, xe máy, cột điện, cây bàng, đường chân trời thành phố ban đêm.

const STREET_X := 17.0     # mép trong của phố phía đông
const C3_Z := 24.0         # mặt hành lang dãy C3 (quay về phía sân)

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
	_ground_extra()
	_block_c3()
	_east_street()
	_west_side()
	_courtyard_life()
	_skyline()
	_commit_meshes()
	for c in get_children():
		_stylize_tree(c)

func m(name: String) -> Material:
	if _mats.has(name):
		return _mats[name]
	var tints := {"tuong_vang": Color(1.05, 0.95, 0.7), "tuong_hong": Color(1.0, 0.78, 0.74), "tuong_xanh": Color(0.78, 0.95, 0.92),
		"tuong_trang": Color(1.05, 1.05, 1.02), "tuong_xam": Color(0.75, 0.75, 0.74)}
	var simple := {"dem_xa": 6.0, "duong": 3.0, "ton": 1.6}
	if tints.has(name) or simple.has(name):
		var mt := StandardMaterial3D.new()
		mt.uv1_triplanar = true
		mt.uv1_world_triplanar = true
		mt.uv1_triplanar_sharpness = 8.0
		mt.roughness = 0.9
		mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if tints.has(name):
			mt.albedo_texture = load(VT % "tuong_cu")
			mt.albedo_color = tints[name]
			mt.uv1_scale = Vector3(1.0 / 2.5, 1.0 / 3.0, 1.0 / 2.5)
		else:
			mt.albedo_texture = load(VT % name)
			var s: float = 1.0 / simple[name]
			mt.uv1_scale = Vector3(s, s, s)
			if name == "dem_xa":
				mt.uv1_scale = Vector3(1.0 / 16.0, 1.0 / 24.0, 1.0 / 16.0)
				mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mt.albedo_color = Color(0.55, 0.55, 0.6)
			if name == "duong":
				mt.roughness = 0.55
		BUILDER.stylize(mt)
		_mats[name] = mt
		return mt
	if name == "leaf2":
		var l2 := StandardMaterial3D.new()
		l2.albedo_color = Color(0.32, 0.36, 0.14)
		l2.roughness = 0.9
		BUILDER.stylize(l2)
		_mats[name] = l2
		return l2
	if name == "vung_nuoc":
		var w := StandardMaterial3D.new()
		w.albedo_color = Color(0.05, 0.06, 0.08)
		w.roughness = 0.05
		w.metallic = 0.4
		_mats[name] = w
		return w
	return super.m(name)

# ============================ tiện ích thêm ============================
func motorbike(p: Vector3, yaw: float, col := "nhua_do") -> void:
	var bs := Basis(Vector3.UP, yaw)
	for k: float in [-0.62, 0.6]:
		var t := TorusMesh.new()
		t.inner_radius = 0.2
		t.outer_radius = 0.29
		t.rings = 14
		t.ring_segments = 6
		add(t, Transform3D(bs * Basis(Vector3.FORWARD, PI * 0.5), p + bs * Vector3(0, 0.29, k)), "toi")
		bxf(Transform3D(bs, p + bs * Vector3(0, 0.29, k)), Vector3(0.05, 0.08, 0.1), "inox")
	bxf(Transform3D(bs, p + bs * Vector3(0, 0.5, -0.05)), Vector3(0.22, 0.28, 0.75), col, 2)        # thân
	bxf(Transform3D(bs, p + bs * Vector3(0, 0.72, -0.25)), Vector3(0.26, 0.08, 0.62), "toi")         # yên
	bxf(Transform3D(bs * Basis(Vector3.RIGHT, 0.35), p + bs * Vector3(0, 0.75, 0.42)), Vector3(0.2, 0.5, 0.12), col)  # yếm
	bxf(Transform3D(bs, p + bs * Vector3(0, 1.0, 0.52)), Vector3(0.62, 0.04, 0.04), "inox")          # ghi đông
	bxf(Transform3D(bs, p + bs * Vector3(0, 0.97, 0.6)), Vector3(0.14, 0.1, 0.06), "porcelain")      # đèn pha
	bxf(Transform3D(bs, p + bs * Vector3(0, 0.62, -0.78)), Vector3(0.24, 0.06, 0.22), "sat")         # baga
	bxf(Transform3D(bs, p + bs * Vector3(0.12, 0.3, -0.35)), Vector3(0.05, 0.06, 0.5), "inox")       # ống xả

func tree_bang(p: Vector3, h := 4.0, seed_ := 1) -> void:
	# cây bàng: thân to, cành xoè ngang thành từng tầng, tán là nhiều cụm lá lộn xộn
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	cy(p, 0.34, h * 0.5, "go_toi", 2, 9, 0.27)
	cy(p + Vector3(0, h * 0.5, 0), 0.27, h * 0.5, "go_toi", 0, 8, 0.12)
	for i in 3:
		var y := h * (0.52 + 0.2 * i)
		var rad := (3.0 - i * 0.7) * (0.85 + 0.3 * r.randf())
		var arms := 5 - i
		for k in arms:
			var a := k * TAU / arms + r.randf() * 0.7 + i * 1.3
			var d := Vector3(cos(a), 0, sin(a))
			var tip := p + Vector3(0, y + 0.3, 0) + d * rad
			var mid := (p + Vector3(0, y, 0) + tip) * 0.5
			var bs := Basis.looking_at((tip - p - Vector3(0, y, 0)).normalized(), Vector3.UP)
			bxf(Transform3D(bs, mid), Vector3(0.1, 0.1, rad), "go_toi")
			for c in 4:
				var cp := p + Vector3(0, y, 0) + d * rad * (0.35 + 0.22 * c) + Vector3(r.randf_range(-0.5, 0.5), 0.35 + r.randf() * 0.3, r.randf_range(-0.5, 0.5))
				sph(cp, 0.55 + r.randf() * 0.45, "leaf" if r.randf() < 0.75 else "leaf2", 0.55)
	for c in 5:
		sph(p + Vector3(r.randf_range(-0.8, 0.8), h + 0.4 + r.randf() * 0.4, r.randf_range(-0.8, 0.8)), 0.8 + r.randf() * 0.4, "leaf", 0.6)

func pole(p: Vector3, h := 8.5) -> void:
	bx(p + Vector3(-0.14, 0, -0.14), p + Vector3(0.14, h, 0.14), "be_tong", 2)
	bx(p + Vector3(-0.8, h - 0.9, -0.05), p + Vector3(0.8, h - 0.8, 0.05), "be_tong")
	bx(p + Vector3(-0.6, h - 1.6, -0.05), p + Vector3(0.6, h - 1.52, 0.05), "be_tong")
	for k in 4:
		cy(p + Vector3(-0.6 + k * 0.4, h - 0.8, 0), 0.03, 0.08, "porcelain", 0, 6)
	# cuộn dây thừa quấn quanh cột
	for k in 3:
		var t := TorusMesh.new()
		t.inner_radius = 0.22 + k * 0.03
		t.outer_radius = 0.26 + k * 0.03
		t.rings = 12
		t.ring_segments = 4
		add(t, Transform3D(Basis(), p + Vector3(0, 4.6 + k * 0.18, 0)), "day_dien")
	# biển quảng cáo dán cột
	bx(p + Vector3(-0.15, 2.0, 0.14), p + Vector3(0.15, 2.6, 0.15), "vai2")

func sign_board(text: String, a: Vector3, b: Vector3, normal_yaw: float, mat_name := "nhua_xanh", txt_col := Color(1, 0.95, 0.8), lit := false) -> void:
	bx(a, b, mat_name)
	var c := (a + b) * 0.5
	var n := Basis(Vector3.UP, normal_yaw) * Vector3(0, 0, 1)
	var thick := absf((b - a).dot(n))
	label(text, c + n * (thick * 0.5 + 0.012), normal_yaw, 64, txt_col)
	if lit:
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.85, 0.6)
		l.light_energy = 0.5
		l.omni_range = 4.0
		l.position = c + n * 0.8 - Vector3(0, 0.5, 0)
		add_child(l)

func ac_unit(p: Vector3, yaw: float) -> void:
	prop("exterior_aircon_unit", p, yaw, 1.0, false, false)

func lit_window(c: Vector3, yaw: float, w: float, h: float, col: Color) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = color_mat(col, 0.5, 1.3)
	mi.position = c
	mi.rotation.y = yaw
	add_child(mi)

# ============================ tầng trệt C4: thêm đồ ============================
func _ground_extra() -> void:
	# cửa hàng tạp hoá mở nửa: kệ hàng, đèn tuýp, két, bao gạo
	bx(Vector3(7.0, 0, -4.0), Vector3(10.6, 3.0, -3.8), "tuong_cu", 1)
	bx(Vector3(7.0, 0, -4.0), Vector3(7.2, 3.0, 0), "tuong_cu", 1)
	bx(Vector3(10.4, 0, -4.0), Vector3(10.6, 3.0, 0), "tuong_cu", 1)
	bx(Vector3(7.2, 2.8, -3.8), Vector3(10.4, 3.0, 0), "be_tong", 1)
	bx(Vector3(7.0, 0.02, -3.8), Vector3(10.6, 0.03, 0), "gach_hoa")
	prop("steel_frame_shelves_01", Vector3(8.8, 0, -3.5), 0.0, 0.09)
	prop("painted_wooden_shelves", Vector3(7.5, 0, -2.0), 90.0, 1.0)
	for k in 6:
		prop("plastic_crate_01" if k % 2 else "cardboard_box_01", Vector3(9.8, 0.0 + (k / 3) * 0.32, -1.0 + (k % 3) * 0.45), 10.0 * k, 0.8)
	bx(Vector3(8.0, 0, -0.9), Vector3(9.4, 0.9, -0.4), "go_toi", 2)
	prop("cassette_player", Vector3(8.4, 0.9, -0.65), 180.0, 0.8, false)
	prop("bananas", Vector3(9.0, 0.9, -0.65), 30.0, 1.0, false)
	prop("plastic_thermos", Vector3(9.25, 0.9, -0.55), 0.0, 1.0, false)
	neon(Vector3(8.8, 2.7, -2.0), 0.0, 0.9)
	# nửa cửa cuốn kéo xuống
	bx(Vector3(7.2, 1.7, 0.0), Vector3(10.4, 2.5, 0.06), "cua_cuon")
	sign_board("TẠP HOÁ — GIẢI KHÁT", Vector3(7.0, 2.8, 0.02), Vector3(10.6, 3.25, 0.1), 0.0, "nhua_do", Color(1, 0.95, 0.75), true)
	# ki-ốt tầng 1 lấn ra hành lang: bàn sửa xe, lốp, vành
	prop("old_tyre", Vector3(3.3, 0, 0.6), 0.0, 1.0)
	prop("old_tyre", Vector3(3.3, 0.22, 0.6), 30.0, 1.0)
	prop("rusted_wheel_rim_01", Vector3(4.2, 0, 0.35), 0.0, 1.0)
	prop("metal_stool_01", Vector3(5.0, 0, 0.9), 0.0, 1.0)
	prop("hand_truck", Vector3(5.8, 0, 0.3), 60.0, 1.0)
	prop("plastic_jerrycan", Vector3(4.6, 0, 0.3), 0.0, 1.0)
	# bên trái: xe máy dựng dưới hành lang, thùng rác, chổi
	for k in 4:
		motorbike(Vector3(-10.5 + k * 1.0, 0, 0.75), deg_to_rad(15.0), ["nhua_do", "nhua_xanh", "toi", "inox"][k])
	prop("metal_trash_can", Vector3(-1.95, 0, 1.0), 0.0, 1.0)
	prop("trashbag", Vector3(-2.3, 0, 1.25), 20.0, 1.0)
	prop("wooden_broom", Vector3(-2.0, 0, 0.12), 0.0, 1.0, false)
	prop("power_box_01", Vector3(-1.2, 2.0, 0.02), 0.0, 1.0, false, false)
	# điều hoà gắn mặt sau C4, ống nước, máng thoát nước chạy dọc
	for i in 4:
		ac_unit(Vector3(-9.0 + i * 5.5, 4.0 + (i % 2) * 3.0, BD - 0.55), 180.0)
	for x: float in [-11.6, 11.6]:
		cy(Vector3(x, 0, CW + 0.35), 0.06, FH * 4, "nhua_xanh", 0, 8)

# ============================ dãy C3 đối diện ============================
func _block_c3() -> void:
	var zf := C3_Z            # mép ngoài hành lang
	var zw := zf + CW          # mặt tường căn hộ
	var x0 := -BL
	var x1 := BL
	var floors := 4
	var top := FH * floors
	bx(Vector3(x0, 0, zw), Vector3(x1, top, zw + 9.0), "tuong_cu", 1)
	bx(Vector3(x0 - 0.4, top, zf - 0.3), Vector3(x1 + 0.4, top + 0.25, zw + 9.3), "be_tong")
	bx(Vector3(x0 - 0.4, top + 0.25, zf - 0.3), Vector3(x1 + 0.4, top + 0.9, zf - 0.15), "tuong_cu")
	label("NHÀ C3", Vector3(4.0, FH * 2 + 0.55, zf - 0.03), PI, 110, Color(0.75, 0.15, 0.1))
	var r := RandomNumberGenerator.new()
	r.seed = 33
	var x := x0
	while x <= x1 + 0.01:
		bx(Vector3(x - 0.15, 0, zf - 0.15), Vector3(x + 0.15, top, zf + 0.15), "tuong_cu", 1)
		x += 4.0
	# tầng trệt: cửa cuốn, quán, biển
	var shops := ["CƠM BÌNH DÂN", "", "PHOTO — IN ẤN", "", "SỬA ĐIỆN TỬ", ""]
	for i in 6:
		var sx := x0 + 0.4 + i * 4.0
		if shops[i] != "":
			sign_board(shops[i], Vector3(sx, 2.7, zw - 0.1), Vector3(sx + 3.2, 3.15, zw - 0.02), PI,
				["nhua_xanh", "nhua_do", "vai3"][i % 3], Color(1, 0.95, 0.8), i == 0)
		if i == 0:
			lit_window(Vector3(sx + 1.6, 1.25, zw - 0.02), PI, 3.0, 2.3, Color(1.0, 0.8, 0.55))
			for k in 3:
				prop("plastic_monobloc_chair_01", Vector3(sx + 0.6 + k * 0.9, 0, zw - 1.0), 180.0 + k * 25.0, 1.0)
		else:
			bx(Vector3(sx, 0, zw - 0.06), Vector3(sx + 3.2, 2.5, zw), "cua_cuon", 1)
	# các tầng trên
	for f in range(1, floors):
		var y := FH * f
		bx(Vector3(x0, y - 0.2, zf), Vector3(x1, y, zw), "be_tong", 1)
		bx(Vector3(x0, y, zf), Vector3(x1, y + 0.55, zf + 0.12), "tuong_cu")
		var xb := x0
		while xb < x1:
			bx(Vector3(xb, y + 0.6, zf + 0.05), Vector3(xb + 0.02, y + 1.05, zf + 0.07), "sat")
			xb += 0.15
		bx(Vector3(x0, y + 1.05, zf + 0.03), Vector3(x1, y + 1.09, zf + 0.09), "sat")
		var cx := x0 + 1.5
		while cx < x1 - 1.0:
			bx(Vector3(cx - 0.5, y, zw - 0.03), Vector3(cx + 0.5, y + 2.2, zw), "go_xanh")
			label("%d%02d" % [f + 1, int((cx - x0) / 4.0) + 1], Vector3(cx, y + 2.4, zw - 0.01), PI, 40, Color(0.85, 0.85, 0.8))
			var wx := cx + 1.9
			if r.randf() < 0.45:
				lit_window(Vector3(wx, y + 1.55, zw - 0.02), PI, 1.1, 1.0, Color(1.0, 0.75, 0.45) if r.randf() < 0.7 else Color(0.65, 0.85, 0.95))
			else:
				bx(Vector3(wx - 0.55, y + 1.05, zw - 0.02), Vector3(wx + 0.55, y + 2.05, zw), "toi")
			for i in 8:
				bx(Vector3(wx - 0.55 + i * 0.15, y + 1.05, zw - 0.05), Vector3(wx - 0.53 + i * 0.15, y + 2.05, zw - 0.03), "sat")
			if r.randf() < 0.5:
				prop("potted_plant_02", Vector3(cx + 1.2, y, zf + 0.5), r.randf() * 360.0, 0.8)
			if r.randf() < 0.35:
				prop("plastic_crate_02", Vector3(cx - 1.0, y, zf + 0.8), r.randf() * 360.0, 0.9)
			cx += 4.0
		laundry(Vector3(x0 + 0.3, y + 2.5, zf + 0.6), Vector3(x1 - 0.3, y + 2.5, zf + 0.6), 50 + f)
		bulb(Vector3(-4.0 + f * 3.0, y + 2.7, zf + 0.8), 0.45, 6.0, Color(1, 0.72, 0.42), f == 2)
		if f >= 2:
			cage(Vector3(-6.0 + f * 4.0, y, zf), 3.2, 2.6, 0.9, -1.0)
	bx(Vector3(x0, FH * floors - 0.2, zf), Vector3(x1, FH * floors, zw), "be_tong")
	for xt: float in [-7.0, 2.0, 8.0]:
		var tank := CylinderMesh.new()
		tank.top_radius = 0.55
		tank.bottom_radius = 0.55
		tank.height = 1.6
		tank.radial_segments = 14
		add(tank, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(xt, top + 1.4, zw + 3.0)), "inox")
		bx(Vector3(xt - 0.5, top + 0.25, zw + 2.5), Vector3(xt + 0.5, top + 0.85, zw + 3.5), "sat")
	# dây điện nối hai dãy
	wires(Vector3(-8.0, 5.6, CW + 0.2), Vector3(-8.0, 5.8, zf - 0.2), 3, 0.9)
	wires(Vector3(8.0, 8.4, CW + 0.2), Vector3(7.0, 8.6, zf - 0.2), 4, 1.2)
	laundry(Vector3(-14.0, 2.4, 6.0), Vector3(-11.0, 2.4, 14.0), 77)

# ============================ phố nhà ống phía đông ============================
func _east_street() -> void:
	# vỉa hè + lòng đường
	bx(Vector3(BL + 0.3, -0.05, -14.0), Vector3(STREET_X, 0.12, 40.0), "nen_san", 1)
	bx(Vector3(STREET_X, -0.3, -14.0), Vector3(STREET_X + 7.0, -0.02, 40.0), "duong", 1)
	bx(Vector3(STREET_X - 0.15, -0.05, -14.0), Vector3(STREET_X, 0.15, 40.0), "stone", 1)
	for zz in range(-12, 40, 4):
		bx(Vector3(STREET_X + 3.4, -0.02, zz), Vector3(STREET_X + 3.6, -0.015, zz + 2.0), "porcelain")
	var fx := STREET_X + 7.0 + 2.2     # mặt tiền dãy nhà ống (quay về -x)
	bx(Vector3(STREET_X + 7.0, -0.05, -14.0), Vector3(fx, 0.12, 40.0), "nen_san", 1)
	var houses := [
		[4.0, 4, "tuong_vang", "PHỞ BÒ GIA TRUYỀN", "nhua_do"],
		[3.6, 3, "tuong_hong", "", ""],
		[4.2, 5, "tuong_xanh", "SỬA XE MÁY", "nhua_xanh"],
		[3.4, 4, "tuong_trang", "THUỐC TÂY", "nhua_xanh"],
		[4.0, 3, "tuong_xam", "", ""],
		[3.8, 5, "tuong_vang", "CẮT TÓC GỘI ĐẦU", "vai3"],
		[4.4, 4, "tuong_hong", "ĐIỆN TỬ — SỬA TI VI", "nhua_do"],
		[3.6, 3, "tuong_xanh", "", ""],
		[4.0, 4, "tuong_trang", "TRÀ ĐÁ — NƯỚC MÍA", "nhua_xanh"],
		[3.8, 5, "tuong_xam", "NHÀ CHO THUÊ", "vai2"],
		[4.2, 3, "tuong_vang", "", ""],
		[3.6, 4, "tuong_hong", "TẠP HOÁ", "nhua_do"],
		[4.0, 4, "tuong_xanh", "", ""],
	]
	var r := RandomNumberGenerator.new()
	r.seed = 21
	var z := -12.0
	for h in houses:
		_tube_house(fx, z, h[0], h[1], h[2], h[3], h[4], r)
		z += h[0]
	# cột điện dọc phố, dây chằng chịt
	var pz := -10.0
	var last := Vector3.ZERO
	while pz < 38.0:
		var pp := Vector3(STREET_X - 0.5, 0.12, pz)
		pole(pp)
		if last != Vector3.ZERO:
			wires(last + Vector3(0, 7.7, 0), pp + Vector3(0, 7.7, 0), 5, 0.7)
			wires(last + Vector3(0, 6.9, 0), pp + Vector3(0, 6.9, 0), 3, 0.5)
		wires(pp + Vector3(0, 7.5, 0), Vector3(fx + 0.1, 5.5 + fmod(pz, 2.0), pz + 1.2), 3, 0.6)
		last = pp
		pz += 12.0
	# đèn đường bên phố
	for zz: float in [0.0, 18.0, 34.0]:
		prop("street_lamp_01", Vector3(STREET_X - 0.4, 0.12, zz + 4.0), 90.0, 1.0)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.6, 0.28)
		l.light_energy = 1.3
		l.omni_range = 12.0
		l.position = Vector3(STREET_X + 1.0, 4.6, zz + 4.0)
		add_child(l)
	# xe máy dựng vỉa hè, xe ô tô phủ bạt
	for i in 7:
		motorbike(Vector3(fx - 0.9, 0.12, -9.0 + i * 5.3 + r.randf()), deg_to_rad(-70.0 + r.randf() * 30.0), ["nhua_do", "nhua_xanh", "toi", "inox"][i % 4])
	prop("covered_car", Vector3(STREET_X + 1.5, -0.02, 22.0), 0.0, 1.0)
	prop("water_manhole_cover", Vector3(STREET_X + 3.0, -0.02, 10.0), 0.0, 1.0, false)
	# vũng nước trên đường
	for p: Vector3 in [Vector3(STREET_X + 2.0, -0.01, 3.0), Vector3(STREET_X + 5.0, -0.01, 14.0), Vector3(STREET_X + 1.2, -0.01, 30.0)]:
		var q := CylinderMesh.new()
		q.top_radius = 1.0
		q.bottom_radius = 1.0
		q.height = 0.01
		add(q, Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.55)), p), "vung_nuoc")
	# hai đầu phố bị chặn bằng nhà quay ngang (để không thấy hở)
	for zz: float in [-14.0, 40.0]:
		bx(Vector3(STREET_X - 6.0, 0, zz - (1.0 if zz < 0 else 0.0) - 8.0 * (1.0 if zz < 0 else 0.0)), Vector3(fx + 12.0, 14.0, zz + (8.0 if zz > 0 else 0.0)), "dem_xa")

func _tube_house(fx: float, z0: float, w: float, floors: int, wall: String, sign_txt: String, sign_mat: String, r: RandomNumberGenerator) -> void:
	var z1 := z0 + w
	var hf := 3.2
	var top := hf * floors
	bx(Vector3(fx, 0, z0 + 0.02), Vector3(fx + 14.0, top, z1 - 0.02), wall, 1)
	# tầng trệt: cửa cuốn kéo lên, trong có ánh đèn
	var open := sign_txt != "" and r.randf() < 0.75
	if open:
		lit_window(Vector3(fx - 0.01, 1.4, (z0 + z1) * 0.5), -PI * 0.5, w - 0.6, 2.6, Color(1.0, 0.82, 0.6) if r.randf() < 0.6 else Color(0.8, 0.95, 0.95))
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.8, 0.55)
		l.light_energy = 0.6
		l.omni_range = 5.0
		l.position = Vector3(fx - 1.2, 2.2, (z0 + z1) * 0.5)
		add_child(l)
		for k in 2:
			prop("plastic_monobloc_chair_01" if k == 0 else "wooden_stool_01", Vector3(fx - 1.0 - k * 0.6, 0.12, z0 + 0.8 + k * 1.2), r.randf() * 360.0, 0.95)
	else:
		bx(Vector3(fx - 0.06, 0.12, z0 + 0.3), Vector3(fx, 2.8, z1 - 0.3), "cua_cuon", 1)
	bx(Vector3(fx - 0.1, 2.8, z0 + 0.2), Vector3(fx, 3.0, z1 - 0.2), "inox")
	if sign_txt != "":
		sign_board(sign_txt, Vector3(fx - 0.14, 3.05, z0 + 0.2), Vector3(fx - 0.04, 3.7, z1 - 0.2), -PI * 0.5, sign_mat, Color(1, 0.96, 0.82), false)
	# các tầng trên: ban công, cửa chớp, đèn
	for f in range(1, floors):
		var y := hf * f
		var depth := 0.9 if f < floors - 1 or r.randf() < 0.5 else 0.0
		if depth > 0.0:
			bx(Vector3(fx - depth, y - 0.15, z0 + 0.1), Vector3(fx, y, z1 - 0.1), "be_tong", 0)
			var bz := z0 + 0.15
			while bz < z1 - 0.15:
				bx(Vector3(fx - depth, y, bz), Vector3(fx - depth + 0.02, y + 1.0, bz + 0.02), "sat")
				bz += 0.14
			bx(Vector3(fx - depth - 0.02, y + 1.0, z0 + 0.1), Vector3(fx - depth + 0.04, y + 1.05, z1 - 0.1), "sat")
			if r.randf() < 0.6:
				prop("potted_plant_04" if r.randf() < 0.5 else "potted_plant_01", Vector3(fx - depth * 0.5, y, z0 + 0.5), r.randf() * 360.0, 0.7)
			if r.randf() < 0.5:
				laundry(Vector3(fx - depth + 0.1, y + 2.2, z0 + 0.2), Vector3(fx - depth + 0.1, y + 2.2, z1 - 0.2), int(z0 * 7.0) + f)
		# cửa đi ra ban công + cửa sổ
		var lit := r.randf() < 0.45
		var dz := (z0 + z1) * 0.5
		if lit:
			lit_window(Vector3(fx - 0.01, y + 1.25, dz), -PI * 0.5, minf(1.6, w - 1.2), 2.1, Color(1.0, 0.78, 0.5) if r.randf() < 0.7 else Color(0.6, 0.8, 1.0))
		else:
			bx(Vector3(fx - 0.02, y + 0.2, dz - 0.8), Vector3(fx, y + 2.3, dz + 0.8), "toi")
		for s: float in [-1.0, 1.0]:
			bx(Vector3(fx - 0.06, y + 0.2, dz + s * 0.8 - (0.0 if s > 0 else 0.55)), Vector3(fx - 0.02, y + 2.3, dz + s * 0.8 + (0.55 if s > 0 else 0.0)), "go_xanh")
		if r.randf() < 0.6:
			ac_unit(Vector3(fx - 0.35, y + 2.45, z0 + 0.7), -90.0)
	# mái: tum + bồn nước + lan can
	bx(Vector3(fx - 0.1, top, z0), Vector3(fx + 0.2, top + 0.8, z1), wall)
	if r.randf() < 0.7:
		var tz := z0 + w * 0.5
		var tank := CylinderMesh.new()
		tank.top_radius = 0.45
		tank.bottom_radius = 0.45
		tank.height = 1.3
		tank.radial_segments = 12
		add(tank, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(fx + 2.5, top + 0.8, tz)), "inox")
		bx(Vector3(fx + 2.0, top, tz - 0.6), Vector3(fx + 3.0, top + 0.35, tz + 0.6), "sat")
	if floors >= 4:
		bx(Vector3(fx + 4.0, top, z0 + 0.3), Vector3(fx + 7.0, top + 2.6, z1 - 0.3), wall)
	# quảng cáo sơn trên tường hông (phần cao hơn nhà bên)
	if floors >= 5:
		label("KHOAN CẮT BÊ TÔNG\n09xx.xxx.xxx", Vector3(fx + 1.8, top - 1.2, z0 + 0.01), PI, 70, Color(0.1, 0.1, 0.45))

# ============================ phía tây: lán xe, ki-ốt tôn ============================
func _west_side() -> void:
	var wx := -BL - 0.3
	# tường rào gạch + cổng
	bx(Vector3(-20.0, 0, 1.6), Vector3(-19.7, 2.2, 22.0), "gach_tuong", 1)
	# lán để xe mái tôn dựa tường đầu hồi C4
	for zz: float in [2.0, 7.5]:
		for xx: float in [-13.0, -18.8]:
			bx(Vector3(xx - 0.05, 0, zz - 0.05), Vector3(xx + 0.05, 2.6, zz + 0.05), "sat", 2)
	var bs := Basis(Vector3.FORWARD, -0.12)
	bxf(Transform3D(bs, Vector3(-15.9, 2.75, 4.75)), Vector3(6.6, 0.04, 6.4), "ton", 0)
	for k in 6:
		motorbike(Vector3(-17.8 + (k % 3) * 1.1, 0, 3.0 + (k / 3) * 3.0), deg_to_rad(80.0 + k * 7.0), ["toi", "nhua_do", "nhua_xanh"][k % 3])
	label("GỬI XE\n3.000đ / lượt", Vector3(-13.0, 1.7, 7.56), 0.0, 40, Color(0.9, 0.9, 0.85))
	bx(Vector3(-13.55, 1.3, 7.55), Vector3(-12.45, 2.1, 7.57), "nhua_xanh")
	prop("plastic_monobloc_chair_01", Vector3(-13.6, 0, 8.6), 200.0, 1.0)
	prop("alarm_clock_01", Vector3(-13.6, 0.45, 8.6), 0.0, 1.0, false)
	bulb(Vector3(-15.0, 2.5, 4.5), 0.5, 6.0, Color(1, 0.72, 0.42), true)
	# dãy ki-ốt tôn sát rào
	for i in 4:
		var z0 := 10.0 + i * 3.0
		bx(Vector3(-19.7, 0, z0 + 0.05), Vector3(-17.6, 2.4, z0 + 2.95), "ton", 1)
		bxf(Transform3D(Basis(Vector3.FORWARD, -0.15), Vector3(-18.5, 2.6, z0 + 1.5)), Vector3(2.8, 0.04, 3.1), "ton")
		if i == 1:
			lit_window(Vector3(-17.59, 1.2, z0 + 1.5), PI * 0.5, 2.4, 2.0, Color(0.95, 0.85, 0.65))
			sign_board("BÁNH MÌ", Vector3(-17.58, 2.0, z0 + 0.3), Vector3(-17.5, 2.35, z0 + 2.7), PI * 0.5, "nhua_do", Color(1, 0.95, 0.7), true)
		else:
			bx(Vector3(-17.62, 0.1, z0 + 0.3), Vector3(-17.56, 2.2, z0 + 2.7), "cua_cuon")
	# đống rác góc sân
	for k in 5:
		prop("trashbag", Vector3(-18.6 + k * 0.4, 0, 21.2 - (k % 2) * 0.4), k * 50.0, 0.9 + 0.1 * (k % 3))
	prop("cardboard_box_01", Vector3(-17.0, 0, 21.0), 25.0, 1.0)
	prop("metal_trash_can", Vector3(-16.2, 0, 21.3), 0.0, 1.0)
	wires(Vector3(wx, 6.0, 0.5), Vector3(-19.8, 4.0, 12.0), 3, 0.5)

# ============================ đời sống giữa sân ============================
func _courtyard_life() -> void:
	tree_bang(Vector3(-6.5, 0, 9.0), 4.8, 3)
	# cây bàng thứ hai + bồn cây
	tree_bang(Vector3(6.5, 0, 14.0), 4.4, 7)
	bx(Vector3(5.6, 0, 13.1), Vector3(7.4, 0.35, 14.9), "gach_tuong", 2)
	bx(Vector3(5.75, 0.33, 13.25), Vector3(7.25, 0.36, 14.75), "go_toi")
	# quán trà đá dưới gốc bàng
	var q := Vector3(-6.5, 0, 11.6)
	bx(q + Vector3(-0.45, 0.42, -0.3), q + Vector3(0.45, 0.46, 0.3), "go_toi", 2)
	for sx: float in [-0.4, 0.4]:
		for sz: float in [-0.25, 0.25]:
			bx(q + Vector3(sx - 0.02, 0, sz - 0.02), q + Vector3(sx + 0.02, 0.42, sz + 0.02), "go_toi")
	prop("plastic_thermos", q + Vector3(-0.25, 0.46, 0.1), 0.0, 1.0, false)
	prop("jug_01", q + Vector3(0.1, 0.46, -0.1), 0.0, 0.9, false)
	for k in 4:
		cy(q + Vector3(-0.2 + k * 0.12, 0.46, 0.15), 0.03, 0.08, "kinh", 0, 8, 0.035)
	prop("cigarette_pack", q + Vector3(0.3, 0.46, 0.15), 40.0, 1.0, false)
	var stools := [Vector3(-0.9, 0, 0.0), Vector3(0.9, 0, 0.1), Vector3(0.0, 0, 0.8), Vector3(-0.2, 0, -0.85), Vector3(1.2, 0, -0.8)]
	for i in stools.size():
		plastic_chair(q + stools[i] * 1.0, i * 1.3, "nhua_xanh" if i % 2 else "nhua_do")
	bx(q + Vector3(-0.6, 0, -1.6), q + Vector3(0.6, 0.75, -1.1), "nhua_xanh", 2)       # thùng đá
	cy(q + Vector3(0, 0.75, -1.35), 0.2, 0.12, "inox", 0, 10)
	# bàn cờ tướng, xe đạp trẻ con, chậu cây ven tường
	prop("folding_wooden_stool", Vector3(-1.5, 0, 9.0), 30.0, 1.0)
	prop("painted_wooden_stool", Vector3(-0.6, 0, 9.4), 0.0, 1.0)
	bx(Vector3(-1.4, 0.45, 8.6), Vector3(-0.8, 0.5, 9.2), "go_sang", 2)
	for k in 6:
		prop("potted_plant_0%d" % [1 if k % 3 == 0 else (2 if k % 3 == 1 else 4)], Vector3(-11.0 + k * 1.4, 0, 2.0), k * 60.0, 0.8)
	prop("plastic_crate_02", Vector3(10.5, 0, 2.3), 15.0, 1.0)
	prop("plastic_crate_02", Vector3(10.5, 0.3, 2.3), 40.0, 1.0)
	prop("small_lpg_tank", Vector3(11.2, 0, 2.4), 0.0, 1.0)
	prop("weed_plant_02", Vector3(-11.6, 0, 19.0), 0.0, 4.0, false)
	prop("weed_plant_02", Vector3(11.4, 0, 21.0), 90.0, 4.0, false)
	prop("shrub_01", Vector3(-9.0, 0, 21.4), 0.0, 1.0)
	# dây phơi giữa sân, vũng nước, lá bàng rụng
	laundry(Vector3(-2.0, 2.1, 17.0), Vector3(3.5, 2.0, 18.5), 91)
	for x: float in [-2.0, 3.5]:
		cy(Vector3(x, 0, 17.0 if x < 0 else 18.5), 0.04, 2.2, "sat", 2, 6)
	for p: Vector3 in [Vector3(1.5, 0.005, 6.0), Vector3(-3.5, 0.005, 15.0), Vector3(9.0, 0.005, 18.0)]:
		var c := CylinderMesh.new()
		c.top_radius = 0.55
		c.bottom_radius = 0.55
		c.height = 0.01
		add(c, Transform3D(Basis().scaled(Vector3(1.3, 1, 0.7)), p), "vung_nuoc")
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for k in 60:
		var a := r.randf() * TAU
		var d := r.randf() * 5.0
		var lp := Vector3(-6.5 + cos(a) * d, 0.006, 9.0 + sin(a) * d)
		if k % 3 == 0:
			lp = Vector3(6.5 + cos(a) * d, 0.006, 14.0 + sin(a) * d)
		bxf(Transform3D(Basis(Vector3.UP, r.randf() * TAU), lp), Vector3(0.14, 0.004, 0.22), "ri" if k % 2 else "orange")
	# cột điện giữa hai dãy (đã có 1 cột), thêm một cột phía tây
	pole(Vector3(-13.5, 0, 12.0))
	wires(Vector3(-13.5, 7.7, 12.0), Vector3(4.5, 7.7, 6.5), 4, 0.9)
	wires(Vector3(-13.5, 7.5, 12.0), Vector3(-13.0, 5.6, C3_Z - 0.2), 3, 0.6)

# ============================ đường chân trời ============================
func _skyline() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for i in 46:
		var a := i * TAU / 46.0 + r.randf() * 0.08
		var dist := 70.0 + r.randf() * 40.0
		var c := Vector3(cos(a) * dist, 0, 6.0 + sin(a) * dist)
		var w := 10.0 + r.randf() * 14.0
		var h := 8.0 + r.randf() * 26.0
		if r.randf() < 0.08:
			h = 45.0 + r.randf() * 20.0
		var bs := Basis(Vector3.UP, -a + PI * 0.5)
		bxf(Transform3D(bs, c + Vector3(0, h * 0.5, 0)), Vector3(w, h, 8.0), "dem_xa")
		if h > 40.0:
			var bl := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.4
			s.height = 0.8
			bl.mesh = s
			bl.material_override = color_mat(Color(1, 0.15, 0.1), 0.5, 3.0)
			bl.position = c + Vector3(0, h + 0.5, 0)
			add_child(bl)
	# lớp nhà thấp gần hơn bao quanh khu (che chân trời trống)
	for i in 30:
		var a := i * TAU / 30.0
		var dist := 42.0 + r.randf() * 10.0
		var c := Vector3(cos(a) * dist, 0, 6.0 + sin(a) * dist)
		var h := 6.0 + r.randf() * 10.0
		var bs := Basis(Vector3.UP, -a + PI * 0.5)
		bxf(Transform3D(bs, c + Vector3(0, h * 0.5, 0)), Vector3(9.0 + r.randf() * 6.0, h, 6.0), "dem_xa")
	# nền đất xa
	bx(Vector3(-140, -0.6, -134), Vector3(140, -0.31, 146), "duong")
