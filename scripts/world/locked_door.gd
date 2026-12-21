extends Interactable
## Cửa có khoá. Đặt node này ở BẢN LỀ; cánh cửa là con tên "Panel" (CSGBox3D).

@export var required_item := ""           # để trống = cửa không khoá
@export var consume_item := false         # mở xong thì mất chìa
@export var open_angle := 100.0
@export var door_title := "Cánh cửa"
@export_multiline var locked_text := "Cửa khoá chặt."
@export_multiline var unlock_text := ""
@export var open_flag := ""                    # cờ bật lên khi cửa mở

@onready var panel: CSGBox3D = $Panel

var is_open := false

func _ready() -> void:
	if prompt == "Xem":
		prompt = "Mở"
	super._ready()

func interact(_player: Node) -> void:
	if is_open:
		return
	if required_item != "" and not GameState.has_item(required_item):
		GameState.show_message(door_title, locked_text)
		return
	is_open = true
	enabled = false
	if consume_item:
		GameState.remove_item(required_item)
	if unlock_text != "":
		GameState.show_message(door_title, unlock_text)
	panel.use_collision = false
	if open_flag != "":
		GameState.set_flag(open_flag, true)
	var tw := create_tween()
	tw.tween_property(self, "rotation_degrees:y", rotation_degrees.y + open_angle, 1.4) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
