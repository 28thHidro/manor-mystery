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
## Cửa thường không khoá: bấm là mở luôn (không cảnh cắt), bấm lần nữa thì đóng
@export var plain := false
@export_multiline var no_tool_text := ""

@onready var panel: CSGBox3D = $Panel

var is_open := false

func _ready() -> void:
	if prompt == "Xem":
		prompt = "Mở"
	super._ready()

func interact(_player: Node) -> void:
	if plain:
		_toggle_plain()
		return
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
	# cánh cửa luôn mở ra phía xa Leon (đẩy vào trong phòng)
	var nrm := global_transform.basis.z
	var center := global_position + global_transform.basis.x * (panel.size.x * 0.5) + Vector3(0, 1.2, 0)
	var player_side := 1.0
	if pl:
		player_side = signf(nrm.dot(pl.global_position - center))
		if player_side == 0.0:
			player_side = 1.0
	_swing_angle = absf(open_angle) * player_side
	# máy quay đứng cùng phía với Leon, chếch về phía mép mở của cánh cửa
	var view := nrm * player_side
	await GameState.play_door(self, _swing, center, view, global_transform.basis.x, required_item != "" and lockpick_tool == "")
	if consume_item:
		GameState.remove_item(required_item)
	if unlock_text != "":
		GameState.show_message(door_title, unlock_text)
	if open_flag != "":
		GameState.set_flag(open_flag, true)

var _swing_angle := 100.0
var _plain_open := false

func _toggle_plain() -> void:
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if not _plain_open:
		var nrm := global_transform.basis.z
		var center := global_position + global_transform.basis.x * (panel.size.x * 0.5)
		var side := 1.0
		if pl:
			side = signf(nrm.dot(pl.global_position - center))
			if side == 0.0:
				side = 1.0
		_swing_angle = absf(open_angle) * side
	var target := rotation_degrees.y + (_swing_angle if not _plain_open else -_swing_angle)
	_plain_open = not _plain_open
	prompt = "Đóng cửa" if _plain_open else "Mở cửa"
	panel.use_collision = not _plain_open
	GameState.sfx("door_open" if _plain_open else "door_close", -8.0)
	var tw := create_tween()
	tw.tween_property(self, "rotation_degrees:y", target, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _swing() -> void:
	var tw := create_tween()
	tw.tween_property(self, "rotation_degrees:y", rotation_degrees.y + _swing_angle, 1.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
