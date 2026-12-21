extends CanvasLayer
## Giao diện trong game: nút tương tác, túi đồ, khung thoại, thông báo nhỏ.
## Toàn bộ được dựng bằng code để dễ chỉnh và không phụ thuộc kéo thả.

const TouchButton := preload("res://scripts/ui/touch_button.gd")

const ACCENT := Color(1.0, 0.82, 0.55)
const TEXT := Color(0.94, 0.9, 0.84)
const TYPE_SPEED := 45.0      # ký tự mỗi giây

var action_btn: Control
var bag_btn: Control
var toast: Label

var msg_panel: PanelContainer
var msg_title: Label
var msg_text: Label
var msg_hint: Label
var _msg_queue: Array = []
var _typing: Tween

var inv_panel: PanelContainer
var inv_list: VBoxContainer

func _ready() -> void:
	_build_action_button()
	_build_bag_button()
	_build_toast()
	_build_message_box()
	_build_inventory()
	GameState.focus_changed.connect(_on_focus_changed)
	GameState.message_requested.connect(_on_message)
	GameState.toast_requested.connect(_on_toast)
	GameState.inventory_changed.connect(_refresh_inventory)

# ================= Dựng giao diện =================
func _panel_style(alpha := 0.9) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.03, 0.045, alpha)
	sb.border_color = Color(ACCENT, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 16
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 12
	return sb

# Neo control vào một góc màn hình (anchor 0..1) rồi lệch đi `off` pixel
func _place(c: Control, anchor: Vector2, off: Vector2) -> void:
	var sz := c.custom_minimum_size
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = off.x
	c.offset_top = off.y
	c.offset_right = off.x + sz.x
	c.offset_bottom = off.y + sz.y

func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _build_action_button() -> void:
	action_btn = TouchButton.new()
	action_btn.radius = 48.0
	action_btn.font_size = 22
	add_child(action_btn)
	_place(action_btn, Vector2(1, 1), Vector2(-48 * 2 - 110, -48 * 2 - 90))
	action_btn.visible = false
	action_btn.pressed.connect(func(): GameState.interact_requested.emit())

func _build_bag_button() -> void:
	bag_btn = TouchButton.new()
	bag_btn.radius = 32.0
	bag_btn.font_size = 16
	bag_btn.text = "Túi đồ"
	add_child(bag_btn)
	_place(bag_btn, Vector2(1, 0), Vector2(-32 * 2 - 40, 30))
	bag_btn.pressed.connect(_open_inventory)

func _build_toast() -> void:
	toast = _label(20, ACCENT)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(toast)
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.offset_left = -300
	toast.offset_right = 300
	toast.offset_top = 70
	toast.modulate.a = 0.0

func _build_message_box() -> void:
	msg_panel = PanelContainer.new()
	msg_panel.add_theme_stylebox_override("panel", _panel_style())
	msg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(msg_panel)
	msg_panel.anchor_left = 0.14
	msg_panel.anchor_right = 0.86
	msg_panel.anchor_top = 1.0
	msg_panel.anchor_bottom = 1.0
	msg_panel.offset_top = -170
	msg_panel.offset_bottom = -28
	msg_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN   # chữ dài thì khung cao dần lên trên
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	msg_panel.visible = false

func _build_inventory() -> void:
	inv_panel = PanelContainer.new()
	inv_panel.add_theme_stylebox_override("panel", _panel_style(0.94))
	inv_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(inv_panel)
	inv_panel.anchor_left = 0.2
	inv_panel.anchor_right = 0.8
	inv_panel.anchor_top = 0.14
	inv_panel.anchor_bottom = 0.86
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inv_panel.add_child(box)
	var title := _label(24, ACCENT)
	title.text = "Túi đồ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	inv_list = VBoxContainer.new()
	inv_list.add_theme_constant_override("separation", 14)
	inv_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inv_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(inv_list)
	var hint := _label(14, Color(TEXT, 0.5))
	hint.text = "Chạm để đóng"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(hint)
	inv_panel.visible = false
	_refresh_inventory()

# ================= Xử lý =================
func _on_focus_changed(target) -> void:
	if target != null and is_instance_valid(target):
		action_btn.text = target.prompt
	_update_buttons()

func _update_buttons() -> void:
	var blocking := msg_panel.visible or inv_panel.visible
	GameState.ui_blocking = blocking
	var focus_ok := false
	var p := get_tree().get_first_node_in_group("player")
	if p and p.get("_focus") != null and is_instance_valid(p.get("_focus")):
		focus_ok = true
	action_btn.visible = focus_ok and not blocking
	bag_btn.visible = not blocking

func _on_toast(text: String) -> void:
	toast.text = text
	var tw := create_tween()
	tw.tween_property(toast, "modulate:a", 1.0, 0.25)
	tw.tween_interval(1.6)
	tw.tween_property(toast, "modulate:a", 0.0, 0.6)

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

func _open_inventory() -> void:
	_refresh_inventory()
	inv_panel.visible = true
	_update_buttons()

func _close_inventory() -> void:
	inv_panel.visible = false
	_update_buttons()

func _refresh_inventory() -> void:
	for c in inv_list.get_children():
		c.queue_free()
	if GameState.items.is_empty():
		var empty := _label(18, Color(TEXT, 0.6))
		empty.text = "Chưa có gì."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inv_list.add_child(empty)
		return
	for it in GameState.items:
		var n := _label(20, ACCENT)
		n.text = "• " + it.name
		inv_list.add_child(n)
		if it.desc != "":
			var d := _label(16, Color(TEXT, 0.8))
			d.text = it.desc
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			inv_list.add_child(d)

func _input(event: InputEvent) -> void:
	var tap: bool = event is InputEventScreenTouch and event.pressed
	var key: bool = event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	if msg_panel.visible:
		if tap or key:
			_advance_message()
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch or event is InputEventScreenDrag:
			get_viewport().set_input_as_handled()
	elif inv_panel.visible:
		if tap or key or event.is_action_pressed("inventory"):
			_close_inventory()
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch or event is InputEventScreenDrag:
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory"):
		_open_inventory()
		get_viewport().set_input_as_handled()
