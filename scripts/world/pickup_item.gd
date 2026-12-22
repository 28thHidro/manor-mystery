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

@export var reveal := false          # true = có cảnh cắt mở nắp (vd hộp trà) trước khi nhặt
@export var lid_path: NodePath

func _open_lid() -> void:
	var lid := get_node_or_null(lid_path) as Node3D
	if lid:
		lid.create_tween().tween_property(lid, "rotation_degrees:x", -105.0, 0.7).set_trans(Tween.TRANS_BACK)

func interact(_player: Node) -> void:
	if reveal:
		enabled = false
		await GameState.play_reveal(self, _open_lid, item_id, focus_position())
	else:
		GameState.sfx("item_get", -8.0)
	GameState.add_item(item_id)
	if pickup_text != "":
		GameState.show_message(ItemDB.get_item(item_id).name, pickup_text)
	if after_narration.size() > 0:
		GameState.narrate(after_narration)
	queue_free()
