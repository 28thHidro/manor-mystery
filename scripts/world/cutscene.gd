extends Node
## Cảnh cắt ngắn khi mở khoá (kiểu Identity V): khung phim đen trên/dưới, camera cận vào
## ổ khoá, tiếng xoay chìa / gạt chốt → "cạch" → cánh tủ/cửa mở → món đồ bay lên phát sáng.
## Dùng: await GameState.play_unlock(target, mở_cb, "item_id", có_dùng_chìa, tâm_ngắm, hướng_nhìn)

signal finished

var skip_lock := false
var angle_offset := 28.0     # độ lệch góc máy so với hướng nhìn chính diện

func run(target: Node3D, open_cb: Callable, item_id: String, with_key: bool, focus: Vector3, view_dir: Vector3, is_door: bool) -> void:
	var tree := target.get_tree()
	GameState.set_cinematic(true)
	var vp := target.get_viewport()
	var prev_cam := vp.get_camera_3d()
	# --- máy quay cận: hơi chếch một bên, hơi cao, từ từ tiến lại
	var dir := Vector3(view_dir.x, 0, view_dir.z).normalized()
	if dir.length() < 0.1:
		dir = Vector3.BACK
	dir = dir.rotated(Vector3.UP, deg_to_rad(angle_offset))
	var dist := 2.6 if is_door else 2.1
	var cam := Camera3D.new()
	cam.fov = 42.0
	cam.near = 0.03
	tree.root.add_child(cam)
	var start := focus + dir * dist + Vector3(0, 0.6 if not is_door else 0.25, 0)
	cam.global_position = start
	cam.look_at(focus + Vector3(0, 0.05, 0), Vector3.UP)
	cam.current = true
	var dolly := cam.create_tween()
	dolly.tween_property(cam, "global_position", focus + dir * (dist * 0.75) + Vector3(0, 0.45 if not is_door else 0.2, 0), 3.4) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# ánh sáng nhỏ soi ổ khoá cho rõ
	var key_light := OmniLight3D.new()
	key_light.light_color = Color(1.0, 0.8, 0.55)
	key_light.light_energy = 0.0
	key_light.omni_range = 2.5
	tree.root.add_child(key_light)
	key_light.global_position = focus + dir * 0.6 + Vector3(0, 0.4, 0)
	key_light.create_tween().tween_property(key_light, "light_energy", 1.4, 0.5)
	# --- 1) tra chìa / gạt chốt
	await tree.create_timer(0.35).timeout
	if not skip_lock:
		GameState.sfx("key_turn" if with_key else "lock_jiggle")
		await tree.create_timer(0.85 if with_key else 1.2).timeout
		# --- 2) "cạch": ổ khoá bật, camera giật nhẹ
		GameState.sfx("lock_click")
	var shake := cam.create_tween()
	for i in 4:
		shake.tween_property(cam, "h_offset", 0.012 * (1 if i % 2 == 0 else -1), 0.04)
	shake.tween_property(cam, "h_offset", 0.0, 0.05)
	await tree.create_timer(0.35).timeout
	# --- 3) mở cửa / mở nắp
	GameState.sfx("door_open" if is_door else ("paper" if skip_lock else "chest_open"))
	if open_cb.is_valid():
		open_cb.call()
	await tree.create_timer(0.9).timeout
	# --- 4) món đồ hiện ra, bay lên, phát sáng
	if item_id != "":
		var data := ItemDB.get_item(item_id)
		var spr := Sprite3D.new()
		if data.get("icon", "") != "" and ResourceLoader.exists(data["icon"]):
			spr.texture = load(data["icon"])
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.pixel_size = 0.0016
		spr.shaded = false
		spr.no_depth_test = true       # luôn hiện trên cùng, không bị nóc tủ che
		spr.render_priority = 10
		spr.modulate = Color(1, 1, 1, 0)
		tree.root.add_child(spr)
		spr.global_position = focus
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.9, 0.6)
		glow.omni_range = 1.5
		glow.light_energy = 0.0
		spr.add_child(glow)
		GameState.sfx("item_get")
		var tw := spr.create_tween().set_parallel(true)
		tw.tween_property(spr, "modulate", Color(1.6, 1.5, 1.2, 1), 0.5)
		tw.tween_property(spr, "global_position", focus + Vector3(0, 0.16, 0) + dir * 0.55, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(glow, "light_energy", 1.8, 0.6)
		await tree.create_timer(1.6).timeout
		var tw2 := spr.create_tween()
		tw2.tween_property(spr, "modulate:a", 0.0, 0.35)
		await tw2.finished
		spr.queue_free()
	else:
		await tree.create_timer(0.6).timeout
	# --- quay lại camera chơi
	key_light.queue_free()
	if prev_cam and is_instance_valid(prev_cam):
		prev_cam.current = true
	cam.queue_free()
	GameState.set_cinematic(false)
	finished.emit()
	queue_free()
