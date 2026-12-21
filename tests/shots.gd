extends SceneTree
# Chụp màn hình từng bước để kiểm tra giao diện:
# xvfb-run godot --rendering-driver opengl3 --resolution 1300x600 --path . -s tests/shots.gd
var step := 0
var room; var player; var hud
func _initialize():
	Engine.max_fps = 30
	room = load("res://scenes/test_room.tscn").instantiate()
	root.add_child(room)
	player = room.get_node("Player"); hud = room.get_node("HUD")
func goto(p, yaw=0.0):
	player.global_position = p; player.reset_physics_interpolation()
	room.get_node("CameraRig")._target_yaw = yaw
	room.get_node("CameraRig").rotation.y = yaw
func shot(n):
	root.get_texture().get_image().save_png("/home/claude/tests/%s.png" % n)
func skip_typing():
	if hud.msg_text.visible_ratio < 1.0: hud._advance_message()
func close_all():
	for i in 6:
		if hud.msg_panel.visible: hud._advance_message()
func _process(_d):
	step += 1
	match step:
		2: goto(Vector3(0,0.05,6))
		25: shot("1_start")
		26: goto(Vector3(-2.2,0.05,6.0))
		45: shot("2_near_letter")
		46: player.try_interact()
		52: skip_typing()
		62: shot("3_letter_msg")
		63: close_all(); goto(Vector3(3.7,0.05,2.0), 0.4)
		80: shot("4_near_key")
		81: player.try_interact()
		84: skip_typing()
		92: shot("5_key_toast")
		93: close_all(); hud._open_inventory()
		103: shot("6_inventory")
		104: hud._close_inventory(); goto(Vector3(0,0.05,-1.8))
		112: player.try_interact()
		115: skip_typing()
		120: shot("6b_door_open_msg")
		121: close_all()
		170: goto(Vector3(0,0.05,-7.0))
		195: shot("7_room_b")
		196: goto(Vector3(0,0.05,-8.6))
		205: player.try_interact()
		210: skip_typing()
		220: shot("8_portrait"); return true
	return false
