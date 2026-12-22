@tool
extends Node3D
## Dựng kiến trúc biệt thự Lumière từ ManorLayout: tường (mỗi phòng một lớp giấy dán riêng),
## sàn + trần, cửa, cửa sổ, cầu thang, lan can, mái, mặt tiền, sân vườn.
## Hình khối gộp theo vật liệu thành vài mesh lớn → ít lệnh vẽ, chạy nhẹ trên iPhone.
## Mở scene trong Godot là thấy ngay (script @tool).

## Sơ đồ nhà (mặc định biệt thự chương 1); có thể thay bằng sơ đồ khác (vd tầng trệt mẫu)
@export var layout_script: Script
## Chỉ dựng phần trong nhà (bỏ vườn, mặt tiền, mái) — dùng cho cảnh thử nghiệm
@export var interior_only := false
var L: Script = preload("res://scripts/data/manor_layout.gd")
const T := 0.12            # độ dày một lớp tường
const TEX := "res://assets/textures/"
const ACG := "res://assets/textures/acg/"

## Vật liệu ảnh chụp thật từ ambientCG (CC0): màu + pháp tuyến + độ nhám
func _acg(m: StandardMaterial3D, id: String, scale: float, tint := Color(1, 1, 1)) -> void:
	m.albedo_texture = load(ACG + id + "_color.jpg")
	m.albedo_color = tint
	if ResourceLoader.exists(ACG + id + "_normal.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(ACG + id + "_normal.jpg")
	if ResourceLoader.exists(ACG + id + "_rough.jpg"):
		m.roughness_texture = load(ACG + id + "_rough.jpg")
		m.roughness = 1.0
	m.uv1_scale = Vector3(scale, scale, scale)

var _mats := {}
var _tools := {}           # "nhóm/vật liệu" → SurfaceTool (gộp theo từng phòng để mỗi phòng nhận đèn riêng)
var _group := "misc"
## Vườn thấp hơn nền nhà (nhà xây trên nền cao, có bậc thềm dẫn lên)
const GY := -0.6
var _yoff := 0.0
var _body: StaticBody3D
var built := false

func _ready() -> void:
	build()

func build() -> void:
	if layout_script:
		L = layout_script
	for c in get_children():
		c.queue_free()
	_tools.clear()
	_body = StaticBody3D.new()
	_body.name = "Collision"
	add_child(_body)
	for r in L.ROOMS:
		if r.get("outdoor", false):
			continue
		_group = r["id"]
		_room_walls(r)
		_room_slab(r)
		_room_light(r)
		if r.get("roof", false):
			_group = "exterior"
			_roof(r)
	if not interior_only:
		_group = "exterior"
		_exterior()
		_group = "garden"
		_yoff = GY
		_garden()
		_yoff = 0.0
		_group = "exterior"
		_front_steps()
	var si := 0
	for s in L.STAIRS:
		_group = "stair%d" % si
		si += 1
		_stair(s[0], s[1], s[2])
	for rl in L.RAILINGS:
		_group = "rail_" + rl[0]
		var y: float = L.floor_y(rl[0])
		_railing(Vector3(rl[1], y, rl[2]), Vector3(rl[3], y, rl[4]))
	for d in L.DOORS:
		_group = "doors_" + d[0]
		_door_decor(d)
	for w in L.WINDOWS:
		_group = w[2]
		_window(w)
	_commit()
	built = true

# ============================ Vật liệu ============================
func mat(name: String) -> Material:
	if _mats.has(name):
		return _mats[name]
	var m := StandardMaterial3D.new()
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.roughness = 0.85
	match name:
		"green", "red", "blue", "cream":
			m.albedo_texture = load(TEX + "wall_%s_albedo.png" % name)
			m.normal_enabled = true
			m.normal_texture = load(TEX + "wall_%s_normal.png" % name)
			m.normal_scale = 0.6
			m.uv1_scale = Vector3(0.5, 1.0 / 4.6, 0.5)
			m.uv1_triplanar_sharpness = 4.0
		"plaster":
			_acg(m, "Plaster001", 0.5, Color(0.82, 0.78, 0.7))
		"ceiling":
			_acg(m, "Plaster004", 0.4, Color(0.62, 0.58, 0.52))
		"marble":
			_acg(m, "Tiles074", 0.42, Color(0.8, 0.78, 0.75))
		"parquet":
			_acg(m, "WoodFloor043", 0.4, Color(0.85, 0.75, 0.68))
		"kitchen":
			_acg(m, "Tiles074", 0.8, Color(0.85, 0.83, 0.8))
		"planks", "planks_wall":
			if name == "planks":
				_acg(m, "Planks021", 0.4, Color(0.55, 0.45, 0.38))
			else:
				_acg(m, "WoodSiding008", 0.45, Color(0.75, 0.65, 0.58))
		"cellar":
			_acg(m, "Bricks074", 0.45, Color(0.6, 0.55, 0.5))
		"stone_ext":
			_acg(m, "PaintedPlaster010", 0.25, Color(0.78, 0.76, 0.72))
		"roof":
			_acg(m, "RoofingTiles013A", 0.45, Color(0.75, 0.75, 0.8))
		"grass":
			_acg(m, "Grass004", 0.3, Color(0.55, 0.62, 0.5))
		"gravel":
			_acg(m, "Gravel023", 0.5, Color(0.6, 0.58, 0.55))
		"hedge":
			m.albedo_texture = load(TEX + "grass_albedo.png")
			m.albedo_color = Color(0.55, 0.75, 0.5)
			m.uv1_scale = Vector3(0.6, 0.6, 0.6)
			m.roughness = 1.0
		"wood":
			m.albedo_texture = load(TEX + "wood_dark_albedo.png")
			m.uv1_scale = Vector3(0.8, 0.8, 0.8)
			m.roughness = 0.6
		"door":
			m.albedo_texture = load(TEX + "wood_dark_albedo.png")
			m.albedo_color = Color(0.8, 0.65, 0.55)
			m.uv1_scale = Vector3(0.6, 0.6, 0.6)
		"carpet":
			m.albedo_texture = load(TEX + "carpet_red_albedo.png")
			m.uv1_triplanar = false
			m.uv1_world_triplanar = false
			m.roughness = 1.0
		"iron":
			m.uv1_triplanar = false
			m.albedo_color = Color(0.06, 0.06, 0.07)
			m.metallic = 0.6
			m.roughness = 0.5
		"gold":
			m.uv1_triplanar = false
			m.albedo_color = Color(0.75, 0.56, 0.26)
			m.metallic = 0.8
			m.roughness = 0.35
		"glass":
			m.uv1_triplanar = false
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(0.55, 0.65, 0.75, 0.12)
			m.roughness = 0.05
			m.metallic_specular = 0.9
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"glass_warm":
			m.uv1_triplanar = false
			m.albedo_color = Color(0.4, 0.3, 0.15)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.7, 0.35)
			m.emission_energy_multiplier = 1.4
		"curtain_red", "curtain_green":
			m.uv1_triplanar = false
			_acg(m, "Fabric030", 0.0, Color(0.45, 0.09, 0.1) if name == "curtain_red" else Color(0.14, 0.26, 0.2))
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3(1.5, 1.5, 1.5)
		"lena_paper":
			m.albedo_texture = load(TEX + "lena_paper_albedo.jpg")
			m.uv1_scale = Vector3(0.9, 0.9, 0.9)
			m.roughness = 1.0
		"lena_floor":
			m.albedo_texture = load(TEX + "lena_floor_albedo.jpg")
			m.uv1_scale = Vector3(0.45, 0.45, 0.45)
			m.roughness = 0.75
		"painted_wood", "painted_wood_dark", "cream_paint":
			m.albedo_texture = load(TEX + "painted_wood_albedo.jpg")
			m.uv1_scale = Vector3(1.2, 1.2, 1.2)
			m.roughness = 0.6
			if name == "painted_wood_dark":
				m.albedo_color = Color(0.6, 0.55, 0.52)
			elif name == "cream_paint":
				m.albedo_texture = load(TEX + "plaster_albedo.png")
				m.albedo_color = Color(1.25, 1.18, 1.05)
				m.roughness = 0.8
		"trial_floor":
			m.albedo_texture = load(TEX + "trial_floor_albedo.jpg")
			m.uv1_scale = Vector3(1.0 / 1.6, 1.0 / 1.6, 1.0 / 1.6)
			m.roughness = 0.35
			m.metallic_specular = 0.6
		"trial_wall":
			m.albedo_texture = load(TEX + "trial_wall_albedo.jpg")
			m.uv1_scale = Vector3(0.6, 0.6, 0.6)
			m.roughness = 0.9
		"trial_wood", "trial_wood_light":
			m.albedo_texture = load(TEX + "trial_wood_albedo.jpg")
			m.uv1_scale = Vector3(1.0, 1.0, 1.0)
			m.roughness = 0.55
			if name == "trial_wood_light":
				m.albedo_color = Color(1.35, 1.25, 1.15)
		"trial_ceiling":
			m.albedo_texture = load(TEX + "trial_wall_albedo.jpg")
			m.albedo_color = Color(0.75, 0.75, 0.78)
			m.uv1_scale = Vector3(0.5, 0.5, 0.5)
		"parquet2":
			_acg(m, "WoodFloor007", 0.5, Color(0.8, 0.7, 0.62))
		"stone_trim":
			_acg(m, "Bricks066", 0.5, Color(0.7, 0.68, 0.65))
		"cobble":
			_acg(m, "PavingStones070", 0.45, Color(0.6, 0.6, 0.6))
		"pine":
			m.albedo_texture = load(TEX + "grass_albedo.png")
			m.albedo_color = Color(0.32, 0.42, 0.36)
			m.uv1_scale = Vector3(1.2, 1.2, 1.2)
			m.roughness = 1.0
		"walnut":
			m.albedo_texture = load(TEX + "wood_dark_albedo.png")
			m.albedo_color = Color(0.7, 0.55, 0.45)
			m.uv1_scale = Vector3(1.2, 1.2, 1.2)
			m.roughness = 0.5
		"oak":
			m.albedo_texture = load(TEX + "wood_dark_albedo.png")
			m.albedo_color = Color(1.4, 1.15, 0.85)
			m.uv1_scale = Vector3(1.2, 1.2, 1.2)
			m.roughness = 0.7
		"counter_top":
			m.albedo_texture = load(TEX + "floor_marble_albedo.png")
			m.albedo_color = Color(0.75, 0.73, 0.7)
			m.uv1_scale = Vector3(0.8, 0.8, 0.8)
			m.roughness = 0.3
		"porcelain", "linen", "brass", "copper", "black", "glass_jar", "paper", "rug_blue", "rug_green", "rug_red", "leather", "cream_fabric":
			m.uv1_triplanar = false
			m.uv1_world_triplanar = false
			match name:
				"porcelain":
					m.albedo_color = Color(0.86, 0.85, 0.8)
					m.roughness = 0.25
				"linen":
					m.albedo_color = Color(0.78, 0.75, 0.68)
					m.roughness = 1.0
				"cream_fabric":
					m.albedo_color = Color(0.62, 0.55, 0.42)
					m.roughness = 1.0
				"brass":
					m.albedo_color = Color(0.7, 0.52, 0.25)
					m.metallic = 0.85
					m.roughness = 0.35
				"copper":
					m.albedo_color = Color(0.62, 0.32, 0.18)
					m.metallic = 0.85
					m.roughness = 0.4
				"black":
					m.albedo_color = Color(0.03, 0.03, 0.03)
					m.roughness = 0.35
				"glass_jar":
					m.albedo_color = Color(0.35, 0.42, 0.32)
					m.roughness = 0.15
					m.metallic = 0.2
				"paper":
					m.albedo_color = Color(0.82, 0.77, 0.64)
					m.roughness = 1.0
				"leather":
					m.albedo_color = Color(0.28, 0.13, 0.07)
					m.roughness = 0.6
				_:
					m.albedo_texture = load(TEX + "carpet_red_albedo.png")
					m.roughness = 1.0
					m.albedo_color = {"rug_blue": Color(0.45, 0.6, 1.1), "rug_green": Color(0.55, 0.95, 0.6), "rug_red": Color(1, 1, 1)}[name]
		"water":
			m.uv1_triplanar = false
			m.albedo_color = Color(0.05, 0.07, 0.08)
			m.roughness = 0.05
			m.metallic = 0.3
		_:
			m.albedo_color = Color(0.5, 0.5, 0.5)
	if name in STYLIZED:
		stylize(m)
	_mats[name] = m
	return m

## Vật liệu theo phong cách vẽ tay: ánh sáng bọc mềm, không bóng loáng, viền sáng nhẹ
const STYLIZED := ["trial_floor", "trial_wall", "trial_wood", "trial_wood_light", "trial_ceiling", "lena_paper", "lena_floor", "painted_wood", "painted_wood_dark", "cream_paint", "curtain_red", "rug_blue", "linen", "brass", "porcelain", "glass_jar", "black", "leather"]

static func stylize(m: BaseMaterial3D) -> void:
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.metallic_specular = 0.15
	m.rim_enabled = true
	m.rim = 0.18
	m.rim_tint = 0.6

# ============================ Gộp hình ============================
func _st(name: String) -> SurfaceTool:
	var key := _group + "/" + name
	if not _tools.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[key] = st
	return _tools[key]

## Thêm một khối (BoxMesh/PrismMesh/CylinderMesh...) vào mesh gộp của vật liệu `m`
func add_mesh(prim: PrimitiveMesh, xf: Transform3D, m: String) -> void:
	var arr := prim.get_mesh_arrays()
	var tmp := ArrayMesh.new()
	tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if _yoff != 0.0:
		xf.origin.y += _yoff
	_st(m).append_from(tmp, 0, xf)

## Hộp từ góc min đến góc max (trục thẳng), có va chạm nếu `solid`
func box(mn: Vector3, mx: Vector3, m: String, solid := true) -> void:
	var size := (mx - mn).abs()
	if size.x < 0.001 or size.y < 0.001 or size.z < 0.001:
		return
	var center := (mn + mx) * 0.5
	var bm := BoxMesh.new()
	bm.size = size
	add_mesh(bm, Transform3D(Basis(), center), m)
	if solid:
		_collide_box(Transform3D(Basis(), center), size)

func box_xf(xf: Transform3D, size: Vector3, m: String, solid := true) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	add_mesh(bm, xf, m)
	if solid:
		_collide_box(xf, size)

var _furn_body: StaticBody3D

func _collide_box(xf: Transform3D, size: Vector3) -> void:
	var target := _body
	if _group.begins_with("furn_"):
		# đồ nội thất: lớp va chạm 2 (nhân vật va vào, camera thì đi xuyên qua)
		if _furn_body == null or not is_instance_valid(_furn_body):
			_furn_body = StaticBody3D.new()
			_furn_body.name = "FurnitureCollision"
			_furn_body.collision_layer = 2
			_furn_body.collision_mask = 0
			add_child(_furn_body)
		target = _furn_body
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.transform = xf
	cs.position.y += _yoff
	target.add_child(cs)

func _commit() -> void:
	for key in _tools:
		var st: SurfaceTool = _tools[key]
		st.generate_tangents()
		var mi := MeshInstance3D.new()
		var parts: PackedStringArray = key.split("/")
		mi.name = "Mesh_%s_%s" % [parts[0], parts[1]]
		mi.mesh = st.commit()
		mi.material_override = mat(parts[1])
		# lớp 2 = ngoài trời (trăng chỉ chiếu lớp 2 → không lọt sáng xanh vào trong nhà)
		mi.layers = 2 if (parts[0] == "exterior" or parts[0].begins_with("garden")) else 1
		add_child(mi)
	_tools.clear()

# ============================ Tường ============================
func _edges(rc: Array) -> Dictionary:
	# mỗi cạnh: [điểm đầu (x,z), điểm cuối, pháp tuyến hướng vào trong phòng]
	return {
		"n": [Vector2(rc[0], rc[1]), Vector2(rc[2], rc[1]), Vector2(0, 1)],
		"s": [Vector2(rc[0], rc[3]), Vector2(rc[2], rc[3]), Vector2(0, -1)],
		"w": [Vector2(rc[0], rc[1]), Vector2(rc[0], rc[3]), Vector2(1, 0)],
		"e": [Vector2(rc[2], rc[1]), Vector2(rc[2], rc[3]), Vector2(-1, 0)],
	}

func _room_walls(r: Dictionary) -> void:
	var y0: float = L.floor_y(r["floor"])
	var h: float = r.get("h", 4.6)
	var wm: String = r.get("wall", "plaster")
	var eds := _edges(r["rect"])
	for k in eds:
		var a: Vector2 = eds[k][0]
		var b: Vector2 = eds[k][1]
		var n: Vector2 = eds[k][2]
		var along_x := absf(b.x - a.x) > 0.01
		var lo := a.x if along_x else a.y
		var hi := b.x if along_x else b.y
		var line := a.y if along_x else a.x
		# lỗ: cửa + đoạn hở
		var holes := []   # [từ, đến, cao]
		for d in L.DOORS:
			if d[0] != r["floor"]:
				continue
			var dl: float = d[2] if along_x else d[1]
			var dc: float = d[1] if along_x else d[2]
			if absf(dl - line) < 0.05 and dc > lo and dc < hi:
				holes.append([dc - d[3] * 0.5, dc + d[3] * 0.5, d[4]])
		for o in r.get("open", []):
			if o[0] == k:
				holes.append([float(o[1]), float(o[2]), h + 1.0])
		holes.sort_custom(func(p, q): return p[0] < q[0])
		var cut := []    # [từ, đáy, đến, đỉnh] trong mặt phẳng tường
		for hl in holes:
			cut.append([hl[0], y0 - 1.0, hl[1], y0 + minf(hl[2], h + 1.0)])
			if hl[2] < h:
				_door_frame(along_x, line, n, hl[0], hl[1], y0, hl[2])
		cut.append_array(_window_cuts(r, k))
		var parts := [[lo, y0, hi, y0 + h]]
		for c in cut:
			var nxt := []
			for pp in parts:
				nxt.append_array(_sub_rect(pp, c))
			parts = nxt
		for pp in parts:
			_wall_piece(along_x, line, n, pp[0], pp[2], pp[1], pp[3], wm)
		# phào trần + chân tường bằng gỗ (chi tiết nhỏ cho đỡ trống)
		if wm != "cellar" and wm != "planks_wall" and not r.get("detailed", false):
			var cur := lo
			for hl in holes:
				_trim(along_x, line, n, cur, hl[0], y0, 0.14, 0.03)
				cur = hl[1]
			_trim(along_x, line, n, cur, hi, y0, 0.14, 0.03)
			if not r.get("roof", false):
				_trim(along_x, line, n, lo, hi, y0 + h - 0.32, 0.16, 0.06)

const WIN_W := 1.3
const WIN_H := 2.2

func _win_rows(r: Dictionary) -> Array:
	var y: float = L.floor_y(r["floor"])
	var h: float = r.get("h", 4.6)
	return [y + 1.1, y + minf(5.6, h - 2.6)] if h > 6.0 else [y + 1.1]

## Ô cửa sổ thật (khoét xuyên tường) của phòng r trên cạnh k: [từ, đáy, đến, đỉnh]
func _window_cuts(r: Dictionary, k: String) -> Array:
	var out := []
	for w in L.WINDOWS:
		if w[2] != r["id"] or w[1] != k:
			continue
		for sill in _win_rows(r):
			out.append([w[3] - WIN_W * 0.5, sill, w[3] + WIN_W * 0.5, sill + WIN_H])
	return out

func _wall_piece(along_x: bool, line: float, n: Vector2, a: float, b: float, y0: float, y1: float, m: String) -> void:
	if b - a < 0.01 or y1 - y0 < 0.01:
		return
	var off := n * T * 0.5     # lớp tường nằm phía trong phòng
	if along_x:
		box(Vector3(a, y0, line + off.y - T * 0.5), Vector3(b, y1, line + off.y + T * 0.5), m)
	else:
		box(Vector3(line + off.x - T * 0.5, y0, a), Vector3(line + off.x + T * 0.5, y1, b), m)

func _trim(along_x: bool, line: float, n: Vector2, a: float, b: float, y: float, hgt: float, depth: float) -> void:
	if b - a < 0.05:
		return
	var o0 := T + 0.0
	if along_x:
		var z0 := line + n.y * o0
		box(Vector3(a, y, minf(z0, z0 + n.y * depth)), Vector3(b, y + hgt, maxf(z0, z0 + n.y * depth)), "wood", false)
	else:
		var x0 := line + n.x * o0
		box(Vector3(minf(x0, x0 + n.x * depth), y, a), Vector3(maxf(x0, x0 + n.x * depth), y + hgt, b), "wood", false)

func _door_frame(along_x: bool, line: float, n: Vector2, a: float, b: float, y0: float, hh: float) -> void:
	var w := 0.12
	var d := 0.05
	var z0 := T
	for side in [[a - w, a], [b, b + w]]:
		if along_x:
			var zz := line + n.y * z0
			box(Vector3(side[0], y0, minf(zz, zz + n.y * d)), Vector3(side[1], y0 + hh + w, maxf(zz, zz + n.y * d)), "wood", false)
		else:
			var xx := line + n.x * z0
			box(Vector3(minf(xx, xx + n.x * d), y0, side[0]), Vector3(maxf(xx, xx + n.x * d), y0 + hh + w, side[1]), "wood", false)
	if along_x:
		var zz := line + n.y * z0
		box(Vector3(a - w, y0 + hh, minf(zz, zz + n.y * d)), Vector3(b + w, y0 + hh + w, maxf(zz, zz + n.y * d)), "wood", false)
	else:
		var xx := line + n.x * z0
		box(Vector3(minf(xx, xx + n.x * d), y0 + hh, a - w), Vector3(maxf(xx, xx + n.x * d), y0 + hh + w, b + w), "wood", false)

# ============================ Sàn / trần ============================
func _sub_rect(r: Array, hole: Array) -> Array:
	# trả về các hình chữ nhật còn lại khi khoét `hole` khỏi `r`
	var x0: float = r[0]; var z0: float = r[1]; var x1: float = r[2]; var z1: float = r[3]
	var hx0: float = maxf(hole[0], x0); var hz0: float = maxf(hole[1], z0)
	var hx1: float = minf(hole[2], x1); var hz1: float = minf(hole[3], z1)
	if hx0 >= hx1 or hz0 >= hz1:
		return [r]
	var out := []
	if hz0 > z0: out.append([x0, z0, x1, hz0])
	if hz1 < z1: out.append([x0, hz1, x1, z1])
	if hx0 > x0: out.append([x0, hz0, hx0, hz1])
	if hx1 < x1: out.append([hx1, hz0, x1, hz1])
	return out

func _room_slab(r: Dictionary) -> void:
	var y: float = L.floor_y(r["floor"])
	var parts := [r["rect"]]
	for hl in r.get("holes", []):
		var nxt := []
		for p in parts:
			nxt.append_array(_sub_rect(p, hl))
		parts = nxt
	for p in parts:
		box(Vector3(p[0], y - 0.06, p[1]), Vector3(p[2], y, p[3]), r.get("floor_mat", "parquet"))
		if r["floor"] != "ground" or r["id"] == "kitchen":
			box(Vector3(p[0], y - 0.32, p[1]), Vector3(p[2], y - 0.06, p[3]), "ceiling", false)
	var rc: Array = r["rect"]
	if r.get("ceiling", false):
		var top: float = y + r.get("h", 4.6)
		box(Vector3(rc[0], top, rc[1]), Vector3(rc[2], top + 0.3, rc[3]), r.get("ceiling_mat", "ceiling"))
	# thảm cho vài phòng
	match r["id"]:
		"gallery":
			box(Vector3(-13.4, y, -12.2), Vector3(13.4, y + 0.012, -11.3), "carpet", false)
		"drawing":
			box(Vector3(-11.5, y, -5.5), Vector3(-6.5, y + 0.012, -2.0), "carpet", false)
		"foyer":
			box(Vector3(-0.9, y, -2.6), Vector3(0.9, y + 0.012, -0.2), "carpet", false)
	# tầng hầm và thư viện: dầm gỗ trên trần
	if r["id"] in ["cellar", "kitchen", "library"]:
		var top: float = y + r.get("h", 4.6) - 0.32
		var x: float = rc[0] + 1.0
		while x < rc[2]:
			box(Vector3(x - 0.12, top - 0.3, rc[1]), Vector3(x + 0.12, top, rc[3]), "wood", false)
			x += 2.0

func _room_light(r: Dictionary) -> void:
	if not r.has("light"):
		return
	var rc: Array = r["rect"]
	var y: float = L.floor_y(r["floor"])
	var h: float = r.get("h", 4.6)
	var l := OmniLight3D.new()
	l.name = "Light_" + r["id"]
	l.light_color = r["light"][0]
	l.light_energy = r["light"][1] * 1.6
	l.omni_range = maxf(rc[2] - rc[0], rc[3] - rc[1]) * 0.9
	l.omni_attenuation = 1.2
	l.light_specular = 0.2
	var ly := y + 2.8 if r.get("roof", false) else y + minf(h, 4.6) - 0.8
	l.position = Vector3((rc[0] + rc[2]) * 0.5, ly, (rc[1] + rc[3]) * 0.5)
	add_child(l)

# ============================ Mái + mặt tiền ============================
func _roof(r: Dictionary) -> void:
	var rc: Array = r["rect"]
	var y: float = L.floor_y(r["floor"])
	var knee := 2.0
	var ridge_h := 4.4
	var zc: float = (rc[1] + rc[3]) * 0.5
	var half: float = (rc[3] - rc[1]) * 0.5
	var ang := atan2(ridge_h - knee, half)
	var slope_len := sqrt(half * half + (ridge_h - knee) * (ridge_h - knee))
	var width: float = rc[2] - rc[0] + 1.4
	for side: float in [-1.0, 1.0]:
		# mái dốc: lớp ván trong + lớp ngói ngoài (nhô ra mái hiên)
		var mid := Vector3((rc[0] + rc[2]) * 0.5, y + knee + (ridge_h - knee) * 0.5, zc + side * half * 0.5)
		var basis := Basis(Vector3.RIGHT, side * ang)
		_group = "attic"
		box_xf(Transform3D(basis, mid), Vector3(width - 1.4, 0.08, slope_len), "planks_wall", true)
		_group = "exterior"
		var outer := mid + basis.y * 0.2 + Vector3(0, 0, side * 0.35)
		box_xf(Transform3D(basis, outer), Vector3(width, 0.25, slope_len + 1.4), "roof", false)
		# xà gỗ lộ ra trong gác
		var x: float = rc[0] + 1.5
		_group = "attic"
		while x < rc[2] - 0.5:
			box_xf(Transform3D(basis, mid - basis.y * 0.12 + Vector3(x - mid.x, 0, 0)), Vector3(0.16, 0.18, slope_len), "wood", false)
			x += 2.4
	# đầu hồi (tam giác) hai bên tây, đông
	for xx: float in [rc[0], rc[2]]:
		var pm := PrismMesh.new()
		pm.size = Vector3(rc[3] - rc[1], ridge_h - knee, 0.3)
		var xf := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(xx, y + knee + (ridge_h - knee) * 0.5, zc))
		add_mesh(pm, xf, "stone_ext")
	# xà nóc
	box(Vector3(rc[0], y + ridge_h - 0.25, zc - 0.12), Vector3(rc[2], y + ridge_h, zc + 0.12), "wood", false)

func _exterior() -> void:
	var x0 := -14.0; var x1 := 14.0; var z0 := -18.0; var z1 := 0.0
	var top := 9.2 + 2.0
	var t := 0.3
	# bốn mặt tường ngoài, khoét cửa chính + mọi ô cửa sổ
	var faces := {"s": [], "n": [], "w": [], "e": []}
	faces["s"].append([-1.0, -1.0, 1.0, 3.2])
	for r in L.ROOMS:
		if r.get("outdoor", false):
			continue
		var rc: Array = r["rect"]
		var on := {"s": absf(rc[3] - z1) < 0.01, "n": absf(rc[1] - z0) < 0.01, "w": absf(rc[0] - x0) < 0.01, "e": absf(rc[2] - x1) < 0.01}
		for k in faces:
			if on[k]:
				faces[k].append_array(_window_cuts(r, k))
	_ext_face("s", x0 - t, x1 + t, top, faces["s"], z1, z1 + t)
	_ext_face("n", x0 - t, x1 + t, top, faces["n"], z0 - t, z0)
	_ext_face("w", z0, z1, top, faces["w"], x0 - t, x0)
	_ext_face("e", z0, z1, top, faces["e"], x1, x1 + t)
	# gờ phân tầng + gờ mái
	for yy: float in [4.45, 9.05]:
		box(Vector3(x0 - 0.45, yy, z1 + 0.05), Vector3(x1 + 0.45, yy + 0.22, z1 + 0.5), "stone_ext", false)
		box(Vector3(x0 - 0.45, yy, z0 - 0.5), Vector3(x1 + 0.45, yy + 0.22, z0 - 0.05), "stone_ext", false)
	# chân tường đá sẫm
	box(Vector3(x0 - 0.4, 0, z1), Vector3(x1 + 0.4, 0.7, z1 + 0.42), "stone_trim", false)
	# hiên trước: mái nhỏ + 4 cột
	box(Vector3(-3.2, 3.6, 0.3), Vector3(3.2, 3.8, 3.4), "stone_ext", false)
	box(Vector3(-3.4, 3.8, 0.3), Vector3(3.4, 4.0, 3.6), "roof", false)
	for cx: float in [-2.8, -1.4, 1.4, 2.8]:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.14
		cyl.bottom_radius = 0.17
		cyl.height = 3.6
		cyl.radial_segments = 12
		add_mesh(cyl, Transform3D(Basis(), Vector3(cx, 1.8, 3.0)), "stone_trim")
		box(Vector3(cx - 0.25, 0, 2.75), Vector3(cx + 0.25, 0.25, 3.25), "stone_trim")
		_collide_box(Transform3D(Basis(), Vector3(cx, 1.8, 3.0)), Vector3(0.34, 3.6, 0.34))
	box(Vector3(-3.0, 0, 0.3), Vector3(3.0, 0.04, 3.3), "marble", false)

## Bậc thềm đá rộng dẫn từ vườn lên hiên, hai bên có bệ đá + chậu hoa
func _front_steps() -> void:
	var n := 4
	var rise := -GY / n
	var tread := 0.42
	var z0 := 3.4
	for i in n:
		var top := -rise * i
		var z := z0 + tread * i
		box(Vector3(-2.6 - i * 0.12, GY, z), Vector3(2.6 + i * 0.12, top, z + tread), "stone_trim", false)
	# dốc va chạm vô hình cho đi mượt
	var a := Vector3(0, 0.0, z0)
	var b := Vector3(0, GY, z0 + tread * n)
	var d := (b - a)
	var zr := d.normalized()
	var xr := Vector3.RIGHT
	var yr := zr.cross(xr)
	if yr.y < 0.0:
		xr = -xr
		yr = zr.cross(xr)
	_collide_box(Transform3D(Basis(xr, yr, zr), (a + b) * 0.5 - yr * 0.05), Vector3(5.2, 0.1, d.length()))
	# nền hiên cao: thành đá bao quanh từ mặt vườn lên
	box(Vector3(-3.3, GY, 0.25), Vector3(3.3, 0.0, 3.4), "stone_trim")
	box(Vector3(-3.4, -0.06, 0.25), Vector3(3.4, 0.0, 3.45), "stone_trim", false)
	# bệ đá hai bên bậc + chậu đá
	for sx: float in [-1.0, 1.0]:
		box(Vector3(sx * 2.75 - 0.32, GY, 3.4), Vector3(sx * 2.75 + 0.32, 0.55, 5.2), "stone_trim")
		var urn := CylinderMesh.new()
		urn.top_radius = 0.28
		urn.bottom_radius = 0.16
		urn.height = 0.45
		urn.radial_segments = 14
		add_mesh(urn, Transform3D(Basis(), Vector3(sx * 2.75, 0.78, 4.8)), "stone_trim")
		var plant := SphereMesh.new()
		plant.radius = 0.32
		plant.height = 0.5
		add_mesh(plant, Transform3D(Basis(), Vector3(sx * 2.75, 1.1, 4.8)), "hedge")
	# chân tường nhà kéo xuống mặt vườn (không hở móng)
	box(Vector3(-14.4, GY, -18.45), Vector3(14.4, 0.0, 0.45), "stone_trim", false)
	# khung cửa chính: hai cột áp tường, mi cửa, ô kính bán nguyệt phía trên
	for sx: float in [-1.0, 1.0]:
		box(Vector3(sx * 1.22 - 0.14, 0, 0.3), Vector3(sx * 1.22 + 0.14, 3.45, 0.46), "stone_trim", false)
		box(Vector3(sx * 1.22 - 0.2, 0, 0.3), Vector3(sx * 1.22 + 0.2, 0.3, 0.52), "stone_trim", false)
	box(Vector3(-1.55, 3.45, 0.3), Vector3(1.55, 3.7, 0.56), "stone_trim", false)
	box(Vector3(-1.7, 3.7, 0.3), Vector3(1.7, 3.8, 0.62), "stone_trim", false)

func _water_disc(c: Vector3, r: float) -> void:
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = r
	cy.bottom_radius = r
	cy.height = 0.01
	cy.radial_segments = 40
	mi.mesh = cy
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://scripts/world/manor/water.gdshader")
	mi.material_override = sm
	mi.position = c + Vector3(0, GY, 0)
	mi.layers = 2
	add_child(mi)

func _ext_face(k: String, lo: float, hi: float, top: float, cuts: Array, d0: float, d1: float) -> void:
	var parts := [[lo, 0.0, hi, top]]
	for c in cuts:
		var nxt := []
		for pp in parts:
			nxt.append_array(_sub_rect(pp, c))
		parts = nxt
	for pp in parts:
		if k == "s" or k == "n":
			box(Vector3(pp[0], pp[1], d0), Vector3(pp[2], pp[3], d1), "stone_ext")
		else:
			box(Vector3(d0, pp[1], pp[0]), Vector3(d1, pp[3], pp[2]), "stone_ext")

func _garden() -> void:
	# nền cỏ + đường sỏi
	box(Vector3(-16, -0.3, 0), Vector3(16, 0, 24), "grass")
	box(Vector3(-16, -0.3, 24), Vector3(16, 0, 31), "cobble")
	box(Vector3(-1.4, 0, 5.6), Vector3(1.4, 0.015, 9.0), "gravel", false)
	box(Vector3(-1.4, 0, 15.0), Vector3(1.4, 0.015, 24.0), "gravel", false)
	var disc := CylinderMesh.new()
	disc.top_radius = 4.2
	disc.bottom_radius = 4.2
	disc.height = 0.016
	disc.radial_segments = 32
	add_mesh(disc, Transform3D(Basis(), Vector3(0, 0.008, 12)), "gravel")
	# đài phun nước cạn
	var basin := CylinderMesh.new()
	basin.top_radius = 2.2
	basin.bottom_radius = 2.3
	basin.height = 0.55
	basin.radial_segments = 24
	add_mesh(basin, Transform3D(Basis(), Vector3(0, 0.27, 12)), "stone_trim")
	_water_disc(Vector3(0, 0.555, 12), 2.1)
	var col := CylinderMesh.new()
	col.top_radius = 0.25
	col.bottom_radius = 0.4
	col.height = 1.6
	add_mesh(col, Transform3D(Basis(), Vector3(0, 1.0, 12)), "stone_trim")
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.9
	bowl.bottom_radius = 0.3
	bowl.height = 0.3
	add_mesh(bowl, Transform3D(Basis(), Vector3(0, 1.85, 12)), "stone_trim")
	_water_disc(Vector3(0, 2.006, 12), 0.84)
	_collide_box(Transform3D(Basis(), Vector3(0, 0.5, 12)), Vector3(4.2, 1.0, 4.2))
	# hàng rào cây xén hai bên đường + sát rào
	for side: float in [-1.0, 1.0]:
		box(Vector3(side * 1.9 - 0.35, 0, 15.5), Vector3(side * 1.9 + 0.35, 0.9, 23.0), "hedge")
		box(Vector3(side * 1.9 - 0.35, 0, 3.6), Vector3(side * 1.9 + 0.35, 0.9, 8.0), "hedge")
		box(Vector3(side * 15.2 - 0.4, 0, 0.5), Vector3(side * 15.2 + 0.4, 1.6, 23.4), "hedge")
	# rào sắt + trụ đá phía nam
	for seg in [[-16.0, -1.6], [1.6, 16.0]]:
		box(Vector3(seg[0], 0, 23.85), Vector3(seg[1], 0.5, 24.15), "stone_trim")
		box(Vector3(seg[0], 2.3, 23.95), Vector3(seg[1], 2.36, 24.05), "iron", false)
		var x: float = seg[0] + 0.1
		while x < seg[1]:
			box(Vector3(x - 0.025, 0.5, 23.975), Vector3(x + 0.025, 2.55, 24.025), "iron", false)
			x += 0.22
		_collide_box(Transform3D(Basis(), Vector3((seg[0] + seg[1]) * 0.5, 1.5, 24)), Vector3(absf(seg[1] - seg[0]), 3.0, 0.3))
	for px: float in [-1.85, 1.85, -16.0, 16.0]:
		box(Vector3(px - 0.3, 0, 23.7), Vector3(px + 0.3, 3.1, 24.3), "stone_trim")
		box(Vector3(px - 0.38, 3.1, 23.62), Vector3(px + 0.38, 3.3, 24.38), "stone_trim", false)
	# ranh giới vô hình quanh khu chơi
	_collide_box(Transform3D(Basis(), Vector3(0, 2, 31.2)), Vector3(34, 4, 0.4))
	_collide_box(Transform3D(Basis(), Vector3(-16.3, 2, 15.5)), Vector3(0.4, 4, 31))
	_collide_box(Transform3D(Basis(), Vector3(16.3, 2, 15.5)), Vector3(0.4, 4, 31))
	# rừng thông đen phía sau con dốc
	for i in 18:
		var tx := -16.0 + i * 1.9 + fmod(i * 7.3, 1.1)
		var tz := 30.0 + fmod(i * 3.7, 2.0)
		var hh := 5.0 + fmod(i * 5.1, 3.0)
		for tier in 4:
			var cone := CylinderMesh.new()
			var f := 1.0 - tier * 0.22
			cone.top_radius = 0.0
			cone.bottom_radius = 1.5 * f
			cone.height = hh * 0.42
			cone.radial_segments = 9
			add_mesh(cone, Transform3D(Basis(Vector3.UP, tier * 0.7), Vector3(tx, 1.0 + tier * hh * 0.2 + hh * 0.21, tz)), "pine")
		box(Vector3(tx - 0.12, 0, tz - 0.12), Vector3(tx + 0.12, 1.0, tz + 0.12), "wood", false)

# ============================ Cầu thang + lan can ============================
func _stair(a: Vector3, b: Vector3, width: float) -> void:
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var run := flat.length()
	var dir := flat / run
	var rise := b.y - a.y
	var n := int(round(absf(rise) / 0.19))
	var side := Vector3(-dir.z, 0, dir.x)
	var tread := run / n
	var basis_box := Basis(side, Vector3.UP, side.cross(Vector3.UP))
	var low := minf(a.y, b.y)
	for i in n:
		var top: float = a.y + rise * float(i + 1) / n if rise > 0 else a.y + rise * float(i) / n
		var c := a + dir * (tread * (i + 0.5))
		var hgt := top - low
		box_xf(Transform3D(basis_box, Vector3(c.x, low + hgt * 0.5, c.z)), Vector3(width, maxf(hgt, 0.02), tread), "wood", false)
		# mặt bậc phủ thảm đỏ (cầu thang chính)
		if width > 2.0:
			box_xf(Transform3D(basis_box, Vector3(c.x, top + 0.006, c.z)), Vector3(width * 0.7, 0.012, tread * 0.98), "carpet", false)
	# dốc va chạm vô hình cho nhân vật đi mượt
	var zr := (b - a).normalized()
	var xr := side
	var yr := zr.cross(xr)
	if yr.y < 0.0:
		xr = -xr
		yr = zr.cross(xr)
	var ramp_basis := Basis(xr, yr, zr)
	var mid := (a + b) * 0.5
	var ramp_len := sqrt(run * run + rise * rise)
	_collide_box(Transform3D(ramp_basis, mid - yr * 0.05), Vector3(width, 0.1, ramp_len))
	# lan can hai bên (cầu thang chính) / vách gỗ (cầu thang hẹp)
	for s: float in [-1.0, 1.0]:
		var off := side * s * (width * 0.5 - 0.05)
		if width > 2.0:
			var p0 := a + off + Vector3(0, 0.95, 0)
			var p1 := b + off + Vector3(0, 0.95, 0)
			box_xf(Transform3D(ramp_basis, (p0 + p1) * 0.5), Vector3(0.1, 0.08, ramp_len), "wood", false)
			for k in range(0, n + 1, 2):
				var t := float(k) / n
				var p := a.lerp(b, t) + off
				box(p + Vector3(-0.025, 0, -0.025), p + Vector3(0.025, 0.95, 0.025), "wood", false)
			_collide_box(Transform3D(ramp_basis, (p0 + p1) * 0.5 - Vector3(0, 0.4, 0)), Vector3(0.1, 1.0, ramp_len))

func _railing(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.05:
		return
	var dir := d / len
	var mid := (a + b) * 0.5
	var rail_size := Vector3(0.1, 0.07, len) if absf(dir.z) > 0.5 else Vector3(len, 0.07, 0.1)
	box_xf(Transform3D(Basis(), mid + Vector3(0, 1.0, 0)), rail_size, "wood", false)
	var steps := int(len / 0.16)
	for i in steps + 1:
		var p := a + dir * (float(i) / steps * len)
		box(p + Vector3(-0.022, 0, -0.022), p + Vector3(0.022, 1.0, 0.022), "wood", false)
	_collide_box(Transform3D(Basis(), mid + Vector3(0, 0.6, 0)), Vector3(maxf(absf(d.x), 0.1), 1.2, maxf(absf(d.z), 0.1)))

# ============================ Cửa (phần trang trí) ============================
func _door_decor(d: Array) -> void:
	var y: float = L.floor_y(d[0])
	var x: float = d[1]
	var z: float = d[2]
	var w: float = d[3]
	var h: float = d[4]
	var kind: String = d[5]
	# cửa nằm trên đường song song trục Z (tường đông/tây) hay trục X (tường bắc/nam)?
	var on_x_line := false
	for r in L.ROOMS:
		if r.get("outdoor", false) or r["floor"] != d[0]:
			continue
		var rc: Array = r["rect"]
		if (absf(rc[0] - x) < 0.05 or absf(rc[2] - x) < 0.05) and z > rc[1] and z < rc[3]:
			on_x_line = true
	if kind == "open_decor":
		# cánh cửa mở vuông góc, bản lề ở mép khung cửa
		var t := 0.05
		if on_x_line:
			var hz := z - w * 0.5 + t * 0.5 + 0.02
			box(Vector3(x + 0.13, y + 0.02, hz - t * 0.5), Vector3(x + 0.13 + w - 0.06, y + h - 0.04, hz + t * 0.5), "door", false)
		else:
			var hx := x - w * 0.5 + t * 0.5 + 0.02
			box(Vector3(hx - t * 0.5, y + 0.02, z + 0.13), Vector3(hx + t * 0.5, y + h - 0.04, z + 0.13 + w - 0.06), "door", false)
	if kind == "front":
		# bậc thềm đá trước cửa chính
		box(Vector3(x - 1.4, y, z + 0.3), Vector3(x + 1.4, y + 0.03, z + 1.0), "stone_ext", false)

# ============================ Cửa sổ ============================
func _window(w: Array) -> void:
	var room := {}
	for r in L.ROOMS:
		if r["id"] == w[2]:
			room = r
	if room.is_empty():
		return
	var y: float = L.floor_y(w[0])
	var rc: Array = room["rect"]
	var eds := _edges(rc)
	var e: Array = eds[w[1]]
	var n: Vector2 = e[2]
	var along_x := absf(e[1].x - e[0].x) > 0.01
	var line: float = e[0].y if along_x else e[0].x
	var c: float = w[3]
	var rows := _win_rows(room)
	var curtain := "curtain_red" if room.get("wall", "") in ["red", "cream"] else "curtain_green"
	var room_group := _group
	for sill: float in rows:
		var ww := WIN_W
		var wh := WIN_H
		for inside: bool in [true, false]:
			_group = room_group
			var face := line + (n.y if along_x else n.x) * (T + 0.005) if inside else line - (n.y if along_x else n.x) * 0.31
			var sgn := (n.y if along_x else n.x) * (1.0 if inside else -1.0)
			if inside:
				# một tấm kính trong suốt giữa bề dày tường → nhìn xuyên ra ngoài được
				_group = "glass"
				_panel(along_x, line - (n.y if along_x else n.x) * 0.16, 1.0, c, sill, ww, wh, 0.01, "glass")
				_group = room_group
			# khung + song cửa
			for fx: float in [-ww * 0.5, 0.0, ww * 0.5]:
				_panel(along_x, face, sgn, c + fx, sill - 0.04, 0.07, wh + 0.08, 0.06, "wood")
			for fy: float in [0.0, wh * 0.62, wh]:
				_panel(along_x, face, sgn, c, sill + fy - 0.035, ww + 0.07, 0.07, 0.06, "wood")
			_panel(along_x, face, sgn, c, sill - 0.12, ww + 0.3, 0.1, 0.16, "wood" if inside else "stone_ext")
			if inside:
				# rèm nhung buông hai bên + thanh treo rèm bằng đồng
				var bottom := maxf(sill - 0.9, y + 0.05)
				for cx: float in [-ww * 0.5 - 0.2, ww * 0.5 + 0.2]:
					_panel(along_x, face + sgn * 0.03, sgn, c + cx, bottom, 0.38, sill + wh + 0.3 - bottom, 0.05, curtain)
				_panel(along_x, face + sgn * 0.02, sgn, c, sill + wh + 0.34, ww + 1.1, 0.04, 0.04, "gold")
			else:
				if interior_only:
					continue
				_group = "exterior"

## Tấm phẳng dán lên mặt tường: tâm ngang `c`, đáy `y0`, rộng w, cao h, dày d, lồi theo `sgn`
func _panel(along_x: bool, face: float, sgn: float, c: float, y0: float, w: float, h: float, d: float, m: String) -> void:
	var a := face
	var b := face + sgn * d
	if along_x:
		box(Vector3(c - w * 0.5, y0, minf(a, b)), Vector3(c + w * 0.5, y0 + h, maxf(a, b)), m, false)
	else:
		box(Vector3(minf(a, b), y0, c - w * 0.5), Vector3(maxf(a, b), y0 + h, c + w * 0.5), m, false)
