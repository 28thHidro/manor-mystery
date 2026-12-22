extends Interactable
## Tủ / ngăn kéo có khoá nhỏ: cần dụng cụ (vd kẹp tóc), chơi mini-game phá khoá,
## mở được thì nhận đồ bên trong. Cánh tủ là node con tên "Lid" (đặt ở bản lề).

@export var tool_item := "hairpin"
@export var pins := 3                           # số chốt phải gạt trong mini-game
@export var reward_item := ""
@export var title := "Chiếc tủ"
@export_multiline var no_tool_text := "Ổ khoá nhỏ xíu. Cần một thứ gì đó thật mảnh để mở."
@export_multiline var opened_text := ""
@export var open_flag := ""
@export var after_narration: PackedStringArray
@export var lid_open_angle := -110.0

@onready var lid := get_node_or_null("Lid") as Node3D

var is_open := false

func _ready() -> void:
	if prompt == "Xem":
		prompt = "Phá khoá"
	super._ready()

func interact(_player: Node) -> void:
	if is_open:
		return
	if tool_item != "" and not GameState.has_item(tool_item):
		GameState.show_message(title, no_tool_text)
		return
	GameState.start_lockpick(pins, _on_lockpick_done)

func _open_lid() -> void:
	if lid:
		var tw := create_tween()
		tw.tween_property(lid, "rotation_degrees:y", lid.rotation_degrees.y + lid_open_angle, 0.9) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_lockpick_done(success: bool) -> void:
	if not success:
		GameState.narrate(["Leon|Không được... phải thử lại thôi."])
		return
	is_open = true
	enabled = false
	# cảnh cắt: cận ổ khoá → "cạch" → mở cánh tủ → món đồ bay lên
	# máy quay đứng phía đối diện bản lề để cánh tủ mở ra không che khung hình
	var b := global_transform.basis
	await GameState.play_unlock(self, _open_lid, reward_item, false, focus_position(), b.z + b.x * 0.75, false, 0.0)
	if opened_text != "":
		GameState.show_message(title, opened_text)
	if reward_item != "":
		GameState.add_item(reward_item)
	if after_narration.size() > 0:
		GameState.narrate(after_narration)
	if open_flag != "":
		GameState.set_flag(open_flag, true)
