extends Label
## Góc trên trái: FPS + thông tin chẩn đoán điều khiển (để gỡ lỗi trên iPhone).

var _touches := {}
var _last_touch := Vector2.ZERO

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = true
			_last_touch = event.position
		else:
			_touches.erase(event.index)
	elif event is InputEventScreenDrag:
		_last_touch = event.position

func _process(_delta: float) -> void:
	var mv := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	text = "FPS: %d  |  khoá: %s  |  chạm: %d (%d,%d)  |  đi: %.1f  |  màn: %dx%d" % [
		Engine.get_frames_per_second(),
		"CÓ" if GameState.ui_blocking else "không",
		_touches.size(), int(_last_touch.x), int(_last_touch.y), mv.length(),
		int(get_viewport_rect().size.x), int(get_viewport_rect().size.y)]
