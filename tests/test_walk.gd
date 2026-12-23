extends SceneTree
var step := 0
var room; var p; var start
func _initialize():
	room = load("res://scenes/town.tscn").instantiate()
	room.get_node("Director").play_intro = false
	root.add_child(room)
	p = room.get_node("Player")
func _process(_d):
	step += 1
	if step == 30:
		start = p.global_position
		Input.action_press("move_up", 1.0)
	if step == 150:
		print("moved: ", start, " -> ", p.global_position)
		var ap = p.find_child("AnimationPlayer", true, false)
		print("anim: ", ap.current_animation if ap else "no AnimationPlayer", " playing=", ap.is_playing() if ap else false)
		return true
	return false
