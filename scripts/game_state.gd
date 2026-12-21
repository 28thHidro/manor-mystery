extends Node
## Trạng thái toàn game (autoload "GameState"): túi đồ, cờ cốt truyện,
## và tín hiệu để thế giới 3D nói chuyện với giao diện (HUD).

signal inventory_changed
signal focus_changed(target)            # vật đang đứng gần nhất (null nếu không có)
signal message_requested(title: String, text: String)
signal toast_requested(text: String)
signal interact_requested               # HUD bấm nút tương tác
signal blocking_changed(blocking: bool)

var items: Array[Dictionary] = []
var flags := {}
var ui_blocking := false:               # đang đọc thoại / mở túi đồ thì nhân vật đứng yên
	set(value):
		if ui_blocking != value:
			ui_blocking = value
			blocking_changed.emit(value)

func _ready() -> void:
	_add_key_action("interact", KEY_E)
	_add_key_action("inventory", KEY_I)

func _add_key_action(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)

# ---------- Túi đồ ----------
func add_item(id: String, item_name: String, desc: String) -> void:
	if has_item(id):
		return
	items.append({"id": id, "name": item_name, "desc": desc})
	inventory_changed.emit()
	toast_requested.emit("Đã nhặt: " + item_name)

func has_item(id: String) -> bool:
	for it in items:
		if it.id == id:
			return true
	return false

func remove_item(id: String) -> void:
	for i in range(items.size() - 1, -1, -1):
		if items[i].id == id:
			items.remove_at(i)
	inventory_changed.emit()

# ---------- Cờ cốt truyện ----------
func set_flag(flag: String, value: Variant = true) -> void:
	flags[flag] = value

func get_flag(flag: String, default: Variant = false) -> Variant:
	return flags.get(flag, default)

# ---------- Giao diện ----------
func show_message(title: String, text: String) -> void:
	message_requested.emit(title, text)
