extends SceneTree
# xvfb-run godot --rendering-driver opengl3 --resolution 1300x600 --path . -s tests/shots.gd
var step := 0
var room; var player; var hud
func _initialize():
	Engine.max_fps = 30
	room = load("res://scenes/test_room.tscn").instantiate()
	root.add_child(room)
	player = room.get_node("Player"); hud = room.get_node("HUD")
func goto(p, yaw=null):
	player.global_position = p; player.reset_physics_interpolation()
	if yaw != null:
		room.get_node("CameraRig").look_from(yaw, INF, true)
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
		95: shot("a1_card")
		96: hud.card._ready_to_close = true; hud.card.visible = false; hud.card.closed.emit()
		125: shot("a2_narration")
		126: player.rotation.y = PI + 0.6; goto(Vector3(-1.0,0.05,7.0), 0.6)
		150: shot("a3_objective")
		151: goto(Vector3(-2.2,0.05,6.0))
		160: player.try_interact()
		164: skip_typing()
		172: shot("a4_letter")
		173: close_all(); goto(Vector3(3.8,0.05,1.9), 0.3)
		195: shot("a5_near_key")
		196: player.try_interact()
		199: close_all()
		245: shot("a6_pickup")
		246: hud._open_inventory()
		252: shot("a7_inventory")
		253: hud._close_inventory(); goto(Vector3(0,0.05,-1.8), 0.0)
		260: player.try_interact()
		263: close_all()
		310: goto(Vector3(1.5,0.05,-6.5), 0.5)
		335: shot("a8_studio")
		336: gs().add_item("hairpin"); goto(Vector3(4.5,0.05,-8.3), 0.0)
		345: player.try_interact()
		360: shot("a9_lockpick"); return true
	return false
func gs(): return root.get_node("/root/GameState")
