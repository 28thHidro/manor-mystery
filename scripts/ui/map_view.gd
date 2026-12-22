extends Control
## Bản đồ kiểu bản vẽ kỹ thuật (blueprint): nền xanh, lưới, nét trắng.
## Mỗi tầng một tab. Phòng chưa đến hiện nét đứt + "?"; mũi tên vàng là Leon, ngôi sao xanh là nhiệm vụ.

signal closed

const L = preload("res://scripts/data/manor_layout.gd")
const BG := Color(0.07, 0.17, 0.3)
const LINE := Color(0.86, 0.93, 1.0)
const DIM := Color(0.6, 0.75, 0.95, 0.35)
const ACCENT := Color(1.0, 0.82, 0.55)
const HAND := preload("res://assets/fonts/DancingScript.ttf")
const TABS := ["garden", "cellar", "ground", "first", "attic"]
const TAB_NAMES := {"garden": "Sân vườn"}

var floor_id := "ground"
var _tab_rects := {}
var _close_rect := Rect2()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false

func open() -> void:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p:
		var r := L.room_at(p.global_position)
		floor_id = "garden" if r.get("outdoor", false) else r.get("floor", "ground")
	visible = true
	queue_redraw()

func close() -> void:
	visible = false
	closed.emit()

func _process(_d: float) -> void:
	if visible:
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch and event.pressed:
		for f in _tab_rects:
			if (_tab_rects[f] as Rect2).has_point(event.position):
				floor_id = f
				return
		if _close_rect.has_point(event.position):
			close()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("map"):
		get_viewport().set_input_as_handled()
		close()

# toạ độ thế giới (x, z) → màn hình
func _xf() -> Array:
	var vp := get_viewport_rect().size
	var area := Rect2(Vector2(vp.x * 0.06, 96), Vector2(vp.x * 0.62, vp.y - 130))
	var wx0 := -17.0; var wx1 := 17.0
	var wz0 := -19.0 if floor_id != "garden" else -19.0
	var wz1 := 1.5 if floor_id != "garden" else 31.5
	var s := minf(area.size.x / (wx1 - wx0), area.size.y / (wz1 - wz0))
	var off := area.position + (area.size - Vector2(wx1 - wx0, wz1 - wz0) * s) * 0.5 - Vector2(wx0, wz0) * s
	return [s, off]

func _p(x: float, z: float, t: Array) -> Vector2:
	return Vector2(x, z) * float(t[0]) + t[1]

func _draw() -> void:
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), BG)
	# lưới bản vẽ
	var g := 24.0
	var x := 0.0
	while x < vp.x:
		draw_line(Vector2(x, 0), Vector2(x, vp.y), Color(1, 1, 1, 0.05 if int(x / g) % 5 else 0.1), 1.0)
		x += g
	var y := 0.0
	while y < vp.y:
		draw_line(Vector2(0, y), Vector2(vp.x, y), Color(1, 1, 1, 0.05 if int(y / g) % 5 else 0.1), 1.0)
		y += g
	var font := get_theme_default_font()
	draw_string(HAND, Vector2(vp.x * 0.06, 58), "Biệt thự Lumière", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, LINE)
	draw_string(font, Vector2(vp.x * 0.06 + 300, 56), "— " + _tab_name(floor_id), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(LINE, 0.8))
	var t := _xf()
	var visited: Dictionary = GameState.visited_rooms
	if floor_id == "garden":
		# viền ngôi nhà để định hướng
		var ha := _p(-14, -18, t)
		var hb := _p(14, 0, t)
		draw_rect(Rect2(ha, hb - ha), Color(1, 1, 1, 0.06))
		draw_rect(Rect2(ha, hb - ha), Color(LINE, 0.6), false, 2.0)
		draw_string(font, Rect2(ha, hb - ha).get_center() + Vector2(-200, 6), "Biệt thự", HORIZONTAL_ALIGNMENT_CENTER, 400, 16, Color(LINE, 0.7))
	for r in L.ROOMS:
		if not _on_tab(r):
			continue
		var rc: Array = r["rect"]
		var a := _p(rc[0], rc[1], t)
		var b := _p(rc[2], rc[3], t)
		var rect := Rect2(a, b - a)
		var seen: bool = visited.has(r["id"])
		if r.get("outdoor", false):
			draw_rect(rect, Color(0.3, 0.6, 0.4, 0.08 if seen else 0.03))
		else:
			draw_rect(rect, Color(1, 1, 1, 0.07 if seen else 0.02))
		if seen:
			draw_rect(rect, LINE, false, 2.0)
		else:
			_dashed_rect(rect, DIM)
		var label: String = r["name"] if seen else "?"
		var fs := 15 if rect.size.x > 90 else 12
		draw_string(font, rect.get_center() + Vector2(-rect.size.x * 0.5, 5), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fs, LINE if seen else DIM)
		for hl in r.get("holes", []):
			var ha := _p(hl[0], hl[1], t)
			var hb := _p(hl[2], hl[3], t)
			_hatch(Rect2(ha, hb - ha))
	# cầu thang
	for s in L.STAIRS:
		var fa: String = _floor_at_y(s[0].y)
		var fb: String = _floor_at_y(s[1].y)
		if (fa != floor_id and fb != floor_id) or floor_id == "garden":
			continue
		var p0 := _p(s[0].x, s[0].z, t)
		var p1 := _p(s[1].x, s[1].z, t)
		var dir := (p1 - p0).normalized()
		var side := Vector2(-dir.y, dir.x) * float(s[2]) * float(t[0]) * 0.5
		for k in 11:
			var q := p0.lerp(p1, k / 10.0)
			draw_line(q - side, q + side, Color(LINE, 0.7), 1.0)
		draw_line(p0, p1, Color(LINE, 0.5), 1.0)
		var up := fb == floor_id
		var tip := p0 if up else p1
		draw_string(font, tip + Vector2(6, -6), "lên" if not up else "xuống", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(LINE, 0.8))
	# cửa
	for d in L.DOORS:
		if d[0] != _real_floor() or (floor_id == "garden" and d[5] != "front"):
			continue
		var c := _p(d[1], d[2], t)
		var col := Color(1, 0.5, 0.4) if d[5] in ["locked", "lockpick"] else ACCENT
		draw_circle(c, 3.5, col)
	# nhiệm vụ
	var tgt: Node3D = GameState.objective_target
	if tgt and is_instance_valid(tgt) and _tab_of(tgt.global_position) == floor_id:
		var op := _p(tgt.global_position.x, tgt.global_position.z, t)
		var pulse := 1.0 + 0.2 * sin(Time.get_ticks_msec() / 200.0)
		_star(op, 9.0 * pulse, Color(0.55, 0.9, 0.4))
	# Leon
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl and _tab_of(pl.global_position) == floor_id:
		var pp := _p(pl.global_position.x, pl.global_position.z, t)
		var f := Vector2(sin(pl.rotation.y), cos(pl.rotation.y))
		var r2 := Vector2(-f.y, f.x)
		draw_colored_polygon(PackedVector2Array([pp + f * 12, pp - f * 7 + r2 * 7, pp - f * 3, pp - f * 7 - r2 * 7]), ACCENT)
	# chú giải + tab tầng
	var lx := vp.x * 0.72
	var ly := 120.0
	_tab_rects.clear()
	for i in TABS.size():
		var fid: String = TABS[TABS.size() - 1 - i]
		var rr := Rect2(Vector2(lx, ly + i * 58), Vector2(vp.x * 0.22, 46))
		_tab_rects[fid] = rr
		draw_rect(rr, Color(1, 1, 1, 0.16 if fid == floor_id else 0.04))
		draw_rect(rr, Color(LINE, 0.9 if fid == floor_id else 0.35), false, 1.5)
		draw_string(font, rr.position + Vector2(14, 30), _tab_name(fid), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, LINE)
	ly += TABS.size() * 58 + 20
	draw_string(font, Vector2(lx, ly), "▲  Leon", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ACCENT)
	draw_string(font, Vector2(lx, ly + 22), "★  Nhiệm vụ", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.55, 0.9, 0.4))
	draw_string(font, Vector2(lx, ly + 44), "●  Cửa khoá", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.5, 0.4))
	_close_rect = Rect2(vp.x - 70, 20, 50, 50)
	draw_string(font, Vector2(vp.x - 58, 56), "✕", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, LINE)

func _tab_name(f: String) -> String:
	return TAB_NAMES[f] if TAB_NAMES.has(f) else L.FLOORS[f]["name"]

func _real_floor() -> String:
	return "ground" if floor_id == "garden" else floor_id

func _on_tab(r: Dictionary) -> bool:
	if floor_id == "garden":
		return r.get("outdoor", false)
	return r["floor"] == floor_id and not r.get("outdoor", false)

func _tab_of(pos: Vector3) -> String:
	var r := L.room_at(pos)
	if r.get("outdoor", false):
		return "garden"
	return r.get("floor", "ground")

func _floor_at_y(yy: float) -> String:
	for f in L.FLOORS:
		if absf(L.FLOORS[f]["y"] - yy) < 0.3:
			return f
	return ""

func _dashed_rect(r: Rect2, c: Color) -> void:
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4:
		draw_dashed_line(pts[i], pts[i + 1], c, 1.5, 6.0)

func _hatch(r: Rect2) -> void:
	draw_rect(r, Color(LINE, 0.6), false, 1.0)
	var k := 0.0
	while k < r.size.x + r.size.y:
		var a := r.position + Vector2(minf(k, r.size.x), maxf(0.0, k - r.size.x))
		var b := r.position + Vector2(maxf(0.0, k - r.size.y), minf(k, r.size.y))
		draw_line(a, b, Color(LINE, 0.3), 1.0)
		k += 8.0

func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI * 0.5 + i * PI / 5.0
		pts.append(c + Vector2(cos(ang), sin(ang)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)
