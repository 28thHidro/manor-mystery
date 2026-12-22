extends Node
## Trạng thái toàn game (autoload "GameState"): túi đồ, cờ cốt truyện,
## và tín hiệu để thế giới 3D nói chuyện với giao diện (HUD).

signal inventory_changed
signal focus_changed(target)            # vật đang đứng gần nhất (null nếu không có)
signal message_requested(title: String, text: String)
signal toast_requested(text: String)
signal interact_requested               # HUD bấm nút tương tác
signal blocking_changed(blocking: bool)
signal chase_mode_changed(on: bool)
signal item_added(item: Dictionary)
signal flag_changed(flag: String, value: Variant)
signal narration_requested(lines: Array)          # [[người nói, câu], ...]
signal objective_changed(text: String, target: Node3D)
signal lockpick_requested(pins: int, on_done: Callable)
signal character_card_requested(card: Dictionary, on_done: Callable)
signal story_pages_requested(pages: Array, on_done: Callable)
signal room_entered(room: Dictionary)
signal dialogue_requested(tree: Dictionary, on_done: Callable, on_line: Callable)

var items: Array[Dictionary] = []
## Phòng đã đến (để bản đồ hiện tên phòng): id → true
var visited_rooms := {}
var current_room := ""
var flags := {}
var objective_text := ""
## Cảnh truy đuổi: bật thì nhân vật chạy, tắt thì chỉ đi bộ (khám phá, phá án)
var chase_mode := false:
	set(v):
		if chase_mode != v:
			chase_mode = v
			chase_mode_changed.emit(v)
var objective_target: Node3D = null
var ui_blocking := false:               # đang đọc thoại / mở túi đồ thì nhân vật đứng yên
	set(value):
		if ui_blocking != value:
			ui_blocking = value
			blocking_changed.emit(value)

func _ready() -> void:
	_add_key_action("interact", KEY_E)
	_add_key_action("inventory", KEY_I)
	_add_key_action("map", KEY_M)

func _add_key_action(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)

# ---------- Túi đồ ----------
func add_item(id: String) -> void:
	if has_item(id):
		return
	var it := ItemDB.get_item(id)
	items.append(it)
	inventory_changed.emit()
	item_added.emit(it)
	set_flag("got_" + id)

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
	if flags.get(flag) == value:
		return
	flags[flag] = value
	flag_changed.emit(flag, value)

func get_flag(flag: String, default: Variant = false) -> Variant:
	return flags.get(flag, default)

# ---------- Giao diện ----------
func show_message(title: String, text: String) -> void:
	message_requested.emit(title, text)

## Người dẫn chuyện / nhân vật tự nói. Mỗi dòng dạng "Người nói|Câu nói" hoặc chỉ "Câu nói".
func narrate(lines: Array) -> void:
	var parsed := []
	for l in lines:
		var parts := str(l).split("|", true, 1)
		if parts.size() == 2:
			parsed.append([parts[0], parts[1]])
		else:
			parsed.append(["", parts[0]])
	narration_requested.emit(parsed)

func set_objective(text: String, target: Node3D = null) -> void:
	objective_text = text
	objective_target = target
	objective_changed.emit(text, target)

func start_lockpick(pins: int, on_done: Callable) -> void:
	lockpick_requested.emit(pins, on_done)

func show_character_card(card: Dictionary, on_done: Callable = Callable()) -> void:
	character_card_requested.emit(card, on_done)

## Hội thoại có lựa chọn (xem scripts/ui/dialogue.gd để biết cách viết kịch bản).
## on_line(node) được gọi mỗi khi một câu hiện ra — dùng để NPC diễn animation.
func start_dialogue(tree: Dictionary, on_done: Callable = Callable(), on_line: Callable = Callable()) -> void:
	dialogue_requested.emit(tree, on_done, on_line)

## Trang truyện toàn màn hình (mở đầu / kết chương)
func show_story_pages(pages: Array, on_done: Callable = Callable()) -> void:
	story_pages_requested.emit(pages, on_done)

## Gọi mỗi khung hình từ Director: báo khi nhân vật bước sang phòng khác
func update_room(pos: Vector3) -> void:
	var r := ManorLayout.room_at(pos)
	var id: String = r.get("id", "")
	if id == "" or id == current_room:
		return
	current_room = id
	var first := not visited_rooms.has(id)
	visited_rooms[id] = true
	if first:
		room_entered.emit(r)
