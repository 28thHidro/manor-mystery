extends SceneTree
# Chơi thử phần mở màn thị trấn: godot --headless --path . -s tests/test_town_intro.gd
var step := 0
var room: Node
var player: Node
var hud: Node
var town: Node
var martha: Node
var fails := 0

func gs() -> Node:
	return root.get_node("/root/GameState")

func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: fails += 1

func _initialize() -> void:
	Engine.max_fps = 60
	room = load("res://scenes/town.tscn").instantiate()
	room.get_node("Director").play_intro = false
	root.add_child(room)
	player = room.get_node("Player")
	hud = room.get_node("HUD")
	town = room.get_node("House")
	martha = room.get_node("Martha")

func goto(pos: Vector3) -> void:
	player.global_position = pos
	player.reset_physics_interpolation()

func _process(_d: float) -> bool:
	step += 1
	match step:
		10:
			check(gs().has_item("sketchbook"), "có sổ ký hoạ")
			check(not hud.map_btn.visible, "ẩn nút bản đồ")
		20:
			# đứng yên trên phố nam: không rơi qua nền
			goto(Vector3(0, 0.3, 50.0))
		80:
			check(player.global_position.y > -0.2 and player.global_position.y < 0.5, "đứng vững trên phố (y=%.2f)" % player.global_position.y)
			goto(Vector3(0, 0.1, 15.5))
		100:
			check(gs().get_flag("reached_square"), "vào quảng trường")
			town.find_child("NoticeBoard", true, false).interact(player)
		110:
			check(gs().get_flag("read_notice"), "đọc bảng thông báo")
			for i in 10:
				if hud.msg_panel.visible:
					hud._advance_message(); hud._advance_message()
			goto(Vector3(-15.5, 0.1, 0.0))
		140:
			goto(Vector3(-19.0, 0.1, 0.4))
		170:
			check(gs().get_flag("entered_inn"), "vào quán trọ")
			check(player.global_position.x < -16.0, "đi được vào trong quán (x=%.1f)" % player.global_position.x)
			martha.interact(player)
		400:
			check(hud.card.visible, "thẻ nhân vật Martha")
		900:
			print("RESULT fails=%d" % fails)
			return true
	return false
