extends Node
## Trạng thái toàn game (autoload "GameState"): túi đồ, cờ cốt truyện,
## và tín hiệu để thế giới 3D nói chuyện với giao diện (HUD).

signal inventory_changed
signal focus_changed(target)            # vật đang đứng gần nhất (null nếu không có)
signal message_requested(title: String, text: String)
signal toast_requested(text: String)
signal interact_requested               # HUD bấm nút tương tác
signal blocking_changed(blocking: bool)
signal chase_mode_changed(on: bool)
signal item_added(item: Dictionary)
signal flag_changed(flag: String, value: Variant)
signal narration_requested(lines: Array)          # [[người nói, câu], ...]
signal objective_changed(text: String, target: Node3D)
signal lockpick_requested(pins: int, on_done: Callable)
signal character_card_requested(card: Dictionary, on_done: Callable)
signal story_pages_requested(pages: Array, on_done: Callable)
signal room_entered(room: Dictionary)
signal cinematic_changed(on: bool)
signal dialogue_requested(tree: Dictionary, on_done: Callable, on_line: Callable)

var items: Array[Dictionary] = []
## Phòng đã đến (để bản đồ hiện tên phòng): id → true
var visited_rooms := {}
var current_room := ""
var flags := {}
var objective_text := ""
## Cảnh truy đuổi: bật thì nhân vật chạy, tắt thì chỉ đi bộ (khám phá, phá án)
var chase_mode := false:
	set(v):
		if chase_mode != v:
			chase_mode = v
			chase_mode_changed.emit(v)
var objective_target: Node3D = null
var ui_blocking := false:               # đang đọc thoại / mở túi đồ thì nhân vật đứng yên
	set(value):
		if ui_blocking != value:
			ui_blocking = value
			blocking_changed.emit(value)

func _ready() -> void:
	_add_key_action("interact", KEY_E)
	_add_key_action("inventory", KEY_I)
	_add_key_action("map", KEY_M)

func _add_key_action(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)

# ---------- Túi đồ ----------
func add_item(id: String) -> void:
	if has_item(id):
		return
	var it := ItemDB.get_item(id)
	items.append(it)
	inventory_changed.emit()
	item_added.emit(it)
	set_flag("got_" + id)

func has_item(id: String) -> bool:
	for it in items:
		if it.id == id:
			return true
	return false

func remove_item(id: String) -> void:
	for i in range(items.size() - 1, -1, -1):
		if items[i].id == id:
			items.remove_at(i)
	inventory_changed.emit()

# ---------- Cờ cốt truyện ----------
func set_flag(flag: String, value: Variant = true) -> void:
	if flags.get(flag) == value:
		return
	flags[flag] = value
	flag_changed.emit(flag, value)

func get_flag(flag: String, default: Variant = false) -> Variant:
	return flags.get(flag, default)

# ---------- Giao diện ----------
func show_message(title: String, text: String) -> void:
	message_requested.emit(title, text)

## Người dẫn chuyện / nhân vật tự nói. Mỗi dòng dạng "Người nói|Câu nói" hoặc chỉ "Câu nói".
## Lồng tiếng: mỗi câu thoại tự tìm file res://assets/voice/<md5 của câu>.ogg|.mp3|.wav
## (thêm file là có tiếng, không phải sửa kịch bản). Trả về "" nếu chưa có.
func voice_for(text: String) -> String:
	var id := text.strip_edges().md5_text()
	for ext in ["ogg", "mp3", "wav"]:
		var p := "res://assets/voice/%s.%s" % [id, ext]
		if ResourceLoader.exists(p):
			return p
	return ""

var _voice_player: AudioStreamPlayer

func play_voice(text: String) -> float:
	var p := voice_for(text)
	if p == "":
		return 0.0
	if _voice_player == null:
		_voice_player = AudioStreamPlayer.new()
		add_child(_voice_player)
	_voice_player.stream = load(p)
	_voice_player.play()
	return _voice_player.stream.get_length()

func stop_voice() -> void:
	if _voice_player:
		_voice_player.stop()

# ---- Giọng lầm rầm theo nhân vật (khi chưa có file lồng tiếng thật) ----
const BABBLE_VOICES := {"Leon": "leon", "Martha Greaves": "martha", "Martha": "martha", "Lena": "lena", "Bác tài": "driver"}
var _babble_players: Array = []
var _babble_cache := {}
var _babble_i := 0

func babble_voice(speaker: String) -> String:
	if speaker == "" or speaker == "Người kể chuyện":
		return ""
	return BABBLE_VOICES.get(speaker, "woman" if speaker.ends_with("a") else "man")

func babble_tick(speaker: String) -> void:
	var v := babble_voice(speaker)
	if v == "" or muted:
		return
	_ensure_buses()
	if _babble_players.is_empty():
		for k in 3:
			var p := AudioStreamPlayer.new()
			p.bus = "SFX"
			p.volume_db = -9.0
			add_child(p)
			_babble_players.append(p)
	if not _babble_cache.has(v):
		var arr := []
		for k in 6:
			var path := "res://assets/audio/babble/%s_%d.wav" % [v, k]
			if ResourceLoader.exists(path):
				arr.append(load(path))
		_babble_cache[v] = arr
	var arr: Array = _babble_cache[v]
	if arr.is_empty():
		return
	var pl: AudioStreamPlayer = _babble_players[_babble_i % _babble_players.size()]
	_babble_i += 1
	pl.stream = arr[randi() % arr.size()]
	pl.pitch_scale = randf_range(0.93, 1.09)
	pl.play()

## Phát lầm rầm cho cả câu (phụ đề người dẫn chuyện) trong khoảng thời gian câu hiện ra
func babble_line(speaker: String, text: String) -> void:
	if babble_voice(speaker) == "":
		return
	var n := clampi(text.length() / 4, 3, 26)
	for k in n:
		get_tree().create_timer(0.1 + k * 0.11).timeout.connect(babble_tick.bind(speaker))

func narrate(lines: Array) -> void:
	var parsed := []
	for l in lines:
		var parts := str(l).split("|", true, 1)
		if parts.size() == 2:
			parsed.append([parts[0], parts[1]])
		else:
			parsed.append(["", parts[0]])
	narration_requested.emit(parsed)

func set_objective(text: String, target: Node3D = null) -> void:
	objective_text = text
	objective_target = target
	objective_changed.emit(text, target)

func start_lockpick(pins: int, on_done: Callable) -> void:
	lockpick_requested.emit(pins, on_done)

func show_character_card(card: Dictionary, on_done: Callable = Callable()) -> void:
	character_card_requested.emit(card, on_done)

## Hội thoại có lựa chọn (xem scripts/ui/dialogue.gd để biết cách viết kịch bản).
## on_line(node) được gọi mỗi khi một câu hiện ra — dùng để NPC diễn animation.
func start_dialogue(tree: Dictionary, on_done: Callable = Callable(), on_line: Callable = Callable()) -> void:
	dialogue_requested.emit(tree, on_done, on_line)

## Trang truyện toàn màn hình (mở đầu / kết chương)
func show_story_pages(pages: Array, on_done: Callable = Callable()) -> void:
	story_pages_requested.emit(pages, on_done)

## Gọi mỗi khung hình từ Director: báo khi nhân vật bước sang phòng khác
func update_room(pos: Vector3) -> void:
	var r := ManorLayout.room_at(pos)
	var id: String = r.get("id", "")
	if id == "" or id == current_room:
		return
	current_room = id
	var first := not visited_rooms.has(id)
	visited_rooms[id] = true
	if first:
		room_entered.emit(r)

# ================= Âm thanh =================
var _sfx_pool: Array[AudioStreamPlayer] = []
var _amb: AudioStreamPlayer
var _amb_name := ""
var cinematic := false

var muted := false

## Tạo bus âm thanh: SFX + Ambience đi qua lọc cắt chói (lowpass) và bộ giới hạn ở Master
func _ensure_buses() -> void:
	if AudioServer.get_bus_index("SFX") != -1:
		return
	var master := AudioServer.get_bus_index("Master")
	if AudioServer.get_bus_effect_count(master) == 0:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -3.0
		AudioServer.add_bus_effect(master, lim)
	for b in [["SFX", -4.0, 6000.0], ["Ambience", -12.0, 3500.0]]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, b[0])
		AudioServer.set_bus_volume_db(i, b[1])
		AudioServer.set_bus_send(i, "Master")
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = b[2]
		AudioServer.add_bus_effect(i, lp)

func set_muted(on: bool) -> void:
	muted = on
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), on)

func sfx(name: String, volume_db := 0.0) -> void:
	_ensure_buses()
	var path := "res://assets/audio/%s.ogg" % name
	if not ResourceLoader.exists(path):
		return
	var p: AudioStreamPlayer = null
	for q in _sfx_pool:
		if not q.playing:
			p = q
			break
	if p == null:
		p = AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_pool.append(p)
	p.stream = load(path)
	p.volume_db = volume_db
	p.play()

## Nền âm thanh lặp (chuyển mượt khi đổi trong nhà / ngoài trời)
func set_ambience(name: String, volume_db := -6.0) -> void:
	_ensure_buses()
	if name == _amb_name:
		return
	_amb_name = name
	var old := _amb
	if old:
		var t := create_tween()
		t.tween_property(old, "volume_db", -40.0, 1.5)
		t.tween_callback(old.queue_free)
	if name == "":
		_amb = null
		return
	var st := load("res://assets/audio/%s.ogg" % name) as AudioStreamOggVorbis
	if st == null:
		return
	st.loop = true
	_amb = AudioStreamPlayer.new()
	_amb.bus = "Ambience"
	_amb.stream = st
	_amb.volume_db = -40.0
	add_child(_amb)
	_amb.play()
	create_tween().tween_property(_amb, "volume_db", volume_db, 2.0)

# ================= Cảnh cắt mở khoá =================
func set_cinematic(on: bool) -> void:
	cinematic = on
	cinematic_changed.emit(on)

func play_unlock(target: Node3D, open_cb: Callable, item_id := "", with_key := false, focus := Vector3.INF, view_dir := Vector3.ZERO, is_door := false, angle := 28.0) -> void:
	var cs := preload("res://scripts/world/cutscene.gd").new()
	cs.angle_offset = angle
	add_child(cs)
	if focus == Vector3.INF:
		focus = target.global_position + Vector3(0, 0.6, 0)
	if view_dir == Vector3.ZERO:
		view_dir = target.global_transform.basis.z
	cs.run(target, open_cb, item_id, with_key, focus, view_dir, is_door)
	await cs.finished

## Cảnh cắt mở nắp không có khoá (hộp trà, hộp thư...): bỏ tiếng tra chìa
func play_reveal(target: Node3D, open_cb: Callable, item_id: String, focus: Vector3) -> void:
	var cs := preload("res://scripts/world/cutscene.gd").new()
	cs.skip_lock = true
	add_child(cs)
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var view := (pl.global_position - focus) if pl else Vector3.BACK
	cs.run(target, open_cb, item_id, false, focus, view, false)
	await cs.finished

## Cảnh cắt mở cửa: máy quay cùng phía Leon, nhìn chếch vào cánh cửa
func play_door(target: Node3D, open_cb: Callable, center: Vector3, toward_player: Vector3, along_door: Vector3, with_key: bool) -> void:
	var cs := preload("res://scripts/world/cutscene.gd").new()
	cs.door_along = along_door
	add_child(cs)
	cs.run(target, open_cb, "", with_key, center, toward_player, true)
	await cs.finished
