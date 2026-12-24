extends "res://scripts/world/vn/khu_pho.gd"
## Thị trấn Valmont (kiểu Anh/Pháp, 1953) — cảnh mẫu: quảng trường, nhà thờ có tháp chuông,
## các dãy nhà phố nhiều kiểu, quán trọ The Crooked Lantern vào được, phố tỏa ra, đồi + rừng phía xa.
## Hệ trục: x = đông, z = nam. Quảng trường x,z trong [-SQ, SQ].

const ACG := "res://assets/textures/acg/"
const SQ := 14.0

var _rng := RandomNumberGenerator.new()
## true: thị trấn ven biển miền Nam nước Pháp lúc hoàng hôn (vữa vàng, ngói đỏ, biển, nắng chiều)
@export var mediterranean := true
const SEA_X := 50.0       # mép kè cảng; phía đông là biển

func _ready() -> void:
	_rng.seed = 1953
	_wall_body = StaticBody3D.new()
	_wall_body.name = "TownCollision"
	add_child(_wall_body)
	_furn_body2 = StaticBody3D.new()
	_furn_body2.name = "FurnitureCollision"
	_furn_body2.collision_layer = 2
	_furn_body2.collision_mask = 0
	add_child(_furn_body2)
	_ground()
	_fountain()
	_church()
	_rows()
	_inn_interior()
	_square_props()
	_decor()
	_story_props()
	_outskirts()
	if mediterranean:
		_harbor()
		_climbers()
		_golden_hour.call_deferred()
	_side_dressing()
	_commit_meshes()
	if not OS.has_feature("web"):
		_high_quality.call_deferred()

## Bản app (iPhone / PC) dư sức hơn web: bật thêm bóng đổ, phản chiếu, mặt đá ướt, glow.
func _high_quality() -> void:
	for l in find_children("*", "OmniLight3D", true, false):
		var o := l as OmniLight3D
		if o.light_energy >= 0.9 and o.omni_range >= 6.0:
			o.shadow_enabled = true
			o.shadow_blur = 1.5
	for k in ["cobble", "cobble2"]:
		var mt := m(k) as StandardMaterial3D
		mt.roughness_texture = null
		mt.roughness = 0.42
		mt.metallic_specular = 0.6
	for c: Vector3 in [Vector3(0, 3, 0), Vector3(0, 3, 40)]:
		var rp := ReflectionProbe.new()
		rp.size = Vector3(30, 12, 30) if c.z == 0 else Vector3(8, 10, 50)
		rp.position = c
		rp.box_projection = true
		rp.update_mode = ReflectionProbe.UPDATE_ONCE
		rp.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		add_child(rp)
	var we := get_parent().find_child("WorldEnvironment", false, false) as WorldEnvironment
	if we and we.environment:
		we.environment.glow_enabled = true
		we.environment.glow_intensity = 0.7
		we.environment.glow_bloom = 0.05

# ============================ vật liệu ============================
func m(name: String) -> Material:
	if _mats.has(name):
		return _mats[name]
	var acg := {
		"cobble": ["PavingStones119", 0.45, Color(0.9, 0.88, 0.85)],
		"cobble2": ["PavingStones046", 0.5, Color(0.85, 0.85, 0.85)],
		"brick_red": ["Bricks097", 0.5, Color(0.95, 0.9, 0.88)],
		"brick_white": ["Bricks060", 0.5, Color(0.85, 0.83, 0.78)],
		"stone": ["Bricks066", 0.35, Color(0.78, 0.76, 0.72)],
		"church_stone": ["Bricks066", 0.3, Color(0.62, 0.6, 0.58)],
		"slate": ["RoofingTiles001", 0.7, Color(0.75, 0.78, 0.85)],
		"tile_roof": ["RoofingTiles001", 0.7, Color(1.3, 0.75, 0.55)],
		"plaster_cream": ["Plaster001", 0.4, Color(0.95, 0.9, 0.78)],
		"plaster_pink": ["Plaster001", 0.4, Color(0.95, 0.78, 0.74)],
		"plaster_blue": ["Plaster001", 0.4, Color(0.72, 0.82, 0.9)],
		"plaster_green": ["Plaster001", 0.4, Color(0.75, 0.86, 0.76)],
		"plaster_old": ["PaintedPlaster016", 0.4, Color(0.92, 0.9, 0.86)],
		"timber": ["Wood049", 0.8, Color(0.42, 0.3, 0.22)],
		"wood_floor": ["WoodFloor007", 0.5, Color(0.85, 0.75, 0.65)],
		"siding": ["WoodSiding011", 0.5, Color(0.8, 0.8, 0.8)],
		"grass": ["Grass004", 0.25, Color(0.55, 0.62, 0.5)],
		"plaster_ochre": ["PaintedPlaster018", 0.35, Color(1.0, 0.92, 0.78)],
		"plaster_peach": ["Plaster001", 0.4, Color(1.05, 0.82, 0.62)],
		"plaster_rose": ["Plaster001", 0.4, Color(1.0, 0.76, 0.66)],
		"plaster_sand": ["PaintedPlaster007", 0.3, Color(1.0, 0.95, 0.85)],
		"terracotta": ["RoofingTiles014A", 0.9, Color(1.1, 0.86, 0.75)],
		"stone_warm": ["Bricks066", 0.35, Color(0.95, 0.86, 0.72)],
		"gravel": ["Gravel023", 0.4, Color(0.8, 0.8, 0.8)],
	}
	if acg.has(name):
		var mt := StandardMaterial3D.new()
		var a: Array = acg[name]
		mt.albedo_texture = load(ACG + a[0] + "_color.jpg")
		mt.albedo_color = a[2]
		if ResourceLoader.exists(ACG + a[0] + "_normal.jpg"):
			mt.normal_enabled = true
			mt.normal_texture = load(ACG + a[0] + "_normal.jpg")
			mt.normal_scale = 0.8
		if ResourceLoader.exists(ACG + a[0] + "_rough.jpg"):
			mt.roughness_texture = load(ACG + a[0] + "_rough.jpg")
		mt.roughness = 1.0
		if name in ["terracotta", "slate", "tile_roof"]:
			mt.uv1_scale = Vector3(a[1], a[1], 1.0)
		else:
			mt.uv1_triplanar = true
			mt.uv1_world_triplanar = true
			mt.uv1_triplanar_sharpness = 8.0
			mt.uv1_scale = Vector3.ONE * a[1]
		mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_mats[name] = mt
		return mt
	if name in ["grime_top", "grime_base"]:
		var gm := StandardMaterial3D.new()
		gm.albedo_texture = load(VT % name)
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gm.roughness = 1.0
		gm.render_priority = 1
		gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_mats[name] = gm
		return gm
	if name in ["leafcard", "bougainvillea", "olive", "cypress"]:
		var lm := StandardMaterial3D.new()
		lm.albedo_texture = load(VT % name)
		lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		lm.alpha_scissor_threshold = 0.4
		lm.cull_mode = BaseMaterial3D.CULL_DISABLED
		lm.roughness = 0.85
		lm.backlight_enabled = true
		lm.backlight = Color(0.25, 0.35, 0.15)
		lm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_mats[name] = lm
		return lm
	var cols := {"paint_white": Color(0.88, 0.87, 0.82), "paint_green": Color(0.16, 0.32, 0.24), "paint_blue": Color(0.2, 0.3, 0.45),
		"paint_red": Color(0.48, 0.12, 0.1), "paint_black": Color(0.08, 0.08, 0.09), "paint_yellow": Color(0.7, 0.56, 0.2), "paint_teal": Color(0.18, 0.42, 0.42),
		"glass_dark": Color(0.08, 0.1, 0.13), "awning_r": Color(0.55, 0.12, 0.12), "awning_g": Color(0.15, 0.35, 0.25),
		"awning_b": Color(0.15, 0.22, 0.42), "flower_r": Color(0.8, 0.15, 0.18), "flower_y": Color(0.9, 0.75, 0.2),
		"hill": Color(0.1, 0.13, 0.12), "glass_green": Color(0.12, 0.3, 0.16), "glass_brown": Color(0.3, 0.16, 0.06),
		"glass_clear": Color(0.6, 0.66, 0.66), "rug_inner": Color(0.32, 0.16, 0.12), "phone_red": Color(0.62, 0.06, 0.05),
		"bus_paint": Color(0.18, 0.28, 0.24), "bus_cream": Color(0.85, 0.8, 0.66), "poster": Color(0.86, 0.82, 0.7), "pine": Color(0.07, 0.14, 0.1), "water_t": Color(0.08, 0.14, 0.18)}
	if cols.has(name):
		var c := StandardMaterial3D.new()
		c.albedo_color = cols[name]
		c.roughness = 0.6 if name.begins_with("paint") else 0.85
		if name.begins_with("glass_") and name != "glass_dark":
			c.roughness = 0.15
			c.metallic = 0.2
		if name == "glass_dark":
			c.roughness = 0.08
			c.metallic = 0.5
		if name == "water_t":
			c.roughness = 0.05
			c.metallic = 0.3
		_mats[name] = c
		return c
	return super.m(name)

# ============================ khung toạ độ cục bộ cho từng ngôi nhà ============================
var T := Transform3D()

## hộp theo toạ độ cục bộ (x dọc mặt tiền, y lên, z âm = vào trong nhà)
func lb(mn: Vector3, mx: Vector3, mat_name: String, solid := 0) -> void:
	var size := (mx - mn).abs()
	if size.x < 0.001 or size.y < 0.001 or size.z < 0.001:
		return
	bxf(Transform3D(T.basis, T * ((mn + mx) * 0.5)), size, mat_name, solid)

func lprism(pts: PackedVector2Array, x0: float, x1: float, mat_name: String, cap_mat := "") -> void:
	var tmp := SurfaceTool.new()
	tmp.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cap := tmp
	if cap_mat != "":
		cap = SurfaceTool.new()
		cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	var verts := func(x: float, p: Vector2) -> Vector3:
		return T * Vector3(x, p.y, p.x)
	for i in range(1, n - 1):
		for t in [[0, i, i + 1, x1, 1.0], [0, i + 1, i, x0, -1.0]]:
			for k in [t[0], t[1], t[2]]:
				cap.set_normal(T.basis * Vector3(t[4], 0, 0))
				cap.set_uv(pts[k])
				cap.add_vertex(verts.call(t[3], pts[k]))
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var e := b - a
		var nn := T.basis * Vector3(0, -e.x, e.y).normalized()
		var q := [verts.call(x0, a), verts.call(x1, a), verts.call(x1, b), verts.call(x0, b)]
		var el := e.length()
		var uvs := [Vector2(x0, 0.0), Vector2(x1, 0.0), Vector2(x1, el), Vector2(x0, el)]
		for idx in [0, 2, 1, 0, 3, 2]:
			tmp.set_normal(nn)
			tmp.set_uv(uvs[idx])
			tmp.add_vertex(q[idx])
	tmp.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = tmp.commit()
	var mt := m(mat_name)
	if mt is BaseMaterial3D:
		mt = (mt as BaseMaterial3D).duplicate()
		(mt as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mt
	add_child(mi)
	if cap_mat != "":
		# đầu hồi: dùng lưới gộp chung theo vật liệu tường (vân tam phẳng tự khớp)
		if not _st.has(cap_mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_st[cap_mat] = st
		cap.generate_tangents()
		_st[cap_mat].append_from(cap.commit(), 0, Transform3D())

func lprop(id: String, local: Vector3, yaw_deg := 0.0, scale := 1.0, solid := true, ground := true) -> Node3D:
	var yaw0 := T.basis.get_euler().y
	return prop(id, T * local, yaw_deg + rad_to_deg(yaw0), scale, solid, ground)

func llabel(text: String, local: Vector3, size := 64, col := Color(0.95, 0.88, 0.6)) -> void:
	var yaw0 := T.basis.get_euler().y
	label(text, T * local, yaw0, size, col)

func llight(local: Vector3, col: Color, energy: float, rng: float, shadow := false) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = shadow
	l.position = T * local
	add_child(l)

var _glow_mats := {}
func lwindow_glow(local: Vector3, w: float, h: float, col: Color, tex := "") -> void:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	if tex == "":
		tex = "room_%d" % (_rng.randi() % (4 if col.r > col.b else 6))
	if not _glow_mats.has(tex):
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.albedo_texture = load(VT % tex)
		gm.albedo_color = Color(0.9, 0.9, 0.9)
		_glow_mats[tex] = gm
	mi.material_override = _glow_mats[tex]
	mi.transform = T * Transform3D(Basis(), local)
	add_child(mi)

# ============================ nền ============================
func _ground() -> void:
	bx(Vector3(-SQ, -0.3, -SQ), Vector3(SQ, 0, SQ), "cobble", 1)
	# viền đá quanh quảng trường
	for s: float in [-1.0, 1.0]:
		bx(Vector3(-SQ, 0, s * SQ - 0.15), Vector3(SQ, 0.03, s * SQ + 0.15), "stone")
		bx(Vector3(s * SQ - 0.15, 0, -SQ), Vector3(s * SQ + 0.15, 0.03, SQ), "stone")
	# phố toả ra: nam, đông, tây
	bx(Vector3(-3.5, -0.3, SQ), Vector3(3.5, 0, 70.0), "cobble2", 1)
	bx(Vector3(SQ, -0.3, -3.0), Vector3(SEA_X if mediterranean else 70.0, 0, 3.0), "cobble2", 1)
	# đất cỏ ngoài cùng
	bx(Vector3(-160, -0.6, -160), Vector3(SEA_X if mediterranean else 160.0, -0.25, 160), "grass", 1)

func _fountain() -> void:
	var c := Vector3(0, 0, 2.0)
	var sh := ShaderMaterial.new()
	sh.shader = load("res://scripts/world/manor/water.gdshader")
	cy(c, 2.75, 0.42, "stone", 2, 28)
	var rim := TorusMesh.new()
	rim.inner_radius = 2.5
	rim.outer_radius = 2.82
	rim.rings = 32
	rim.ring_segments = 8
	add(rim, Transform3D(Basis().scaled(Vector3(1, 0.6, 1)), c + Vector3(0, 0.5, 0)), "stone")
	_water_disc(c + Vector3(0, 0.47, 0), 2.55, sh)
	cy(c + Vector3(0, 0.42, 0), 0.32, 1.35, "stone", 0, 12, 0.2)
	cy(c + Vector3(0, 1.72, 0), 0.25, 0.08, "stone", 0, 14, 1.1)
	var rim2 := TorusMesh.new()
	rim2.inner_radius = 0.98
	rim2.outer_radius = 1.12
	rim2.rings = 24
	rim2.ring_segments = 6
	add(rim2, Transform3D(Basis().scaled(Vector3(1, 0.6, 1)), c + Vector3(0, 1.84, 0)), "stone")
	_water_disc(c + Vector3(0, 1.82, 0), 1.02, sh)
	cy(c + Vector3(0, 1.8, 0), 0.12, 0.75, "stone", 0, 10, 0.07)
	prop("horse_statue_01", c + Vector3(0, 2.55, 0), 30.0, 0.55, false)
	# tia nước rơi từ bát trên xuống bồn dưới
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_radius = 1.05
	p.emission_ring_inner_radius = 1.0
	p.emission_ring_height = 0.02
	p.emission_ring_axis = Vector3.UP
	p.direction = Vector3(0, -1, 0)
	p.spread = 4.0
	p.gravity = Vector3(0, -4.0, 0)
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.4
	var qm := QuadMesh.new()
	qm.size = Vector2(0.02, 0.12)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(0.7, 0.85, 0.95, 0.35)
	qm.material = mt
	p.mesh = qm
	p.position = c + Vector3(0, 1.83, 0)
	add_child(p)

func _water_disc(pos: Vector3, r: float, sh: Material) -> void:
	var w := CylinderMesh.new()
	w.top_radius = r
	w.bottom_radius = r
	w.height = 0.02
	w.radial_segments = 32
	var wm := MeshInstance3D.new()
	wm.mesh = w
	wm.material_override = sh
	wm.position = pos
	add_child(wm)

# ============================ nhà thờ ============================
func _church() -> void:
	var zf := -SQ - 2.5          # mặt tiền gian giữa
	var zb := zf - 26.0
	var hw := 7.0
	var wall_h := 10.0
	# bậc thềm
	for i in 4:
		bx(Vector3(-5.0 - i * 0.4, 0, zf + 0.5 + (3 - i) * 0.0), Vector3(5.0 + i * 0.4, 0.18 * (4 - i), zf + 0.6 + (i + 1) * 0.45), "stone", 1)
	bx(Vector3(-hw, 0, zb), Vector3(hw, wall_h, zf), "church_stone", 1)
	# trụ ốp tường dọc thân
	var z := zf - 2.0
	while z > zb + 1.0:
		for s: float in [-1.0, 1.0]:
			bx(Vector3(s * hw - 0.4 if s > 0 else -hw - 0.6, 0, z - 0.4), Vector3(hw + 0.6 if s > 0 else -hw + 0.4, wall_h - 1.0, z + 0.4), "church_stone", 1)
			# cửa sổ kính màu nhọn
			var wz := z - 2.2
			var x := s * (hw + 0.02)
			var glow := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(1.4, 4.0)
			glow.mesh = q
			glow.material_override = color_mat([Color(0.45, 0.2, 0.16), Color(0.2, 0.24, 0.45), Color(0.42, 0.34, 0.16)][int(absf(z)) % 3], 0.5, 0.6)
			glow.position = Vector3(x, 5.2, wz)
			glow.rotation.y = s * PI * 0.5
			add_child(glow)
		z -= 4.4
	# mái dốc bằng đá đen
	var pts := PackedVector2Array([Vector2(-hw - 0.6, wall_h), Vector2(hw + 0.6, wall_h), Vector2(0, wall_h + 7.0)])
	T = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0, 0))
	lprism(PackedVector2Array([Vector2(-hw - 0.7, wall_h - 0.2), Vector2(hw + 0.7, wall_h - 0.2), Vector2(0, wall_h + 7.2)]), -zf, -zb + 0.5, "slate")
	T = Transform3D()
	# đầu hồi mặt tiền
	T = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0, 0))
	lprism(PackedVector2Array([Vector2(-hw, wall_h - 0.1), Vector2(hw, wall_h - 0.1), Vector2(0, wall_h + 6.8)]), -zf - 0.2, -zf + 0.3, "church_stone")
	T = Transform3D()
	# cửa sổ hoa hồng
	var rose := MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = 1.6
	rc.bottom_radius = 1.6
	rc.height = 0.05
	rc.radial_segments = 24
	rose.mesh = rc
	rose.material_override = color_mat(Color(0.35, 0.18, 0.3), 0.5, 0.5)
	rose.position = Vector3(3.8, 7.5, zf + 0.25)
	rose.rotation.x = PI * 0.5
	add_child(rose)
	cy(Vector3(3.8, 7.5, zf + 0.22), 1.75, 0.1, "church_stone", 0, 24)
	for k in 8:
		var rb := Basis(Vector3.BACK, k * PI / 8.0)
		bxf(Transform3D(rb, Vector3(3.8, 7.5, zf + 0.3)), Vector3(0.08, 3.2, 0.04), "church_stone")
	var hub := Basis(Vector3.RIGHT, PI * 0.5)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.6
	ring.outer_radius = 0.72
	ring.rings = 20
	ring.ring_segments = 6
	add(ring, Transform3D(hub, Vector3(3.8, 7.5, zf + 0.3)), "church_stone")
	# tháp chuông ở góc trái mặt tiền
	var tx0 := -hw - 1.0
	var tx1 := -hw + 4.2
	var tz0 := zf - 3.0
	var tz1 := zf + 1.2
	var th := 22.0
	bx(Vector3(tx0, 0, tz0), Vector3(tx1, th, tz1), "church_stone", 1)
	for k in 3:
		bx(Vector3(tx0 - 0.25, 6.0 + k * 6.0, tz0 - 0.25), Vector3(tx1 + 0.25, 6.4 + k * 6.0, tz1 + 0.25), "stone")
	# ô cửa gác chuông (tối) + mặt đồng hồ dừng lúc 11:47
	for side in [[Vector3(tx0 + 0.6, 17.5, tz1 + 0.01), Vector3(tx1 - 0.6, 20.5, tz1 + 0.02)]]:
		bx(side[0], side[1], "toi")
	var clock := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 1.1
	cc.bottom_radius = 1.1
	cc.height = 0.06
	cc.radial_segments = 28
	clock.mesh = cc
	clock.material_override = color_mat(Color(0.92, 0.86, 0.7), 0.5, 0.6)
	var cpos := Vector3((tx0 + tx1) * 0.5, 14.5, tz1 + 0.05)
	clock.position = cpos
	clock.rotation.x = PI * 0.5
	add_child(clock)
	cy(cpos - Vector3(0, 0, 0.03), 1.25, 0.06, "paint_black", 0, 28)
	# kim giờ chỉ ~11h47, kim phút chỉ 47 phút
	var hour_a := -((11.0 + 47.0 / 60.0) / 12.0) * TAU
	var min_a := -(47.0 / 60.0) * TAU
	for hand in [[hour_a, 0.55, 0.07], [min_a, 0.9, 0.05]]:
		var hb := Basis(Vector3.BACK, hand[0])
		bxf(Transform3D(hb, cpos + Vector3(0, 0, 0.06) + hb * Vector3(0, hand[1] * 0.5, 0)), Vector3(hand[2], hand[1], 0.02), "paint_black")
	# chóp nhọn
	var sp := CylinderMesh.new()
	sp.top_radius = 0.02
	sp.bottom_radius = 3.0
	sp.height = 11.0
	sp.radial_segments = 4
	add(sp, Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3((tx0 + tx1) * 0.5, th + 5.5, (tz0 + tz1) * 0.5)), "slate")
	for cx: float in [tx0, tx1]:
		for cz: float in [tz0, tz1]:
			var cp := CylinderMesh.new()
			cp.top_radius = 0.01
			cp.bottom_radius = 0.35
			cp.height = 2.2
			cp.radial_segments = 4
			add(cp, Transform3D(Basis(), Vector3(cx, th + 1.1, cz)), "slate")
	cy(Vector3((tx0 + tx1) * 0.5, th + 11.0, (tz0 + tz1) * 0.5), 0.05, 1.4, "paint_black", 0, 4)
	bx(Vector3((tx0 + tx1) * 0.5 - 0.4, th + 11.9, (tz0 + tz1) * 0.5 - 0.04), Vector3((tx0 + tx1) * 0.5 + 0.4, th + 12.0, (tz0 + tz1) * 0.5 + 0.04), "paint_black")
	# cửa chính + đèn cửa
	prop("large_castle_door", Vector3(3.8, 0.0, zf + 0.15), 0.0, 1.0, true)
	bx(Vector3(2.2, 0, zf), Vector3(5.4, 4.8, zf + 0.12), "toi")
	for s: float in [2.0, 5.6]:
		prop("Lantern_01", Vector3(s, 3.0, zf + 0.4), 0.0, 1.0, false, false)
	var dl := OmniLight3D.new()
	dl.light_color = Color(1, 0.75, 0.45)
	dl.light_energy = 1.2
	dl.omni_range = 9.0
	dl.shadow_enabled = true
	dl.position = Vector3(3.8, 3.4, zf + 1.5)
	add_child(dl)
	# nghĩa trang nhỏ cạnh nhà thờ (bia đá)
	for i in 10:
		var gx := hw + 2.5 + (i % 5) * 1.4
		var gz := zf - 4.0 - (i / 5) * 2.2
		var tilt := Basis(Vector3.FORWARD, _rng.randf_range(-0.12, 0.12))
		bxf(Transform3D(tilt, Vector3(gx, 0.5, gz)), Vector3(0.6, 1.0, 0.14), "church_stone", 2)
	bx(Vector3(hw + 1.5, 0, zf - 9.0), Vector3(hw + 9.5, 0.02, zf - 1.0), "grass")
	label("ÉGLISE SAINT-AUBIN", Vector3(3.8, 5.3, zf + 0.13), 0.0, 60, Color(0.85, 0.82, 0.7))

# ============================ các dãy nhà quanh quảng trường ============================
const SIGNS := ["BOULANGERIE", "APOTHECARY", "POST OFFICE", "TAILOR", "BOOKS", "CAFÉ DU MARCHÉ", "BUTCHER", "WATCHMAKER",
	"GROCER", "HAT SHOP", "FLOWERS", "PAWN BROKER", "BARBER", "TOBACCO"]
var _sign_i := 0

func _rows() -> void:
	_row(Vector3(SQ, 0, -SQ), -PI * 0.5, 2.0 * SQ, 3.0)            # đông, chừa phố đông
	_row(Vector3(-SQ, 0, SQ), PI * 0.5, 2.0 * SQ, 0.0, true)        # tây, quán trọ ở giữa
	_row(Vector3(SQ, 0, SQ), PI, 2.0 * SQ, 3.5)                     # nam, chừa phố nam
	# phía bắc hai bên nhà thờ
	_house(Vector3(-SQ, 0, -SQ), 0.0, 5.2, 3)
	_house(Vector3(8.6, 0, -SQ), 0.0, 5.4, 3)
	# bốn góc
	_house(Vector3(SQ, 0, SQ), -PI * 0.5, 10.0, 3)
	_house(Vector3(-SQ, 0, SQ + 10.0), PI * 0.5, 10.0, 3)
	_house(Vector3(SQ, 0, -SQ - 10.0), -PI * 0.5, 10.0, 4)
	_house(Vector3(-SQ, 0, -SQ), PI * 0.5, 10.0, 3)
	# phố nam, phố đông kéo dài
	_street_row(Vector3(3.5, 0, SQ + 10.0), Vector3(3.5, 0, 66.0), -PI * 0.5)
	_street_row(Vector3(-3.5, 0, 66.0), Vector3(-3.5, 0, SQ + 10.0), PI * 0.5)
	var ex := SEA_X - 10.5 if mediterranean else 66.0
	_street_row(Vector3(SQ + 10.0, 0, -3.0), Vector3(ex, 0, -3.0), 0.0)
	_street_row(Vector3(ex, 0, 3.0), Vector3(SQ + 10.0, 0, 3.0), PI)

## Một dãy nhà dọc một cạnh quảng trường. start = góc đầu dãy, yaw = hướng mặt tiền.
## gap = nửa bề rộng phố cắt ngang giữa dãy (0 = không có); inn = quán trọ ở giữa dãy.
func _row(start: Vector3, yaw: float, length: float, gap: float, inn := false) -> void:
	var along := Basis(Vector3.UP, yaw) * Vector3(1, 0, 0)
	var mid := length * 0.5
	var hole := gap if not inn else 4.5
	var segs := [[0.0, mid - hole], [mid + hole, length]]
	for sg in segs:
		var t: float = sg[0]
		var t1: float = sg[1]
		while t < t1 - 0.5:
			var w := _rng.randf_range(4.2, 6.5)
			if t1 - (t + w) < 3.5:
				w = t1 - t
			_house(start + along * t, yaw, w, _rng.randi_range(2, 4))
			t += w
	if inn:
		_house(start + along * (mid - 4.5), yaw, 9.0, 3, "timber_frame", "THE CROOKED LANTERN", true)

func _street_row(a: Vector3, b: Vector3, yaw: float) -> void:
	var d := b - a
	var length := d.length()
	var along := d / length
	var t := 0.0
	while t < length - 0.5:
		var w := _rng.randf_range(4.5, 7.0)
		if length - (t + w) < 3.5:
			w = length - t
		_house(a + along * t, yaw, w, _rng.randi_range(2, 3), "", "", false, t > 25.0)
		t += w

# ============================ một ngôi nhà phố ============================
const STYLES := ["brick_red", "brick_white", "plaster_cream", "plaster_pink", "plaster_blue", "plaster_green", "plaster_old", "timber_frame", "brick_red", "plaster_cream"]
const SHUTTERS := ["paint_green", "paint_blue", "paint_red", "paint_white", "paint_black"]
const MED_STYLES := ["plaster_ochre", "plaster_peach", "plaster_cream", "plaster_rose", "plaster_sand", "stone_warm", "plaster_ochre", "plaster_peach"]
const MED_SHUTTERS := ["paint_green", "paint_blue", "paint_white", "paint_green", "paint_teal", "paint_blue"]

## p = góc trái mặt tiền (nhìn từ phố), yaw: mặt tiền quay về hướng Basis(UP,yaw)*(0,0,1)
func _house(p: Vector3, yaw: float, w: float, floors: int, style := "", sign_txt := "", enterable := false, simple := false) -> void:
	T = Transform3D(Basis(Vector3.UP, yaw), p)
	if style == "":
		style = (MED_STYLES if mediterranean else STYLES)[_rng.randi() % (MED_STYLES if mediterranean else STYLES).size()]
	var wall := "plaster_cream" if style == "timber_frame" else style
	var fh := 3.2
	var depth := 10.0
	var top := fh * floors
	var shutter: String = (MED_SHUTTERS if mediterranean else SHUTTERS)[_rng.randi() % (MED_SHUTTERS if mediterranean else SHUTTERS).size()]
	var trim := "stone" if style.begins_with("brick") else "paint_white"
	# thân nhà (mặt tiền là mặt z = 0 cục bộ, nhà kéo về -z)
	if enterable:
		lb(Vector3(0, fh, -depth), Vector3(w, top, 0), wall, 1)
		lb(Vector3(0, 0, -depth), Vector3(0.3, fh, 0), wall, 1)
		lb(Vector3(w - 0.3, 0, -depth), Vector3(w, fh, 0), wall, 1)
		lb(Vector3(0, 0, -depth), Vector3(w, fh, -depth + 0.3), wall, 1)
		lb(Vector3(0.3, 0, -0.3), Vector3(w * 0.5 - 0.7, fh, 0), wall, 1)
		lb(Vector3(w * 0.5 + 0.7, 0, -0.3), Vector3(w - 0.3, fh, 0), wall, 1)
		lb(Vector3(w * 0.5 - 0.7, 2.4, -0.3), Vector3(w * 0.5 + 0.7, fh, 0), wall, 1)
		lb(Vector3(0.3, fh - 0.2, -depth + 0.3), Vector3(w - 0.3, fh, -0.3), "wood_floor", 1)
	else:
		lb(Vector3(0, 0, -depth), Vector3(w, top, 0), wall, 1)
	# chân tường đá + gờ tầng
	lb(Vector3(-0.02, 0, -0.05), Vector3(w + 0.02, 0.5, 0.06), "stone")
	for f in range(1, floors):
		lb(Vector3(-0.02, fh * f - 0.12, -0.05), Vector3(w + 0.02, fh * f + 0.05, 0.1), trim)
	lb(Vector3(-0.05, top - 0.3, -0.05), Vector3(w + 0.05, top, 0.25), trim)     # phào mái
	# khung gỗ lộ (nhà kiểu Anh): cột, xà, thanh chéo trên các tầng trên
	if style == "timber_frame":
		for f in range(1, floors):
			var y0 := fh * f
			var y1 := y0 + fh
			lb(Vector3(0, y0, 0.0), Vector3(w, y0 + 0.18, 0.06), "timber")
			var n := maxi(2, int(w / 1.3))
			for i in n + 1:
				var x := w * i / n
				lb(Vector3(x - 0.09, y0, 0.0), Vector3(x + 0.09, y1, 0.06), "timber")
			for i in n:
				if i % 2 == 0:
					var x0 := w * i / n
					var x1 := w * (i + 1) / n
					var dx := x1 - x0
					var ang := atan2(fh * 0.45, dx)
					var c := Vector3((x0 + x1) * 0.5, y0 + 0.4 + fh * 0.22, 0.03)
					bxf(Transform3D(T.basis * Basis(Vector3.BACK, ang), T * c), Vector3(sqrt(dx * dx + pow(fh * 0.45, 2)), 0.14, 0.05), "timber")
		lb(Vector3(0, top - 0.2, 0.0), Vector3(w, top, 0.06), "timber")
	# tầng trệt: mặt tiền cửa hàng hoặc cửa nhà
	var shop := sign_txt != "" or (not simple and _rng.randf() < 0.55)
	if shop and sign_txt == "":
		sign_txt = SIGNS[_sign_i % SIGNS.size()]
		_sign_i += 1
	var lit_col := Color(0.92, 0.66, 0.38) if _rng.randf() < 0.75 else Color(0.5, 0.58, 0.62)
	if shop:
		var sx0 := 0.35
		var sx1 := w - 0.35
		lb(Vector3(sx0 - 0.15, 0.5, 0.0), Vector3(sx1 + 0.15, 3.0, 0.14), shutter)            # khung gỗ sơn
		lb(Vector3(sx0, 0.6, 0.0), Vector3(sx1, 2.55, 0.15), "glass_dark")
		if not enterable:
			lwindow_glow(Vector3((sx0 + sx1) * 0.5 - 0.0, 1.55, 0.155), sx1 - sx0 - 0.2, 1.8, lit_col, "shop_%d" % (_rng.randi() % 4))
		var mull := maxi(2, int((sx1 - sx0) / 0.9))
		for i in mull + 1:
			var x := lerpf(sx0, sx1, float(i) / mull)
			lb(Vector3(x - 0.04, 0.6, 0.15), Vector3(x + 0.04, 2.55, 0.19), shutter)
		lb(Vector3(sx0, 1.85, 0.15), Vector3(sx1, 1.9, 0.19), shutter)
		# biển hiệu
		lb(Vector3(sx0, 2.6, 0.14), Vector3(sx1, 3.05, 0.24), "paint_black" if _rng.randf() < 0.5 else shutter)
		llabel(sign_txt, Vector3(w * 0.5, 2.83, 0.25), 70, Color(0.92, 0.8, 0.45))
		# mái hiên vải sọc
		if _rng.randf() < 0.6 and not enterable:
			var aw: String = ["awning_r", "awning_g", "awning_b"][_rng.randi() % 3]
			var ab := T.basis * Basis(Vector3.RIGHT, 0.45)
			var stripes := int((sx1 - sx0) / 0.35)
			for i in stripes:
				var x := lerpf(sx0, sx1, (i + 0.5) / stripes)
				bxf(Transform3D(ab, T * Vector3(x, 2.95, 0.6)), Vector3((sx1 - sx0) / stripes, 0.03, 1.15), aw if i % 2 == 0 else "paint_white")
		# đồ trước cửa hàng
		if not enterable and _rng.randf() < 0.5:
			lprop(["Barrel_01", "wooden_crate_02", "planter_box_01", "GreenChair_01"][_rng.randi() % 4], Vector3(w - 0.6, 0, 0.6), _rng.randf() * 360.0, 1.0)
	else:
		# cửa ra vào có bậc + 1-2 cửa sổ
		var dx := 0.8 if _rng.randf() < 0.5 else w - 1.9
		lb(Vector3(dx - 0.15, 0.0, 0.0), Vector3(dx + 1.25, 2.6, 0.12), trim)
		lb(Vector3(dx, 0.0, 0.0), Vector3(dx + 1.1, 2.45, 0.14), shutter, 1)
		lb(Vector3(dx - 0.2, 0.0, 0.0), Vector3(dx + 1.3, 0.16, 0.55), "stone", 1)
		sph(T * Vector3(dx + 0.9, 1.2, 0.17), 0.04, "brass")
		_window(Vector3((dx + 1.6) if dx < 1.0 else 1.4, 1.0, 0.0), 1.1, 1.5, shutter, trim, lit_col, false)
	# các tầng trên: cửa sổ
	for f in range(1, floors):
		var n := maxi(1, int(w / 1.9))
		for i in n:
			var cx := w * (i + 0.5) / n
			_window(Vector3(cx, fh * f + 0.75, 0.0), 0.95, 1.65 if f == 1 else 1.4, shutter, trim, lit_col, f == 1 and not simple and _rng.randf() < 0.35)
	# mái: dốc hai bên, sống mái song song phố
	var roof := "slate" if _rng.randf() < 0.65 else "tile_roof"
	if mediterranean:
		roof = "terracotta" if _rng.randf() < 0.85 else "tile_roof"
	var rh := 3.2 + _rng.randf() * 1.6
	lprism(PackedVector2Array([Vector2(0.45, top - 0.05), Vector2(-depth - 0.45, top - 0.05), Vector2(-depth * 0.5, top + rh)]), -0.15, w + 0.15, roof, wall)
	_houses.append({"T": T, "w": w, "depth": depth, "top": top, "rh": rh, "floors": floors, "fh": fh,
		"shutter": shutter, "trim": trim, "lit": lit_col, "wall": wall, "simple": simple})
	_weather(w, top, floors, fh, style, shop)
	# cửa sổ mái
	if not simple and _rng.randf() < 0.7:
		var dxm := w * 0.5
		var zz := -1.2
		var dy := top + rh * 0.24
		lb(Vector3(dxm - 0.6, top, zz - 1.2), Vector3(dxm + 0.6, dy + 1.2, zz), wall)
		lb(Vector3(dxm - 0.4, dy, zz), Vector3(dxm + 0.4, dy + 0.9, zz + 0.02), "glass_dark")
		if _rng.randf() < 0.4:
			lwindow_glow(Vector3(dxm, dy + 0.45, zz + 0.03), 0.7, 0.8, lit_col)
		lprism(PackedVector2Array([Vector2(zz + 0.2, dy + 1.1), Vector2(zz - 1.4, dy + 1.1), Vector2(zz - 0.6, dy + 1.8)]), dxm - 0.75, dxm + 0.75, roof)
	# ống khói
	if _rng.randf() < 0.85:
		var chx := 0.6 if _rng.randf() < 0.5 else w - 1.2
		lb(Vector3(chx, top, -depth * 0.5 - 0.4), Vector3(chx + 0.65, top + rh + 1.1, -depth * 0.5 + 0.4), "brick_red")
		lb(Vector3(chx - 0.06, top + rh + 1.0, -depth * 0.5 - 0.46), Vector3(chx + 0.71, top + rh + 1.15, -depth * 0.5 + 0.46), "stone")
		for k in 2:
			cy(T * Vector3(chx + 0.18 + k * 0.3, top + rh + 1.15, -depth * 0.5), 0.09, 0.35, "tile_roof", 0, 8)
	# đèn tường bên cửa
	if not simple and _rng.randf() < 0.35:
		lprop("Lantern_01", Vector3(w * 0.5, 2.9, 0.35), 0.0, 0.8, false, false)
		llight(Vector3(w * 0.5, 2.7, 0.8), Color(1, 0.72, 0.4), 0.7, 5.5, false)

## tiếng sóng vỗ kè (âm thanh 3D dọc bến) + mòng biển thỉnh thoảng kêu
func _sea_sound(gulls: Node3D) -> void:
	GameState._ensure_buses()
	var st := load("res://assets/audio/sea_waves.ogg") as AudioStreamOggVorbis
	if st == null:
		return
	st.loop = true
	for z: float in [-24.0, 0.0, 24.0]:
		var p := AudioStreamPlayer3D.new()
		p.stream = st
		p.position = Vector3(SEA_X + 2.0, 0.5, z)
		p.unit_size = 9.0
		p.max_distance = 70.0
		p.volume_db = -6.0
		p.bus = "SFX"
		p.autoplay = true
		add_child(p)
	var gp := AudioStreamPlayer3D.new()
	gp.stream = load("res://assets/audio/gull.ogg")
	gp.unit_size = 14.0
	gp.max_distance = 90.0
	gp.volume_db = -8.0
	gp.bus = "SFX"
	add_child(gp)
	var tm := Timer.new()
	tm.wait_time = 7.0
	tm.autostart = true
	add_child(tm)
	tm.timeout.connect(func():
		tm.wait_time = randf_range(5.0, 14.0)
		var birds := gulls.get_children()
		if birds.size() > 0 and not GameState.muted:
			gp.global_position = (birds[randi() % birds.size()] as Node3D).global_position
			gp.pitch_scale = randf_range(0.9, 1.12)
			gp.play())

# ============================ dấu thời gian trên tường ============================
var _houses: Array = []

## gạch góc, ống máng, vết ố dưới phào và vệt ẩm chân tường cho mặt tiền
func _weather(w: float, top: float, floors: int, fh: float, style: String, shop: bool) -> void:
	if style != "timber_frame" and _rng.randf() < 0.55:
		var qm := "stone_warm" if mediterranean else "stone"
		for side in [0, 1]:
			var y := 0.5
			var k := 0
			while y < top - 0.45:
				var bw := 0.55 if k % 2 == 0 else 0.34
				var h := 0.3
				if side == 0:
					lb(Vector3(-0.04, y, -bw), Vector3(0.0, y + h - 0.03, 0.0), qm)
					lb(Vector3(-0.04, y, -0.0), Vector3(bw, y + h - 0.03, 0.035), qm)
				else:
					lb(Vector3(w, y, -bw), Vector3(w + 0.04, y + h - 0.03, 0.0), qm)
					lb(Vector3(w - bw, y, 0.0), Vector3(w + 0.04, y + h - 0.03, 0.035), qm)
				y += h
				k += 1
	if _rng.randf() < 0.6:
		var xp := 0.14 if _rng.randf() < 0.5 else w - 0.14
		cy(T * Vector3(xp, 0.0, 0.14), 0.045, top - 0.25, "paint_black", 0, 8)
		lb(Vector3(xp - 0.12, top - 0.35, 0.05), Vector3(xp + 0.12, top - 0.2, 0.3), "paint_black")
		for f in range(1, floors):
			lb(Vector3(xp - 0.06, fh * f - 0.4, 0.03), Vector3(xp + 0.06, fh * f - 0.35, 0.16), "paint_black")
	var q := QuadMesh.new()
	q.size = Vector2(w, 1.7)
	add(q, Transform3D(T.basis, T * Vector3(w * 0.5, top - 0.3 - 0.85, 0.013)), "grime_top")
	if not shop:
		var qb := QuadMesh.new()
		qb.size = Vector2(w, 1.1)
		add(qb, Transform3D(T.basis, T * Vector3(w * 0.5, 0.5 + 0.55, 0.013)), "grime_base")

## chiều cao mái nhà h tại điểm cục bộ q (để biết bức tường hông có bị nhà bên che không)
func _covered(pw: Vector3, skip: int) -> bool:
	for i in _houses.size():
		if i == skip:
			continue
		var h: Dictionary = _houses[i]
		var q: Vector3 = (h["T"] as Transform3D).affine_inverse() * pw
		var w: float = h["w"]
		var d: float = h["depth"]
		if q.x < -0.25 or q.x > w + 0.25 or q.z > 0.6 or q.z < -d - 0.6:
			continue
		var half := d * 0.5 + 0.45
		var roof_y: float = h["top"] + h["rh"] * clampf(1.0 - absf(q.z + d * 0.5) / half, 0.0, 1.0)
		if q.y < roof_y + 0.3:
			return true
	return false

## tường hông lộ ra (nhà cuối dãy, nhà cao hơn nhà bên): thêm cửa sổ, vết ố
func _side_dressing() -> void:
	var T0 := T
	for i in _houses.size():
		var h: Dictionary = _houses[i]
		var Th: Transform3D = h["T"]
		var w: float = h["w"]
		var d: float = h["depth"]
		var fh: float = h["fh"]
		var top: float = h["top"]
		for side in [-1, 1]:
			var xs := 0.0 if side < 0 else w
			var frame := Th * (Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0, -d)) if side < 0 else Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(w, 0, 0)))
			var any := false
			for f in range(1, h["floors"]):
				for zf: float in [0.3, 0.7]:
					var lz := -d * zf
					var probe := Th * Vector3(xs + side * 0.45, fh * f + 1.0, lz)
					if _covered(probe, i):
						continue
					any = true
					T = frame
					var ax := d * (1.0 - zf) if side < 0 else d * zf
					_window(Vector3(ax, fh * f + 0.75, 0.0), 0.85, 1.35, h["shutter"], h["trim"], h["lit"], false)
			if _covered(Th * Vector3(xs + side * 0.45, top - 0.8, -d * 0.5), i):
				continue
			T = frame
			var q := QuadMesh.new()
			q.size = Vector2(d, 1.7)
			add(q, Transform3D(T.basis, T * Vector3(d * 0.5, top - 0.3 - 0.85, 0.013)), "grime_top")
			if not any and not _covered(Th * Vector3(xs + side * 0.45, 1.2, -d * 0.5), i):
				var qb := QuadMesh.new()
				qb.size = Vector2(d, 1.1)
				add(qb, Transform3D(T.basis, T * Vector3(d * 0.5, 1.05, 0.013)), "grime_base")
	T = T0

func _window(c: Vector3, ww: float, wh: float, shutter: String, trim: String, lit_col: Color, balcony: bool) -> void:
	var x0 := c.x - ww * 0.5
	var x1 := c.x + ww * 0.5
	var y0 := c.y
	var y1 := c.y + wh
	lb(Vector3(x0 - 0.12, y0 - 0.12, 0.0), Vector3(x1 + 0.12, y1 + 0.18, 0.08), trim)       # khung đá/vữa
	lb(Vector3(x0, y0, 0.0), Vector3(x1, y1, 0.09), "glass_dark")
	if _rng.randf() < 0.38:
		lwindow_glow(Vector3(c.x, (y0 + y1) * 0.5, 0.095), ww - 0.08, wh - 0.08, lit_col)
	lb(Vector3(c.x - 0.03, y0, 0.09), Vector3(c.x + 0.03, y1, 0.12), "paint_white")
	lb(Vector3(x0, y0 + wh * 0.62, 0.09), Vector3(x1, y0 + wh * 0.62 + 0.05, 0.12), "paint_white")
	lb(Vector3(x0 - 0.18, y0 - 0.2, 0.0), Vector3(x1 + 0.18, y0 - 0.08, 0.22), trim)          # bậu cửa
	# cánh chớp mở hai bên
	if _rng.randf() < 0.75:
		for s: float in [-1.0, 1.0]:
			var sx := x0 - ww * 0.5 - 0.02 if s < 0 else x1 + 0.02
			lb(Vector3(sx, y0, 0.04), Vector3(sx + ww * 0.5, y1, 0.08), shutter)
			for k in int(wh / 0.14):
				lb(Vector3(sx + 0.04, y0 + 0.06 + k * 0.14, 0.08), Vector3(sx + ww * 0.5 - 0.04, y0 + 0.1 + k * 0.14, 0.1), shutter)
	# bồn hoa
	if _rng.randf() < 0.45:
		lb(Vector3(x0 - 0.05, y0 - 0.06, 0.1), Vector3(x1 + 0.05, y0 + 0.16, 0.36), "timber")
		for k in 6:
			sph(T * Vector3(lerpf(x0, x1, (k + 0.5) / 6.0), y0 + 0.25, 0.24), 0.09, "flower_r" if k % 2 else ("flower_y" if _rng.randf() < 0.5 else "leaf"))
	if balcony:
		lb(Vector3(x0 - 0.3, y0 - 0.2, 0.0), Vector3(x1 + 0.3, y0 - 0.06, 0.7), "stone")
		var n := int((ww + 0.6) / 0.12)
		for i in n + 1:
			var x := lerpf(x0 - 0.28, x1 + 0.28, float(i) / n)
			lb(Vector3(x - 0.012, y0 - 0.06, 0.66), Vector3(x + 0.012, y0 + 0.85, 0.68), "paint_black")
		lb(Vector3(x0 - 0.3, y0 + 0.85, 0.64), Vector3(x1 + 0.3, y0 + 0.9, 0.7), "paint_black")

# ============================ quán trọ The Crooked Lantern (bên trong) ============================
func _inn_interior() -> void:
	# quán ở giữa dãy tây; dựng lại khung toạ độ của nó
	var length := 2.0 * SQ
	var iw := 9.0
	var start := Vector3(-SQ, 0, SQ)
	var yaw := PI * 0.5
	var along := Basis(Vector3.UP, yaw) * Vector3(1, 0, 0)
	T = Transform3D(Basis(Vector3.UP, yaw), start + along * (length * 0.5 - iw * 0.5))
	var w := iw
	var d := 10.0
	lb(Vector3(0.3, 0.0, -d + 0.3), Vector3(w - 0.3, 0.02, -0.3), "wood_floor")
	# ốp gỗ chân tường
	lb(Vector3(0.3, 0.02, -d + 0.3), Vector3(0.34, 1.1, -0.3), "timber")
	lb(Vector3(w - 0.34, 0.02, -d + 0.3), Vector3(w - 0.3, 1.1, -0.3), "timber")
	lb(Vector3(0.3, 0.02, -d + 0.34), Vector3(w - 0.3, 1.1, -d + 0.3), "timber")
	# dầm trần
	for i in 5:
		var z := -1.2 - i * 1.9
		lb(Vector3(0.3, 2.75, z - 0.12), Vector3(w - 0.3, 3.0, z + 0.12), "timber")
	# quầy bar dọc tường sau + kệ chai
	lb(Vector3(1.0, 0, -d + 1.6), Vector3(w - 1.8, 1.1, -d + 2.2), "timber", 2)
	lb(Vector3(0.9, 1.1, -d + 1.5), Vector3(w - 1.7, 1.16, -d + 2.3), "wood_floor")
	for k in 3:
		lb(Vector3(1.0, 1.4 + k * 0.45, -d + 0.32), Vector3(w - 1.8, 1.44 + k * 0.45, -d + 0.62), "timber")
	lprop("wine_bottles_01", Vector3(2.2, 1.44, -d + 0.48), 0.0, 1.0, false)
	lprop("wine_bottles_01", Vector3(4.6, 1.89, -d + 0.48), 0.0, 1.0, false)
	lprop("wine_bottles_01", Vector3(3.4, 2.34, -d + 0.48), 0.0, 1.0, false)
	for k in 3:
		lprop("bar_chair_round_01", Vector3(2.0 + k * 1.4, 0, -d + 2.8), 0.0, 1.0)
	lprop("Barrel_01", Vector3(w - 1.0, 0, -d + 0.9), 0.0, 1.0)
	lprop("Barrel_01", Vector3(w - 1.0, 0, -d + 1.9), 40.0, 1.0)
	# bàn ghế khách
	var tables := [Vector3(2.0, 0, -2.2), Vector3(6.6, 0, -2.4), Vector3(2.2, 0, -5.0), Vector3(6.4, 0, -5.2)]
	for i in tables.size():
		var tp: Vector3 = tables[i]
		lprop("round_wooden_table_02" if i % 2 else "WoodenTable_03", tp, i * 20.0, 1.0)
		lprop("dining_chair_02", tp + Vector3(0.75, 0, 0.1), -90.0, 1.0)
		lprop("dining_chair_02", tp + Vector3(-0.75, 0, -0.1), 90.0, 1.0)
		lprop("Lantern_01", tp + Vector3(0, 0.76, 0), 0.0, 0.5, false)
	# lò sưởi tường hồi
	lb(Vector3(0.3, 0, -6.8), Vector3(0.95, 1.5, -5.4), "stone", 2)
	lb(Vector3(0.94, 0.2, -6.5), Vector3(0.96, 1.0, -5.7), "toi")
	lb(Vector3(0.3, 1.5, -7.0), Vector3(1.1, 1.62, -5.2), "timber")
	llight(Vector3(1.4, 0.6, -6.1), Color(1, 0.5, 0.2), 1.0, 5.0, false)
	# đèn chùm, đèn treo
	lprop("lantern_chandelier_01", Vector3(w * 0.5, 2.9, -4.5), 0.0, 1.0, false, false)
	llight(Vector3(w * 0.5, 2.2, -4.0), Color(1, 0.72, 0.42), 1.3, 9.0, true)
	llight(Vector3(w * 0.5, 2.2, -d + 2.0), Color(1, 0.7, 0.4), 0.8, 6.0, false)
	lprop("book_encyclopedia_set_01", Vector3(w - 0.6, 1.62, -6.0), -90.0, 1.0, false)
	# chai lọ kín ba tầng kệ, cốc trên quầy, bảng thực đơn, móc áo, thảm
	for k in 3:
		var y := 1.44 + k * 0.45
		var x := 1.15
		while x < w - 1.95:
			var hh := 0.24 + fmod(x * 7.3 + k, 0.12)
			var gm: String = ["glass_green", "glass_brown", "glass_clear"][int(x * 5.0 + k) % 3]
			cy(T * Vector3(x, y, -d + 0.47), 0.035, hh, gm, 0, 8, 0.03)
			cy(T * Vector3(x, y + hh, -d + 0.47), 0.012, 0.07, gm, 0, 6)
			x += 0.11
	for k in 6:
		cy(T * Vector3(1.4 + k * 0.6, 1.16, -d + 1.9), 0.045, 0.12, "glass_clear", 0, 10, 0.05)
	lb(Vector3(w - 1.4, 1.5, -d + 0.3), Vector3(w - 0.4, 2.2, -d + 0.34), "paint_black")
	llabel("SOUPE DU JOUR\nonion · 4 fr", Vector3(w - 0.9, 1.85, -d + 0.35), 22, Color(0.9, 0.88, 0.8))
	lb(Vector3(1.6, 0.02, -5.8), Vector3(7.4, 0.03, -1.2), "awning_r")
	lb(Vector3(1.75, 0.03, -5.65), Vector3(7.25, 0.035, -1.35), "rug_inner")
	cy(T * Vector3(w - 0.6, 0.0, -0.8), 0.03, 1.8, "timber", 0, 6)
	for k in 3:
		sph(T * Vector3(w - 0.6 + cos(k * 2.1) * 0.12, 1.75, -0.8 + sin(k * 2.1) * 0.12), 0.05, "timber")
	lprop("caged_hanging_light", Vector3(w * 0.5, 2.75, -d + 2.0), 0.0, 1.0, false, false)
	lprop("Barrel_01", Vector3(0.7, 0, -1.0), 0.0, 1.0)
	lprop("wooden_crate_02", Vector3(0.7, 0, -1.9), 20.0, 0.8)
	lb(Vector3(0.31, 1.5, -3.2), Vector3(0.34, 2.3, -2.2), "timber")
	lb(Vector3(0.34, 1.55, -3.15), Vector3(0.345, 2.25, -2.25), "plaster_old")
	lprop("Shelf_01", Vector3(w - 0.5, 0, -6.0), -90.0, 1.0)
	# biển treo kiểu cờ ngoài cửa quán
	lb(Vector3(w * 0.5 + 1.0, 3.3, 0.0), Vector3(w * 0.5 + 1.08, 3.36, 1.0), "paint_black")
	lb(Vector3(w * 0.5 + 1.0, 2.6, 0.35), Vector3(w * 0.5 + 1.06, 3.3, 1.0), "paint_red")
	lprop("Lantern_01", Vector3(w * 0.5 - 1.2, 2.6, 0.3), 0.0, 1.0, false, false)
	llight(Vector3(w * 0.5, 2.6, 1.2), Color(1, 0.7, 0.4), 1.0, 7.0, true)
	lwindow_glow(Vector3(w * 0.5 - 2.6, 1.55, 0.155), 2.2, 1.8, Color(1, 0.75, 0.45))
	lwindow_glow(Vector3(w * 0.5 + 2.6, 1.55, 0.155), 2.2, 1.8, Color(1, 0.75, 0.45))
	T = Transform3D()

# ============================ đồ trang trí quảng trường ============================
func _square_props() -> void:
	# đèn đường quanh quảng trường
	for p: Vector3 in [Vector3(-10, 0, -10), Vector3(10, 0, -10), Vector3(-10, 0, 10), Vector3(10, 0, 10), Vector3(0, 0, -11.5),
			Vector3(-2.8, 0, 30), Vector3(2.8, 0, 46), Vector3(30, 0, -2.3), Vector3(30, 0, 2.3)]:
		prop("street_lamp_02", p, 0.0, 1.0)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.4)
		l.light_energy = 1.5
		l.omni_range = 11.0
		l.shadow_enabled = p.z < 12.0 and absf(p.x) < 12.0
		l.position = p + Vector3(0, 3.6, 0)
		add_child(l)
	# ghế băng, cây trong bồn, quầy cà phê, bàn ngoài trời, xe đạp
	for p: Vector3 in [Vector3(-6, 0, 2), Vector3(6, 0, 2), Vector3(0, 0, 8.5)]:
		prop("painted_wooden_bench", p, 90.0 if absf(p.x) > 1.0 else 0.0, 1.0)
	for p: Vector3 in [Vector3(-11.5, 0, -6), Vector3(11.5, 0, -6), Vector3(-11.5, 0, 9), Vector3(11.5, 0, 9)]:
		if mediterranean:
			_olive(p, 4.2)
		else:
			_tree_round(p, 4.5)
		bx(p + Vector3(-0.8, 0, -0.8), p + Vector3(0.8, 0.4, 0.8), "stone", 2)
	prop("CoffeeCart_01", Vector3(8.5, 0, 6.0), -120.0, 1.0)
	for k in 3:
		prop("outdoor_table_chair_set_01", Vector3(-9.0 + k * 1.0, 0, 12.0 - k * 2.0), k * 40.0, 1.0)
	bicycle(Vector3(12.8, 0, -1.0), PI * 0.5)
	prop("Barrel_01", Vector3(-12.8, 0, -12.6), 0.0, 1.0)
	prop("wooden_crate_02", Vector3(-12.3, 0, -11.8), 30.0, 1.0)
	prop("metal_trash_can", Vector3(12.6, 0, 12.6), 0.0, 1.0)
	# bảng thông báo: tin tìm người mất tích
	var nb := Vector3(-4.5, 0, -9.0)
	bx(nb + Vector3(-0.06, 0, -0.06), nb + Vector3(0.06, 2.2, 0.06), "timber", 2)
	bx(nb + Vector3(-0.9, 1.1, -0.04), nb + Vector3(0.9, 2.1, 0.04), "timber", 2)
	for k in 4:
		bx(nb + Vector3(-0.8 + k * 0.42, 1.25 + (k % 2) * 0.35, 0.04), nb + Vector3(-0.45 + k * 0.42, 1.65 + (k % 2) * 0.35, 0.045), "paint_white")
	label("MISSING\nLena Morrow\nlast seen 11:47 p.m.", nb + Vector3(0.0, 1.62, 0.05), 0.0, 22, Color(0.15, 0.1, 0.08))
	# dây cờ dây đèn ngang quảng trường
	wires(Vector3(-SQ, 6.0, -6.0), Vector3(SQ, 6.0, -6.0), 1, 0.8)
	for k in 14:
		var x := -SQ + 1.0 + k * 2.0
		var y := 6.0 - sin(float(k + 0.5) / 14.0 * PI) * 0.8 - 0.15
		var b := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.07
		s.height = 0.14
		b.mesh = s
		b.material_override = color_mat(Color(1, 0.8, 0.5), 0.4, 3.0)
		b.position = Vector3(x, y, -6.0)
		add_child(b)

func _tree_round(p: Vector3, h: float) -> void:
	# cây lá rộng: thân thuôn, cành chĩa lên, tán gồm nhiều tấm lá đan chéo (không còn khối cầu)
	var r := RandomNumberGenerator.new()
	r.seed = int(p.x * 13.0 + p.z * 7.0)
	var trunk_h := h * 0.5
	cy(p, 0.2, trunk_h, "timber", 2, 10, 0.13)
	var crown := p + Vector3(0, h * 0.72, 0)
	for k in 5:
		var a := k * TAU / 5.0 + r.randf() * 0.5
		var d := Vector3(cos(a), 1.1 + r.randf() * 0.4, sin(a)).normalized()
		var length := 1.2 + r.randf() * 0.6
		var bs := Basis.looking_at(d, Vector3.RIGHT if absf(d.y) > 0.9 else Vector3.UP)
		bxf(Transform3D(bs, p + Vector3(0, trunk_h - 0.1, 0) + d * length * 0.5), Vector3(0.07, 0.07, length), "timber")
	for k in 34:
		var u := r.randf() * TAU
		var v := r.randf_range(-0.6, 1.0)
		var rad := sqrt(r.randf())
		var off := Vector3(cos(u) * 1.5 * rad, v * 1.1, sin(u) * 1.5 * rad)
		var q := QuadMesh.new()
		var sz := r.randf_range(1.1, 1.8)
		q.size = Vector2(sz, sz)
		var bs := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-0.9, 0.9))
		add(q, Transform3D(bs, crown + off), "leafcard")

func _pine(p: Vector3, h: float) -> void:
	cy(p, 0.2, h * 0.3, "timber", 0, 6, 0.15)
	for i in 4:
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = h * (0.28 - i * 0.05)
		c.height = h * 0.38
		c.radial_segments = 8
		add(c, Transform3D(Basis(), p + Vector3(0, h * (0.35 + i * 0.17), 0)), "pine")

# ============================ ngoại ô: đồi, rừng thông, mái nhà xa ============================
func _outskirts() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 8
	# vòng rừng thông
	for i in 220:
		var a := r.randf() * TAU
		var dist := 75.0 + r.randf() * 55.0
		var p := Vector3(cos(a) * dist, -0.25, sin(a) * dist)
		if mediterranean and p.x > SEA_X - 25.0:
			continue
		if mediterranean and i % 3 == 0:
			_cypress(p, 7.0 + r.randf() * 5.0)
		else:
			_pine(p, 8.0 + r.randf() * 9.0)
	# đồi thấp bao quanh
	for i in 18:
		var a := i * TAU / 18.0
		var dist := 135.0 + r.randf() * 20.0
		var hp := Vector3(cos(a) * dist, -6.0, sin(a) * dist)
		if mediterranean and hp.x > 20.0:
			continue
		sph(hp, 30.0 + r.randf() * 20.0, "hill", 0.6)
	# cụm mái nhà xa trên đồi + một tháp chuông khác
	for i in 40:
		var a := r.randf() * TAU
		var dist := 60.0 + r.randf() * 14.0
		var c := Vector3(cos(a) * dist, 0, sin(a) * dist)
		if mediterranean and c.x > SEA_X - 12.0:
			continue
		var w := 5.0 + r.randf() * 4.0
		var h := 5.0 + r.randf() * 4.0
		T = Transform3D(Basis(Vector3.UP, -a), c)
		var walls := ["plaster_ochre", "plaster_peach", "plaster_cream"] if mediterranean else ["brick_red", "plaster_cream", "plaster_old"]
		lb(Vector3(-w * 0.5, 0, -4.0), Vector3(w * 0.5, h, 4.0), walls[i % 3], 0)
		lprism(PackedVector2Array([Vector2(4.3, h), Vector2(-4.3, h), Vector2(0, h + 3.0)]), -w * 0.5 - 0.2, w * 0.5 + 0.2, ("terracotta" if mediterranean else ("slate" if i % 3 else "tile_roof")))
		if r.randf() < 0.3:
			lwindow_glow(Vector3(0, h * 0.5, 4.02), 1.0, 1.2, Color(1.0, 0.75, 0.45))
	T = Transform3D()
	# cuối các phố: cổng vòm đá che hở
	for e in ([[Vector3(0, 0, 69.0), 0.0]] if mediterranean else [[Vector3(0, 0, 69.0), 0.0], [Vector3(69.0, 0, 0), PI * 0.5]]):
		var bs := Basis(Vector3.UP, e[1])
		var c: Vector3 = e[0]
		bxf(Transform3D(bs, c + Vector3(0, 6.0, 0)), Vector3(12.0, 12.0, 2.0), "stone", 1)
	# hàng rào gỗ + bụi cây quanh rìa thị trấn
	for i in 30:
		var a := r.randf() * TAU
		var dist := 40.0 + r.randf() * 15.0
		if mediterranean and cos(a) * dist > SEA_X - 8.0:
			continue
		prop(["shrub_03", "shrub_04", "tree_stump_01", "boulder_01"][i % 4], Vector3(cos(a) * dist, -0.25, sin(a) * dist), r.randf() * 360.0, 1.0 + r.randf(), false)

# ============================ trang trí thêm ============================
func _decor() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 404
	# dây cờ đuôi nheo ngang phố nam và quảng trường
	for line in [[Vector3(-3.5, 5.0, 22.0), Vector3(3.5, 5.0, 22.0)], [Vector3(-3.5, 5.2, 34.0), Vector3(3.5, 5.2, 34.0)],
			[Vector3(-3.5, 4.8, 46.0), Vector3(3.5, 4.8, 46.0)], [Vector3(-SQ, 5.4, 8.0), Vector3(SQ, 5.4, -2.0)]]:
		var a: Vector3 = line[0]
		var b: Vector3 = line[1]
		wires(a, b, 1, 0.5)
		var n := int(a.distance_to(b) / 0.5)
		for i in n:
			var t := (i + 0.5) / n
			var pp := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.5 + 0.18, 0)
			var flag := PrismMesh.new()
			flag.size = Vector3(0.3, 0.32, 0.01)
			var yaw := atan2((b - a).x, (b - a).z) + PI * 0.5
			add(flag, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, PI), pp), ["awning_r", "paint_white", "awning_b", "paint_yellow"][i % 4])
	# hộp điện thoại đỏ cạnh quảng trường
	_phone_box(Vector3(12.4, 0, -10.8), -PI * 0.5)
	# giỏ hoa treo trên cột đèn
	for p: Vector3 in [Vector3(-10, 0, -10), Vector3(10, 0, -10), Vector3(-10, 0, 10), Vector3(10, 0, 10)]:
		for s2: float in [-1.0, 1.0]:
			var hp := p + Vector3(s2 * 0.45, 2.6, 0)
			cy(hp, 0.2, 0.18, "timber", 0, 10, 0.25)
			for k in 7:
				sph(hp + Vector3(cos(k) * 0.18, 0.22 + (k % 2) * 0.06, sin(k) * 0.18), 0.08, ["flower_r", "flower_y", "leaf"][k % 3])
	# xe đẩy chợ, thùng, bao tải ở góc quảng trường
	_cart(Vector3(-9.5, 0, -2.0), 0.4)
	for k in 5:
		prop(["Barrel_01", "wooden_crate_02", "wooden_crate_01", "wicker_basket_01", "planter_box_01"][k], Vector3(-12.6 + (k % 3) * 0.7, 0, 5.0 + (k / 3) * 0.8), r.randf() * 360.0, 0.9)
	# áp phích dán tường, quanh cột
	for i in 10:
		var pz := 16.0 + i * 5.0
		var side := -1.0 if i % 2 else 1.0
		var px := side * 3.49
		bx(Vector3(px - 0.005 if side < 0 else px - 0.01, 1.4, pz), Vector3(px + 0.01 if side < 0 else px + 0.005, 2.1, pz + 0.5), "poster")
		label(["CIRQUE ROSSI\n28 NOV", "VOTEZ BLACKWOOD", "BAL DU SAMEDI", "MISSING\nThomas Hale", "LAIT FRAIS", "FÊTE DE LA MER",
			"CINÉMA ROXY", "COUVRE-FEU 23H", "RÉCOMPENSE", "MESSE 7H"][i], Vector3(px + side * -0.015, 1.75, pz + 0.25), side * -PI * 0.5 if side > 0 else PI * 0.5, 20, Color(0.2, 0.12, 0.1))
	# vũng nước + lá rụng trên đá lát
	for k in 14:
		var c := CylinderMesh.new()
		c.top_radius = 0.6
		c.bottom_radius = 0.6
		c.height = 0.01
		var pz := r.randf_range(-12.0, 60.0)
		var px := r.randf_range(-3.0, 3.0) if pz > 14.0 else r.randf_range(-12.0, 12.0)
		add(c, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(1.0 + r.randf(), 1, 0.6)), Vector3(px, 0.006, pz)), "water_t")
	for k in 120:
		var pz := r.randf_range(-13.0, 64.0)
		var px := r.randf_range(-3.3, 3.3) if pz > 14.0 else r.randf_range(-13.0, 13.0)
		bxf(Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(px, 0.008, pz)), Vector3(0.12, 0.004, 0.18), ["paint_yellow", "awning_r", "timber"][k % 3])
	# mèo đen trên bậc nhà thờ (khối đơn giản)
	var cat := Vector3(-1.2, 0.72, -SQ - 1.0)
	sph(cat, 0.14, "paint_black", 1.3)
	sph(cat + Vector3(0, 0.2, 0.1), 0.08, "paint_black")
	for s3: float in [-1.0, 1.0]:
		var ear := PrismMesh.new()
		ear.size = Vector3(0.05, 0.06, 0.02)
		add(ear, Transform3D(Basis(), cat + Vector3(s3 * 0.04, 0.29, 0.1)), "paint_black")
	# đường ray xe điện cũ + cống thoát nước dọc phố nam
	for x: float in [-0.7, 0.7]:
		bx(Vector3(x - 0.03, 0.0, 16.0), Vector3(x + 0.03, 0.012, 68.0), "inox")
	for s4: float in [-1.0, 1.0]:
		bx(Vector3(s4 * 3.3 - 0.1, 0.0, 16.0), Vector3(s4 * 3.3 + 0.1, 0.01, 68.0), "stone")

func _phone_box(p: Vector3, yaw: float) -> void:
	var bs := Basis(Vector3.UP, yaw)
	bxf(Transform3D(bs, p + Vector3(0, 1.2, 0)), Vector3(0.95, 2.4, 0.95), "phone_red", 1)
	bxf(Transform3D(bs, p + Vector3(0, 2.5, 0)), Vector3(1.05, 0.2, 1.05), "phone_red")
	cy(p + Vector3(0, 2.6, 0), 0.5, 0.12, "phone_red", 0, 16, 0.2)
	for k in 4:
		var fb := bs * Basis(Vector3.UP, k * PI * 0.5)
		for row in 6:
			for col in 3:
				bxf(Transform3D(fb, p + fb * Vector3(-0.27 + col * 0.27, 0.9 + row * 0.22, 0.48)), Vector3(0.22, 0.18, 0.01), "glass_clear")
		bxf(Transform3D(fb, p + fb * Vector3(0, 2.25, 0.49)), Vector3(0.7, 0.14, 0.01), "poster")
		label("TELEPHONE", p + fb * Vector3(0, 2.25, 0.5), yaw + k * PI * 0.5, 22, Color(0.1, 0.1, 0.1))
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.85, 0.6)
	l.light_energy = 0.4
	l.omni_range = 2.5
	l.position = p + Vector3(0, 2.0, 0)
	add_child(l)

func _cart(p: Vector3, yaw: float) -> void:
	var bs := Basis(Vector3.UP, yaw)
	bxf(Transform3D(bs, p + Vector3(0, 0.75, 0)), Vector3(1.6, 0.08, 1.0), "timber", 2)
	for s5: float in [-1.0, 1.0]:
		bxf(Transform3D(bs, p + bs * Vector3(0, 0.95, s5 * 0.5)), Vector3(1.6, 0.35, 0.05), "timber")
		var wh := CylinderMesh.new()
		wh.top_radius = 0.45
		wh.bottom_radius = 0.45
		wh.height = 0.06
		wh.radial_segments = 14
		add(wh, Transform3D(bs * Basis(Vector3.RIGHT, PI * 0.5), p + bs * Vector3(0, 0.45, s5 * 0.58)), "timber")
	bxf(Transform3D(bs * Basis(Vector3.BACK, 0.25), p + bs * Vector3(1.3, 0.6, 0)), Vector3(1.0, 0.05, 0.05), "timber")
	for k in 9:
		sph(p + bs * Vector3(-0.6 + (k % 3) * 0.55, 0.9, -0.3 + (k / 3) * 0.3), 0.13, ["flower_r", "paint_yellow", "leaf2"][k % 3])
	# ô che xe
	cy(p + Vector3(0, 0.8, 0), 0.025, 1.6, "timber", 0, 6)
	var um := CylinderMesh.new()
	um.top_radius = 0.05
	um.bottom_radius = 1.2
	um.height = 0.4
	um.radial_segments = 8
	add(um, Transform3D(Basis(), p + Vector3(0, 2.55, 0)), "awning_g")

# ============================ đồ vật cốt truyện (mở màn) ============================
var bus: Node3D

func _story_props() -> void:
	# chiếc xe buýt cuối ngày ở đầu phố nam
	bus = Node3D.new()
	bus.name = "Bus"
	bus.position = Vector3(1.6, 0, 61.0)
	add_child(bus)
	var body := cbox(Vector3(0, 1.45, 0), Vector3(2.3, 2.1, 7.6), Color(0.18, 0.3, 0.26), bus)
	cbox(Vector3(0, 2.15, 0), Vector3(2.32, 0.5, 7.62), Color(0.85, 0.8, 0.66), bus)
	cbox(Vector3(0, 2.58, 0), Vector3(2.2, 0.16, 7.4), Color(0.14, 0.24, 0.2), bus)
	for k in 6:
		cbox(Vector3(1.16, 1.75, -2.9 + k * 1.15), Vector3(0.02, 0.62, 0.95), Color(1.0, 0.8, 0.5), bus, 0.8)
		cbox(Vector3(-1.16, 1.75, -2.9 + k * 1.15), Vector3(0.02, 0.62, 0.95), Color(1.0, 0.8, 0.5), bus, 0.8)
	cbox(Vector3(0, 1.75, -3.81), Vector3(2.0, 0.7, 0.02), Color(0.1, 0.12, 0.14), bus)
	for s6: float in [-0.75, 0.75]:
		cbox(Vector3(s6, 0.9, -3.82), Vector3(0.22, 0.22, 0.02), Color(1, 0.9, 0.7), bus, 3.0)
		cbox(Vector3(s6, 0.9, 3.82), Vector3(0.2, 0.14, 0.02), Color(0.9, 0.1, 0.05), bus, 2.0)
	for wz: float in [-2.6, 2.4]:
		for wx: float in [-1.1, 1.1]:
			var wm := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.5
			cyl.bottom_radius = 0.5
			cyl.height = 0.3
			wm.mesh = cyl
			wm.material_override = color_mat(Color(0.05, 0.05, 0.05))
			wm.rotation.z = PI * 0.5
			wm.position = Vector3(wx, 0.5, wz)
			bus.add_child(wm)
	var hl := SpotLight3D.new()
	hl.light_color = Color(1, 0.9, 0.7)
	hl.light_energy = 3.0
	hl.spot_range = 18.0
	hl.spot_angle = 30.0
	hl.position = Vector3(0, 1.0, -3.9)
	bus.add_child(hl)
	var sign := Label3D.new()
	sign.text = "VALMONT"
	sign.font = FONT
	sign.font_size = 80
	sign.pixel_size = 0.004
	sign.modulate = Color(1, 0.9, 0.6)
	sign.position = Vector3(0, 2.38, -3.83)
	sign.rotation.y = PI
	bus.add_child(sign)
	# cột mốc tên thị trấn
	bx(Vector3(-3.2, 0, 63.0), Vector3(-2.8, 1.4, 63.3), "stone", 2)
	label("VALMONT-SUR-MER\n— 1 —", Vector3(-3.0, 1.0, 62.98), PI, 26, Color(0.15, 0.12, 0.1))
	# tương tác: bảng thông báo, cửa quán trọ, bà Martha (đặt bằng Director)
	trigger("NoticeBoard", Vector3(-4.5, 0, -8.6), "Xem", 2.3)
	var door := Node3D.new()
	door.name = "InnDoor"
	door.position = Vector3(-14.0, 0, 0.0)
	add_child(door)
	zone(Vector3(0, 1.0, 15.5), Vector3(7.0, 2.0, 2.0), [], "reached_square")
	zone(Vector3(-18.5, 1.0, 0.0), Vector3(6.0, 2.0, 7.0), [], "entered_inn")

# ============================ bản Địa Trung Hải: cảng, cây, hoa, nắng chiều ============================
func _olive(p: Vector3, h: float) -> void:
	# cây ô liu: thân xoắn thấp, tán bạc xanh xoè rộng
	var r := RandomNumberGenerator.new()
	r.seed = int(p.x * 31.0 + p.z * 17.0)
	for k in 3:
		var lean := Vector3(r.randf_range(-0.3, 0.3), 1.0, r.randf_range(-0.3, 0.3)).normalized()
		var bs := Basis.looking_at(lean, Vector3.RIGHT)
		bxf(Transform3D(bs, p + lean * h * 0.25), Vector3(0.16, 0.16, h * 0.5), "timber", 2 if k == 0 else 0)
	var crown := p + Vector3(0, h * 0.68, 0)
	for k in 30:
		var u := r.randf() * TAU
		var rad := sqrt(r.randf()) * 1.9
		var q := QuadMesh.new()
		var sz := r.randf_range(1.0, 1.6)
		q.size = Vector2(sz, sz)
		add(q, Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-1.0, 1.0)), crown + Vector3(cos(u) * rad, r.randf_range(-0.5, 0.7), sin(u) * rad)), "olive")

func _cypress(p: Vector3, h: float) -> void:
	# cây bách: cột xanh thẫm thon nhọn đặc trưng miền Nam nước Pháp
	var r := RandomNumberGenerator.new()
	r.seed = int(p.x * 7.0 + p.z * 13.0)
	cy(p, 0.15, h * 0.2, "timber", 0, 6, 0.1)
	for k in 26:
		var t := r.randf()
		var rad := (1.0 - t) * h * 0.11 + 0.15
		var q := QuadMesh.new()
		q.size = Vector2(rad * 2.2, h * 0.28)
		add(q, Transform3D(Basis(Vector3.UP, r.randf() * TAU), p + Vector3(r.randf_range(-0.15, 0.15), h * (0.18 + t * 0.7), r.randf_range(-0.15, 0.15))), "cypress")

func _climbers() -> void:
	# hoa giấy (bougainvillea) leo trên một số mặt tiền quanh quảng trường và phố nam
	var spots := [[Vector3(-SQ + 0.05, 0, -6.0), PI * 0.5], [Vector3(-SQ + 0.05, 0, 9.5), PI * 0.5], [Vector3(SQ - 0.05, 0, -9.0), -PI * 0.5],
		[Vector3(SQ - 0.05, 0, 7.0), -PI * 0.5], [Vector3(-9.0, 0, SQ - 0.05), PI], [Vector3(8.0, 0, SQ - 0.05), PI],
		[Vector3(3.45, 0, 30.0), -PI * 0.5], [Vector3(-3.45, 0, 38.0), PI * 0.5], [Vector3(3.45, 0, 47.0), -PI * 0.5]]
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for sp in spots:
		var base: Vector3 = sp[0]
		var bs := Basis(Vector3.UP, sp[1])
		var along := bs * Vector3(1, 0, 0)
		var out := bs * Vector3(0, 0, 1)
		for k in 13:
			var q := QuadMesh.new()
			var sz := r.randf_range(0.6, 1.0)
			q.size = Vector2(sz, sz)
			var x := r.randf_range(-1.4, 1.4)
			var y := 0.4 + pow(r.randf(), 0.7) * 4.6
			var pos := base + along * (x * (1.0 - y / 7.0)) + Vector3(0, y, 0) + out * (0.12 + r.randf() * 0.25)
			add(q, Transform3D(bs * Basis(Vector3.RIGHT, r.randf_range(-0.5, 0.5)) * Basis(Vector3.BACK, r.randf() * TAU), pos), "bougainvillea")
		# gốc cây
		cy(base + out * 0.25, 0.06, 1.2, "timber", 0, 6)
	# chậu đất nung trước cửa
	for k in 16:
		var a := r.randf() * TAU
		var pz := r.randf_range(16.0, 64.0)
		var px := (3.2 if k % 2 else -3.2)
		prop("planter_pot_clay", Vector3(px, 0, pz), r.randf() * 360.0, 1.4 + r.randf() * 0.6)
		prop("shrub_02" if k % 3 else "potted_plant_04", Vector3(px, 0.3, pz), r.randf() * 360.0, 0.35, false)

func _harbor() -> void:
	var gulls := preload("res://scripts/world/town/gulls.gd").new()
	gulls.name = "Gulls"
	gulls.area_center = Vector3(SEA_X + 8.0, 0, 2.0)
	add_child(gulls)
	_sea_sound(gulls)
	var r := RandomNumberGenerator.new()
	r.seed = 99
	var qx := SEA_X
	# bãi kè lát đá rộng trước biển
	bx(Vector3(SQ + 9.0, -0.3, -24.0), Vector3(qx, 0.0, 24.0), "cobble2", 1)
	bx(Vector3(qx - 0.6, -2.5, -24.0), Vector3(qx, 0.05, 24.0), "stone_warm", 1)
	bx(Vector3(qx - 0.7, 0.0, -24.0), Vector3(qx + 0.05, 0.12, 24.0), "stone", 0)
	# cọc buộc thuyền + dây
	for k in 9:
		var bz := -20.0 + k * 5.0
		cy(Vector3(qx - 0.4, 0, bz), 0.16, 0.5, "paint_black", 2, 10, 0.12)
		sph(Vector3(qx - 0.4, 0.52, bz), 0.15, "paint_black", 0.6)
	# tường chắn sóng cao ở hai đầu, đèn cảng
	for sz: float in [-24.0, 24.0]:
		bx(Vector3(qx - 30.0, -2.5, sz - 0.5), Vector3(qx + 40.0, 1.2, sz + 0.5), "stone_warm", 1)
		bx(Vector3(qx - 30.0, 1.2, sz - 0.6), Vector3(qx + 40.0, 1.35, sz + 0.6), "stone", 0)
	# ngọn hải đăng nhỏ trên đầu đê nam
	var lh := Vector3(qx + 38.0, 1.2, 24.0)
	cy(lh, 1.4, 9.0, "paint_white", 1, 16, 1.0)
	for k in 3:
		cy(lh + Vector3(0, 1.5 + k * 2.6, 0), 1.35 - k * 0.12, 0.9, "paint_red", 0, 16)
	cy(lh + Vector3(0, 9.0, 0), 1.2, 0.2, "paint_black", 0, 16)
	cy(lh + Vector3(0, 9.2, 0), 0.7, 1.0, "glass_clear", 0, 12)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 0.95
	cone.height = 1.0
	add(cone, Transform3D(Basis(), lh + Vector3(0, 10.7, 0)), "paint_red")
	var beacon := OmniLight3D.new()
	beacon.light_color = Color(1, 0.9, 0.6)
	beacon.light_energy = 2.5
	beacon.omni_range = 18.0
	beacon.position = lh + Vector3(0, 9.7, 0)
	add_child(beacon)
	# mặt biển
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(600, 700)
	pm.subdivide_width = 200
	pm.subdivide_depth = 200
	sea.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/world/town/ocean.gdshader")
	sea.material_override = sm
	sea.position = Vector3(qx + 300.0, -0.9, 0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	bx(Vector3(qx, -12.0, -350.0), Vector3(qx + 600.0, -6.0, 350.0), "hill", 0)   # đáy biển tối
	# cầu tàu gỗ, thuyền, phao
	for k in 4:
		prop("modular_wooden_pier", Vector3(qx + 1.5 + k * 3.0, -0.9, -8.0), 90.0, 1.0, false, false)
	prop("ship_pinnace", Vector3(qx + 9.0, -0.6, 4.0), 92.0, 0.42, false, false)
	prop("dutch_ship_medium", Vector3(qx + 70.0, -0.8, -30.0), 20.0, 1.0, false, false)
	prop("ocean_buoy", Vector3(qx + 22.0, -0.7, -14.0), 0.0, 1.0, false, false)
	prop("lateral_sea_marker", Vector3(qx + 36.0, -0.8, 12.0), 0.0, 1.0, false, false)
	prop("lifebuoy", Vector3(qx - 0.75, 0.9, -1.0), 90.0, 1.0, false, false)
	for k in 6:
		prop(["Barrel_01", "wooden_crate_02", "wooden_crate_01"][k % 3], Vector3(qx - 3.0 - (k % 2) * 0.9, 0, -14.0 + (k / 2) * 0.8), r.randf() * 360.0, 1.0)
	_cart(Vector3(qx - 6.0, 0, 8.0), 1.2)
	for k in 4:
		prop("street_lamp_02", Vector3(qx - 1.2, 0, -18.0 + k * 12.0), 0.0, 1.0)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.4)
		l.light_energy = 1.2
		l.omni_range = 10.0
		l.position = Vector3(qx - 1.2, 3.6, -18.0 + k * 12.0)
		add_child(l)
	# dãy nhà mặt cảng nhìn ra biển (che hông các nhà phố đông)
	_row(Vector3(qx - 10.5, 0, -13.5), PI * 0.5, 10.5, 0.0)
	_row(Vector3(qx - 10.5, 0, 24.0), PI * 0.5, 10.5, 0.0)
	# hai mũi đất đá hai bên vịnh + bờ đá
	prop("coastal_cliff_01", Vector3(qx + 60.0, -3.0, -70.0), 10.0, 2.4, false, false)
	prop("coastal_cliff_01", Vector3(qx + 80.0, -3.0, 75.0), 190.0, 2.6, false, false)
	for k in 14:
		var side := -1.0 if k % 2 else 1.0
		prop("rock_face_01", Vector3(qx + 4.0 + k * 3.5, -2.0, side * (30.0 + r.randf() * 8.0)), r.randf() * 360.0, 2.0 + r.randf() * 1.5, false, false)
	for k in 6:
		prop("rock_face_01", Vector3(qx + 2.0 + r.randf() * 4.0, -2.2, -23.0 + k * 0.4 if k < 3 else 23.0 - (k - 3) * 0.4), r.randf() * 360.0, 1.3, false, false)
	# biển hiệu bến cảng
	bx(Vector3(qx - 2.6, 0, -0.5), Vector3(qx - 2.5, 2.4, -0.4), "timber", 2)
	bx(Vector3(qx - 3.4, 1.8, -0.53), Vector3(qx - 1.7, 2.3, -0.5), "paint_blue")
	label("PORT DE VALMONT", Vector3(qx - 2.55, 2.05, -0.535), PI, 40, Color(0.95, 0.92, 0.8))

func _golden_hour() -> void:
	# nắng chiều thấp phía tây (sau lưng thị trấn, chiếu ra biển), trời HDRI thật
	var root := get_parent()
	var sun := root.get_node_or_null("Moon") as DirectionalLight3D
	if sun:
		sun.light_color = Color(1.0, 0.72, 0.48)
		sun.light_energy = 1.25
		sun.shadow_enabled = true
		sun.shadow_opacity = 0.9
		sun.shadow_blur = 1.0
		sun.directional_shadow_max_distance = 70.0
		sun.rotation = Vector3(deg_to_rad(-16.0), deg_to_rad(-62.0), 0.0)
		sun.light_cull_mask = 0xFFFFFFFF
	var we := root.find_child("WorldEnvironment", false, false) as WorldEnvironment
	if we and we.environment:
		var env := we.environment
		var sky_mat := PanoramaSkyMaterial.new()
		sky_mat.panorama = load("res://assets/sky/kloppenheim_06_puresky_1k.hdr")
		sky_mat.energy_multiplier = 1.0
		var sky := Sky.new()
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.sky_rotation = Vector3(0, deg_to_rad(110.0), 0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = 0.32
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure = 0.82
		env.fog_enabled = true
		env.fog_light_color = Color(0.85, 0.62, 0.48)
		env.fog_density = 0.0016
		env.fog_sun_scatter = 0.25
		env.fog_aerial_perspective = 0.25
		env.adjustment_saturation = 1.0
		env.adjustment_contrast = 1.06
	# đèn đường bật nhưng dịu hơn lúc trời còn sáng
	for l in find_children("*", "OmniLight3D", true, false):
		(l as OmniLight3D).light_energy *= 0.55
