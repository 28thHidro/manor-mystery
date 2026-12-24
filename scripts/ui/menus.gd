extends Control
## Menu chính + menu tạm dừng (kiểu phim: cột hoa văn bên trái, chữ có chân, cảnh 3D chạy phía sau).
## open_main(on_start) / open_pause(objective_text). Cài đặt, Hướng dẫn, Danh đề dùng chung.

signal started
signal closed

const SERIF := preload("res://assets/fonts/CrimsonPro.ttf")
const PAPER := Color(0.937, 0.89, 0.784)
const INK := Color(0.23, 0.165, 0.118)
const TEAL := Color(0.173, 0.243, 0.282)
const RUST := Color(0.72, 0.34, 0.23)
const FADED := Color(0.42, 0.29, 0.2)

var mode := ""            # "main" | "pause"
var page := "menu"        # "menu" | "settings" | "help" | "credits"
var _items: Array = []    # [chữ, hàm]
var _sel := 0
var _rects: Array = []
var _t := 0.0
var _objective := ""
var _on_start: Callable

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	z_index = 20
	process_mode = Node.PROCESS_MODE_ALWAYS

func open_main(on_start: Callable) -> void:
	_on_start = on_start
	mode = "main"
	_menu_items()
	visible = true

func open_pause(objective: String) -> void:
	_objective = objective
	mode = "pause"
	_menu_items()
	visible = true
	get_tree().paused = true

func _menu_items() -> void:
	page = "menu"
	_sel = 0
	if mode == "main":
		_items = [["Bắt đầu", _start], ["Cài đặt", func(): _go("settings")], ["Hướng dẫn", func(): _go("help")], ["Danh đề", func(): _go("credits")]]
	else:
		_items = [["Tiếp tục", _resume], ["Cài đặt", func(): _go("settings")], ["Hướng dẫn", func(): _go("help")], ["Về menu chính", _to_main]]

func _go(p: String) -> void:
	page = p
	_sel = 0
	if p == "settings":
		_items = [["Âm thanh", func(): GameState.set_muted(not GameState.muted)],
			["Hiện FPS", func(): _toggle_fps()],
			["Độ nhạy xoay camera", func(): _cycle_sens()],
			["Quay lại", _menu_items]]
	else:
		_items = [["Quay lại", _menu_items]]

func _start() -> void:
	visible = false
	started.emit()
	if _on_start.is_valid():
		_on_start.call()

func _resume() -> void:
	visible = false
	get_tree().paused = false
	closed.emit()

func _to_main() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _toggle_fps() -> void:
	var f := get_tree().root.find_child("FPS", true, false)
	if f:
		f.visible = not f.visible

func _cycle_sens() -> void:
	var rig := get_tree().get_first_node_in_group("camera_rig")
	if rig:
		var s: float = rig.rotate_speed
		s = 0.004 if s >= 0.009 else s + 0.0025
		rig.rotate_speed = s
		rig.pitch_speed = s * 0.66

func _sens_label() -> String:
	var rig := get_tree().get_first_node_in_group("camera_rig")
	if not rig:
		return ""
	var s: float = rig.rotate_speed
	return "Chậm" if s < 0.005 else ("Vừa" if s < 0.0075 else "Nhanh")

func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		if event.is_action_pressed("ui_cancel") and mode != "" and not GameState.ui_blocking:
			pass
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventKey:
		get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch and event.pressed:
		for i in _rects.size():
			if (_rects[i] as Rect2).has_point(event.position):
				_sel = i
				_items[i][1].call()
				return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_UP, KEY_W:
				_sel = posmod(_sel - 1, _items.size())
			KEY_DOWN, KEY_S:
				_sel = posmod(_sel + 1, _items.size())
			KEY_ENTER, KEY_SPACE, KEY_E:
				_items[_sel][1].call()
			KEY_ESCAPE:
				if page != "menu":
					_menu_items()
				elif mode == "pause":
					_resume()

func _stamp(c: Vector2, r: float, a: float) -> void:
	# dấu bưu điện tròn, nghiêng
	draw_arc(c, r, 0, TAU, 48, Color(RUST, 0.55 * a), 2.0)
	draw_arc(c, r - 6, 0, TAU, 48, Color(RUST, 0.35 * a), 1.0)
	draw_string(SERIF, c + Vector2(-r, -6), "VALMONT", HORIZONTAL_ALIGNMENT_CENTER, r * 2, 12, Color(RUST, 0.7 * a))
	draw_string(SERIF, c + Vector2(-r, 10), "21 · XI · 1953", HORIZONTAL_ALIGNMENT_CENTER, r * 2, 11, Color(RUST, 0.7 * a))

func _clock(c: Vector2, r: float, a: float) -> void:
	draw_circle(c, r, Color(0.97, 0.94, 0.86, a))
	draw_arc(c, r, 0, TAU, 48, Color(INK, a), 2.0)
	for i in 12:
		var ang := i * TAU / 12.0
		var d := Vector2(sin(ang), -cos(ang))
		draw_line(c + d * r * 0.78, c + d * r * 0.92, Color(INK, a), 2.0 if i % 3 == 0 else 1.0)
	var mn := 47.0
	var hr := 11.0 + mn / 60.0
	draw_line(c, c + Vector2(sin(hr * TAU / 12), -cos(hr * TAU / 12)) * r * 0.5, Color(TEAL, a), 3.0)
	draw_line(c, c + Vector2(sin(mn * TAU / 60), -cos(mn * TAU / 60)) * r * 0.78, Color(TEAL, a), 2.0)
	draw_circle(c, 2.5, Color(RUST, a))

func _draw() -> void:
	var vp := get_viewport_rect().size
	var a := clampf(_t * 2.0, 0, 1)
	# viền tối nhẹ quanh màn hình, giữ cảnh 3D rõ
	var dark := Color(0.04, 0.05, 0.06)
	var shade := 0.25 if mode == "main" else 0.55
	draw_rect(Rect2(Vector2.ZERO, vp), Color(dark, shade * a))
	# tấm bưu thiếp
	var pad := 30.0
	var cw := minf(vp.x * 0.4, 470.0)
	var card := Rect2(Vector2(46, 34), Vector2(cw, vp.y - 68))
	var slide := (1.0 - a) * -40.0
	card.position.x += slide
	draw_set_transform(card.get_center(), deg_to_rad(-1.2), Vector2.ONE)
	var lr := Rect2(-card.size * 0.5, card.size)
	draw_rect(Rect2(lr.position + Vector2(8, 10), lr.size), Color(0, 0, 0, 0.35 * a))
	draw_rect(lr, Color(PAPER, a))
	draw_rect(lr.grow(-9), Color(FADED, 0.35 * a), false, 1.0)
	_stamp(lr.position + Vector2(lr.size.x - 58, 58), 40, a)
	var left := lr.position.x + pad
	var y := lr.position.y + 58
	_rects.clear()
	if page == "menu":
		if mode == "main":
			draw_string(SERIF, Vector2(left, y), "BƯU THIẾP · 1953", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(RUST, a))
			draw_string(SERIF, Vector2(left, y + 46), "Valmont", HORIZONTAL_ALIGNMENT_LEFT, -1, 54, Color(TEAL, a))
			draw_string(SERIF, Vector2(left, y + 74), "sur-Mer", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(TEAL, 0.85 * a))
			_clock(Vector2(lr.end.x - 58, y + 104), 22, a)
			draw_string(SERIF, Vector2(left, y + 106), "Ở đây, đồng hồ dừng lúc 11 giờ 47.", HORIZONTAL_ALIGNMENT_LEFT, cw - 120, 16, Color(FADED, a))
			y += 158
		else:
			draw_string(SERIF, Vector2(left, y), "TẠM DỪNG", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(RUST, a))
			draw_string(SERIF, Vector2(left, y + 36), "Sổ tay của Leon", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(TEAL, a))
			draw_string(SERIF, Vector2(left, y + 66), "Việc đang làm:", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(FADED, a))
			var oy := y + 88
			for line in _wrap(_objective, 18, cw - pad * 2):
				draw_string(SERIF, Vector2(left, oy), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(INK, a))
				oy += 22
			y = oy + 28
	else:
		var title: String = {"settings": "Cài đặt", "help": "Hướng dẫn", "credits": "Danh đề"}[page]
		draw_string(SERIF, Vector2(left, y + 20), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(TEAL, a))
		y += 56
		var body: Array = []
		if page == "help":
			body = ["Nửa trái màn hình: giữ và kéo để đi.", "Nửa phải: kéo để xoay camera.",
				"Nút bàn tay: xem, nhặt, mở cửa, nói chuyện.", "Túi đồ: xem lại manh mối.",
				"Hội thoại: chạm câu muốn nói, hoặc phím 1 2 3.", "Máy tính: WASD đi, E tương tác, Esc tạm dừng."]
		elif page == "credits":
			body = ["Làm game: Phạm Duy Hải (cùng Claude)", "Đồ vật, bầu trời: Poly Haven (CC0)",
				"Vân tường, đá, mái: ambientCG (CC0)", "Phông chữ: Crimson Pro, Be Vietnam Pro (OFL)",
				"Nhân vật, động tác: Mixamo", "Âm thanh: OpenGameArt (CC0)", "Công cụ: Godot Engine"]
		for line in body:
			draw_string(SERIF, Vector2(left, y), line, HORIZONTAL_ALIGNMENT_LEFT, cw - pad * 2, 16, Color(INK, 0.85 * a))
			y += 24
		y += 18
	var rot_off := card.get_center()
	for i in _items.size():
		var label: String = str(_items[i][0])
		if page == "settings":
			if i == 0:
				label += ":  " + ("Tắt" if GameState.muted else "Bật")
			elif i == 1:
				var f := get_tree().root.find_child("FPS", true, false)
				label += ":  " + ("Bật" if f and f.visible else "Tắt")
			elif i == 2:
				label += ":  " + _sens_label()
		var size := 28 if page == "menu" else 22
		var on := i == _sel
		var num: String = ["I", "II", "III", "IV", "V"][mini(i, 4)]
		draw_string(SERIF, Vector2(left, y), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(RUST if on else FADED, a))
		draw_string(SERIF, Vector2(left + 34, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK if on else Color(INK, 0.62), a))
		if on:
			var w := SERIF.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			# nét mực gạch chân, hơi lượn
			var pts := PackedVector2Array()
			for k in 13:
				var t := k / 12.0
				pts.append(Vector2(left + 32 + t * (w + 6), y + 7 + sin(t * 5.0 + _t * 2.0) * 1.2))
			draw_polyline(pts, Color(RUST, a), 2.0, true)
		_rects.append(Rect2(Vector2(left - 6, y - size) + rot_off, Vector2(cw - pad, size + 14)))
		y += size + 16
	if mode == "main" and page == "menu":
		draw_string(SERIF, Vector2(left, lr.end.y - 28), "“Nếu anh đọc được thư này, đừng tin chiếc đồng hồ.” — L.", HORIZONTAL_ALIGNMENT_LEFT, cw - pad * 2, 14, Color(FADED, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string(SERIF, Vector2(vp.x - 140, vp.y - 22), "Bản 0.3", HORIZONTAL_ALIGNMENT_RIGHT, 120, 14, Color(1, 1, 1, 0.5))

func _wrap(t: String, size: int, width: float) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for w in t.split(" "):
		var c := w if line == "" else line + " " + w
		if SERIF.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and line != "":
			out.append(line)
			line = w
		else:
			line = c
	out.append(line)
	return out
