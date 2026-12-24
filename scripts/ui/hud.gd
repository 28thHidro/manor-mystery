extends CanvasLayer
## Giao diện trong game: nút tương tác, túi đồ, khung thoại, người dẫn chuyện,
## nhiệm vụ + chỉ đường, popup nhặt đồ, mini-game phá khoá, thẻ nhân vật.
## Toàn bộ dựng bằng code để dễ chỉnh, không phụ thuộc kéo thả.

const TouchButton := preload("res://scripts/ui/touch_button.gd")
const ObjectiveMarker := preload("res://scripts/ui/objective_marker.gd")
const Lockpick := preload("res://scripts/ui/lockpick.gd")
const CharacterCard := preload("res://scripts/ui/character_card.gd")
const Dialogue := preload("res://scripts/ui/dialogue.gd")
const StoryPages := preload("res://scripts/ui/story_pages.gd")
const MapView := preload("res://scripts/ui/map_view.gd")
const Menus := preload("res://scripts/ui/menus.gd")

const ACCENT := Color(1.0, 0.82, 0.55)
const TEXT := Color(0.94, 0.9, 0.84)
const OBJ_DOT := Color(0.55, 0.85, 0.35)
const TYPE_SPEED := 45.0      # ký tự mỗi giây (khung thoại)

var action_btn: Control
var bag_btn: Control

# popup nhặt đồ
var pickup_panel: PanelContainer
var pickup_icon: TextureRect
var pickup_name: Label
var _pickup_queue: Array = []
var _pickup_busy := false

# khung thoại
var msg_panel: PanelContainer
var msg_title: Label
var msg_text: Label
var msg_hint: Label
var _msg_queue: Array = []
var _typing: Tween

# người dẫn chuyện (phụ đề)
var narr_label: RichTextLabel
var _narr_queue: Array = []
var _narr_time := 0.0

# nhiệm vụ
var obj_box: HBoxContainer
var obj_label: Label
var obj_marker: Control

# túi đồ
var inv_panel: PanelContainer
var inv_grid: GridContainer
var inv_detail_icon: TextureRect
var inv_detail_name: Label
var inv_detail_desc: Label
var _slots: Array = []        # [[Control, item], ...]

var lockpick: Control
var card: Control
var dialogue: Control
var pages: Control
var map_view: Control
var map_btn: Control
var map_enabled := true
var sound_btn: Control
var pause_btn: Control
var menus: Control
var room_label: Label

func _ready() -> void:
	_build_objective()
	_build_action_button()
	_build_bag_button()
	_build_pickup_popup()
	_build_narration()
	_build_message_box()
	_build_inventory()
	lockpick = Lockpick.new()
	add_child(lockpick)
	card = CharacterCard.new()
	add_child(card)
	dialogue = Dialogue.new()
	add_child(dialogue)
	_build_map_button()
	_build_room_label()
	map_view = MapView.new()
	add_child(map_view)
	map_view.closed.connect(_update_buttons)
	pages = StoryPages.new()
	add_child(pages)
	menus = Menus.new()
	add_child(menus)
	menus.closed.connect(_update_buttons)
	GameState.focus_changed.connect(func(_t): _update_buttons())
	GameState.message_requested.connect(_on_message)
	GameState.item_added.connect(_on_item_added)
	GameState.inventory_changed.connect(_refresh_inventory)
	GameState.narration_requested.connect(_on_narration)
	GameState.objective_changed.connect(_on_objective)
	GameState.lockpick_requested.connect(_on_lockpick)
	GameState.character_card_requested.connect(_on_card)
	GameState.dialogue_requested.connect(_on_dialogue)
	GameState.story_pages_requested.connect(_on_pages)
	GameState.room_entered.connect(_on_room_entered)
	GameState.cinematic_changed.connect(_on_cinematic)
	_build_letterbox()

# ================= Tiện ích dựng giao diện =================
func _panel_style(alpha := 0.9, margin := 26) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.03, 0.045, alpha)
	sb.border_color = Color(ACCENT, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = 14
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 12
	return sb

func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# Neo control vào một góc màn hình (anchor 0..1) rồi lệch đi `off` pixel
func _place(c: Control, anchor: Vector2, off: Vector2, sz := Vector2.ZERO) -> void:
	if sz == Vector2.ZERO:
		sz = c.custom_minimum_size
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = off.x
	c.offset_top = off.y
	c.offset_right = off.x + sz.x
	c.offset_bottom = off.y + sz.y

func _ignore_all(n: Node) -> void:
	if n is Control:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for ch in n.get_children():
		_ignore_all(ch)

# ================= Dựng giao diện =================
func _build_objective() -> void:
	obj_marker = ObjectiveMarker.new()
	obj_marker.visible = false          # không chỉ đường: người chơi tự tìm (chỉ còn dòng nhiệm vụ)
	add_child(obj_marker)
	obj_box = HBoxContainer.new()
	obj_box.alignment = BoxContainer.ALIGNMENT_END
	obj_box.add_theme_constant_override("separation", 8)
	add_child(obj_box)
	_place(obj_box, Vector2(1, 0), Vector2(-420, 112), Vector2(380, 30))
	var dot := Control.new()
	dot.custom_minimum_size = Vector2(14, 14)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.draw.connect(func(): dot.draw_circle(Vector2(7, 7), 6.0, OBJ_DOT); dot.draw_arc(Vector2(7, 7), 6.0, 0, TAU, 20, Color(1, 1, 1, 0.5), 1.0, true))
	obj_box.add_child(dot)
	obj_label = _label(17, TEXT)
	obj_box.add_child(obj_label)
	_ignore_all(obj_box)
	obj_box.visible = false

func _build_action_button() -> void:
	action_btn = TouchButton.new()
	action_btn.radius = 48.0
	action_btn.font_size = 20
	add_child(action_btn)
	_place(action_btn, Vector2(1, 1), Vector2(-48 * 2 - 110, -48 * 2 - 90))
	action_btn.visible = false
	action_btn.pressed.connect(func(): GameState.interact_requested.emit())

func _build_bag_button() -> void:
	bag_btn = TouchButton.new()
	bag_btn.radius = 32.0
	bag_btn.font_size = 16
	bag_btn.text = "Túi đồ"
	bag_btn.icon = preload("res://assets/icons/ui/bag.png")
	bag_btn.caption = true
	add_child(bag_btn)
	_place(bag_btn, Vector2(1, 0), Vector2(-32 * 2 - 40, 30))
	bag_btn.pressed.connect(_open_inventory)

func _build_map_button() -> void:
	map_btn = TouchButton.new()
	map_btn.radius = 32.0
	map_btn.font_size = 16
	map_btn.text = "Bản đồ"
	map_btn.icon = preload("res://assets/icons/ui/map.png")
	map_btn.caption = true
	add_child(map_btn)
	_place(map_btn, Vector2(1, 0), Vector2(-32 * 4 - 56, 30))
	map_btn.pressed.connect(_open_map)
	sound_btn = TouchButton.new()
	sound_btn.radius = 24.0
	sound_btn.font_size = 13
	sound_btn.text = ""
	sound_btn.icon = preload("res://assets/icons/ui/sound_on.png")
	add_child(sound_btn)
	_place(sound_btn, Vector2(1, 0), Vector2(-32 * 7 - 56, 30))
	pause_btn = TouchButton.new()
	pause_btn.radius = 24.0
	pause_btn.text = ""
	pause_btn.icon = preload("res://assets/icons/ui/pause.png")
	add_child(pause_btn)
	_place(pause_btn, Vector2(1, 0), Vector2(-32 * 7 - 56 - 60, 30))
	pause_btn.pressed.connect(open_pause)
	sound_btn.pressed.connect(func():
		GameState.set_muted(not GameState.muted)
		sound_btn.icon = preload("res://assets/icons/ui/sound_off.png") if GameState.muted else preload("res://assets/icons/ui/sound_on.png"))

var _bars: Array[ColorRect] = []

func _build_letterbox() -> void:
	for top in [true, false]:
		var r := ColorRect.new()
		r.color = Color(0, 0, 0)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.anchor_right = 1.0
		if top:
			r.anchor_bottom = 0.0
		else:
			r.anchor_top = 1.0
			r.anchor_bottom = 1.0
		add_child(r)
		_bars.append(r)
	_set_bars(0.0)

func _set_bars(k: float) -> void:
	var h := get_viewport().get_visible_rect().size.y * 0.12 * k
	_bars[0].offset_top = 0
	_bars[0].offset_bottom = h
	_bars[1].offset_top = -h
	_bars[1].offset_bottom = 0

func _on_cinematic(on: bool) -> void:
	# khung phim đen trượt vào/ra, ẩn nút bấm + cần điều khiển trong lúc chiếu
	create_tween().tween_method(_set_bars, 0.0 if on else 1.0, 1.0 if on else 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	for n in ["Joystick"]:
		var c := get_node_or_null(n)
		if c:
			c.visible = not on
	_update_buttons()

func _build_room_label() -> void:
	room_label = _label(30, TEXT)
	room_label.add_theme_font_override("font", preload("res://assets/fonts/CrimsonPro.ttf"))
	room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(room_label)
	room_label.anchor_left = 0.25
	room_label.anchor_right = 0.75
	room_label.offset_top = 70
	room_label.offset_bottom = 120
	room_label.modulate.a = 0.0

func _on_room_entered(r: Dictionary) -> void:
	room_label.text = "— %s —" % r.get("name", "")
	var tw := create_tween()
	tw.tween_property(room_label, "modulate:a", 1.0, 0.6)
	tw.tween_interval(2.0)
	tw.tween_property(room_label, "modulate:a", 0.0, 1.0)

func _open_map() -> void:
	map_view.open()
	_update_buttons()

func _on_pages(p: Array, on_done: Callable) -> void:
	pages.open(p)
	_update_buttons()
	await pages.finished
	_update_buttons()
	if on_done.is_valid():
		on_done.call()

func _build_pickup_popup() -> void:
	pickup_panel = PanelContainer.new()
	pickup_panel.add_theme_stylebox_override("panel", _panel_style(0.85, 18))
	add_child(pickup_panel)
	_place(pickup_panel, Vector2(0.5, 0), Vector2(-170, 64), Vector2(340, 84))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	pickup_panel.add_child(h)
	pickup_icon = TextureRect.new()
	pickup_icon.custom_minimum_size = Vector2(60, 60)
	pickup_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pickup_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(pickup_icon)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var small := _label(14, Color(TEXT, 0.7))
	small.text = "Đã nhặt được"
	v.add_child(small)
	pickup_name = _label(20, ACCENT)
	v.add_child(pickup_name)
	_ignore_all(pickup_panel)
	pickup_panel.modulate.a = 0.0

func _build_narration() -> void:
	narr_label = RichTextLabel.new()
	narr_label.bbcode_enabled = true
	narr_label.fit_content = true
	narr_label.scroll_active = false
	narr_label.add_theme_font_size_override("normal_font_size", 22)
	narr_label.add_theme_font_override("normal_font", preload("res://assets/fonts/CrimsonPro.ttf"))
	narr_label.add_theme_font_override("bold_font", preload("res://assets/fonts/CrimsonPro.ttf"))
	narr_label.add_theme_font_override("italics_font", preload("res://assets/fonts/CrimsonPro.ttf"))
	narr_label.add_theme_color_override("default_color", TEXT)
	narr_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	narr_label.add_theme_constant_override("shadow_offset_x", 1)
	narr_label.add_theme_constant_override("shadow_offset_y", 2)
	narr_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(narr_label)
	narr_label.anchor_left = 0.18
	narr_label.anchor_right = 0.82
	narr_label.anchor_top = 1.0
	narr_label.anchor_bottom = 1.0
	narr_label.offset_top = -78
	narr_label.offset_bottom = -30
	narr_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	narr_label.modulate.a = 0.0

func _build_message_box() -> void:
	msg_panel = PanelContainer.new()
	msg_panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(msg_panel)
	msg_panel.anchor_left = 0.14
	msg_panel.anchor_right = 0.86
	msg_panel.anchor_top = 1.0
	msg_panel.anchor_bottom = 1.0
	msg_panel.offset_top = -170
	msg_panel.offset_bottom = -28
	msg_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	msg_panel.add_child(box)
	msg_title = _label(21, ACCENT)
	box.add_child(msg_title)
	msg_text = _label(19, TEXT)
	msg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(msg_text)
	msg_hint = _label(14, Color(TEXT, 0.5))
	msg_hint.text = "Chạm để tiếp tục"
	msg_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(msg_hint)
	_ignore_all(msg_panel)
	msg_panel.visible = false

func _build_inventory() -> void:
	inv_panel = PanelContainer.new()
	inv_panel.add_theme_stylebox_override("panel", _panel_style(0.95))
	add_child(inv_panel)
	inv_panel.anchor_left = 0.12
	inv_panel.anchor_right = 0.88
	inv_panel.anchor_top = 0.12
	inv_panel.anchor_bottom = 0.88
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	inv_panel.add_child(outer)
	var title := _label(24, ACCENT)
	title.text = "Túi đồ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(title)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 24)
	outer.add_child(row)
	inv_grid = GridContainer.new()
	inv_grid.columns = 4
	inv_grid.add_theme_constant_override("h_separation", 10)
	inv_grid.add_theme_constant_override("v_separation", 10)
	inv_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(inv_grid)
	var detail := VBoxContainer.new()
	detail.custom_minimum_size = Vector2(300, 0)
	detail.add_theme_constant_override("separation", 8)
	row.add_child(detail)
	inv_detail_icon = TextureRect.new()
	inv_detail_icon.custom_minimum_size = Vector2(0, 120)
	inv_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	inv_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	detail.add_child(inv_detail_icon)
	inv_detail_name = _label(21, ACCENT)
	inv_detail_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_child(inv_detail_name)
	inv_detail_desc = _label(16, Color(TEXT, 0.85))
	inv_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(inv_detail_desc)
	var hint := _label(14, Color(TEXT, 0.5))
	hint.text = "Chạm vào món đồ để xem  •  chạm ra ngoài để đóng"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	outer.add_child(hint)
	_ignore_all(inv_panel)
	inv_panel.visible = false
	_refresh_inventory()

func _make_slot(it: Dictionary) -> Control:
	var slot := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.04)
	sb.border_color = Color(ACCENT, 0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(6)
	slot.add_theme_stylebox_override("panel", sb)
	slot.custom_minimum_size = Vector2(96, 112)
	var v := VBoxContainer.new()
	slot.add_child(v)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(72, 72)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if it.icon != "":
		icon.texture = load(it.icon)
	v.add_child(icon)
	var n := _label(13, TEXT)
	n.text = it.name
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(84, 0)
	v.add_child(n)
	_ignore_all(slot)
	return slot

# ================= Cập nhật trạng thái =================
func _update_buttons() -> void:
	var blocking := (menus != null and menus.visible) or msg_panel.visible or inv_panel.visible or lockpick.visible or card.visible or dialogue.visible or pages.visible or map_view.visible or GameState.cinematic
	GameState.ui_blocking = blocking
	var focus_ok := false
	var p := get_tree().get_first_node_in_group("player")
	if p:
		var f = p.get("_focus")
		if f != null and is_instance_valid(f):
			focus_ok = true
			action_btn.text = f.prompt
	action_btn.visible = focus_ok and not blocking
	bag_btn.visible = not blocking
	map_btn.visible = map_enabled and not blocking
	sound_btn.visible = not blocking
	if pause_btn:
		pause_btn.visible = not blocking and not menus.visible
	obj_box.visible = GameState.objective_text != "" and not blocking

func _process(delta: float) -> void:
	# phụ đề người dẫn chuyện tự chạy theo thời gian
	if _narr_time > 0.0:
		_narr_time -= delta
		if _narr_time <= 0.0:
			_next_narration()

# ---------- Popup nhặt đồ ----------
func _on_item_added(it: Dictionary) -> void:
	_pickup_queue.append(it)
	if not _pickup_busy:
		_show_next_pickup()

func _show_next_pickup() -> void:
	if _pickup_queue.is_empty():
		_pickup_busy = false
		return
	_pickup_busy = true
	var it: Dictionary = _pickup_queue.pop_front()
	pickup_name.text = it.name
	pickup_icon.texture = load(it.icon) if it.icon != "" else null
	pickup_panel.pivot_offset = pickup_panel.size * 0.5
	pickup_panel.scale = Vector2(0.85, 0.85)
	var tw := create_tween()
	tw.tween_property(pickup_panel, "modulate:a", 1.0, 0.2)
	tw.parallel().tween_property(pickup_panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.8)
	tw.tween_property(pickup_panel, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_show_next_pickup)

# ---------- Người dẫn chuyện ----------
func _on_narration(lines: Array) -> void:
	_narr_queue.append_array(lines)
	if _narr_time <= 0.0:
		_next_narration()

func _next_narration() -> void:
	if _narr_queue.is_empty():
		var tw := create_tween()
		tw.tween_property(narr_label, "modulate:a", 0.0, 0.4)
		return
	var l: Array = _narr_queue.pop_front()
	var speaker: String = l[0]
	var text: String = l[1]
	if speaker == "" or speaker == "Người kể chuyện":
		narr_label.text = "[center][i][color=#e6dccb]%s[/color][/i][/center]" % text
	else:
		narr_label.text = "[center][color=#ffd18c]%s:[/color] %s[/center]" % [speaker, text]
	narr_label.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(narr_label, "modulate:a", 1.0, 0.3)
	var vlen := GameState.play_voice(text)
	if vlen <= 0.0:
		GameState.babble_line(speaker, text)
	_narr_time = maxf(1.6 + text.length() / 16.0, vlen + 0.4)

# ---------- Nhiệm vụ ----------
func _on_objective(text: String, target: Node3D) -> void:
	obj_label.text = text
	obj_marker.target = target
	_update_buttons()
	if text != "":
		obj_box.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(obj_box, "modulate:a", 1.0, 0.6)

# ---------- Khung thoại ----------
func _on_message(title: String, text: String) -> void:
	_msg_queue.append([title, text])
	if not msg_panel.visible:
		_show_next_message()

func _show_next_message() -> void:
	if _msg_queue.is_empty():
		msg_panel.visible = false
		_update_buttons()
		return
	var m: Array = _msg_queue.pop_front()
	msg_title.text = m[0]
	msg_title.visible = m[0] != ""
	msg_text.text = m[1]
	msg_text.visible_ratio = 0.0
	msg_hint.modulate.a = 0.0
	msg_panel.visible = true
	msg_panel.modulate.a = 0.0
	_update_buttons()
	if _typing:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(msg_panel, "modulate:a", 1.0, 0.15)
	_typing.tween_property(msg_text, "visible_ratio", 1.0, maxf(m[1].length() / TYPE_SPEED, 0.2))
	_typing.tween_property(msg_hint, "modulate:a", 1.0, 0.3)

func _advance_message() -> void:
	if msg_text.visible_ratio < 1.0:
		if _typing:
			_typing.kill()
		msg_panel.modulate.a = 1.0
		msg_text.visible_ratio = 1.0
		msg_hint.modulate.a = 1.0
	else:
		_show_next_message()

# ---------- Túi đồ ----------
func _open_inventory() -> void:
	_refresh_inventory()
	inv_panel.visible = true
	_update_buttons()

func _close_inventory() -> void:
	inv_panel.visible = false
	_update_buttons()

func _refresh_inventory() -> void:
	for c in inv_grid.get_children():
		c.queue_free()
	_slots.clear()
	for it in GameState.items:
		var s := _make_slot(it)
		inv_grid.add_child(s)
		_slots.append([s, it])
	if GameState.items.is_empty():
		_show_detail({"name": "Chưa có gì", "desc": "Hãy tìm quanh biệt thự.", "icon": ""})
	else:
		_show_detail(GameState.items[GameState.items.size() - 1])

func _show_detail(it: Dictionary) -> void:
	inv_detail_icon.texture = load(it.icon) if it.get("icon", "") != "" else null
	inv_detail_name.text = it.name
	inv_detail_desc.text = it.desc

# ---------- Mini-game & thẻ nhân vật ----------
func _on_lockpick(pins: int, on_done: Callable) -> void:
	lockpick.open(pins)
	_update_buttons()
	var success: bool = await lockpick.finished
	_update_buttons()
	if on_done.is_valid():
		on_done.call(success)

func _on_card(data: Dictionary, on_done: Callable) -> void:
	card.open(data)
	_update_buttons()
	await card.closed
	_update_buttons()
	if on_done.is_valid():
		on_done.call()

func _on_dialogue(tree: Dictionary, on_done: Callable, on_line: Callable) -> void:
	if on_line.is_valid():
		dialogue.line_shown.connect(on_line)
	dialogue.open(tree)
	_update_buttons()
	await dialogue.finished
	if on_line.is_valid() and dialogue.line_shown.is_connected(on_line):
		dialogue.line_shown.disconnect(on_line)
	_update_buttons()
	if on_done.is_valid():
		on_done.call()

# ================= Chạm / phím =================
func open_pause() -> void:
	if menus.visible:
		return
	menus.open_pause(GameState.objective_text if GameState.objective_text != "" else "Đi dạo quanh thị trấn.")
	_update_buttons()

func _input(event: InputEvent) -> void:
	if menus.visible:
		return
	if lockpick.visible or card.visible or dialogue.visible or pages.visible or map_view.visible:
		return     # hai lớp phủ này tự xử lý chạm
	var tap: bool = event is InputEventScreenTouch and event.pressed
	var key: bool = event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	if msg_panel.visible:
		if tap or key:
			_advance_message()
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch or event is InputEventScreenDrag:
			get_viewport().set_input_as_handled()
	elif inv_panel.visible:
		if tap:
			var hit := false
			for s in _slots:
				if (s[0] as Control).get_global_rect().has_point(event.position):
					_show_detail(s[1])
					hit = true
			if not hit and not inv_panel.get_global_rect().has_point(event.position):
				_close_inventory()
			get_viewport().set_input_as_handled()
		elif key or event.is_action_pressed("inventory") or event.is_action_pressed("ui_cancel"):
			_close_inventory()
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch or event is InputEventScreenDrag:
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and not GameState.cinematic:
		open_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory"):
		_open_inventory()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map"):
		_open_map()
		get_viewport().set_input_as_handled()
