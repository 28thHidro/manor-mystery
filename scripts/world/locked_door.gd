extends Interactable
## Cửa có khoá. Đặt node này ở BẢN LỀ; cánh cửa là con tên "Panel" (CSGBox3D).

@export var required_item := ""           # để trống = cửa không khoá
@export var consume_item := false         # mở xong thì mất chìa
@export var open_angle := 100.0
@export var door_title := "Cánh cửa"
@export_multiline var locked_text := "Cửa khoá chặt."
@export_multiline var unlock_text := ""
@export var open_flag := ""                    # cờ bật lên khi cửa mở
## Cửa phá khoá: điền tên dụng cụ (vd "hairpin") thì phải chơi mini-game phá khoá
@export var lockpick_tool := ""
@export var lockpick_pins := 3
@export_multiline var no_tool_text := ""

@onready var panel: CSGBox3D = $Panel

var is_open := false

func _ready() -> void:
	if prompt == "Xem":
		prompt = "Mở"
	super._ready()

func interact(_player: Node) -> void:
	if is_open:
		return
	if lockpick_tool != "":
		if not GameState.has_item(lockpick_tool):
			GameState.show_message(door_title, no_tool_text if no_tool_text != "" else locked_text)
			return
		GameState.start_lockpick(lockpick_pins, _on_lockpick)
		return
	if required_item != "" and not GameState.has_item(required_item):
		GameState.show_message(door_title, locked_text)
		return
	open_door()

func _on_lockpick(ok: bool) -> void:
	if ok:
		open_door()
	else:
		GameState.narrate(["Leon|Không được... phải thử lại thôi."])

func open_door() -> void:
	if is_open:
		return
	is_open = true
	enabled = false
	panel.use_collision = false
	# cảnh cắt: camera nhìn cánh cửa từ phía Leon đứng → tra chìa / gạt chốt → cửa mở
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var view := (pl.global_position - focus_position()) if pl else global_transform.basis.z
	await GameState.play_unlock(self, _swing, "", required_item != "" and lockpick_tool == "", focus_position(), view, true)
	if consume_item:
		GameState.remove_item(required_item)
	if unlock_text != "":
		GameState.show_message(door_title, unlock_text)
	if open_flag != "":
		GameState.set_flag(open_flag, true)

func _swing() -> void:
	var tw := create_tween()
	tw.tween_property(self, "rotation_degrees:y", rotation_degrees.y + open_angle, 1.4) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
