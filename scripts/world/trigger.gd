class_name Trigger
extends Interactable
## Vật tương tác mà cốt truyện tự xử lý (cổng, cửa chính...): bấm thì phát tín hiệu.

signal triggered(player: Node)

func interact(player: Node) -> void:
	triggered.emit(player)
