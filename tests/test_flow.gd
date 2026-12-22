extends SceneTree
# Kiểm tra toàn bộ chuỗi chơi: godot --headless --path . -s tests/test_flow.gd
var step := 0
var room: Node
var player: Node
var hud: Node
var fails := 0

func gs() -> Node:
	return root.get_node("/root/GameState")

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
		120:
			check(hud.card.visible, "intro character card shown")
			check(gs().ui_blocking, "blocked during card")
			hud.card._ready_to_close = true
			hud.card.visible = false
			hud.card.closed.emit()
		125:
			check(gs().objective_text == "Xem lá thư dưới sàn", "objective: read letter")
			check(hud.obj_marker.target == room.get_node("Props/Letter"), "marker points to letter")
			check(not gs().ui_blocking, "unblocked after card")
			goto(Vector3(-2.4, 0.05, 6.0))
		132:
			check(hud.action_btn.visible and hud.action_btn.text == "Xem", "button 'Xem' near letter")
			player.try_interact()
		134:
			check(hud.msg_panel.visible, "letter message shown")
			check(gs().has_item("letter"), "letter goes into bag")
			check(gs().objective_text == "Tìm chìa khoá ở bàn trà", "objective: find key")
			close_messages()
			goto(Vector3(0, 0.05, -1.8))
		142:
			player.try_interact()
		144:
			check(not room.get_node("Door").is_open, "door locked without key")
			close_messages()
			goto(Vector3(3.6, 0.05, 2.0))
		152:
			check(hud.action_btn.text == "Nhặt", "button 'Nhặt' near key")
			player.try_interact()
		155:
			check(gs().has_item("key_brass"), "key in bag")
			check(hud.pickup_name.text == "Chìa khoá đồng" or hud._pickup_queue.any(func(i): return i.id == "key_brass"), "pickup popup shows/queues key")
			check(hud.pickup_icon.texture != null, "pickup popup has icon")
			check(gs().objective_text == "Nói chuyện với bà quản gia", "objective: talk to Bà Sáu")
			check(room.get_node("BaSau").visible, "Bà Sáu appears")
			check(not room.get_node("Door").enabled, "door waits until we talk")
			close_messages()
			hud._open_inventory()
		158:
			check(hud._slots.size() == 2, "inventory has 2 slots")
			hud._close_inventory()
			goto(Vector3(1.3, 0.05, -0.9))
		162:
			check(hud.action_btn.visible and hud.action_btn.text == "Nói chuyện", "button 'Nói chuyện' near Bà Sáu")
			player.try_interact()
		200:
			check(hud.card.visible, "Bà Sáu character card")
			hud.card._ready_to_close = true
			hud.card.visible = false
			hud.card.closed.emit()
		204:
			var dl = hud.dialogue
			check(dl.visible and gs().ui_blocking, "dialogue open + blocking")
			check(room.get_node("BaSau").anim.current_animation == "sau/look", "Bà Sáu acts the line")
			dl.advance()       # hiện hết chữ
			check(dl._choice_btns.size() == 3, "3 choices (letter read)")
			dl.choose(0)       # nói thật: em trai của Lan
			check(float(gs().get_flag("sau_trust", 0)) == 1.0, "trust +1")
			for i in 6:
				if dl._node.has("choices"): break
				dl.advance(); dl.advance()
			dl.advance()       # hiện hết câu hỏi để các lựa chọn xuất hiện
			check(dl._node.has("choices") and dl._choice_btns.size() == 2, "second question")
			dl.choose(1)
			check(dl._node.get("text", "").begins_with("Cô ấy hay ngồi"), "trusted answer branch")
			for i in 10:
				if not dl.visible: break
				dl.advance(); dl.advance()
		208:
			check(not hud.dialogue.visible and not gs().ui_blocking, "dialogue closed")
			check(gs().get_flag("talked_sau") and gs().get_flag("sau_told_studio"), "talk flags set")
			check(gs().objective_text == "Mở cánh cửa gỗ sồi", "objective: open door")
			check(room.get_node("Door").enabled, "door usable again")
			goto(Vector3(0, 0.05, -1.8))
		236:
			player.try_interact()
		240:
			check(room.get_node("Door").is_open, "door opened with key")
			check(gs().objective_text == "Xem xét xưởng vẽ", "objective: studio")
			close_messages()
		250:
			goto(Vector3(0, 0.05, -6.0))
		260:
			check(hud._narr_queue.size() > 0 or hud._narr_time > 0.0, "studio narration triggered")
			goto(Vector3(0, 0.05, -8.6))
		268:
			player.try_interact()
		270:
			check(gs().get_flag("saw_portrait"), "portrait seen")
			check(gs().objective_text == "Tìm thứ gì đó để mở chiếc tủ", "objective: find tool")
			close_messages()
			goto(Vector3(4.5, 0.05, -8.4))
		278:
			check(hud.action_btn.text == "Phá khoá", "button 'Phá khoá' at cabinet")
			player.try_interact()
		280:
			check(hud.msg_panel.visible and not hud.lockpick.visible, "cabinet needs a tool")
			close_messages()
			goto(Vector3(-6.0, 0.05, -4.6))
		288:
			player.try_interact()
		290:
			check(gs().has_item("hairpin"), "hairpin picked")
			check(gs().objective_text == "Mở chiếc tủ khoá", "objective: open cabinet")
			goto(Vector3(4.5, 0.05, -8.4))
		298:
			player.try_interact()
		300:
			check(hud.lockpick.visible, "lockpick opened")
			check(gs().ui_blocking, "blocked during lockpick")
			# chạm trượt: kim ở xa vùng sáng
			hud.lockpick._needle = wrapf(hud.lockpick._spot + PI, 0, TAU)
			var ev := InputEventScreenTouch.new(); ev.pressed = true; ev.position = Vector2(300, 300)
			hud.lockpick._input(ev)
			check(hud.lockpick.pins_done == 0 and hud.lockpick._shake > 0.0, "miss shakes, no pin")
			# chạm trúng 3 lần
			for i in 3:
				hud.lockpick._needle = hud.lockpick._spot
				hud.lockpick._input(ev)
			check(hud.lockpick.pins_done == 3, "3 pins set")
		340:
			check(not hud.lockpick.visible, "lockpick closed after success")
			check(room.get_node("Props/Cabinet").is_open, "cabinet open")
			check(gs().has_item("photo_old"), "photo reward")
			check(gs().objective_text.begins_with("Bản thử kết thúc"), "end objective")
			print("RESULT fails=%d" % fails)
			return true
	return false
