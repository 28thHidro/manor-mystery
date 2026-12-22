extends SceneTree
# Chơi thử toàn bộ chương 1: godot --headless --path . -s tests/test_chapter1.gd
var step := 0
var room: Node
var player: Node
var hud: Node
var dress: Node
var martha: Node
var fails := 0
var _wait := 0

func gs() -> Node:
	return root.get_node("/root/GameState")

func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: fails += 1

func n(name: String) -> Node:
	return dress.find_child(name, true, false)

func _initialize() -> void:
	Engine.max_fps = 60
	room = load("res://scenes/manor.tscn").instantiate()
	room.get_node("Director").play_intro = false
	root.add_child(room)
	player = room.get_node("Player")
	hud = room.get_node("HUD")
	dress = room.get_node("Dressing")
	martha = room.get_node("Martha")

func goto(pos: Vector3) -> void:
	player.global_position = pos
	player.reset_physics_interpolation()

func close_messages() -> void:
	for i in 10:
		if hud.msg_panel.visible:
			hud._advance_message(); hud._advance_message()

func use(name: String) -> void:
	var t := n(name)
	check(t != null, "found " + name)
	if t:
		t.interact(player)

func _process(_d: float) -> bool:
	step += 1
	# chờ các cảnh dùng hẹn giờ thật (mở cửa, cảnh cắt mở khoá) xong mới đi tiếp
	var waits := {
		20: func(): return gs().get_flag("gate_open"),
		260: func(): return hud.card.visible,
		276: func(): return gs().has_item("key_brass") and not gs().cinematic,
		624: func(): return n("LenaDoor").is_open and not gs().cinematic,
		680: func(): return n("AtticDoor").is_open and not gs().cinematic,
	}
	if waits.has(step) and not waits[step].call() and _wait < 1200:
		_wait += 1
		step -= 1
		return false
	if waits.has(step):
		_wait = 0
	match step:
		10:
			check(gs().objective_text == "Xem hộp thư ở cổng", "start objective: mailbox")
			check(gs().has_item("envelope"), "Leon carries the envelope")
			check(not martha.visible, "Martha hidden at start")
			check(room.get_node("Architecture").built, "manor built")
			goto(Vector3(2.4, -0.55, 26.0))
		14:
			check(hud.action_btn.visible and hud.action_btn.text == "Mở hộp thư", "button near mailbox")
			check(gs().current_room == "road", "room tracking: road")
			use("Gate")
		16:
			check(not gs().get_flag("gate_open"), "gate refuses before letters")
			use("Mailbox")
		18:
			check(gs().has_item("lena_letters"), "letters in bag")
			check(gs().objective_text == "Đẩy cổng vào biệt thự", "objective: gate")
			close_messages()
			use("Gate")
		20:
			check(gs().get_flag("gate_open"), "gate opened")
			check(gs().objective_text == "Đến cửa chính", "objective: front door")
			goto(Vector3(0, 0.05, 2.0))
		24:
			check(gs().current_room == "garden", "room tracking: garden")
			use("FrontDoor")
		260:
			check(martha.visible, "Martha opens the door")
			check(hud.card.visible, "Martha character card")
			hud.card._ready_to_close = true
			hud.card.visible = false
			hud.card.closed.emit()
		264:
			var dl = hud.dialogue
			check(dl.visible, "Martha dialogue opens")
			dl.advance()
			check(dl._choice_btns.size() == 3, "3 first choices")
			dl.choose(0)
			check(float(gs().get_flag("martha_trust", 0)) == 1.0, "trust +1")
			for i in 8:
				if dl._node.has("choices"): break
				dl.advance(); dl.advance()
			dl.advance()
			check(dl._choice_btns.size() == 2, "second question")
			dl.choose(1)
			for i in 12:
				if not dl.visible: break
				dl.advance(); dl.advance()
		268:
			check(not hud.dialogue.visible and not gs().ui_blocking, "dialogue closed")
			check(gs().get_flag("martha_told_attic"), "trusted branch told about attic")
			check(gs().objective_text == "Tìm hộp trà trong phòng khách", "objective: tea caddy")
			goto(Vector3(-8.6, 0.05, -2.6))
		270:
			# đứng trong phòng nhạc ngay dưới bức chân dung: không được chạm tới nó
			goto(Vector3(9.4, 4.65, -7.8))
		271:
			check(player._focus == null or player._focus.name != "Portrait", "no interacting through the ceiling")
			goto(Vector3(-8.6, 0.05, -2.6))
		272:
			check(gs().current_room == "drawing", "room tracking: drawing room")
			use("TeaCaddy")
		274:
			check(gs().cinematic and hud._bars[0].offset_bottom >= 0.0, "tea caddy cutscene plays")
		276:
			check(gs().has_item("key_brass"), "key from tea caddy")
			check(gs().objective_text == "Mở phòng của Lena trên lầu 1", "objective: Lena's door")
			close_messages()
			goto(Vector3(0, 0.05, -1.5))
		280:
			# đi bộ lên cầu thang chính
			player.rotation.y = PI
			room.get_node("CameraRig").look_from(0.0, INF, true)
			Input.action_press("move_up")
		620:
			Input.action_release("move_up")
			check(player.global_position.y > 4.0, "walked up the grand stair (pos=%s)" % player.global_position)
			use("LenaDoor")
		624:
			check(n("LenaDoor").is_open, "Lena's door opened")
			check(gs().objective_text == "Tìm manh mối trong phòng Lena", "objective: diary")
			close_messages()
			use("LenaDiary")
		628:
			check(gs().objective_text == "Tìm chiếc kẹp tóc của Lena", "objective: hairpin")
			close_messages()
			use("Hairpin")
		632:
			check(gs().has_item("hairpin"), "hairpin picked")
			check(gs().objective_text == "Phá khoá cửa gác mái", "objective: attic door")
			use("AtticDoor")
		636:
			check(hud.lockpick.visible, "attic lockpick opens")
			var ev := InputEventScreenTouch.new(); ev.pressed = true; ev.position = Vector2(300, 300)
			for i in 3:
				hud.lockpick._needle = hud.lockpick._spot
				hud.lockpick._input(ev)
		680:
			check(n("AtticDoor").is_open, "attic door open")
			check(gs().objective_text == "Lên gác mái", "objective: attic")
			hud._open_map()
		684:
			check(hud.map_view.visible and gs().ui_blocking, "map opens and blocks")
			check(gs().visited_rooms.has("foyer") and gs().visited_rooms.has("drawing"), "map remembers visited rooms")
			hud.map_view.close()
			# đi bộ thật lên cầu thang gác mái (kiểm tra đủ chỗ đứng thẳng dưới mái)
			goto(Vector3(-1.6, 4.65, -16.9))
			player.rotation.y = PI * 0.5
			room.get_node("CameraRig").look_from(PI * 0.5 + PI, INF, true)
			Input.action_press("move_up")
		1000:
			Input.action_release("move_up")
			check(player.global_position.y > 9.0, "walked up the attic stair (pos=%s)" % player.global_position)
			goto(Vector3(8.6, 9.25, -9.0))
		1006:
			use("Portrait")
		1010:
			check(gs().get_flag("saw_portrait"), "portrait seen")
			close_messages()
		1700:
			check(hud.pages.visible, "chapter end page")
			hud.pages.visible = false
			hud.pages.finished.emit()
		1704:
			check(gs().objective_text.begins_with("Hết chương 1"), "end objective")
			print("RESULT fails=%d" % fails)
			return true
	return false
