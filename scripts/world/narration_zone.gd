extends Area3D
## Vùng kể chuyện: nhân vật bước vào thì người dẫn chuyện / nhân vật nói vài câu.
## Cần một CollisionShape3D con để xác định vùng.

@export var lines: PackedStringArray            # "Người nói|Câu nói"
@export var once := true
@export var required_flag := ""                 # chỉ kích hoạt khi cờ này đã bật
@export var set_flag_on_enter := ""

var _done := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if _done or not body.is_in_group("player"):
		return
	if required_flag != "" and not GameState.get_flag(required_flag):
		return
	_done = once
	if lines.size() > 0:
		GameState.narrate(lines)
	if set_flag_on_enter != "":
		GameState.set_flag(set_flag_on_enter, true)
