extends Control
## Menu chính + menu tạm dừng (kiểu phim: cột hoa văn bên trái, chữ có chân, cảnh 3D chạy phía sau).
## open_main(on_start) / open_pause(objective_text). Cài đặt, Hướng dẫn, Danh đề dùng chung.

signal started
signal closed

const SERIF := preload("res://assets/fonts/CrimsonPro.ttf")
const CREAM := Color(0.95, 0.9, 0.8)
const ORANGE := Color(0.93, 0.55, 0.34)
const DIM := Color(0.75, 0.68, 0.58)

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

func _border(x: float, h: float) -> void:
	# cột hoa văn dệt (thoi đỏ cam) bên trái
	draw_rect(Rect2(x, 0, 18, h), Color(0.14, 0.07, 0.06))
	var y := 4.0
	while y < h:
		var c := Vector2(x + 9, y + 7)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(6, 0), c + Vector2(0, 6), c + Vector2(-6, 0)]), Color(0.75, 0.25, 0.16))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3), c + Vector2(3, 0), c + Vector2(0, 3), c + Vector2(-3, 0)]), Color(0.95, 0.75, 0.5))
		y += 14
	draw_line(Vector2(x + 20, 0), Vector2(x + 20, h), Color(ORANGE, 0.6), 1.0)

func _draw() -> void:
	var vp := get_viewport_rect().size
	var a := clampf(_t * 2.0, 0, 1)
	# phủ tối dần từ trái sang phải để chữ nổi trên cảnh 3D
	# phủ tối dần từ trái sang phải (một dải gradient, không bị sọc)
	var l0 := 0.88 if mode == "main" else 0.92
	var l1 := 0.0 if mode == "main" else 0.4
	var mid := vp.x * (0.55 if mode == "main" else 0.5)
	var dark := Color(0.05, 0.03, 0.03)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(mid, 0), Vector2(mid, vp.y), Vector2(0, vp.y)]),
		PackedColorArray([Color(dark, l0 * a), Color(dark, lerpf(l0, l1, 0.75) * a), Color(dark, lerpf(l0, l1, 0.75) * a), Color(dark, l0 * a)]))
	draw_polygon(PackedVector2Array([Vector2(mid, 0), Vector2(vp.x, 0), Vector2(vp.x, vp.y), Vector2(mid, vp.y)]),
		PackedColorArray([Color(dark, lerpf(l0, l1, 0.75) * a), Color(dark, l1 * a), Color(dark, l1 * a), Color(dark, lerpf(l0, l1, 0.75) * a)]))
	_border(28, vp.y)
	var left := 80.0
	_rects.clear()
	var y := vp.y * 0.2
	if page == "menu":
		if mode == "main":
			draw_string(SERIF, Vector2(left, y), "VALMONT", HORIZONTAL_ALIGNMENT_LEFT, -1, 84, Color(CREAM, a))
			draw_string(SERIF, Vector2(left + 4, y + 44), "ĐỒNG HỒ DỪNG LÚC 11:47", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(ORANGE, a))
			draw_string(SERIF, Vector2(left + 4, y + 74), "Valmont-sur-Mer, 1953", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(DIM, a))
			y += 170
		else:
			draw_string(SERIF, Vector2(left, y), "TẠM DỪNG", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color(CREAM, a))
			draw_string(SERIF, Vector2(left, y + 40), "VIỆC ĐANG LÀM", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(ORANGE, a))
			draw_string(SERIF, Vector2(left, y + 64), _objective, HORIZONTAL_ALIGNMENT_LEFT, vp.x * 0.5, 19, Color(CREAM, a))
			y += 130
	else:
		var title: String = {"settings": "CÀI ĐẶT", "help": "HƯỚNG DẪN", "credits": "DANH ĐỀ"}[page]
		draw_string(SERIF, Vector2(left, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color(CREAM, a))
		y += 46
		var body: Array = []
		if page == "help":
			body = ["Nửa trái màn hình: giữ và kéo để đi.", "Nửa phải màn hình: kéo để xoay camera.",
				"Nút bàn tay: xem, nhặt, mở cửa, nói chuyện.", "Túi đồ: xem lại manh mối đã nhặt.",
				"Trong hội thoại: chạm vào câu muốn nói (hoặc phím 1, 2, 3).", "Máy tính: W A S D để đi, E để tương tác, Esc để tạm dừng."]
		elif page == "credits":
			body = ["Làm game: Phạm Duy Hải (cùng Claude)", "Mô hình đồ vật, bầu trời: Poly Haven (CC0)",
				"Vân tường, đá, mái: ambientCG (CC0)", "Phông chữ: Crimson Pro, Be Vietnam Pro (SIL OFL)",
				"Nhân vật, động tác: Mixamo", "Âm thanh: OpenGameArt (CC0)", "Công cụ: Godot Engine"]
		for line in body:
			draw_string(SERIF, Vector2(left, y), line, HORIZONTAL_ALIGNMENT_LEFT, vp.x * 0.6, 19, Color(DIM, a))
			y += 30
		y += 20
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
		var size := 34 if page == "menu" else 26
		var col := CREAM if i == _sel else Color(CREAM, 0.72)
		draw_string(SERIF, Vector2(left + 26, y), label.to_upper() if page == "menu" else label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(col, a))
		if i == _sel:
			var c := Vector2(left + 8, y - size * 0.32)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -8), c + Vector2(6, 0), c + Vector2(-6, 8)]), Color(ORANGE, a))
		_rects.append(Rect2(left, y - size, vp.x * 0.4, size + 14))
		y += size + 18
	if mode == "main" and page == "menu":
		draw_string(SERIF, Vector2(left + 26, y + 10), "Một mình đến thị trấn nơi em gái mất tích.", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(DIM, a * 0.9))
	draw_string(SERIF, Vector2(vp.x - 140, vp.y - 22), "Bản 0.2", HORIZONTAL_ALIGNMENT_RIGHT, 120, 14, Color(DIM, 0.6))
