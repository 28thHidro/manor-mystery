extends Interactable
## Đồ vật nhặt được: bấm thì vào túi đồ rồi biến mất khỏi thế giới.

@export var item_id := "item"
@export var item_name := "Đồ vật"
@export_multiline var item_desc := ""
@export_multiline var pickup_text := ""   # để trống thì chỉ hiện thông báo nhỏ

func _ready() -> void:
	if prompt == "Xem":
		prompt = "Nhặt"
	super._ready()

func interact(_player: Node) -> void:
	GameState.add_item(item_id, item_name, item_desc)
	if pickup_text != "":
		GameState.show_message(item_name, pickup_text)
	queue_free()
