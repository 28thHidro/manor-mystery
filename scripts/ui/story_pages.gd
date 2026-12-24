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
	GameState.stop_voice()
	GameState.play_voice(str(p.get("text", "")))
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
		GameState.stop_voice()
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

const INK := Color(0.23, 0.165, 0.118)
const RUST := Color(0.72, 0.34, 0.23)
const TEAL := Color(0.173, 0.243, 0.282)

func _draw() -> void:
	var vp := get_viewport_rect().size
	# mặt bàn gỗ tối, ánh đèn bàn rọi giữa
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.09, 0.07, 0.06))
	for k in 7:
		draw_circle(vp * Vector2(0.5, 0.5), vp.y * (1.0 - k * 0.12), Color(0.3, 0.2, 0.12, 0.05))
	var p: Dictionary = _pages[_i]
	var style: String = p.get("style", "paper")
	var a := clampf(_t / 0.6, 0.0, 1.0)
	var w := minf(vp.x * 0.62, 760.0)
	var txt: String = p.get("text", "")
	var size := 20 if style != "telegram" else 19
	var font: Font = SERIF
	var shown := txt.substr(0, clampi(_chars(), 0, txt.length()))
	var lines := _wrap(txt.to_upper() if style == "telegram" else txt, font, size, w - 90)
	var h := 120.0 + lines.size() * (size + 11) + (vp.y * 0.3 if _tex else 0.0)
	h = clampf(h, vp.y * 0.42, vp.y * 0.88)
	var rot := deg_to_rad(-1.4 if _i % 2 == 0 else 1.1)
	var drop := (1.0 - a) * 30.0
	draw_set_transform(vp * 0.5 + Vector2(0, drop), rot, Vector2.ONE)
	var r := Rect2(Vector2(-w * 0.5, -h * 0.5), Vector2(w, h))
	var paper := Color(0.94, 0.9, 0.8)
	if style == "telegram":
		paper = Color(0.93, 0.86, 0.62)
	elif style == "letter":
		paper = Color(0.96, 0.93, 0.86)
	draw_rect(Rect2(r.position + Vector2(10, 12), r.size), Color(0, 0, 0, 0.45 * a))
	draw_rect(r, Color(paper, a))
	var x := r.position.x + 45
	var y := r.position.y + 54
	if style == "telegram":
		draw_rect(Rect2(r.position, Vector2(w, 40)), Color(TEAL, 0.9 * a))
		draw_string(SERIF, Vector2(r.position.x, r.position.y + 27), "T É L É G R A M M E   ·   P O S T E S   F R A N Ç A I S E S", HORIZONTAL_ALIGNMENT_CENTER, w, 14, Color(paper, a))
		y += 30
		# hai mảnh băng dính
		for sx in [r.position.x + 40, r.end.x - 120]:
			draw_rect(Rect2(Vector2(sx, r.end.y - 14), Vector2(80, 26)), Color(0.95, 0.93, 0.8, 0.55 * a))
	elif style == "letter":
		var ly := y + 30
		while ly < r.end.y - 20:
			draw_line(Vector2(r.position.x + 30, ly + 7), Vector2(r.end.x - 30, ly + 7), Color(0.4, 0.5, 0.6, 0.18 * a), 1.0)
			ly += size + 11
	else:
		draw_rect(r.grow(-10), Color(INK, 0.25 * a), false, 1.0)
	if _tex:
		var ih := vp.y * 0.26
		var iw := ih * float(_tex.get_width()) / _tex.get_height()
		draw_texture_rect(_tex, Rect2(Vector2(-iw * 0.5, y - 20), Vector2(iw, ih)), false, Color(1, 1, 1, a))
		y += ih + 10
	if p.has("title"):
		draw_string(SERIF, Vector2(x, y), str(p["title"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, w - 90, 15, Color(RUST, a))
		y += 36
	var shown_lines := _wrap(shown.to_upper() if style == "telegram" else shown, font, size, w - 90)
	for line in shown_lines:
		draw_string(font, Vector2(x, y), line, HORIZONTAL_ALIGNMENT_LEFT, w - 90, size, Color(INK if style != "letter" else Color(0.15, 0.2, 0.35), a))
		y += size + 11
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _text_done():
		var blink := 0.5 + 0.5 * sin(_t * 4.0)
		draw_string(SERIF, Vector2(0, vp.y - 22), "chạm để lật trang", HORIZONTAL_ALIGNMENT_CENTER, vp.x, 14, Color(1, 1, 1, 0.3 + 0.3 * blink))
	# đồng hồ nhỏ góc dưới phải: giữ để bỏ qua, kim chạy hết một vòng thì bỏ qua
	var c := Vector2(vp.x - 46, vp.y - 42)
	draw_arc(c, 16, 0, TAU, 32, Color(1, 1, 1, 0.45), 1.5)
	var f := clampf(_hold / 1.2, 0, 1)
	if f > 0.0:
		draw_arc(c, 16, -PI * 0.5, -PI * 0.5 + TAU * f, 32, Color(RUST.lightened(0.3), 0.95), 3.0)
	var ang := -PI * 0.5 + TAU * f
	draw_line(c, c + Vector2(cos(ang), sin(ang)) * 11, Color(1, 1, 1, 0.7), 2.0)
	draw_string(SERIF, Vector2(c.x - 150, c.y + 5), "giữ để bỏ qua", HORIZONTAL_ALIGNMENT_RIGHT, 125, 14, Color(1, 1, 1, 0.45))
	for k in _pages.size():
		draw_circle(Vector2(vp.x * 0.5 + (k - (_pages.size() - 1) * 0.5) * 14, vp.y - 46), 3.0, Color(1, 1, 1, 0.8 if k == _i else 0.22))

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
