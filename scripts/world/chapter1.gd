extends Node
## Chương 1 — "Lá thư không ký tên".
## Mở đầu → hộp thư ở cổng → gõ cửa, gặp bà Martha → hộp trà ở phòng khách (chìa khoá)
## → phòng Lena trên lầu (nhật ký + kẹp tóc) → phá khoá gác mái → bức chân dung.

const L = preload("res://scripts/data/manor_layout.gd")

@export var player: Node3D
@export var camera_rig: Node3D
@export var martha: NPC
@export var play_intro := true

var dress: Node

func _ready() -> void:
	dress = get_parent().get_node("Dressing")
	camera_rig.add_to_group("camera_rig")
	GameState.flag_changed.connect(_on_flag)
	martha.talked.connect(_on_martha)
	_set_martha(false)
	_set_player_layers(player, 3)
	(player as CharacterBody3D).collision_mask = 3     # va cả tường (1) lẫn nội thất (2)
	martha.get_node("Body").collision_layer = 2
	_start.call_deferred()

func n(name: String) -> Node3D:
	return dress.find_child(name, true, false) as Node3D

var _outdoor := true

func _process(_d: float) -> void:
	if player:
		GameState.update_room(player.global_position)
		var out: bool = L.room_at(player.global_position).get("outdoor", false)
		if out != _outdoor:
			_outdoor = out
			_set_player_layers(player, 3 if out else 1)


func _set_player_layers(nd: Node, l: int) -> void:
	if nd is VisualInstance3D:
		(nd as VisualInstance3D).layers = l
	for c in nd.get_children():
		_set_player_layers(c, l)

func _set_martha(on: bool) -> void:
	martha.visible = on
	martha.enabled = on
	martha.get_node("Body/CollisionShape3D").set_deferred("disabled", not on)

# ============================ Mở đầu ============================
func _start() -> void:
	n("Gate").triggered.connect(_on_gate)
	n("FrontDoor").triggered.connect(_on_front_door)
	GameState.add_item("envelope")
	if not play_intro:
		GameState.set_objective("Xem hộp thư ở cổng", n("Mailbox"))
		return
	GameState.show_story_pages([
		{"image": "res://assets/prologue/p1_siblings.png",
			"text": "Sài Gòn, 1943. Lena mười tám tuổi, là người chị duy nhất của Leon. Mùa hè năm ấy, một hoạ sĩ người Pháp tên Henri Morel mời chị lên Đà Lạt làm người mẫu."},
		{"image": "res://assets/prologue/p2_letters.png",
			"text": "Tháng đầu, thư chị gửi về đều đặn mỗi tuần. Tháng thứ hai, thư thưa dần. Sang tháng Mười, không còn lá nào nữa. Cảnh sát kết luận: cô gái đã tự bỏ đi."},
		{"image": "res://assets/prologue/p3_photo.png",
			"text": "Mười năm sau, Leon — giờ là thợ chụp ảnh — nhận được một phong bì không ký tên. Bên trong là ảnh chị Lena, đề năm 1953. Chị không già đi một ngày nào.\nMặt sau chỉ có một dòng: \"Đến biệt thự Lumière trước đêm trăng tròn.\""},
		{"image": "res://assets/prologue/p4_road.png",
			"text": "Đêm nay trăng tròn. Leon đón chuyến xe cuối cùng lên Đà Lạt, mang theo chiếc máy ảnh cũ của cha."},
	], _intro_card)

func _intro_card() -> void:
	camera_rig.look_from(player.rotation.y, deg_to_rad(-4.0))
	camera_rig.zoom_to(2.3)
	await get_tree().create_timer(0.8).timeout
	GameState.show_character_card({
		"name": "Leon",
		"subtitle": "Thợ chụp ảnh — 22 tuổi",
		"target": player,
		"notes": [
			{"text": "Mái tóc rối chưa bao giờ chải gọn", "anchor": Vector3(0.05, 1.66, 0), "side": 1},
			{"text": "Chưa từng tin vào ma quỷ", "anchor": Vector3(0.05, 1.32, 0.12), "side": 1},
			{"text": "Chiếc máy ảnh cũ của cha", "anchor": Vector3(0, 0.95, 0.16), "side": 1},
			{"text": "Mười năm đi tìm người chị mất tích", "anchor": Vector3(-0.16, 1.12, 0.1), "side": -1},
		],
	}, _after_intro)

func _after_intro() -> void:
	camera_rig.look_from(player.rotation.y + PI, deg_to_rad(camera_rig.pitch_deg))
	camera_rig.zoom_to(-1)
	GameState.narrate([
		"Người kể chuyện|Biệt thự Lumière, Đà Lạt. Mười một giờ đêm.",
		"Leon|Cổng khoá xích... nhưng hộp thư kia hình như có tên mình.",
	])
	GameState.set_objective("Xem hộp thư ở cổng", n("Mailbox"))

# ============================ Cổng + cửa chính ============================
func _on_gate(_p: Node) -> void:
	if not GameState.get_flag("got_letters"):
		GameState.narrate(["Leon|Khoan đã... hộp thư cạnh cổng có tên mình."])
		return
	var g := n("Gate")
	g.enabled = false
	n("GateBody").get_child(0).set_deferred("disabled", true)
	# xích rơi xuống, hai cánh cổng mở vào trong vườn
	var chain := n("GateChain")
	var tc := create_tween()
	tc.tween_property(chain, "position:y", 0.05, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	GameState.sfx("lock_click", -4.0)
	await get_tree().create_timer(0.5).timeout
	GameState.sfx("door_open", -6.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(n("GateLeafL"), "rotation:y", deg_to_rad(105), 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(n("GateLeafR"), "rotation:y", deg_to_rad(-100), 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	GameState.narrate([
		"Người kể chuyện|Sợi xích gỉ đứt rời chỉ sau một cú đẩy. Cánh cổng rít lên một tiếng dài.",
		"Leon|Như thể nó đang đợi mình."])
	GameState.set_flag("gate_open")
	GameState.set_objective("Đến cửa chính", n("FrontDoor"))

func _on_front_door(_p: Node) -> void:
	var fd := n("FrontDoor")
	fd.enabled = false
	GameState.narrate(["Người kể chuyện|Leon gõ ba tiếng. Âm thanh vọng sâu vào trong nhà."])
	await get_tree().create_timer(2.2).timeout
	var leaves := n("FrontDoorLeaves")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(leaves.get_node("LeafL"), "rotation:y", deg_to_rad(95), 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(leaves.get_node("LeafR"), "rotation:y", deg_to_rad(-95), 1.6).set_trans(Tween.TRANS_SINE)
	for leaf in ["LeafL", "LeafR"]:
		(leaves.get_node(leaf).get_child(0) as CSGBox3D).use_collision = false
	_set_martha(true)
	martha.global_position = Vector3(0, 0, -0.6)
	martha.rotation.y = 0.0
	martha.play("look")
	await get_tree().create_timer(1.2).timeout
	GameState.set_flag("door_opened")
	# tự động bắt chuyện: kéo Leon lại gần cửa rồi mở hội thoại
	player.rotation.y = PI
	_on_martha(player)

# ============================ Bà Martha ============================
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
		"name": "Bà Martha",
		"subtitle": "Quản gia biệt thự Lumière",
		"target": martha,
		"notes": [
			{"text": "Búi tóc bạc chưa từng xổ một sợi", "anchor": Vector3(0.0, 1.5, -0.05), "side": 1},
			{"text": "Nhìn ai cũng như đang đếm lỗi", "anchor": Vector3(0.05, 1.3, 0.1), "side": 1},
			{"text": "Ba mươi năm hầu hạ nhà Morel", "anchor": Vector3(-0.1, 1.02, 0.08), "side": -1},
			{"text": "Giữ chìa khoá của mọi căn phòng", "anchor": Vector3(-0.11, 0.66, 0.12), "side": -1},
		],
	}, _martha_first)

func _martha_first() -> void:
	_frame_talk(2.2)
	GameState.start_dialogue(MARTHA_FIRST, _after_martha_first, martha.on_dialogue_line)

func _after_martha_first() -> void:
	_end_talk()
	GameState.set_flag("met_martha")
	# bà quay vào trong, đứng cạnh chân cầu thang
	martha.play("walk")
	var tw := create_tween()
	martha.face(Vector3(2.6, 0, -4.5), 0.3)
	tw.tween_property(martha, "global_position", Vector3(2.6, 0, -4.5), 2.4)
	tw.tween_callback(func(): martha.play("idle"); martha.face(Vector3(0, 0, 0)))
	if float(GameState.get_flag("martha_trust", 0)) >= 1.0:
		GameState.narrate(["Người kể chuyện|Bà Martha không nói thêm, nhưng ánh mắt đã bớt lạnh đi đôi chút."])
	else:
		GameState.narrate(["Người kể chuyện|Bà Martha quay lưng. Từ lúc ấy, Leon luôn có cảm giác bị ai đó dõi theo."])
	GameState.narrate(["Leon|Chị viết rằng chìa phòng chị giấu trong hộp trà ở phòng khách..."])
	GameState.set_objective("Tìm hộp trà trong phòng khách", n("TeaCaddy"))

# ============================ Chuỗi manh mối ============================
func _on_flag(flag: String, _v: Variant) -> void:
	match flag:
		"got_letters":
			GameState.set_objective("Đẩy cổng vào biệt thự", n("Gate"))
		"got_key_brass":
			GameState.set_objective("Mở phòng của Lena trên lầu 1", n("LenaDoor"))
		"lena_door_open":
			GameState.set_objective("Tìm manh mối trong phòng Lena", n("LenaDiary"))
		"read_diary":
			if GameState.has_item("hairpin"):
				GameState.set_objective("Phá khoá cửa gác mái", n("AtticDoor"))
			else:
				GameState.narrate(["Leon|\"Một chiếc kẹp tóc là đủ\"... kẹp tóc của chị phải ở đâu đây thôi."])
				GameState.set_objective("Tìm chiếc kẹp tóc của Lena", n("Hairpin"))
		"got_hairpin":
			if GameState.get_flag("read_diary"):
				GameState.set_objective("Phá khoá cửa gác mái", n("AtticDoor"))
		"attic_open":
			GameState.narrate(["Người kể chuyện|Ổ khoá bật ra. Từ trên gác, một luồng khí lạnh trườn xuống cầu thang."])
			GameState.set_objective("Lên gác mái", n("Portrait"))
		"saw_portrait":
			# chốt chặn: chỉ kết thúc khi thật sự đã lên gác mái
			if GameState.get_flag("attic_open") and player.global_position.y > L.floor_y("attic") - 0.5:
				_ending()
			else:
				GameState.flags.erase("saw_portrait")

func _ending() -> void:
	GameState.set_objective("", null)
	GameState.narrate([
		"Leon|Chị...?",
		"Người kể chuyện|Trong khung tranh, đôi mắt chị Lena chậm rãi đảo về phía Leon.",
		"Người kể chuyện|Dưới chân cầu thang, có tiếng bước chân. Không phải của bà Martha.",
	])
	await get_tree().create_timer(9.0).timeout
	GameState.show_story_pages([
		{"title": "Hết chương 1",
			"text": "\"Lá thư không ký tên\"\n\nAi đã gửi bức ảnh? Năm cô gái trong hành lang tranh là ai? Và vì sao hầm rượu lại khoá bằng một ổ khoá mới tinh?\n\nChương 2 — \"Người trong tranh\" — sắp ra mắt."},
	], func(): GameState.set_objective("Hết chương 1 — còn tiếp...", null))

# ============================ Kịch bản thoại ============================
## Lần đầu gặp ở cửa — câu trả lời làm bà tin (martha_trust tăng) hoặc nghi Leon.
const MARTHA_FIRST := {
	"start": "hello",
	"nodes": {
		"hello": {"speaker": "Martha", "anim": "look",
			"text": "Biệt thự Lumière không tiếp khách đã mười năm nay. Giờ này cậu còn đến đây làm gì?",
			"choices": [
				{"text": "Tôi là em trai của Lena. Tôi đến tìm chị ấy.", "next": "lena", "add": {"martha_trust": 1}},
				{"text": "Tôi là thợ ảnh, được mời đến chụp biệt thự.", "next": "lie", "add": {"martha_trust": -1}},
				{"text": "Ai đã gửi phong bì này cho tôi?", "next": "envelope"},
			]},
		"lena": {"speaker": "Martha", "text": "...Lena.", "next": "lena2"},
		"lena2": {"speaker": "Martha",
			"text": "Đã lâu lắm rồi không ai gọi cái tên ấy trong căn nhà này.", "next": "ask"},
		"lie": {"speaker": "Martha", "text": "Không ai mời ai đến đây cả. Ông chủ đã đi vắng từ lâu.", "next": "lie2"},
		"lie2": {"speaker": "Martha", "text": "Cậu nói dối tệ lắm, cậu trẻ ạ. Cậu có đôi mắt của cô ấy.", "next": "ask"},
		"envelope": {"speaker": "Martha", "anim": "look", "text": "Ảnh này... Không. Tôi chưa từng thấy nó.", "next": "envelope2"},
		"envelope2": {"speaker": "", "flag": "martha_saw_photo",
			"text": "(Bàn tay bà run lên khi trả lại tấm ảnh.)", "next": "ask"},
		"ask": {"speaker": "Martha", "text": "Trời đã khuya. Cậu muốn gì ở đây?",
			"choices": [
				{"text": "Cho tôi xem phòng của chị tôi.", "next": "room"},
				{"text": "Chị tôi đã làm gì trong căn nhà này?", "next": "what", "flag": "asked_martha_lena"},
			]},
		"room": {"if": ["martha_trust", 1], "then": "room_ok", "else": "room_no"},
		"room_ok": {"speaker": "Martha", "anim": "point",
			"text": "Phòng cô ấy trên lầu, cuối hành lang tranh. Khoá từ đêm ấy, và tôi chưa bao giờ tìm thấy chìa.",
			"next": "curfew"},
		"room_no": {"speaker": "Martha", "anim": "point",
			"text": "Trên lầu. Khoá rồi. Cậu tự lo lấy.", "next": "curfew"},
		"what": {"if": ["martha_trust", 1], "then": "what_ok", "else": "what_no"},
		"what_ok": {"speaker": "Martha",
			"text": "Cô ấy làm mẫu cho ông Henri. Đêm nào cũng ngồi trên gác mái đến tận khuya.", "next": "what_ok2"},
		"what_ok2": {"speaker": "Martha", "anim": "look", "flag": "martha_told_attic",
			"text": "Ông chủ cấm tất cả mọi người lên đó. Kể cả tôi.", "next": "curfew"},
		"what_no": {"speaker": "Martha", "text": "Tôi không nhớ những chuyện không liên quan đến tôi.", "next": "curfew"},
		"curfew": {"speaker": "Martha",
			"text": "Cậu có thể ngủ lại phòng khách trọ trên lầu. Nhưng nhớ: đèn tắt lúc nửa đêm, và đừng đến gần những bức tranh.", "next": "leon"},
		"leon": {"speaker": "Leon", "text": "(Bà ấy biết nhiều hơn những gì đang nói.)", "end": true},
	},
}

## Những lần nói chuyện sau — gợi ý theo tiến độ
const MARTHA_AGAIN := {
	"start": "pick",
	"nodes": {
		"pick": {"if": ["saw_blank", true], "then": "blank", "else": "p2"},
		"blank": {"speaker": "Martha", "anim": "look",
			"text": "Cậu đã thấy khung tranh trống ở hành lang. Đừng hỏi tôi. Tôi chỉ là người lau bụi cho chúng.", "end": true},
		"p2": {"if": ["got_key_brass", true], "then": "key", "else": "trust"},
		"key": {"speaker": "Martha", "text": "Chìa khoá đó... cậu tìm ở đâu ra? Thôi được. Lên lầu đi, đừng đánh thức ai cả.", "next": "who"},
		"who": {"speaker": "Leon", "text": "(Đánh thức ai? Trong nhà còn ai khác sao?)", "end": true},
		"trust": {"if": ["martha_trust", 1], "then": "kind", "else": "cold"},
		"kind": {"speaker": "Martha", "text": "Cô Lena thích uống trà ướp sen. Phòng khách vẫn còn bộ ấm của cô ấy.", "end": true},
		"cold": {"speaker": "Martha", "text": "Tôi đã nói những gì cần nói rồi.", "end": true},
	},
}
