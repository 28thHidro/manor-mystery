extends Interactable
## Thứ để đọc / quan sát: thư, ảnh, tranh... Bấm thì hiện khung chữ.

@export var title := "Mảnh giấy"
@export_multiline var text := ""
@export var flag_on_read := ""                  # cờ cốt truyện bật lên khi đã đọc
@export var give_item := ""                     # đọc xong thì cất vào túi (vd: lá thư)
@export var after_narration: PackedStringArray  # "Người nói|Câu nói"
@export var remove_after := false               # đọc xong thì biến mất khỏi thế giới

func interact(_player: Node) -> void:
	GameState.sfx("paper", -6.0)
	GameState.show_message(title, text)
	if give_item != "":
		GameState.add_item(give_item)
	if after_narration.size() > 0:
		GameState.narrate(after_narration)
	if flag_on_read != "":
		GameState.set_flag(flag_on_read, true)
	if remove_after:
		queue_free()
