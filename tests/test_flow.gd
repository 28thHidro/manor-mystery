extends SceneTree
# Chạy: godot --headless --path . -s test_flow.gd
var step := 0
var room: Node
var player: Node
var hud: Node
var fails := 0

func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: fails += 1

func _initialize() -> void:
	Engine.max_fps = 60
	room = load("res://scenes/test_room.tscn").instantiate()
	root.add_child(room)
	player = room.get_node("Player")
	hud = room.get_node("HUD")

func goto(pos: Vector3) -> void:
	player.global_position = pos
	player.reset_physics_interpolation()

func close_messages() -> void:
	for i in 10:
		if hud.msg_panel.visible:
			hud._advance_message(); hud._advance_message()

func _process(_d: float) -> bool:
	step += 1
	match step:
		5:
			check(not hud.action_btn.visible, "no button far from objects")
			goto(Vector3(-2.4, 0.05, 6.0))
		12:
			check(hud.action_btn.visible and hud.action_btn.text == "Xem", "button 'Xem' near letter")
			player.try_interact()
		14:
			check(hud.msg_panel.visible and hud.msg_title.text == "Lá thư không ký tên", "letter message shown")
			check(gs().ui_blocking, "movement blocked while reading")
			check(gs().get_flag("read_letter"), "flag read_letter")
			close_messages()
		16:
			check(not gs().ui_blocking, "unblocked after closing")
			goto(Vector3(0, 0.05, -1.8))
		24:
			check(hud.action_btn.text == "Mở", "button 'Mở' near door")
			player.try_interact()
		26:
			check(hud.msg_panel.visible and "khoá chặt" in hud.msg_text.text, "door locked message")
			check(not room.get_node("Door").is_open, "door still closed")
			close_messages()
			goto(Vector3(3.6, 0.05, 2.0))
		34:
			check(hud.action_btn.text == "Nhặt", "button 'Nhặt' near key")
			player.try_interact()
		37:
			check(gs().has_item("key_brass"), "key in inventory")
			check(not is_instance_valid(room.get_node_or_null("Props/BrassKey")), "key removed from world")
			close_messages()
			hud._open_inventory()
		39:
			check(hud.inv_panel.visible and hud.inv_list.get_child_count() >= 2, "inventory lists key")
			hud._close_inventory()
			goto(Vector3(0, 0.05, -1.8))
		47:
			player.try_interact()
		49:
			check(room.get_node("Door").is_open, "door opened with key")
			close_messages()
		140:
			check(room.get_node("Door").rotation_degrees.y > 90.0, "door swung open")
			goto(Vector3(0, 0.05, -7.0))
		150:
			player.velocity = Vector3.ZERO
			check(player.global_position.z < -5.0, "player can be in room B")
			goto(Vector3(0, 0.05, -8.6))
		158:
			check(hud.action_btn.text == "Xem", "button near portrait")
			player.try_interact()
		160:
			check(hud.msg_title.text == "Bức chân dung", "portrait message")
			print("RESULT fails=%d" % fails)
			return true
	return false

func gs() -> Node:
	return root.get_node("/root/GameState")
