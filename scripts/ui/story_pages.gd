extends Control
## Trang truyện toàn màn hình (phần mở đầu, kết chương): ảnh cũ + chữ hiện dần.
## Chạm để sang trang, nút "Bỏ qua" ở góc phải trên.
## pages: [{"image": "res://...png" (có thể bỏ), "text": "...", "title": "..." (có thể bỏ)}]

signal finished

const ACCENT := Color(1.0, 0.86, 0.62)
const HAND := preload("res://assets/fonts/DancingScript.ttf")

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
	if tap and _skip_rect.has_point(event.position):
		visible = false
		finished.emit()
		return
	if tap or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_next()

func _draw() -> void:
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.018, 0.016))
	var p: Dictionary = _pages[_i]
	var a := clampf(_t / 0.8, 0.0, 1.0)
	var font := get_theme_default_font()
	var text_top := vp.y * 0.5
	if _tex:
		var ih := vp.y * 0.56
		var iw := ih * float(_tex.get_width()) / _tex.get_height()
		var r := Rect2(Vector2((vp.x - iw) * 0.5, vp.y * 0.07), Vector2(iw, ih))
		# ảnh trôi nhẹ như máy quay lướt qua
		r.position.x += sin(_t * 0.25) * 6.0
		draw_rect(r.grow(8), Color(0.85, 0.8, 0.7, a * 0.9))
		draw_texture_rect(_tex, r, false, Color(1, 1, 1, a))
		text_top = r.end.y + 46
	if p.has("title"):
		draw_string(HAND, Vector2(0, text_top - (0 if _tex else 40)), p["title"], HORIZONTAL_ALIGNMENT_CENTER, vp.x, 56, Color(ACCENT, a))
		text_top += 40
	var txt: String = p.get("text", "")
	var shown := txt.substr(0, clampi(_chars(), 0, txt.length()))
	var y := text_top
	for line in _wrap(shown, font, 20, vp.x * 0.72):
		draw_string(font, Vector2(vp.x * 0.14, y), line, HORIZONTAL_ALIGNMENT_CENTER, vp.x * 0.72, 20, Color(0.92, 0.88, 0.8))
		y += 30
	if _text_done():
		var blink := 0.5 + 0.5 * sin(_t * 4.0)
		draw_string(font, Vector2(0, vp.y - 26), "Chạm để tiếp tục", HORIZONTAL_ALIGNMENT_CENTER, vp.x, 14, Color(1, 1, 1, 0.35 + 0.3 * blink))
	_skip_rect = Rect2(vp.x - 130, 18, 110, 40)
	draw_string(font, Vector2(vp.x - 120, 44), "Bỏ qua ›", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, 0.55))
	# chấm trang
	for k in _pages.size():
		draw_circle(Vector2(vp.x * 0.5 + (k - (_pages.size() - 1) * 0.5) * 16, vp.y - 52), 3.5, Color(ACCENT, 0.9 if k == _i else 0.25))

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
