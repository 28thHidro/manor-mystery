extends Interactable
## Đồ vật nhặt được: bấm thì vào túi đồ rồi biến mất khỏi thế giới.
## Tên, mô tả, icon lấy từ ItemDB (scripts/data/items.gd).

@export var item_id := "item"
@export_multiline var pickup_text := ""         # để trống thì chỉ hiện popup nhặt đồ
@export var after_narration: PackedStringArray  # "Người nói|Câu nói"

func _ready() -> void:
	if prompt == "Xem":
		prompt = "Nhặt"
	super._ready()

func interact(_player: Node) -> void:
	GameState.add_item(item_id)
	if pickup_text != "":
		GameState.show_message(ItemDB.get_item(item_id).name, pickup_text)
	if after_narration.size() > 0:
		GameState.narrate(after_narration)
	queue_free()
