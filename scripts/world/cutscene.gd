extends Node
## Cảnh cắt ngắn khi mở khoá (kiểu Identity V): khung phim đen trên/dưới, camera cận vào
## ổ khoá, tiếng xoay chìa / gạt chốt → "cạch" → cánh tủ/cửa mở → món đồ bay lên phát sáng.
## Dùng: await GameState.play_unlock(target, mở_cb, "item_id", có_dùng_chìa, tâm_ngắm, hướng_nhìn)

signal finished

var skip_lock := false
var door_along := Vector3.ZERO   # hướng dọc cánh cửa (bản lề → mép mở)
var angle_offset := 28.0     # độ lệch góc máy so với hướng nhìn chính diện

func run(target: Node3D, open_cb: Callable, item_id: String, with_key: bool, focus: Vector3, view_dir: Vector3, is_door: bool) -> void:
	var tree := target.get_tree()
	GameState.set_cinematic(true)
	var vp := target.get_viewport()
	var prev_cam := vp.get_camera_3d()
	if is_door:
		await _door_over_shoulder(target, open_cb, with_key, focus)
		GameState.set_cinematic(false)
		finished.emit()
		queue_free()
		return
	# --- máy quay cận: hơi chếch một bên, hơi cao, từ từ tiến lại
	var dir := Vector3(view_dir.x, 0, view_dir.z).normalized()
	if dir.length() < 0.1:
		dir = Vector3.BACK
	dir = dir.rotated(Vector3.UP, deg_to_rad(angle_offset))
	var dist := 2.4 if is_door else 2.1
	var cam := Camera3D.new()
	cam.fov = 48.0 if is_door else 42.0
	cam.near = 0.03
	tree.root.add_child(cam)
	var start := focus + dir * dist + Vector3(0, 0.6 if not is_door else 0.25, 0)
	var space := target.get_world_3d().direct_space_state
	if is_door:
		# thử vài góc máy (chính diện, chếch dọc hành lang) → chọn góc thoáng nhất
		var flat := Vector3(view_dir.x, 0, view_dir.z).normalized()
		var al := door_along.normalized()
		var best_len := -1.0
		for c in [flat * 2.3 + al * 0.9, flat * 1.5 + al * 2.2, flat * 1.5 - al * 1.8, flat * 1.1 + al * 1.4]:
			var cand: Vector3 = focus + c + Vector3(0, 0.35, 0)
			var q := PhysicsRayQueryParameters3D.create(focus, cand, 1)
			var hit := space.intersect_ray(q)
			var clear: float = (focus.distance_to(hit["position"]) - 0.3) if not hit.is_empty() else focus.distance_to(cand)
			if clear > best_len:
				best_len = clear
				start = focus + (cand - focus).normalized() * clear
	else:
		var q2 := PhysicsRayQueryParameters3D.create(focus, start, 1)
		var hit2 := space.intersect_ray(q2)
		if not hit2.is_empty():
			start = focus.lerp(hit2["position"], 0.85)
	cam.global_position = start
	cam.look_at(focus + Vector3(0, 0.05, 0), Vector3.UP)
	cam.current = true
	var dolly := cam.create_tween()
	dolly.tween_property(cam, "global_position", focus.lerp(start, 0.8), 3.4) \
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
		await tree.create_timer(0.5).timeout
		# --- 2) "cạch": một tiếng duy nhất (chìa xoay hoặc chốt bật), camera giật nhẹ
		GameState.sfx("key_turn" if with_key else "lock_click", -2.0)
	var shake := cam.create_tween()
	for i in 4:
		shake.tween_property(cam, "h_offset", 0.012 * (1 if i % 2 == 0 else -1), 0.04)
	shake.tween_property(cam, "h_offset", 0.0, 0.05)
	await tree.create_timer(0.35).timeout
	# --- 3) mở cửa / mở nắp
	if not skip_lock:
		GameState.sfx("door_open" if is_door else "chest_open", -4.0)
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
		GameState.sfx("item_get", -6.0)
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


## Cảnh mở cửa: Leon quay về phía cửa, máy quay kéo sát sau vai (như Identity V)
func _door_over_shoulder(target: Node3D, open_cb: Callable, with_key: bool, focus: Vector3) -> void:
	var tree := target.get_tree()
	var pl := tree.get_first_node_in_group("player") as Node3D
	var rig := tree.get_first_node_in_group("camera_rig")
	if pl:
		var to := focus - pl.global_position
		var yaw := atan2(to.x, to.z)
		pl.create_tween().tween_property(pl, "rotation:y", pl.rotation.y + wrapf(yaw - pl.rotation.y, -PI, PI), 0.35)
		if pl.has_method("_play_anim"):
			# có clip "open" (Mixamo: Opening) thì dùng, chưa có thì đứng yên — không cúi xuống
			var ap: AnimationPlayer = pl.get("anim") if pl.get("anim") != null else null
			pl._play_anim("lam/open" if ap and ap.has_animation("lam/open") else "lam/idle", 1.0)
		if rig:
			# chọn góc máy thoáng nhất: sau lưng, chếch trái, chếch phải (hành lang hẹp thì quay ngang)
			var space := pl.get_world_3d().direct_space_state
			var head := pl.global_position + Vector3(0, 1.5, 0)
			var best_yaw := yaw + PI
			var best_len := -1.0
			for off in [0.35, -0.35, 1.1, -1.1, 1.45, -1.45]:
				var cy: float = yaw + PI + off
				var back := Vector3(sin(cy), 0.35, cos(cy)).normalized() * 3.0
				var q := PhysicsRayQueryParameters3D.create(head, head + back, 1)
				q.exclude = [pl.get_rid()]
				var hit := space.intersect_ray(q)
				var clear := head.distance_to(hit["position"]) if not hit.is_empty() else 3.0
				if clear > best_len + 0.25:
					best_len = clear
					best_yaw = cy
			rig.look_from(best_yaw, deg_to_rad(-12.0))
			rig.zoom_to(clampf(best_len - 0.3, 1.4, 2.6))
	await tree.create_timer(0.7).timeout
	GameState.sfx("key_turn" if with_key else "lock_click", -2.0)
	await tree.create_timer(0.5).timeout
	GameState.sfx("door_open", -4.0)
	if open_cb.is_valid():
		open_cb.call()
	await tree.create_timer(1.7).timeout
	if rig:
		rig.zoom_to(-1)
