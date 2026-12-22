extends "res://scripts/world/manor/manor_dressing.gd"
## Tầng trệt mẫu thu nhỏ — nội thất dày, theo ảnh Identity V:
## cột gỗ tối áp tường, khung nổi trên tường kem, trần dầm gỗ chia ô, thảm đỏ, sàn đá kem.

const TL = preload("res://scripts/data/trial_layout.gd")

func _ready() -> void:
	builder = get_parent().get_node("Architecture")
	for r in TL.ROOMS:
		room(r["id"])
		_iv_walls(r)
		_coffers(r)
	_foyer_t()
	_dining_t()
	_drawing_t()
	_library_t()
	_kitchen_t()
	_hall_t()
	for c in get_children():
		_stylize_tree(c)
	builder._commit()

# ---------------- bộ kiến trúc kiểu Identity V ----------------
func _gaps_on(r: Dictionary, k: String, along_x: bool, line: float) -> Array:
	var g := []
	for d in TL.DOORS:
		if d[0] != r["floor"]:
			continue
		var dl: float = d[2] if along_x else d[1]
		var dc: float = d[1] if along_x else d[2]
		if absf(dl - line) < 0.05:
			g.append([dc - d[3] * 0.5 - 0.15, dc + d[3] * 0.5 + 0.15, true])
	for w in TL.WINDOWS:
		if w[2] == r["id"] and w[1] == k:
			g.append([w[3] - 0.85, w[3] + 0.85, false])
	return g

func _iv_walls(r: Dictionary) -> void:
	var rc: Array = r["rect"]
	var y: float = TL.floor_y(r["floor"])
	var h: float = r.get("h", 4.0)
	var eds := {"n": [Vector2(rc[0], rc[1]), Vector2(rc[2], rc[1]), Vector2(0, 1)],
		"s": [Vector2(rc[0], rc[3]), Vector2(rc[2], rc[3]), Vector2(0, -1)],
		"w": [Vector2(rc[0], rc[1]), Vector2(rc[0], rc[3]), Vector2(1, 0)],
		"e": [Vector2(rc[2], rc[1]), Vector2(rc[2], rc[3]), Vector2(-1, 0)]}
	var wood := "trial_wood"
	for k in eds:
		var a: Vector2 = eds[k][0]
		var b: Vector2 = eds[k][1]
		var n: Vector2 = eds[k][2]
		var along_x := absf(b.x - a.x) > 0.01
		var lo := a.x if along_x else a.y
		var hi := b.x if along_x else b.y
		var line := a.y if along_x else a.x
		var sg := n.y if along_x else n.x
		var face := line + sg * 0.12
		if r["id"] == "foyer" and k == "n":
			pass
		var gaps := _gaps_on(r, k, along_x, line)
		var put := func(c0: float, c1: float, y0: float, y1: float, d0: float, d1: float, mt: String) -> void:
			var f0 := face + sg * d0
			var f1 := face + sg * d1
			if along_x:
				builder.box(Vector3(c0, y0, minf(f0, f1)), Vector3(c1, y1, maxf(f0, f1)), mt, false)
			else:
				builder.box(Vector3(minf(f0, f1), y0, c0), Vector3(maxf(f0, f1), y1, c1), mt, false)
		# đoạn tường trống giữa các khe cửa / cửa sổ
		var segs := []
		var cur := lo
		gaps.sort_custom(func(p, q): return p[0] < q[0])
		for g in gaps:
			if g[0] > cur:
				segs.append([cur, g[0]])
			cur = maxf(cur, g[1])
		if cur < hi:
			segs.append([cur, hi])
		var top := y + h
		for sg2 in segs:
			var s0: float = sg2[0]
			var s1: float = sg2[1]
			if s1 - s0 < 0.3:
				continue
			put.call(s0, s1, y, y + 0.2, 0.0, 0.04, wood)                     # len chân tường
			put.call(s0, s1, y + 0.95, y + 1.02, 0.0, 0.05, wood)              # nẹp ngang
			# cột gỗ áp tường chia ô, giữa các cột là khung nổi
			var count := maxi(1, int(round((s1 - s0) / 1.6)))
			var pw := (s1 - s0) / count
			for i in count + 1:
				var px := s0 + i * pw
				var c0 := clampf(px - 0.14, s0, s1 - 0.28)
				put.call(c0, c0 + 0.28, y, top - 0.35, 0.0, 0.1, wood)
				put.call(c0 - 0.04, c0 + 0.32, y, y + 0.28, 0.0, 0.13, wood)        # chân cột
				put.call(c0 - 0.04, c0 + 0.32, top - 0.55, top - 0.35, 0.0, 0.14, wood)  # đầu cột
			for i in count:
				var f0 := s0 + i * pw + 0.26
				var f1 := s0 + (i + 1) * pw - 0.26
				if f1 - f0 < 0.25:
					continue
				for band in [[y + 0.3, y + 0.85], [y + 1.2, top - 0.75]]:
					var b0: float = band[0]
					var b1: float = band[1]
					if b1 - b0 < 0.3:
						continue
					put.call(f0, f1, b0, b0 + 0.04, 0.0, 0.025, "trial_wall")
					put.call(f0, f1, b1 - 0.04, b1, 0.0, 0.025, "trial_wall")
					put.call(f0, f0 + 0.04, b0, b1, 0.0, 0.025, "trial_wall")
					put.call(f1 - 0.04, f1, b0, b1, 0.0, 0.025, "trial_wall")
		# phào trần gỗ chạy suốt cạnh
		put.call(lo, hi, top - 0.35, top - 0.2, 0.0, 0.16, wood)
		put.call(lo, hi, top - 0.2, top, 0.0, 0.26, wood)

func _coffers(r: Dictionary) -> void:
	# trần dầm gỗ chia ô
	var rc: Array = r["rect"]
	var top: float = TL.floor_y(r["floor"]) + r.get("h", 4.0)
	var step := 1.5
	var x: float = rc[0] + step
	while x < rc[2] - 0.2:
		builder.box(Vector3(x - 0.09, top - 0.22, rc[1]), Vector3(x + 0.09, top, rc[3]), "trial_wood", false)
		x += step
	var z: float = rc[1] + step
	while z < rc[3] - 0.2:
		builder.box(Vector3(rc[0], top - 0.18, z - 0.08), Vector3(rc[2], top, z + 0.08), "trial_wood", false)
		z += step

func _runner(a: Vector3, b: Vector3, w: float) -> void:
	builder.box(Vector3(minf(a.x, b.x) - w * 0.5, a.y, minf(a.z, b.z)), Vector3(maxf(a.x, b.x) + w * 0.5, a.y + 0.012, maxf(a.z, b.z)), "rug_red", false)
	builder.box(Vector3(minf(a.x, b.x) - w * 0.5 - 0.06, a.y, minf(a.z, b.z)), Vector3(maxf(a.x, b.x) + w * 0.5 + 0.06, a.y + 0.008, maxf(a.z, b.z)), "brass", false)

func _vase_flowers(p: Vector3, s := 1.0) -> void:
	prop("ceramic_vase_02", p, 0.0, 1.1 * s, false)
	for k in 7:
		var a := k * TAU / 7.0
		lbox(p, rad_to_deg(a), Vector3(0.06 * s, 0.42 * s, 0), Vector3(0.012, 0.3 * s, 0.012), "hedge")
		var sp := SphereMesh.new()
		sp.radius = 0.05 * s
		sp.height = 0.09 * s
		builder.add_mesh(sp, Transform3D(Basis(), p + Vector3(cos(a) * 0.09 * s, 0.6 * s + fmod(k * 0.37, 0.08), sin(a) * 0.09 * s)), "curtain_red" if k % 2 else "porcelain")

# ---------------- Sảnh ----------------
func _foyer_t() -> void:
	room("foyer")
	# chiếu nghỉ cuối cầu thang (y = 4) + cửa lầu 1 đang khoá
	builder.box(Vector3(-3, 3.7, -9), Vector3(3, 4.0, -7.6), "trial_floor")
	builder.box(Vector3(-3, 3.55, -9), Vector3(3, 3.7, -7.6), "trial_wood", false)
	locked_door("UpstairsDoor", Vector3(-0.6, 4.0, -8.84), true, 1.2, 2.6,
		{"required_item": "key_upstairs", "door_title": "Lối lên lầu", "locked_text": "Cửa khoá. (Lầu 1 sẽ làm ở bước sau)"})
	_runner(Vector3(0, 0, -0.2), Vector3(0, 0, -1.5), 1.6)
	var ch := prop("Chandelier_01", Vector3(0, 7.5, -4.2), 0.0, 0.011, false, false)
	ch.rotation.x = -PI * 0.5
	var cl := OmniLight3D.new()
	cl.light_color = Color(1, 0.8, 0.55)
	cl.light_energy = 1.4
	cl.omni_range = 8.0
	cl.position = Vector3(0, 6.6, -4.2)
	add_child(cl)
	# hai tượng trên bệ ở chân cầu thang
	for sx in [-1.75, 1.75]:
		lbox(Vector3(sx, 0, -1.6), 0, Vector3(0, 0.45, 0), Vector3(0.6, 0.9, 0.6), "stone_ext", true)
		lbox(Vector3(sx, 0, -1.6), 0, Vector3(0, 0.92, 0), Vector3(0.7, 0.06, 0.7), "stone_ext")
		prop("marble_bust_01", Vector3(sx, 0.95, -1.6), 180.0 + sx * 10.0, 1.4, false)
	# hai bên cửa: bàn console + bình hoa + gương; chậu dương xỉ
	for sx in [-1.0, 1.0]:
		prop("chinese_console_table", Vector3(sx * 2.65, 0, -3.6), -sx * 90.0, 0.95)
		_vase_flowers(Vector3(sx * 2.65, 0.63, -3.9))
		candle(Vector3(sx * 2.65, 0.63, -3.2), sx > 0, 0.8, 4.0)
		prop("ornate_mirror_01", Vector3(sx * 2.87, 1.9, -3.6), -sx * 90.0, 1.2, false, false)
		prop("planter_pot_clay", Vector3(sx * 2.5, 0, -0.5), 0.0, 2.0)
		prop("fern_02", Vector3(sx * 2.5, 0.44, -0.5), 30.0 * sx, 0.8, false)
		painting("model_%d" % (2 if sx < 0 else 3), Vector3(sx * 2.87, 5.4, -4.4), -sx * PI * 0.5, 1.0, 1.3)
		sconce(Vector3(sx * 2.87, 2.6, -6.2), -sx * PI * 0.5)
		sconce(Vector3(sx * 2.87, 2.6, -1.6), -sx * PI * 0.5)
	prop("vintage_grandfather_clock_01", Vector3(-2.6, 4.0, -8.6), 0.0)
	painting("henri", Vector3(0, 6.1, -9.0 + 0.13), 0.0, 1.2, 1.5)

# ---------------- Phòng ăn ----------------
func _dining_t() -> void:
	room("dining")
	rug(Vector3(6.0, 0, -3.0), 4.2, 2.6, "rug_red")
	prop("dining_table", Vector3(6.0, 0, -3.0), 0.0, 1.25)
	var ty := 0.88 * 1.25 + 0.005
	builder.box(Vector3(4.6, ty, -3.25), Vector3(7.4, ty + 0.006, -2.75), "curtain_red", false)
	for i in 3:
		var x := 4.9 + i * 1.1
		prop("chinese_armchair", Vector3(x, 0, -2.0), 180.0, 1.0, false)
		prop("chinese_armchair", Vector3(x, 0, -4.0), 0.0, 1.0, false)
	prop("chinese_armchair", Vector3(7.9, 0, -3.0), -90.0, 1.0, false)
	for p in [Vector3(4.9, ty, -2.5), Vector3(6.0, ty, -3.5), Vector3(7.1, ty, -2.5), Vector3(4.9, ty, -3.5)]:
		lmesh(p, 0, Vector3(0, 0.01, 0), cyl(0.12, 0.02, 16), "porcelain")
	for x in [5.4, 6.6]:
		lmesh(Vector3(x, ty, -3.0), 0, Vector3(0, 0.15, 0), cyl(0.015, 0.3, 6), "brass")
		for k in [-1, 0, 1]:
			candle(Vector3(x + k * 0.1, ty + 0.3, -3.0), k == 0 and x < 6.0, 0.9, 4.5)
	var cdl := prop("Chandelier_01", Vector3(6.0, 3.9, -3.0), 0.0, 0.008, false, false)
	cdl.rotation.x = -PI * 0.5
	prop("GothicCabinet_01", Vector3(8.6, 0, -1.2), -90.0, 0.85)
	prop("painted_wooden_cabinet", Vector3(4.6, 0, -5.55), 0.0, 0.9)
	_vase_flowers(Vector3(4.6, 1.02, -5.6), 0.8)
	prop("gothic_statue", Vector3(8.4, 0, -5.4), -45.0, 0.62)
	painting("model_2", Vector3(3.13, 2.3, -1.3), PI * 0.5, 0.75, 1.0)
	painting("landscape", Vector3(6.6, 2.5, -6.0 + 0.13), 0.0, 1.4, 0.95)

# ---------------- Phòng khách ----------------
func _drawing_t() -> void:
	room("drawing")
	var fx := -8.0
	var fz := -6.0 + 0.12
	lbox(Vector3(fx, 0, fz), 0, Vector3(0, 0.6, 0.28), Vector3(1.7, 1.2, 0.56), "stone_ext", true)
	lbox(Vector3(fx, 0, fz), 0, Vector3(0, 0.45, 0.57), Vector3(0.9, 0.76, 0.02), "black")
	lbox(Vector3(fx, 0, fz), 0, Vector3(0, 1.25, 0.34), Vector3(2.0, 0.1, 0.68), "trial_wood")
	cbox(Vector3(fx, 0.14, fz + 0.42), Vector3(0.6, 0.06, 0.22), Color(0.6, 0.2, 0.05), self, 1.6)
	var ember := OmniLight3D.new()
	ember.set_script(FLICKER)
	ember.light_color = Color(1, 0.45, 0.2)
	ember.light_energy = 0.9
	ember.omni_range = 4.0
	ember.position = Vector3(fx, 0.5, fz + 1.0)
	add_child(ember)
	prop("mantel_clock_01", Vector3(fx, 1.3, fz + 0.34), 0.0, 1.1, false)
	for k in [-0.7, 0.7]:
		candle(Vector3(fx + k, 1.3, fz + 0.34), false)
	painting("landscape", Vector3(fx, 2.45, fz + 0.01), 0.0, 1.3, 0.85)
	rug(Vector3(-7.2, 0, -3.4), 3.2, 2.6, "rug_red")
	prop("Sofa_01", Vector3(-7.4, 0, -2.4), 180.0, 1.0)
	prop("ArmChair_01", Vector3(-8.7, 0, -3.9), 90.0, 0.95)
	prop("ArmChair_01", Vector3(-5.9, 0, -4.2), -110.0, 0.95)
	prop("chinese_tea_table", Vector3(-7.4, 0, -3.8), 0.0, 1.1)
	prop("tea_set_01", Vector3(-7.3, 0.55, -3.75), 20.0, 1.0, false)
	bookshelf(Vector3(-4.6, 0, -0.35), PI, 3)
	prop("side_table_01", Vector3(-8.6, 0, -0.6), 0.0)
	prop("vintage_oil_lamp", Vector3(-8.6, 0.55, -0.6), 0.0, 0.8, false)
	prop("planter_pot_clay", Vector3(-3.5, 0, -5.4), 0.0, 2.0)
	prop("fern_02", Vector3(-3.5, 0.44, -5.4), 0.0, 0.7, false)
	prop("Rockingchair_01", Vector3(-8.3, 0, -1.4), 140.0)
	painting("model_4", Vector3(-3.13, 2.3, -1.2), -PI * 0.5, 0.6, 0.8)

# ---------------- Thư viện ----------------
func _library_t() -> void:
	room("library")
	for x in [-8.4, -7.2]:
		bookshelf(Vector3(x, 0, -11.55), 0.0, int(x * 3))
	for x in [-4.8, -3.6]:
		bookshelf(Vector3(x, 0, -11.55), 0.0, int(x * 5))
	for z in [-11.0, -7.2]:
		bookshelf(Vector3(-8.55, 0, z), PI * 0.5, int(z * 7))
	prop("wooden_ladder", Vector3(-8.5, 0, -10.0), 90.0, 1.0, false)
	rug(Vector3(-6.0, 0, -9.0), 3.0, 2.2, "rug_green")
	desk(Vector3(-6.0, 0, -9.0), 180.0, 1.4, 0.7)
	prop("chinese_armchair", Vector3(-6.0, 0, -9.8), 0.0, 0.95)
	prop("vintage_oil_lamp", Vector3(-6.45, 0.79, -9.0), 0.0, 0.7, false)
	globe(Vector3(-4.0, 0, -7.0))
	prop("ArmChair_01", Vector3(-3.9, 0, -8.6), -100.0, 0.95)

# ---------------- Bếp ----------------
func _kitchen_t() -> void:
	room("kitchen")
	counter(Vector3(3.3, 0, -12.0 + 0.12), 0.0, 4.6, 2.7)
	wall_shelf(Vector3(3.4, 1.8, -12.0 + 0.12), 0.0, 1.6, 2)
	prop("scandinavian_masonry_heater", Vector3(8.4, 0, -11.3), 0.0, 0.9)
	pot_rack(Vector3(7.0, 2.1, -12.0 + 0.12), 0.0, 1.0)
	table(Vector3(6.0, 0, -8.8), Vector3(1.8, 0.85, 0.9))
	prop("pot_enamel_01", Vector3(6.3, 0.85, -8.7), 0.0, 1.1, false)
	prop("wicker_basket_01", Vector3(5.6, 0.85, -8.9), 30.0, 1.0, false)
	prop("wooden_display_shelves_01", Vector3(3.3, 0, -8.2), 90.0)
	prop("wine_barrel_01", Vector3(8.4, 0, -6.6), 0.0)
	prop("wooden_crate_01", Vector3(8.5, 0, -7.6), 20.0)

# ---------------- Hành lang sau ----------------
func _hall_t() -> void:
	room("hall_back")
	prop("painted_wooden_bench", Vector3(0, 0, -11.55), 0.0)
	for k in 5:
		lbox(Vector3(-1.6 + k * 0.25, 1.75, -12.0 + 0.12), 0, Vector3(0, 0, 0.06), Vector3(0.03, 0.03, 0.12), "brass")
	lbox(Vector3(-1.1, 1.8, -12.0 + 0.12), 0, Vector3(0, 0, 0.02), Vector3(1.3, 0.1, 0.04), "trial_wood")
	prop("vintage_telephone_wall_clock", Vector3(1.6, 1.7, -12.0 + 0.14), 0.0, 1.0, false, false)
	_runner(Vector3(0, 0, -9.0), Vector3(0, 0, -11.2), 1.2)
