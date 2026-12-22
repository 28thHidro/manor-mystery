extends "res://scripts/world/manor/manor_dressing.gd"
## Nhà cổ ba gian Bắc Bộ — phòng mẫu (gian thờ + gian khách + buồng) và sân gạch.
## Trục: x chạy ngang mặt nhà (gian giữa x -1.8..1.8), z dương = phía trước (sân), y lên.

const VT := "res://assets/textures/vn/%s.png"
const BUILDER := preload("res://scripts/world/manor/manor_builder.gd")
const RIDGE := 5.6
const SLOPE := 0.825
const FRONT := 3.8       # mép hiên
const BACK := -2.8       # mặt trong tường hậu
const HW := 5.0          # nửa bề ngang (mặt trong tường hồi)
const YARD := -0.45

var _st := {}
var _mats := {}
var _wall_body: StaticBody3D
var _furn_body2: StaticBody3D

static func roof_y(z: float) -> float:
	return RIDGE - SLOPE * absf(z)

func _ready() -> void:
	_wall_body = StaticBody3D.new()
	_wall_body.name = "HouseCollision"
	add_child(_wall_body)
	_furn_body2 = StaticBody3D.new()
	_furn_body2.name = "FurnitureCollision"
	_furn_body2.collision_layer = 2
	_furn_body2.collision_mask = 0
	add_child(_furn_body2)
	_floor_and_walls()
	_frame()
	_roof()
	_front_doors()
	_altar()
	_middle_gian()
	_left_gian()
	_buong()
	_yard()
	_lights()
	_commit_meshes()
	for c in get_children():
		_stylize_tree(c)

# ============================ vật liệu ============================
func m(name: String) -> Material:
	if _mats.has(name):
		return _mats[name]
	var mt := StandardMaterial3D.new()
	mt.roughness = 0.85
	var tex := {"lim": 1.4, "go_sang": 1.4, "son": 1.0, "then": 1.0, "gach": 1.2, "voi": 2.4,
		"gach_tuong": 1.4, "ngoi": 1.1, "chieu": 1.6}
	if tex.has(name):
		mt.albedo_texture = load(VT % name)
		mt.uv1_triplanar = true
		mt.uv1_world_triplanar = true
		mt.uv1_triplanar_sharpness = 6.0
		var s: float = 1.0 / tex[name]
		mt.uv1_scale = Vector3(s, s, s)
		mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if name == "son":
			mt.roughness = 0.45
		if name in ["voi", "gach_tuong", "ngoi"]:
			mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		var cols := {"gold": Color(0.78, 0.58, 0.22), "stone": Color(0.46, 0.44, 0.4), "brass": Color(0.62, 0.46, 0.2),
			"porcelain": Color(0.86, 0.86, 0.82), "blue": Color(0.18, 0.28, 0.5), "curtain": Color(0.5, 0.1, 0.08),
			"net": Color(0.8, 0.78, 0.72, 0.16), "bamboo": Color(0.66, 0.58, 0.34), "leaf": Color(0.16, 0.3, 0.15),
			"trunk": Color(0.42, 0.38, 0.32), "sanh": Color(0.3, 0.2, 0.14), "orange": Color(0.9, 0.5, 0.12),
			"yellow": Color(0.9, 0.78, 0.2), "green_fruit": Color(0.4, 0.6, 0.2), "dark": Color(0.08, 0.06, 0.05),
			"pillow": Color(0.62, 0.16, 0.12), "non": Color(0.82, 0.74, 0.5)}
		mt.albedo_color = cols.get(name, Color.MAGENTA)
		if name in ["gold", "brass"]:
			mt.metallic = 0.6
			mt.roughness = 0.4
		if name == "net":
			mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	BUILDER.stylize(mt)
	_mats[name] = mt
	return mt

func _stylize_tree(nd: Node) -> void:
	if nd is MeshInstance3D:
		var mi := nd as MeshInstance3D
		if mi.mesh and mi.material_override == null:
			for i in mi.mesh.get_surface_count():
				var mt := mi.get_active_material(i)
				if mt is BaseMaterial3D:
					var d := (mt as BaseMaterial3D).duplicate() as BaseMaterial3D
					BUILDER.stylize(d)
					d.metallic = minf(d.metallic, 0.3)
					mi.set_surface_override_material(i, d)
	for c in nd.get_children():
		_stylize_tree(c)

# ============================ hình khối gộp ============================
func add(prim: PrimitiveMesh, xf: Transform3D, mat_name: String) -> void:
	if not _st.has(mat_name):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[mat_name] = s
	var tmp := ArrayMesh.new()
	tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, prim.get_mesh_arrays())
	_st[mat_name].append_from(tmp, 0, xf)

## solid: 0 = không va chạm, 1 = tường (camera cũng va), 2 = đồ đạc/cột (chỉ nhân vật va)
func bx(mn: Vector3, mx: Vector3, mat_name: String, solid := 0) -> void:
	var size := (mx - mn).abs()
	if size.x < 0.001 or size.y < 0.001 or size.z < 0.001:
		return
	bxf(Transform3D(Basis(), (mn + mx) * 0.5), size, mat_name, solid)

func bxf(xf: Transform3D, size: Vector3, mat_name: String, solid := 0) -> void:
	var b := BoxMesh.new()
	b.size = size
	add(b, xf, mat_name)
	if solid > 0:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		cs.transform = xf
		(_wall_body if solid == 1 else _furn_body2).add_child(cs)

func cy(p: Vector3, r: float, h: float, mat_name: String, solid := 0, seg := 14, r_top := -1.0) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r if r_top < 0 else r_top
	c.bottom_radius = r
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	add(c, Transform3D(Basis(), p + Vector3(0, h * 0.5, 0)), mat_name)
	if solid > 0:
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = r
		sh.height = h
		cs.shape = sh
		cs.position = p + Vector3(0, h * 0.5, 0)
		(_wall_body if solid == 1 else _furn_body2).add_child(cs)

## trụ nằm ngang dọc trục x (đòn tay, thượng lương)
func cyx(p: Vector3, r: float, length: float, mat_name: String) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = length
	c.radial_segments = 10
	c.rings = 1
	add(c, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), p), mat_name)

func sph(p: Vector3, r: float, mat_name: String, sy := 1.0) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0 * sy
	s.radial_segments = 12
	s.rings = 6
	add(s, Transform3D(Basis(), p), mat_name)

## lăng trụ từ đa giác lồi trong mặt (z, y), đùn theo x
func prism_x(pts: PackedVector2Array, x0: float, x1: float, mat_name: String, solid := true) -> void:
	var tmp := SurfaceTool.new()
	tmp.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	for i in range(1, n - 1):
		for t in [[0, i, i + 1, x1, 1.0], [0, i + 1, i, x0, -1.0]]:
			tmp.set_normal(Vector3(t[4], 0, 0))
			for k in [t[0], t[1], t[2]]:
				tmp.set_uv(pts[k])
				tmp.add_vertex(Vector3(t[3], pts[k].y, pts[k].x))
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var e := b - a
		var nn := Vector3(0, -e.x, e.y).normalized()
		var q := [Vector3(x0, a.y, a.x), Vector3(x1, a.y, a.x), Vector3(x1, b.y, b.x), Vector3(x0, b.y, b.x)]
		for idx: float in [0, 2, 1, 0, 3, 2]:
			tmp.set_normal(nn)
			tmp.add_vertex(q[idx])
	tmp.generate_tangents()
	var pm := MeshInstance3D.new()
	pm.mesh = tmp.commit()
	pm.material_override = m(mat_name)
	add_child(pm)
	if solid:
		var cs := CollisionShape3D.new()
		var sh := ConvexPolygonShape3D.new()
		var pv := PackedVector3Array()
		for p in pts:
			pv.append(Vector3(x0, p.y, p.x))
			pv.append(Vector3(x1, p.y, p.x))
		sh.points = pv
		cs.shape = sh
		_wall_body.add_child(cs)

func _commit_meshes() -> void:
	for k in _st:
		var s: SurfaceTool = _st[k]
		s.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.name = "Mesh_" + k
		mi.mesh = s.commit()
		mi.material_override = m(k)
		add_child(mi)
	_st.clear()

func board(tex: String, center: Vector3, yaw: float, w: float, h: float, unshaded := false) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = load(VT % tex)
	mt.roughness = 0.6
	if unshaded:
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mt
	mi.position = center
	mi.rotation.y = yaw
	add_child(mi)

# ============================ nền, tường ============================
func _floor_and_walls() -> void:
	# nền nhà lát gạch Bát Tràng, cao hơn sân
	bx(Vector3(-HW - 0.3, YARD - 0.2, BACK - 0.3), Vector3(HW + 0.3, 0.0, FRONT), "gach", 1)
	bx(Vector3(-HW - 0.3, YARD, FRONT - 0.25), Vector3(HW + 0.3, 0.01, FRONT + 0.02), "stone", 0)  # bó vỉa thềm
	bx(Vector3(-2.0, YARD, FRONT), Vector3(2.0, -0.22, FRONT + 0.42), "stone", 1)                 # bậc tam cấp
	# tường hậu: vôi vàng phía trong, gạch phía ngoài; hai cửa sổ song gỗ ở hai gian bên
	var top := roof_y(BACK) + 0.05
	var wz0 := BACK - 0.3
	var wz1 := BACK
	var holes := [[-3.85, -2.95], [2.95, 3.85]]
	var x := -HW
	for hseg in holes:
		bx(Vector3(x, 0, wz0), Vector3(hseg[0], top, wz1), "voi", 1)
		bx(Vector3(hseg[0], 0, wz0), Vector3(hseg[1], 1.2, wz1), "voi", 1)
		bx(Vector3(hseg[0], 2.1, wz0), Vector3(hseg[1], top, wz1), "voi", 1)
		bx(Vector3(hseg[0], 1.12, wz1 - 0.02), Vector3(hseg[1], 1.2, wz1 + 0.08), "lim")
		bx(Vector3(hseg[0], 2.1, wz1 - 0.02), Vector3(hseg[1], 2.18, wz1 + 0.06), "lim")
		var bars := 6
		for i in bars:
			var bxp: float = lerpf(hseg[0], hseg[1], (i + 0.5) / bars)
			bx(Vector3(bxp - 0.025, 1.2, wz0 + 0.1), Vector3(bxp + 0.025, 2.1, wz0 + 0.16), "lim", 1)
		x = hseg[1]
	bx(Vector3(x, 0, wz0), Vector3(HW, top, wz1), "voi", 1)
	bx(Vector3(-HW, 0, wz1), Vector3(HW, 0.22, wz1 + 0.03), "then")    # chân tường
	# tường hồi (đầu hồi bít đốc): lớp vôi trong + lớp gạch ngoài
	for sg: float in [-1.0, 1.0]:
		var pts := PackedVector2Array([Vector2(wz0, YARD), Vector2(FRONT, YARD), Vector2(FRONT, roof_y(FRONT) + 0.1),
			Vector2(0.0, RIDGE + 0.25), Vector2(wz0, roof_y(wz0) + 0.1)])
		var inner := sg * HW
		prism_x(pts, minf(inner, inner + sg * 0.06), maxf(inner, inner + sg * 0.06), "voi", false)
		prism_x(pts, minf(inner + sg * 0.06, inner + sg * 0.35), maxf(inner + sg * 0.06, inner + sg * 0.35), "gach_tuong")
		# tranh / đồ treo sẽ đặt ở mặt trong
	# ngưỡng / cột trụ đầu hồi phía trước (trụ biểu)
	for sg: float in [-1.0, 1.0]:
		bx(Vector3(sg * HW - 0.05 if sg < 0 else HW - 0.05, YARD, FRONT - 0.3), Vector3(sg * HW + 0.4 if sg > 0 else -HW + 0.05, 3.1, FRONT + 0.15), "gach_tuong", 1)
		bx(Vector3(-HW - 0.45 if sg < 0 else HW - 0.05, 3.1, FRONT - 0.35), Vector3(-HW + 0.05 if sg < 0 else HW + 0.45, 3.3, FRONT + 0.2), "voi")

# ============================ bộ khung gỗ ============================
const ROWS := [[3.4, 0.12, "hien"], [2.2, 0.14, "quan"], [0.9, 0.17, "cai"], [-0.9, 0.17, "cai"], [-2.2, 0.14, "quan"]]

func col_top(z: float) -> float:
	return roof_y(z) - 0.32

func _frame() -> void:
	for xv in [-HW + 0.12, -1.8, 1.8, HW - 0.12]:
		for r in ROWS:
			var z: float = r[0]
			var rad: float = r[1]
			var h := col_top(z)
			cy(Vector3(xv, 0, z), rad + 0.09, 0.14, "stone", 0, 8)                 # chân tảng
			cy(Vector3(xv, 0.14, z), rad, h - 0.14, "lim", 2, 14, rad * 0.9)
		# vì kèo: câu đầu, quá giang, kẻ, trụ trốn
		var hc := col_top(0.9)
		bx(Vector3(xv - 0.1, hc - 0.05, -1.05), Vector3(xv + 0.1, hc + 0.24, 1.05), "lim")
		for sg: float in [-1.0, 1.0]:
			var hq := col_top(2.2)
			bx(Vector3(xv - 0.09, hq - 0.04, minf(sg * 0.9, sg * 2.35)), Vector3(xv + 0.09, hq + 0.18, maxf(sg * 0.9, sg * 2.35)), "lim")
			# trụ trốn đỡ đòn tay giữa mái
			for zt: float in [1.55]:
				var zz: float = sg * zt
				bx(Vector3(xv - 0.07, hq + 0.18, zz - 0.07), Vector3(xv + 0.07, roof_y(zz) - 0.2, zz + 0.07), "lim")
			# kẻ: thanh xiên từ cột quân ra quá cột hiên đỡ mái hiên
			var a := Vector3(xv, col_top(2.2) - 0.25, sg * 2.2)
			var b := Vector3(xv, roof_y(sg * 4.0) - 0.2, sg * 4.0)
			if sg < 0:
				b = Vector3(xv, roof_y(-2.9) - 0.2, -2.9)
			var mid := (a + b) * 0.5
			var d := b - a
			var ang := atan2(-d.y, absf(d.z))
			var basis := Basis(Vector3.RIGHT, ang * (1.0 if sg > 0 else -1.0))
			bxf(Transform3D(basis, mid), Vector3(0.14, 0.2, d.length()), "lim")
		# trụ trốn trên câu đầu đỡ thượng lương (con đội)
		bx(Vector3(xv - 0.08, hc + 0.24, -0.08), Vector3(xv + 0.08, RIDGE - 0.25, 0.08), "lim")
		bx(Vector3(xv - 0.12, hc + 0.24, -0.45), Vector3(xv + 0.12, hc + 0.5, 0.45), "lim")
	# xà dọc nối đầu cột theo từng hàng
	for r in ROWS:
		var z: float = r[0]
		var h := col_top(z)
		bx(Vector3(-HW, h - 0.32, z - 0.07), Vector3(HW, h - 0.1, z + 0.07), "lim")

func _roof() -> void:
	var th := atan(SLOPE)
	for sg: float in [1.0, -1.0]:
		var zend := 4.25 if sg > 0 else -3.35
		var a := Vector3(0, RIDGE, 0)
		var b := Vector3(0, roof_y(zend), zend)
		var mid := (a + b) * 0.5
		var length := (b - a).length()
		var basis := Basis(Vector3.RIGHT, th if sg > 0 else -th)
		var n := basis * Vector3.UP
		# lớp ngói (nhìn từ dưới lên thấy mặt ngói + mè)
		bxf(Transform3D(basis, mid + n * 0.06), Vector3(2 * HW + 0.9, 0.08, length), "ngoi", 1)
		# rui gỗ chạy theo dốc mái
		var xr := -HW
		while xr <= HW:
			bxf(Transform3D(basis, mid + Vector3(xr, 0, 0) - n * 0.01), Vector3(0.06, 0.05, length), "lim")
			xr += 0.42
		# đòn tay (hoành) dọc nhà
		var zz := 0.45
		while zz < absf(zend) - 0.1:
			cyx(Vector3(0, roof_y(zz) - 0.12, sg * zz), 0.065, 2 * HW + 0.6, "lim")
			zz += 0.68
		# mép mái: diềm gỗ
		bxf(Transform3D(basis, b + n * 0.02 + Vector3(0, -0.05, 0)), Vector3(2 * HW + 0.9, 0.16, 0.08), "then")
	cyx(Vector3(0, RIDGE - 0.12, 0), 0.11, 2 * HW + 0.6, "lim")       # thượng lương
	bx(Vector3(-HW - 0.55, RIDGE + 0.08, -0.22), Vector3(HW + 0.55, RIDGE + 0.4, 0.22), "voi")  # bờ nóc
	for sg: float in [-1.0, 1.0]:
		bx(Vector3(sg * (HW + 0.3) - 0.2, RIDGE + 0.08, -0.25), Vector3(sg * (HW + 0.3) + 0.2, RIDGE + 0.75, 0.25), "voi")  # đầu kìm
	# đỡ mặt dưới phần mái ngoài tường hậu
	bx(Vector3(-HW, roof_y(-3.1), -3.15), Vector3(HW, roof_y(-3.1) + 0.05, -3.05), "lim")

# ============================ cửa bức bàn ============================
func _panel(x0: float, x1: float, z: float, solid: bool) -> void:
	var t := 0.06
	var h := 2.75
	var col := 1 if solid else 0
	bx(Vector3(x0, 0.12, z - t), Vector3(x0 + 0.06, h, z + t), "lim", col)
	bx(Vector3(x1 - 0.06, 0.12, z - t), Vector3(x1, h, z + t), "lim", col)
	bx(Vector3(x0, 0.12, z - t * 0.6), Vector3(x1, 0.95, z + t * 0.6), "lim", col)      # ván bưng dưới
	bx(Vector3(x0, 0.95, z - t), Vector3(x1, 1.02, z + t), "then")
	bx(Vector3(x0, 2.55, z - t * 0.6), Vector3(x1, h, z + t * 0.6), "lim", col)          # lá đố trên
	bx(Vector3(x0, 1.02, z - 0.02), Vector3(x1, 2.55, z + 0.02), "dark" if solid else "lim", 0)
	var n := 5
	for i in n:
		var xp := lerpf(x0 + 0.06, x1 - 0.06, (i + 0.5) / n)
		bx(Vector3(xp - 0.018, 1.02, z - t * 0.8), Vector3(xp + 0.018, 2.55, z + t * 0.8), "go_sang")   # song cửa
	for yy: float in [1.5, 2.05]:
		bx(Vector3(x0, yy, z - t * 0.8), Vector3(x1, yy + 0.04, z + t * 0.8), "go_sang")

func _front_doors() -> void:
	var z := 2.2
	# ngưỡng cửa và khung trên suốt mặt nhà
	bx(Vector3(-HW, 0.0, z - 0.09), Vector3(HW, 0.12, z + 0.09), "lim")
	bx(Vector3(-HW, 2.75, z - 0.08), Vector3(HW, 2.92, z + 0.08), "lim")
	for sg: float in [-1.0, 1.0]:
		# hai gian bên: cửa đóng, ô trên có chấn song (ánh trăng lọt vào)
		for i in 4:
			var a := 1.8 + 0.15 + i * 0.75
			_panel(sg * a if sg > 0 else sg * (a + 0.75), sg * (a + 0.75) if sg > 0 else sg * a, z, true)
		# ô thoáng phía trên khung: song gỗ
		var xa := sg * 1.95
		var xb := sg * (HW - 0.12)
		for k in 10:
			var xp: float = lerpf(minf(xa, xb), maxf(xa, xb), (k + 0.5) / 10.0)
			bx(Vector3(xp - 0.02, 2.92, z - 0.04), Vector3(xp + 0.02, col_top(z) - 0.32, z + 0.04), "lim")
	# gian giữa: cánh mở, gấp về hai bên sát cột
	for sg: float in [-1.0, 1.0]:
		for k in 2:
			var zz := z - 0.15 - k * 0.12
			var xs := sg * (1.8 - 0.2)
			bx(Vector3(xs - 0.03, 0.12, zz - 0.86), Vector3(xs + 0.03, 2.75, zz), "lim", 2)
			bx(Vector3(xs - 0.035, 1.02, zz - 0.8), Vector3(xs + 0.035, 2.55, zz - 0.06), "go_sang")
	# bậu cửa: hai tấm câu đối trên cột cái trước
	for sg: float in [-1.0, 1.0]:
		board("cau_doi", Vector3(sg * 1.8, 2.45, 0.9 + 0.185), 0.0, 0.26, 2.0)

# ============================ gian thờ ============================
func _altar() -> void:
	var z0 := BACK
	# hương án cao sơn son, viền thếp vàng
	bx(Vector3(-1.1, 0, z0 + 0.02), Vector3(1.1, 1.3, z0 + 0.62), "son", 2)
	bx(Vector3(-1.18, 1.3, z0), Vector3(1.18, 1.38, z0 + 0.7), "then")
	bx(Vector3(-1.05, 0.15, z0 + 0.62), Vector3(1.05, 0.2, z0 + 0.64), "gold")
	bx(Vector3(-1.05, 1.12, z0 + 0.62), Vector3(1.05, 1.2, z0 + 0.64), "gold")
	for xx: float in [-0.55, 0.0, 0.55]:
		bx(Vector3(xx - 0.2, 0.35, z0 + 0.62), Vector3(xx + 0.2, 0.95, z0 + 0.635), "gold")
		bx(Vector3(xx - 0.16, 0.39, z0 + 0.63), Vector3(xx + 0.16, 0.91, z0 + 0.645), "son")
	# khám thờ phía sau
	bx(Vector3(-0.6, 1.38, z0 + 0.05), Vector3(0.6, 2.35, z0 + 0.4), "son")
	bx(Vector3(-0.68, 2.35, z0), Vector3(0.68, 2.48, z0 + 0.46), "gold")
	bx(Vector3(-0.5, 1.45, z0 + 0.4), Vector3(0.5, 2.25, z0 + 0.405), "dark")
	board("anh_tho", Vector3(0, 1.82, z0 + 0.42), 0.0, 0.36, 0.48)
	# bát hương, đèn, mâm bồng, lọ hoa
	cy(Vector3(0, 1.38, z0 + 0.55), 0.1, 0.13, "porcelain", 0, 16, 0.12)
	bx(Vector3(-0.1, 1.5, z0 + 0.54), Vector3(0.1, 1.51, z0 + 0.56), "dark")
	for k in 5:
		var xs := -0.04 + k * 0.02
		bx(Vector3(xs - 0.003, 1.5, z0 + 0.55), Vector3(xs + 0.003, 1.78, z0 + 0.556), "pillow")
	for sg: float in [-1.0, 1.0]:
		cy(Vector3(sg * 0.85, 1.38, z0 + 0.45), 0.07, 0.04, "brass", 0, 10)
		cy(Vector3(sg * 0.85, 1.42, z0 + 0.45), 0.02, 0.42, "brass", 0, 8)
		candle(Vector3(sg * 0.85, 1.84, z0 + 0.45), true, 0.6, 4.5)
		prop("brass_vase_01", Vector3(sg * 0.5, 1.38, z0 + 0.3), 0.0, 1.0, false)
		# mâm bồng ngũ quả
		cy(Vector3(sg * 0.32, 1.38, z0 + 0.55), 0.05, 0.14, "son", 0, 10, 0.04)
		cy(Vector3(sg * 0.32, 1.52, z0 + 0.55), 0.16, 0.03, "son", 0, 16)
		for f in 6:
			var a := f * TAU / 6.0
			var fm: String = ["orange", "yellow", "green_fruit"][f % 3]
			sph(Vector3(sg * 0.32 + cos(a) * 0.08, 1.6, z0 + 0.55 + sin(a) * 0.08), 0.05, fm)
		sph(Vector3(sg * 0.32, 1.68, z0 + 0.55), 0.06, "orange")
	# án thư thấp phía trước, có đỉnh đồng ở giữa
	bx(Vector3(-0.9, 0, z0 + 0.8), Vector3(0.9, 0.08, z0 + 1.3), "then", 2)
	bx(Vector3(-0.95, 0.85, z0 + 0.75), Vector3(0.95, 0.93, z0 + 1.35), "then", 2)
	for sx: float in [-0.85, 0.85]:
		for sz in [z0 + 0.82, z0 + 1.28]:
			bx(Vector3(sx - 0.04, 0, sz - 0.04), Vector3(sx + 0.04, 0.85, sz + 0.04), "then")
	# đỉnh đồng ba chân
	var dp := Vector3(0, 0.93, z0 + 1.05)
	for k in 3:
		var a := k * TAU / 3.0
		cy(dp + Vector3(cos(a) * 0.09, 0, sin(a) * 0.09), 0.018, 0.1, "brass", 0, 6)
	sph(dp + Vector3(0, 0.2, 0), 0.13, "brass", 0.8)
	cy(dp + Vector3(0, 0.29, 0), 0.08, 0.06, "brass", 0, 12, 0.06)
	sph(dp + Vector3(0, 0.38, 0), 0.05, "brass")
	for sg: float in [-1.0, 1.0]:
		bx(dp + Vector3(sg * 0.1 - 0.012, 0.25, -0.01), dp + Vector3(sg * 0.1 + 0.012, 0.36, 0.01), "brass")
	for k in 3:
		cy(Vector3(-0.6 + k * 0.08, 0.93, z0 + 1.15), 0.03, 0.04, "porcelain", 0, 10, 0.035)
	# hoành phi trên câu đầu, câu đối trên cột cái sau
	board("hoanh_phi", Vector3(0, 4.15, -0.9 + 0.2), 0.0, 2.6, 0.65)
	bx(Vector3(-1.35, 3.8, -0.9 + 0.15), Vector3(1.35, 4.5, -0.9 + 0.19), "then")
	for sg: float in [-1.0, 1.0]:
		board("cau_doi", Vector3(sg * 1.8, 2.5, -0.9 + 0.185), 0.0, 0.26, 2.1)
	# nhang khói nhẹ
	_dust(Vector3(0, 2.2, z0 + 0.6), Vector3(0.6, 1.2, 0.4))

# ============================ gian giữa: sập gụ ============================
func _middle_gian() -> void:
	var c := Vector3(0, 0, 0.15)
	bx(c + Vector3(-1.0, 0, -0.65), c + Vector3(1.0, 0.42, 0.65), "then", 2)
	bx(c + Vector3(-1.05, 0.42, -0.7), c + Vector3(1.05, 0.48, 0.7), "lim", 2)
	bx(c + Vector3(-0.95, 0.03, 0.651), c + Vector3(0.95, 0.38, 0.66), "gold")
	bx(c + Vector3(-0.9, 0.07, 0.66), c + Vector3(0.9, 0.34, 0.67), "then")
	bx(c + Vector3(-0.98, 0.48, -0.66), c + Vector3(0.98, 0.49, 0.66), "chieu")
	# khay trà, ấm tích trong giỏ, đèn dầu
	bx(c + Vector3(-0.25, 0.49, -0.2), c + Vector3(0.25, 0.53, 0.15), "son")
	prop("tea_set_01", c + Vector3(0, 0.53, -0.03), 15.0, 0.9, false)
	prop("vintage_oil_lamp", c + Vector3(0.6, 0.49, -0.35), 0.0, 0.8, false)
	var l := OmniLight3D.new()
	l.set_script(FLICKER)
	l.light_color = Color(1, 0.68, 0.35)
	l.light_energy = 0.8
	l.omni_range = 6.0
	l.shadow_enabled = true
	l.position = c + Vector3(0.6, 0.95, -0.35)
	add_child(l)
	# điếu cày dựng cạnh sập
	cy(c + Vector3(-1.15, 0, 0.55), 0.035, 0.75, "bamboo", 0, 8)
	cy(c + Vector3(-1.15, 0.55, 0.62), 0.012, 0.15, "bamboo", 0, 6)
	# hai ghế đẩu tre
	for sx: float in [-1.25, 1.25]:
		cy(c + Vector3(sx, 0, -0.6), 0.16, 0.38, "bamboo", 2, 10, 0.15)
	# chiếu cạp điều trải trước bàn thờ
	bx(Vector3(-0.9, 0.0, BACK + 1.4), Vector3(0.9, 0.012, BACK + 2.4), "chieu")

# ============================ gian bên trái: tiếp khách ============================
func _left_gian() -> void:
	var cx := -3.4
	# tràng kỷ + bàn trà kiểu cũ
	prop("chinese_tea_table", Vector3(cx, 0, 0.0), 90.0, 1.1)
	prop("chinese_armchair", Vector3(cx - 0.9, 0, -0.3), 90.0, 1.0)
	prop("chinese_armchair", Vector3(cx - 0.9, 0, 0.5), 90.0, 1.0)
	prop("chinese_armchair", Vector3(cx + 0.9, 0, 0.1), -90.0, 1.0)
	prop("wicker_basket_01", Vector3(cx, 0.5, 0.1), 0.0, 0.7, false)
	# tủ chè sát tường hậu, lục bình, đồng hồ
	prop("chinese_cabinet", Vector3(cx, 0, BACK + 0.32), 0.0, 1.0)
	prop("antique_ceramic_vase_01", Vector3(cx - 1.2, 0, BACK + 0.35), 0.0, 1.7)
	prop("antique_ceramic_vase_01", Vector3(cx + 1.2, 0, BACK + 0.35), 0.0, 1.7)
	# phản gỗ sát hồi, trải chiếu, gối xếp
	var p := Vector3(-HW + 0.75, 0, 0.6)
	bx(p + Vector3(-0.65, 0, -1.0), p + Vector3(0.65, 0.5, 1.0), "lim", 2)
	bx(p + Vector3(-0.6, 0.5, -0.95), p + Vector3(0.6, 0.51, 0.95), "chieu")
	bx(p + Vector3(-0.45, 0.51, -0.9), p + Vector3(0.2, 0.62, -0.6), "pillow")
	# tranh Đông Hồ, nón lá treo trên tường hồi
	board("dong_ho", Vector3(-HW + 0.01, 2.2, -0.6), PI * 0.5, 0.6, 0.8)
	board("dong_ho", Vector3(-HW + 0.01, 2.2, 1.0), PI * 0.5, 0.6, 0.8)
	var non := CylinderMesh.new()
	non.top_radius = 0.0
	non.bottom_radius = 0.22
	non.height = 0.16
	non.radial_segments = 18
	add(non, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-HW + 0.1, 1.75, 0.2)), "non")
	# chum sành dưới hiên
	for i in 2:
		var q := Vector3(-3.9 + i * 0.75, 0, 3.0)
		cy(q, 0.22, 0.12, "sanh", 2, 14, 0.32)
		cy(q + Vector3(0, 0.12, 0), 0.32, 0.4, "sanh", 0, 14, 0.24)
		cy(q + Vector3(0, 0.52, 0), 0.24, 0.06, "sanh", 0, 14, 0.25)
	prop("wooden_bucket_01", Vector3(-2.6, 0, 3.1), 30.0, 1.0)

# ============================ buồng (gian phải, sau vách) ============================
func _buong() -> void:
	var x := 1.8 + 0.18
	var top := 3.4
	# vách ván gỗ có cửa buồng, rèm đỏ buông một nửa
	bx(Vector3(x - 0.04, 0, BACK), Vector3(x + 0.04, top, -0.55), "lim", 1)
	bx(Vector3(x - 0.04, 0, 0.55), Vector3(x + 0.04, top, 2.1), "lim", 1)
	bx(Vector3(x - 0.04, 2.3, -0.55), Vector3(x + 0.04, top, 0.55), "lim", 1)
	bx(Vector3(x - 0.06, 2.22, -0.62), Vector3(x + 0.06, 2.3, 0.62), "then")
	for zz: float in [-1.9, -1.0, 1.0, 1.7]:
		bx(Vector3(x - 0.06, 0, zz - 0.03), Vector3(x + 0.06, top, zz + 0.03), "then")
	bx(Vector3(x - 0.055, 1.0, BACK), Vector3(x + 0.055, 1.05, 2.1), "then")
	bx(Vector3(x - 0.02, 0.05, 0.0), Vector3(x + 0.02, 2.22, 0.5), "curtain")
	# trong buồng: giường gỗ có màn, rương, gương
	var g := Vector3(3.6, 0, -1.6)
	bx(g + Vector3(-0.9, 0, -0.95), g + Vector3(0.9, 0.48, 0.95), "lim", 2)
	bx(g + Vector3(-0.85, 0.48, -0.9), g + Vector3(0.85, 0.5, 0.9), "chieu")
	for sx: float in [-0.9, 0.9]:
		for sz: float in [-0.95, 0.95]:
			bx(g + Vector3(sx - 0.03, 0, sz - 0.03), g + Vector3(sx + 0.03, 2.0, sz + 0.03), "lim")
	bx(g + Vector3(-0.9, 1.98, -0.95), g + Vector3(0.9, 2.0, 0.95), "net")
	bx(g + Vector3(-0.9, 0.5, 0.94), g + Vector3(0.9, 1.98, 0.95), "net")
	bx(g + Vector3(0.89, 0.5, -0.95), g + Vector3(0.9, 1.98, 0.95), "net")
	bx(g + Vector3(-0.6, 0.5, -0.85), g + Vector3(0.6, 0.62, -0.55), "pillow")
	prop("vintage_suitcase", Vector3(2.6, 0, 1.4), 80.0, 1.0)
	var r := Vector3(4.4, 0, 1.2)
	bx(r + Vector3(-0.28, 0, -0.5), r + Vector3(0.28, 0.5, 0.5), "son", 2)
	bx(r + Vector3(-0.3, 0.5, -0.52), r + Vector3(0.3, 0.56, 0.52), "then")
	for zz: float in [-0.3, 0.3]:
		bx(r + Vector3(-0.29, 0.05, zz - 0.03), r + Vector3(0.29, 0.55, zz + 0.03), "brass")
	prop("ornate_mirror_01", Vector3(HW - 0.02, 1.6, 0.5), -90.0, 0.8, false, false)
	candle(Vector3(4.4, 0.62, 1.2), true, 0.5, 3.0)

# ============================ sân gạch ============================
func _yard() -> void:
	bx(Vector3(-10, YARD - 0.3, FRONT), Vector3(10, YARD, 16), "gach", 1)
	# tường bao thấp, cổng ngõ hai trụ
	for sg: float in [-1.0, 1.0]:
		bx(Vector3(sg * 10 - 0.15, YARD, FRONT), Vector3(sg * 10 + 0.15, 1.0, 16), "gach_tuong", 1)
		bx(Vector3(minf(sg * 1.2, sg * 10), YARD, 15.85), Vector3(maxf(sg * 1.2, sg * 10), 1.0, 16.15), "gach_tuong", 1)
		bx(Vector3(sg * 1.2 - 0.3, YARD, 15.7), Vector3(sg * 1.2 + 0.3, 2.2, 16.3), "voi", 1)
		bx(Vector3(sg * 1.2 - 0.38, 2.2, 15.62), Vector3(sg * 1.2 + 0.38, 2.35, 16.38), "gach_tuong")
	# hàng cau
	for p: Vector3 in [Vector3(-7.5, YARD, 8.0), Vector3(-6.2, YARD, 11.5), Vector3(7.2, YARD, 9.0), Vector3(6.0, YARD, 12.5)]:
		_cau(p)
	# chuối góc sân, chõng tre
	_chuoi(Vector3(8.5, YARD, 5.0))
	_chuoi(Vector3(-8.6, YARD, 14.5))
	var ch := Vector3(-4.5, YARD, 6.5)
	bx(ch + Vector3(-0.9, 0.42, -0.4), ch + Vector3(0.9, 0.47, 0.4), "bamboo", 2)
	for sx: float in [-0.8, 0.8]:
		for sz: float in [-0.33, 0.33]:
			cy(ch + Vector3(sx, 0, sz), 0.03, 0.42, "bamboo", 0, 6)
	for k in 9:
		bx(ch + Vector3(-0.9, 0.47, -0.38 + k * 0.095), ch + Vector3(0.9, 0.49, -0.34 + k * 0.095), "bamboo")
	# đèn lồng treo hiên
	for sx: float in [-1.0, 1.0]:
		var lp := Vector3(sx * 1.0, 2.25, 3.4)
		cy(lp + Vector3(0, 0.42, 0), 0.006, 0.18, "dark", 0, 4)
		var lan := CylinderMesh.new()
		lan.top_radius = 0.13
		lan.bottom_radius = 0.13
		lan.height = 0.36
		lan.radial_segments = 14
		var mi := MeshInstance3D.new()
		mi.mesh = lan
		mi.material_override = color_mat(Color(0.85, 0.2, 0.1), 0.6, 1.6)
		mi.position = lp + Vector3(0, 0.25, 0)
		add_child(mi)
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.45, 0.25)
		l.light_energy = 0.7
		l.omni_range = 4.5
		l.position = lp + Vector3(0, 0.1, 0)
		add_child(l)

func _cau(p: Vector3) -> void:
	var h := 7.0 + fmod(absf(p.x) * 3.1, 1.2)
	var lean := Vector3(fmod(p.z, 0.5) - 0.25, 0, 0.2)
	var segs := 6
	for i in segs:
		var a := p + lean * (float(i) / segs) * h * 0.08 + Vector3(0, h * i / segs, 0)
		cy(a, 0.12 - 0.006 * i, h / segs + 0.02, "trunk", 2 if i == 0 else 0, 8, 0.115 - 0.006 * i)
		bx(a + Vector3(-0.13, h / segs - 0.03, -0.13), a + Vector3(0.13, h / segs, 0.13), "sanh")
	var top := p + lean * h * 0.08 + Vector3(0, h, 0)
	sph(top + Vector3(0, -0.2, 0), 0.16, "leaf", 2.0)
	for i in 10:
		var yaw := i * TAU / 10.0 + p.x
		var pos := top
		var pitch := -0.6 + 0.25 * (i % 2)
		for k in 4:
			var bs := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
			var fr := BoxMesh.new()
			fr.size = Vector3(0.5 - k * 0.08, 0.015, 0.62)
			add(fr, Transform3D(bs, pos + bs * Vector3(0, 0, 0.3)), "leaf")
			pos += bs * Vector3(0, 0, 0.6)
			pitch += 0.32

func _chuoi(p: Vector3) -> void:
	cy(p, 0.16, 2.2, "trunk", 2, 8, 0.12)
	for i in 6:
		var a := i * TAU / 6.0 + 0.3
		var lf := BoxMesh.new()
		lf.size = Vector3(0.7, 0.02, 2.0)
		var bs := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.35 - 0.1 * (i % 2))
		add(lf, Transform3D(bs, p + Vector3(0, 2.2, 0) + bs * Vector3(0, 0, 0.8)), "leaf")

func _lights() -> void:
	# ánh trăng lọt qua cửa giữa (phòng mẫu: cho phép chiếu cả trong nhà, mái che phần lớn)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.55, 0.62, 0.85)
	lamp.light_energy = 0.35
	lamp.omni_range = 9.0
	lamp.position = Vector3(0, 2.0, 5.5)
	add_child(lamp)
