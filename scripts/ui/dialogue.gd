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
	var clear := StyleBoxEmpty.new()
	panel.add_theme_stylebox_override("panel", clear)
	add_child(panel)
	panel.anchor_left = 0.14
	panel.anchor_right = 0.86
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_bottom = -58
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	speaker_lbl = _label(17, Color(1.0, 0.68, 0.45))
	speaker_lbl.add_theme_font_override("font", SERIF)
	speaker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speaker_lbl.uppercase = true
	v.add_child(speaker_lbl)
	text_lbl = _label(24, TEXT)
	text_lbl.add_theme_font_override("font", SERIF)
	text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_lbl.add_theme_constant_override("shadow_outline_size", 6)
	text_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	v.add_child(text_lbl)
	# lựa chọn: ngay dưới phụ đề, ở giữa, có ô số
	choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 6)
	v.add_child(choice_box)
	choice_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hint_lbl = _label(13, Color(TEXT, 0.45))
	hint_lbl.text = "Chạm để tiếp tục"
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint_lbl)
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
	if vp != "" and ResourceLoader.exists(vp):
		_voice.stream = load(vp)
		_voice.play()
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

func _choice_style(on: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.55, 0.3, 0.2, 0.85) if on else Color(0.06, 0.04, 0.04, 0.78)
	sb.border_color = Color(0.92, 0.55, 0.36, 0.9 if on else 0.35)
	sb.border_width_bottom = 1
	sb.content_margin_left = 14
	sb.content_margin_right = 22
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _show_choices() -> void:
	_clear_choices()
	_sel = 0
	var i := 0
	for ch in _node["choices"]:
		if ch.has("requires") and not GameState.get_flag(ch["requires"]):
			continue     # lựa chọn chỉ hiện khi đã biết điều gì đó
		var b := PanelContainer.new()
		b.add_theme_stylebox_override("panel", _choice_style(i == 0))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		b.add_child(h)
		var num := _label(14, TEXT)
		num.text = str(i + 1)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.custom_minimum_size = Vector2(22, 22)
		var nb := PanelContainer.new()
		var ns := StyleBoxFlat.new()
		ns.bg_color = Color(0, 0, 0, 0)
		ns.border_color = Color(TEXT, 0.7)
		ns.set_border_width_all(1)
		nb.add_theme_stylebox_override("panel", ns)
		nb.add_child(num)
		h.add_child(nb)
		var l := _label(19, TEXT)
		l.add_theme_font_override("font", SERIF)
		l.text = ch["text"]
		h.add_child(l)
		choice_box.add_child(b)
		_ignore(b)
		b.modulate.a = 0.0
		create_tween().tween_property(b, "modulate:a", 1.0, 0.25).set_delay(0.08 * i)
		_choice_btns.append([b, ch])
		i += 1
	hint_lbl.modulate.a = 0.0

func _highlight(k: int) -> void:
	_sel = clampi(k, 0, _choice_btns.size() - 1)
	for i in _choice_btns.size():
		(_choice_btns[i][0] as PanelContainer).add_theme_stylebox_override("panel", _choice_style(i == _sel))

func _clear_choices() -> void:
	for c in _choice_btns:
		(c[0] as Control).queue_free()
	_choice_btns.clear()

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
