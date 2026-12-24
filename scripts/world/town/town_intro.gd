extends Node
## Mở màn — "Chuyến xe cuối vào Valmont".
## Trang truyện (London) → xe buýt bỏ Leon lại ở cột mốc → đi bộ vào quảng trường
## → bảng thông báo → quán trọ The Crooked Lantern → bà Martha chối chưa từng gặp Lena.

@export var player: Node3D
@export var camera_rig: Node3D
@export var martha: NPC
@export var play_intro := true

var town: Node

func _ready() -> void:
	town = get_parent().get_node("House")
	camera_rig.add_to_group("camera_rig")
	(player as CharacterBody3D).collision_mask = 3
	martha.get_node("Body").collision_layer = 2
	martha.talked.connect(_on_martha)
	GameState.flag_changed.connect(_on_flag)
	_start.call_deferred()

func n(name: String) -> Node3D:
	return town.find_child(name, true, false) as Node3D

func _start() -> void:
	var hud := get_parent().get_node_or_null("HUD")
	if hud and hud.get("map_btn"):
		hud.map_enabled = false
		hud.map_btn.visible = false
	n("NoticeBoard").triggered.connect(_on_notice)
	martha.global_position = Vector3(-20.6, 0, 0.4)
	martha.rotation.y = PI * 0.5
	if not play_intro:
		_after_card()
		return
	_main_menu()

# ================= Menu chính trên nền thị trấn đang chạy =================
var _menu_cam: Camera3D
var _menu_t := 0.0

func _main_menu() -> void:
	var hud := get_parent().get_node_or_null("HUD")
	_menu_cam = Camera3D.new()
	_menu_cam.fov = 48
	get_parent().add_child(_menu_cam)
	_menu_cam.make_current()
	_place_menu_cam()
	if hud:
		var j := hud.get_node_or_null("Joystick")
		if j:
			j.visible = false
		hud.menus.open_main(_begin_story)
		hud._update_buttons()

func _place_menu_cam() -> void:
	# máy quay lướt chậm dọc bến cảng nhìn về quảng trường và tháp chuông
	var t := _menu_t
	_menu_cam.global_position = Vector3(70.0 + 3.0 * sin(t * 0.05), 12.0 + 0.8 * sin(t * 0.07), -10.0 + 6.0 * sin(t * 0.03))
	_menu_cam.look_at(Vector3(25.0, 3.0, 20.0), Vector3.UP)

func _process(delta: float) -> void:
	if _menu_cam and _menu_cam.current:
		_menu_t += delta
		_place_menu_cam()

func _begin_story() -> void:
	var hud := get_parent().get_node_or_null("HUD")
	if hud:
		var j := hud.get_node_or_null("Joystick")
		if j:
			j.visible = true
	if _menu_cam:
		_menu_cam.queue_free()
		_menu_cam = null
	(camera_rig.get_node("SpringArm3D/Camera3D") as Camera3D).make_current()
	GameState.show_story_pages([
		{"title": "London, 20 tháng 11 năm 1953",
			"text": "Ba tuần sau khi Lena ngừng viết thư, một bưu kiện mỏng được nhét qua khe cửa căn hộ của Leon.\n\nBên trong là cuốn sổ ký hoạ của em gái anh: chín gương mặt lạ, vẽ bằng bút chì, ký tên \"Valmont\"."},
		{"title": "Mảnh giấy kẹp giữa sổ", "style": "letter",
			"text": "\"Nếu anh đọc được thư này, đừng tin chiếc đồng hồ.\nỞ đây ai cũng nói dối.\n— L.\""},
		{"title": "Bức điện trả lời", "style": "telegram",
			"text": "Leon đánh điện cho đồn cảnh sát Valmont. Câu trả lời đến sau một ngày:\n\nKHÔNG CÓ AI TÊN LENA MORROW TỪNG ĐĂNG KÝ Ở ĐÂY. DUVAL.\n\nNhưng suốt hai tháng qua, mọi lá thư của Lena đều đóng dấu bưu điện Valmont."},
		{"title": "Bờ biển miền Nam nước Pháp, ba ngày sau",
			"text": "Chuyến xe buýt cuối ngày chở Leon qua những rặng ô liu và đồi bách. Càng gần biển, hành khách càng xuống hết.\n\nKhi xe dừng lại, chỉ còn mình anh."},
	], _flashback)

# ================= Hồi ức: lá thư cuối của Lena =================
const GHOST_SHADER := preload("res://scripts/fx/ghost.gdshader")
const MEMORY_SHADER := preload("res://scripts/fx/memory.gdshader")

func _ghost(pos: Vector3, yaw: float) -> Node3D:
	var g: Node3D = (load("res://assets/models/characters/lam/lam_model.scn") as PackedScene).instantiate()
	get_parent().add_child(g)
	g.global_position = pos
	g.rotation.y = yaw
	g.scale = Vector3.ONE * 172.8 * 0.94
	var mat := ShaderMaterial.new()
	mat.shader = GHOST_SHADER
	for m in g.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = mat
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ap: AnimationPlayer = g.find_child("AnimationPlayer", true, false)
	if ap:
		if not ap.has_animation_library("lam"):
			ap.add_animation_library("lam", load("res://assets/models/characters/lam/lam_anims.res"))
		if ap.has_animation("lam/walk"):
			ap.play("lam/walk")
	g.set_meta("mat", mat)
	return g

func _flashback() -> void:
	GameState.set_cinematic(true)
	var layer := CanvasLayer.new()
	layer.layer = 0
	get_parent().add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = MEMORY_SHADER
	rect.material = sm
	layer.add_child(rect)
	# máy quay đứng ở quảng trường, nhìn về tháp chuông
	var cam := Camera3D.new()
	cam.fov = 50
	get_parent().add_child(cam)
	cam.global_position = Vector3(3.0, 1.7, 14.0)
	cam.look_at(Vector3(0.0, 2.6, -6.0), Vector3.UP)
	cam.make_current()
	var lena := _ghost(Vector3(1.6, 0.05, 9.5), 0.0)
	var mat: ShaderMaterial = lena.get_meta("mat")
	mat.set_shader_parameter("strength", 0.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(v: float): sm.set_shader_parameter("amount", v), 0.0, 1.0, 1.2)
	tw.tween_method(func(v: float): mat.set_shader_parameter("strength", v), 0.0, 1.0, 2.0)
	tw.tween_property(lena, "global_position", Vector3(0.4, 0.05, -3.0), 22.0)
	tw.tween_property(cam, "global_position", Vector3(2.2, 1.8, 8.0), 22.0).set_trans(Tween.TRANS_SINE)
	GameState.narrate([
		"Lena|Anh Leon, ở đây đẹp lắm. Nắng chiều nhuộm vàng cả bến cảng.",
		"Lena|Ông thị trưởng thuê em vẽ chân dung người trong thị trấn. Chín người, chín gương mặt.",
		"Lena|Chỉ có một điều lạ: đồng hồ nhà thờ chưa bao giờ chạy. Em hỏi ai, họ cũng lảng sang chuyện khác.",
		"Lena|Nếu anh không nhận được thư của em nữa... đừng tin chiếc đồng hồ.",
	])
	await get_tree().create_timer(22.5).timeout
	var out := create_tween().set_parallel(true)
	out.tween_method(func(v: float): mat.set_shader_parameter("strength", v), 1.0, 0.0, 1.2)
	out.tween_method(func(v: float): sm.set_shader_parameter("amount", v), 1.0, 0.0, 1.4)
	await out.finished
	lena.queue_free()
	layer.queue_free()
	cam.queue_free()
	(camera_rig.get_node("SpringArm3D/Camera3D") as Camera3D).make_current()
	_intro_bus()

func _intro_bus() -> void:
	GameState.set_cinematic(true)
	camera_rig.look_from(PI * 0.85, deg_to_rad(-6.0))
	camera_rig.zoom_to(3.0)
	GameState.narrate([
		"Bác tài|Đến đây thôi, cậu ạ. Tôi không chạy vào trong.",
		"Leon|Thị trấn còn cách nửa dặm nữa mà.",
		"Bác tài|Không ai vào Valmont sau khi chuông ngừng đâu. Chúc cậu may mắn.",
	])
	await get_tree().create_timer(7.5).timeout
	GameState.sfx("door_close", -10.0)
	var bus := n("Bus")
	var tw := create_tween()
	tw.tween_property(bus, "position:z", 110.0, 6.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): bus.visible = false)
	await get_tree().create_timer(2.5).timeout
	GameState.set_cinematic(false)
	_intro_card()

func _intro_card() -> void:
	camera_rig.look_from(player.rotation.y, deg_to_rad(-4.0))
	camera_rig.zoom_to(2.3)
	await get_tree().create_timer(0.8).timeout
	GameState.show_character_card({
		"name": "Leon Morrow",
		"subtitle": "Điều tra viên bảo hiểm — 27 tuổi",
		"target": player,
		"notes": [
			{"text": "Chưa ngủ trọn đêm nào từ sau chiến tranh", "anchor": Vector3(0.05, 1.66, 0), "side": 1},
			{"text": "Nhìn ra lời nói dối qua đôi tay", "anchor": Vector3(0.05, 1.32, 0.12), "side": 1},
			{"text": "Cuốn sổ ký hoạ của Lena trong túi áo", "anchor": Vector3(0, 0.95, 0.16), "side": 1},
			{"text": "Từng hứa với mẹ sẽ trông chừng em gái", "anchor": Vector3(-0.16, 1.12, 0.1), "side": -1},
		],
	}, _after_card)

func _after_card() -> void:
	camera_rig.look_from(player.rotation.y + PI, deg_to_rad(camera_rig.pitch_deg))
	camera_rig.zoom_to(-1)
	GameState.add_item("sketchbook")
	GameState.add_item("telegram")
	GameState.narrate([
		"Người kể chuyện|Valmont-sur-Mer. Hoàng hôn. Nắng cuối ngày nhuộm vàng những bức tường vữa.",
		"Leon|Cửa sổ nào cũng sáng đèn... vậy mà phố không một bóng người.",
	])
	GameState.set_objective("Đi theo phố chính vào quảng trường", null)

# ============================ chuỗi sự kiện ============================
func _on_flag(flag: String, _v: Variant) -> void:
	match flag:
		"reached_square":
			GameState.narrate([
				"Người kể chuyện|Tháp chuông nhà thờ chỉ 11 giờ 47. Trời mới vừa chập tối.",
				"Leon|\"Đừng tin chiếc đồng hồ\"... em muốn nói chiếc này sao, Lena?",
				"Người kể chuyện|Sau đài phun nước, một cô bé ôm giỏ hoa nhìn Leon chằm chằm, rồi chạy biến vào con ngõ cạnh nhà thờ.",
				"Leon|Bông hoa cô bé đánh rơi... giống hệt bông hoa khô kẹp trong sổ của Lena.",
			])
			GameState.set_objective("Xem bảng thông báo trước nhà thờ", n("NoticeBoard"))
		"entered_inn":
			if GameState.get_flag("read_notice"):
				GameState.narrate(["Người kể chuyện|Hơi ấm lò sưởi, mùi súp hành. Tiếng trò chuyện tắt hẳn khi cánh cửa khép lại sau lưng Leon."])
				GameState.set_objective("Hỏi bà chủ quán về Lena", martha)

func _on_notice(_p: Node) -> void:
	n("NoticeBoard").enabled = false
	GameState.show_message("Bảng thông báo",
		"TÌM TRẺ LẠC — Thomas Hale, 9 tuổi. Mất tích đêm 3/10/1951. Ai biết tin xin báo cho cảnh sát trưởng Duval.\n\n" +
		"BẦU CỬ HỘI ĐỒNG — Hãy tiếp tục tin tưởng Thị trưởng Edmund Blackwood.\n\n" +
		"Một tờ giấy khác đã bị xé gần hết. Chỉ còn sót lại mấy chữ: \"...NA M...\" và nét chì vẽ dở một khuôn mặt.")
	GameState.set_flag("read_notice")
	GameState.narrate([
		"Leon|\"...NA M...\" — LENA MORROW. Ai đó đã dán tin tìm em... và ai đó đã xé nó đi.",
		"Leon|Lena viết trong sổ: quán trọ The Crooked Lantern là \"nhà của mình ở đây\". Bắt đầu từ đó.",
	])
	GameState.set_objective("Tìm quán trọ The Crooked Lantern", n("InnDoor"))

# ============================ bà Martha ============================
func _frame_talk(dist: float) -> void:
	camera_rig.look_from(player.rotation.y + PI + 0.62, deg_to_rad(-7.0))
	camera_rig.zoom_to(dist)

func _end_talk() -> void:
	camera_rig.zoom_to(-1)
	martha.enabled = true
	martha.play("idle")

func _on_martha(_p: Node) -> void:
	martha.enabled = false
	martha.face(player.global_position)
	if GameState.get_flag("met_martha"):
		_frame_talk(2.4)
		GameState.start_dialogue(MARTHA_AGAIN, _end_talk, martha.on_dialogue_line)
		return
	_frame_talk(2.6)
	await get_tree().create_timer(0.5).timeout
	GameState.show_character_card({
		"name": "Martha Greaves",
		"subtitle": "Chủ quán trọ The Crooked Lantern",
		"target": martha,
		"notes": [
			{"text": "Nấu súp hành ngon nhất thị trấn", "anchor": Vector3(0.0, 1.5, -0.05), "side": 1},
			{"text": "Cười với khách, nhưng mắt thì không", "anchor": Vector3(0.05, 1.3, 0.1), "side": 1},
			{"text": "Mất con trai trong chiến tranh", "anchor": Vector3(-0.1, 1.02, 0.08), "side": -1},
			{"text": "Chùm chìa khoá không bao giờ rời thắt lưng", "anchor": Vector3(-0.11, 0.66, 0.12), "side": -1},
		],
	}, func():
		_frame_talk(2.2)
		GameState.start_dialogue(MARTHA_FIRST, _after_martha, martha.on_dialogue_line))

func _after_martha() -> void:
	_end_talk()
	GameState.set_flag("met_martha")
	GameState.narrate([
		"Người kể chuyện|Bà Martha đặt chìa khoá phòng số 3 lên quầy. Tay bà vẫn chưa thôi run.",
		"Leon|Phòng số 3... trong sổ, Lena có vẽ cánh cửa mang số 3.",
	])
	await get_tree().create_timer(6.0).timeout
	GameState.show_story_pages([
		{"title": "Hết phần mở màn",
			"text": "\"Chuyến xe cuối vào Valmont\"\n\nBà Martha nói dối. Tờ tin tìm người bị xé. Và chiếc đồng hồ đã dừng đúng chín năm.\n\nChương 1 — \"Thị trấn im lặng\" — sắp ra mắt."},
	], func(): GameState.set_objective("Hết phần mở màn — còn tiếp...", null))

const MARTHA_FIRST := {
	"start": "hello",
	"nodes": {
		"hello": {"speaker": "Martha", "anim": "look",
			"text": "Mưa thế này mà còn có khách. Cậu từ London tới, phải không? Nghe giọng là biết.",
			"choices": [
				{"text": "Tôi đi tìm em gái. Lena Morrow. Con bé ở đây hai tháng.", "next": "lena", "add": {"martha_trust": 1}},
				{"text": "Tôi cần một phòng. Vài đêm thôi.", "next": "room"},
				{"text": "(Đặt cuốn sổ ký hoạ lên quầy, mở trang vẽ quán trọ.)", "next": "sketch", "flag": "showed_sketch"},
			]},
		"lena": {"speaker": "Martha", "text": "Lena...? Không. Tôi không nhớ có ai tên vậy.", "next": "lena2"},
		"lena2": {"speaker": "", "text": "(Bà lau một cái ly đã sạch bong, lần thứ ba.)", "next": "ask"},
		"room": {"speaker": "Martha", "text": "Phòng thì có. Mùa này chẳng ai tới Valmont cả.", "next": "ask"},
		"sketch": {"speaker": "Martha", "anim": "look", "text": "...", "next": "sketch2"},
		"sketch2": {"speaker": "Martha", "text": "Ai vẽ chỗ này thì cũng vẽ đẹp thật. Nhưng hoạ sĩ ghé quán tôi nhiều lắm, tôi đâu nhớ hết.", "next": "sketch3"},
		"sketch3": {"speaker": "Leon", "text": "(Trong tranh có cả cái vết nứt trên quầy, đúng chỗ tay bà đang che.)", "next": "ask"},
		"ask": {"speaker": "Martha", "text": "Cậu còn muốn hỏi gì nữa không? Bếp sắp đóng.",
			"choices": [
				{"text": "Sao đồng hồ nhà thờ lại chỉ 11:47?", "next": "clock"},
				{"text": "Ai dán tờ tin tìm người ngoài quảng trường?", "next": "poster"},
				{"text": "Không. Cho tôi chìa khoá phòng.", "next": "key"},
			]},
		"clock": {"speaker": "Martha", "text": "Nó hỏng từ hồi chiến tranh. Cha Ambrose bảo không có tiền sửa.", "next": "clock2"},
		"clock2": {"speaker": "Martha", "anim": "look", "flag": "martha_clock",
			"text": "Nghe tôi này: đêm xuống thì ở yên trong phòng. Đặc biệt là lúc gần nửa đêm.", "next": "key"},
		"poster": {"if": ["martha_trust", 1], "then": "poster_ok", "else": "poster_no"},
		"poster_ok": {"speaker": "Martha", "flag": "martha_hazel",
			"text": "...Có lẽ là cô Hazel, người chơi đàn ở nhà thờ. Nhưng tôi không nói gì với cậu cả, hiểu chưa?", "next": "key"},
		"poster_no": {"speaker": "Martha", "text": "Trẻ con nghịch thôi. Ở đây chẳng ai mất tích cả.", "next": "key"},
		"key": {"speaker": "Martha", "anim": "point",
			"text": "Phòng số 3, cuối hành lang tầng trên. Đèn tắt lúc mười một giờ.", "next": "leon"},
		"leon": {"speaker": "Leon", "text": "(Bà ta biết Lena. Và bà ta đang sợ.)", "end": true},
	},
}

const MARTHA_AGAIN := {
	"start": "pick",
	"nodes": {
		"pick": {"if": ["martha_trust", 1], "then": "kind", "else": "cold"},
		"kind": {"speaker": "Martha", "text": "Cậu nên ngủ đi. Ở Valmont, người ta chỉ dám nói chuyện vào ban ngày.", "end": true},
		"cold": {"speaker": "Martha", "text": "Tôi đã đưa chìa khoá rồi đấy thôi.", "end": true},
	},
}
