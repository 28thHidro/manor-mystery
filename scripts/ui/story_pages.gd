extends Control
## Trang truyện toàn màn hình (phần mở đầu, kết chương): ảnh cũ + chữ hiện dần.
## Chạm để sang trang, nút "Bỏ qua" ở góc phải trên.
## pages: [{"image": "res://...png" (có thể bỏ), "text": "...", "title": "..." (có thể bỏ)}]

signal finished

const ACCENT := Color(1.0, 0.86, 0.62)
const HAND := preload("res://assets/fonts/CrimsonPro.ttf")
const SERIF := preload("res://assets/fonts/CrimsonPro.ttf")
const TITLE_COL := Color(0.93, 0.6, 0.38)
var _hold := 0.0
var _holding := false

var _pages: Array = []
var _i := 0
var _t := 0.0
var _tex: Texture2D
var _skip_rect := Rect2()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false

func open(pages: Array) -> void:
	_pages = pages
	_i = 0
	visible = true
	_show()

func _show() -> void:
	_t = 0.0
	var p: Dictionary = _pages[_i]
	_tex = load(p["image"]) if p.has("image") else null
	queue_redraw()

func _process(delta: float) -> void:
	if visible:
		_t += delta
		if _holding:
			_hold += delta
			if _hold >= 1.2:
				_holding = false
				_hold = 0.0
				visible = false
				finished.emit()
				return
		else:
			_hold = maxf(0.0, _hold - delta * 2.0)
		queue_redraw()

func _chars() -> int:
	return int((_t - 0.6) * 40.0)

func _text_done() -> bool:
	return _chars() >= str(_pages[_i].get("text", "")).length()

func _next() -> void:
	if not _text_done():
		_t = 99.0
		return
	_i += 1
	if _i >= _pages.size():
		visible = false
		finished.emit()
	else:
		_show()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
	var tap: bool = event is InputEventScreenTouch and event.pressed
	# giữ ngón tay / phím 1,2 giây để bỏ qua cả đoạn
	if event is InputEventScreenTouch:
		_holding = event.pressed
		if not event.pressed and _hold > 0.25:
			return
	if event is InputEventKey and not event.echo:
		_holding = event.pressed
	if tap:
		return
	var released_tap: bool = event is InputEventScreenTouch and not event.pressed
	if released_tap or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_next()

func _draw() -> void:
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.07, 0.05, 0.05))
	# vầng sáng mờ ở giữa cho đỡ phẳng
	for k in 6:
		draw_circle(vp * Vector2(0.5, 0.45), vp.y * (0.9 - k * 0.12), Color(0.16, 0.1, 0.08, 0.06))
	var p: Dictionary = _pages[_i]
	var a := clampf(_t / 0.8, 0.0, 1.0)
	var left := vp.x * 0.24
	var width := vp.x * 0.52
	var y := vp.y * 0.36
	if _tex:
		var ih := vp.y * 0.34
		var iw := ih * float(_tex.get_width()) / _tex.get_height()
		var r := Rect2(Vector2(left, vp.y * 0.08), Vector2(iw, ih))
		draw_texture_rect(_tex, r, false, Color(1, 1, 1, a * 0.9))
		y = r.end.y + 50
	if p.has("title"):
		draw_string(SERIF, Vector2(left, y), str(p["title"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, width, 22, Color(TITLE_COL, a))
		y += 40
	var txt: String = p.get("text", "")
	var shown := txt.substr(0, clampi(_chars(), 0, txt.length()))
	for line in _wrap(shown, SERIF, 21, width):
		draw_string(SERIF, Vector2(left, y), line, HORIZONTAL_ALIGNMENT_LEFT, width, 21, Color(0.94, 0.9, 0.82))
		y += 31
	if _text_done():
		var blink := 0.5 + 0.5 * sin(_t * 4.0)
		draw_string(SERIF, Vector2(left, y + 18), "›", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(TITLE_COL, 0.4 + 0.5 * blink))
	# "Giữ để bỏ qua" + vạch tiến độ khi đang giữ
	var hint := "Giữ để bỏ qua"
	draw_string(SERIF, Vector2(vp.x - 190, vp.y - 30), hint, HORIZONTAL_ALIGNMENT_RIGHT, 160, 15, Color(1, 1, 1, 0.45))
	if _hold > 0.0:
		draw_rect(Rect2(vp.x - 190, vp.y - 22, 160.0 * clampf(_hold / 1.2, 0, 1), 2), Color(TITLE_COL, 0.9))

func _wrap(s: String, font: Font, size: int, width: float) -> PackedStringArray:
	var out := PackedStringArray()
	for para in s.split("\n"):
		var line := ""
		for w in para.split(" "):
			var t := w if line == "" else line + " " + w
			if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and line != "":
				out.append(line)
				line = w
			else:
				line = t
		out.append(line)
	return out
