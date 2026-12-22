extends Control
## Dấu chỉ đường tới mục tiêu nhiệm vụ: mũi tên vàng + số mét, giống Identity V.
## Mục tiêu ra khỏi màn hình thì dấu bám ở mép màn hình, chỉ về hướng cần đi.

const ACCENT := Color(1.0, 0.82, 0.55)

var target: Node3D = null
var _pos := Vector2.ZERO
var _angle := 0.0
var _dist := 0.0
var _offscreen := false
var _t := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	if target == null or not is_instance_valid(target) or cam == null or GameState.ui_blocking:
		if visible:
			visible = false
		return
	visible = false   # tắt chỉ đường
	var world: Vector3 = target.focus_position() if target.has_method("focus_position") else target.global_position
	world += Vector3.UP * 0.6
	var player := get_tree().get_first_node_in_group("player") as Node3D
	_dist = player.global_position.distance_to(world) if player else 0.0
	var vp := get_viewport_rect().size
	var margin := 60.0
	var behind := cam.is_position_behind(world)
	var p := cam.unproject_position(world)
	if behind:
		p = vp - p     # phía sau lưng camera thì lật lại
	var inside := not behind and Rect2(Vector2(margin, margin), vp - Vector2(margin, margin) * 2).has_point(p)
	_offscreen = not inside
	if _offscreen:
		var c := vp * 0.5
		var dir := (p - c)
		if dir.length() < 1.0:
			dir = Vector2.DOWN
		_angle = dir.angle()
		# đẩy ra mép màn hình
		var half := c - Vector2(margin, margin)
		var s := minf(absf(half.x / dir.x) if dir.x != 0 else INF, absf(half.y / dir.y) if dir.y != 0 else INF)
		p = c + dir * s
	_pos = p
	queue_redraw()

func _draw() -> void:
	var bob := sin(_t * 3.0) * 3.0
	var col := Color(ACCENT, 0.9)
	if _offscreen:
		var a := _angle
		var tip := _pos + Vector2.from_angle(a) * 14.0
		var l := _pos + Vector2.from_angle(a + 2.5) * 12.0
		var r := _pos + Vector2.from_angle(a - 2.5) * 12.0
		draw_colored_polygon(PackedVector2Array([tip, l, _pos, r]), col)
	else:
		var p := _pos + Vector2(0, bob)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, 10), p + Vector2(-11, -6), p + Vector2(0, -1), p + Vector2(11, -6)]), col)
	var font := get_theme_default_font()
	var txt := "%dm" % roundi(_dist)
	var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
	var tp := _pos + Vector2(-ts.x * 0.5, 30 + bob)
	if _offscreen:
		tp = _pos - Vector2.from_angle(_angle) * 28.0 + Vector2(-ts.x * 0.5, 5)
	draw_string(font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.95, 0.85, 0.9))
