extends Interactable
## Thứ để đọc / quan sát: thư, ảnh, tranh... Bấm thì hiện khung chữ.

@export var title := "Mảnh giấy"
@export_multiline var text := ""
@export var flag_on_read := ""            # cờ cốt truyện bật lên khi đã đọc

func interact(_player: Node) -> void:
	GameState.show_message(title, text)
	if flag_on_read != "":
		GameState.set_flag(flag_on_read, true)
