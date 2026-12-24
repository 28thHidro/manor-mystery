extends Control
## Hội thoại có lựa chọn (kiểu Identity V): khung thoại dưới đáy, các lựa chọn
## xếp bên phải màn hình. Chạm để đọc tiếp, chạm vào lựa chọn để trả lời.
##
## Kịch bản là một Dictionary:
## {
##   "start": "a",
##   "nodes": {
##     "a": {"speaker": "Bà Sáu", "text": "...", "anim": "look", "next": "b"},
##     "b": {"speaker": "Bà Sáu", "text": "...", "choices": [
##            {"text": "...", "next": "c", "add": {"sau_trust": 1}, "flag": "asked_lan",
##             "requires": "read_letter"}]},          # requires: chỉ hiện khi cờ đã bật
##     "c": {"if": ["sau_trust", 1], "then": "d", "else": "e"},   # rẽ nhánh theo cờ (>=)
##     "d": {"speaker": "...", "text": "...", "end": true},
##   }
## }
## Mỗi dòng có thể kèm "add" (cộng vào cờ số), "flag" (bật cờ), "anim" (NPC diễn).

signal line_shown(node: Dictionary)
signal finished

const ACCENT := Color(1.0, 0.82, 0.55)
const TEXT := Color(0.94, 0.9, 0.84)
const TYPE_SPEED := 45.0

var _tree := {}
var _node := {}
var _choice_btns: Array = []     # [[PanelContainer, choice], ...]
var _typing: Tween

var panel: PanelContainer
var speaker_lbl: Label
var text_lbl: Label
var hint_lbl: Label
var choice_box: VBoxContainer

const SERIF := preload("res://assets/fonts/CrimsonPro.ttf")
var _voice: AudioStreamPlayer
var _letterbox: Array = []
var _sel := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	# phụ đề giữa dưới màn hình, không khung
	panel = PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.04, 0.035, 0.03, 0.62)
	back.set_corner_radius_all(4)
	back.content_margin_left = 18
	back.content_margin_right = 18
	back.content_margin_top = 10
	back.content_margin_bottom = 8
	back.border_color = Color(0.72, 0.34, 0.23, 0.9)
	back.border_width_left = 3
	panel.add_theme_stylebox_override("panel", back)
	add_child(panel)
	panel.anchor_left = 0.06
	panel.anchor_right = 0.58
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_bottom = -88
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	speaker_lbl = _label(17, Color(1.0, 0.68, 0.45))
	speaker_lbl.add_theme_font_override("font", SERIF)
	speaker_lbl.uppercase = true
	v.add_child(speaker_lbl)
	text_lbl = _label(24, TEXT)
	text_lbl.add_theme_font_override("font", SERIF)
	text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_lbl.add_theme_constant_override("shadow_outline_size", 6)
	text_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	v.add_child(text_lbl)
	hint_lbl = _label(13, Color(TEXT, 0.45))
	hint_lbl.text = "chạm để nghe tiếp ›"
	v.add_child(hint_lbl)
	# lựa chọn: những mẩu giấy trong sổ tay của Leon, xếp bên phải
	choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 8)
	choice_box.alignment = BoxContainer.ALIGNMENT_END
	add_child(choice_box)
	choice_box.anchor_left = 0.62
	choice_box.anchor_right = 0.96
	choice_box.anchor_top = 0.25
	choice_box.anchor_bottom = 1.0
	choice_box.offset_bottom = -88
	_voice = AudioStreamPlayer.new()
	_voice.bus = "SFX"
	add_child(_voice)
	_ignore(self)

func _style(alpha: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.03, 0.045, alpha)
	sb.border_color = Color(ACCENT, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 12
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 10
	return sb

func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

func _ignore(n: Node) -> void:
	if n is Control:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignore(c)

# ================= Chạy kịch bản =================
func open(tree: Dictionary) -> void:
	_tree = tree
	visible = true
	_go(tree.get("start", ""))

func _go(id: String) -> void:
	var nodes: Dictionary = _tree.get("nodes", {})
	# đi qua các nút rẽ nhánh cho tới nút có lời thoại
	var guard := 0
	while id != "" and nodes.has(id) and nodes[id].has("if") and guard < 32:
		var c: Array = nodes[id]["if"]
		var val = GameState.get_flag(c[0], 0)
		var ok: bool = (val is bool and val) if typeof(c[1]) == TYPE_BOOL else float(val) >= float(c[1])
		id = nodes[id]["then"] if ok else nodes[id]["else"]
		guard += 1
	if id == "" or not nodes.has(id):
		_close()
		return
	_node = nodes[id]
	_apply_effects(_node)
	speaker_lbl.text = _node.get("speaker", "")
	speaker_lbl.visible = speaker_lbl.text != ""
	var txt: String = _node.get("text", "")
	# lời Lâm tự nghĩ (không có người nói) viết nghiêng nhạt hơn
	text_lbl.add_theme_color_override("font_color", TEXT if speaker_lbl.visible else Color(0.85, 0.8, 0.72))
	text_lbl.text = txt
	text_lbl.visible_ratio = 0.0
	hint_lbl.modulate.a = 0.0
	_clear_choices()
	line_shown.emit(_node)
	_voice.stop()
	var vp: String = _node.get("voice", GameState.voice_for(txt))
	_has_voice = false
	_last_chars = 0
	if vp != "" and ResourceLoader.exists(vp):
		_voice.stream = load(vp)
		_voice.play()
		_has_voice = true
	if _typing:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(text_lbl, "visible_ratio", 1.0, maxf(txt.length() / TYPE_SPEED, 0.2))
	_typing.tween_callback(_after_typed)

func _apply_effects(n: Dictionary) -> void:
	var add: Dictionary = n.get("add", {})
	for k in add:
		GameState.set_flag(k, float(GameState.get_flag(k, 0)) + float(add[k]))
	if n.has("flag"):
		GameState.set_flag(n["flag"], true)

func _after_typed() -> void:
	if _node.has("choices"):
		_show_choices()
	else:
		hint_lbl.modulate.a = 1.0

const PAPER := Color(0.94, 0.9, 0.8)
const INK := Color(0.23, 0.165, 0.118)
const RUST := Color(0.72, 0.34, 0.23)
const NUMS := ["I", "II", "III", "IV", "V", "VI"]

func _choice_style(on: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PAPER, 0.97 if on else 0.86)
	sb.border_color = RUST
	sb.border_width_left = 5 if on else 0
	sb.content_margin_left = 14 if on else 19
	sb.content_margin_right = 16
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(3, 4)
	return sb

func _show_choices() -> void:
	_clear_choices()
	_sel = 0
	var i := 0
	var title := _label(13, Color(TEXT, 0.7))
	title.text = "LEON SẼ NÓI…"
	title.add_theme_font_override("font", SERIF)
	choice_box.add_child(title)
	_choice_btns.append([title, null])
	for ch in _node["choices"]:
		if ch.has("requires") and not GameState.get_flag(ch["requires"]):
			continue     # lựa chọn chỉ hiện khi đã biết điều gì đó
		var b := PanelContainer.new()
		b.add_theme_stylebox_override("panel", _choice_style(i == 0))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		b.add_child(h)
		var num := Label.new()
		num.text = NUMS[mini(i, NUMS.size() - 1)] + "."
		num.add_theme_font_override("font", SERIF)
		num.add_theme_font_size_override("font_size", 15)
		num.add_theme_color_override("font_color", RUST)
		num.custom_minimum_size.x = 26
		h.add_child(num)
		var l := Label.new()
		l.add_theme_font_override("font", SERIF)
		l.add_theme_font_size_override("font_size", 19)
		l.add_theme_color_override("font_color", INK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text = ch["text"]
		h.add_child(l)
		choice_box.add_child(b)
		_ignore(b)
		b.modulate.a = 0.0
		b.position.x += 30
		create_tween().tween_property(b, "modulate:a", 1.0, 0.25).set_delay(0.09 * i)
		_choice_btns.append([b, ch])
		i += 1
	title.modulate.a = 0.0
	create_tween().tween_property(title, "modulate:a", 1.0, 0.3)
	# mục đầu là tiêu đề, không chọn được
	_choice_btns.pop_front()
	_header = title
	hint_lbl.modulate.a = 0.0

var _header: Control
var _has_voice := false
var _last_chars := 0

func _process(_d: float) -> void:
	# mỗi 3 chữ hiện ra thì nhân vật "nói" một âm tiết
	if not visible or _has_voice or text_lbl.visible_ratio >= 1.0:
		return
	var c := int(text_lbl.visible_ratio * text_lbl.text.length())
	if c - _last_chars >= 3:
		_last_chars = c
		GameState.babble_tick(speaker_lbl.text if speaker_lbl.visible else "")

func _highlight(k: int) -> void:
	_sel = clampi(k, 0, _choice_btns.size() - 1)
	for i in _choice_btns.size():
		(_choice_btns[i][0] as PanelContainer).add_theme_stylebox_override("panel", _choice_style(i == _sel))

func _clear_choices() -> void:
	for c in _choice_btns:
		(c[0] as Control).queue_free()
	_choice_btns.clear()
	if _header:
		_header.queue_free()
		_header = null

func choose(index: int) -> void:
	if index < 0 or index >= _choice_btns.size():
		return
	var ch: Dictionary = _choice_btns[index][1]
	_apply_effects(ch)
	_go(ch.get("next", ""))

func advance() -> void:
	if text_lbl.visible_ratio < 1.0:
		if _typing:
			_typing.kill()
		text_lbl.visible_ratio = 1.0
		_after_typed()
		return
	if _node.has("choices"):
		return          # phải chọn một câu trả lời
	if _node.get("end", false):
		_close()
	else:
		_go(_node.get("next", ""))

func _close() -> void:
	_clear_choices()
	_voice.stop()
	visible = false
	finished.emit()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
	var tap: bool = event is InputEventScreenTouch and event.pressed
	if tap:
		for i in _choice_btns.size():
			if (_choice_btns[i][0] as Control).get_global_rect().grow(6).has_point(event.position):
				choose(i)
				return
		advance()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		var k: int = event.keycode
		if k >= KEY_1 and k <= KEY_9:
			choose(k - KEY_1)
		elif _choice_btns.size() > 0 and (k == KEY_UP or k == KEY_W):
			_highlight(_sel - 1)
		elif _choice_btns.size() > 0 and (k == KEY_DOWN or k == KEY_S):
			_highlight(_sel + 1)
		elif _choice_btns.size() > 0 and (k == KEY_ENTER or k == KEY_SPACE or k == KEY_E):
			choose(_sel)
		elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			advance()
