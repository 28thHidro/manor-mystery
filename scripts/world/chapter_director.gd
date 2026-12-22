extends Node
## "Đạo diễn" của màn chơi: nghe các cờ cốt truyện rồi đặt nhiệm vụ,
## cho người dẫn chuyện nói, và mở cảnh giới thiệu nhân vật.

@export var player: Node3D
@export var camera_rig: Node3D
@export var letter: Node3D
@export var key: Node3D
@export var door: Node3D
@export var portrait: Node3D
@export var hairpin: Node3D
@export var cabinet: Node3D
@export var sau: NPC
@export var play_intro := true

func _ready() -> void:
	GameState.flag_changed.connect(_on_flag)
	if sau:
		_set_sau_present(false)
		sau.talked.connect(_on_sau_talked)
	if play_intro:
		_intro.call_deferred()
	else:
		GameState.set_objective("Xem lá thư dưới sàn", letter)

func _intro() -> void:
	await get_tree().create_timer(0.6).timeout
	# Camera vòng ra trước mặt Lâm cho cảnh giới thiệu
	camera_rig.look_from(player.rotation.y, deg_to_rad(-4.0))
	camera_rig.zoom_to(2.3)
	await get_tree().create_timer(0.8).timeout
	GameState.show_character_card({
		"name": "Lâm",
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
		"Người kể chuyện|Đà Lạt, mùa sương năm 1953.",
		"Người kể chuyện|Lâm tìm đến biệt thự Lumière, theo một lá thư không ký tên.",
		"Lâm|Chị Lan... chị thật sự ở đây sao?",
	])
	GameState.set_objective("Xem lá thư dưới sàn", letter)

func _on_flag(flag: String, _value: Variant) -> void:
	match flag:
		"read_letter":
			GameState.narrate(["Lâm|\"Nơi chị em mình hay ngồi uống trà\"... là chiếc bàn kia."])
			GameState.set_objective("Tìm chìa khoá ở bàn trà", key)
		"got_key_brass":
			_sau_appears()
		"door_oak_open":
			GameState.set_objective("Xem xét xưởng vẽ", portrait)
		"saw_portrait":
			GameState.narrate([
				"Người kể chuyện|Bên dưới bức tranh, có ai đó đã khoá chặt một chiếc tủ nhỏ.",
				"Lâm|Phải tìm thứ gì đó thật mảnh để mở nó.",
			])
			GameState.set_objective("Tìm thứ gì đó để mở chiếc tủ", hairpin)
		"got_hairpin":
			GameState.set_objective("Mở chiếc tủ khoá", cabinet)
		"cabinet_open":
			GameState.set_objective("Bản thử kết thúc — còn tiếp...", null)

# ================= Bà Sáu =================
func _set_sau_present(on: bool) -> void:
	sau.visible = on
	sau.enabled = on
	sau.get_node("Body/CollisionShape3D").set_deferred("disabled", not on)

func _sau_appears() -> void:
	if sau == null:
		GameState.set_objective("Mở cánh cửa gỗ sồi", door)
		return
	_set_sau_present(true)
	door.enabled = false            # phải nói chuyện với bà trước
	sau.play("look")
	GameState.narrate([
		"Người kể chuyện|Một giọng khàn khàn vang lên phía cánh cửa gỗ sồi.",
		"Bà Sáu|Cậu định mang chiếc chìa đó đi đâu?",
	])
	GameState.set_objective("Nói chuyện với bà quản gia", sau)

func _frame_talk(dist: float) -> void:
	# camera ra sau vai Lâm, nhìn thẳng vào người đang nói chuyện
	camera_rig.look_from(player.rotation.y + PI + 0.62, deg_to_rad(-7.0))
	camera_rig.zoom_to(dist)

func _end_talk() -> void:
	camera_rig.zoom_to(-1)
	sau.enabled = true
	sau.play("idle")
	sau.face_home()

func _on_sau_talked(_p: Node) -> void:
	sau.enabled = false       # ẩn đốm sáng khi đang nói chuyện
	if GameState.get_flag("talked_sau"):
		_frame_talk(2.4)
		GameState.start_dialogue(SAU_AGAIN, _end_talk, sau.on_dialogue_line)
		return
	_frame_talk(2.6)
	await get_tree().create_timer(0.5).timeout
	GameState.show_character_card({
		"name": "Bà Sáu",
		"subtitle": "Quản gia biệt thự Lumière",
		"target": sau,
		"notes": [
			{"text": "Búi tóc bạc chưa từng xổ một sợi", "anchor": Vector3(0.0, 1.5, -0.05), "side": 1},
			{"text": "Nhìn ai cũng như đang đếm lỗi", "anchor": Vector3(0.05, 1.3, 0.1), "side": 1},
			{"text": "Ba mươi năm hầu hạ nhà Morel", "anchor": Vector3(-0.1, 1.02, 0.08), "side": -1},
			{"text": "Giữ chìa khoá của mọi căn phòng", "anchor": Vector3(-0.11, 0.66, 0.12), "side": -1},
		],
	}, _sau_first_dialogue)

func _sau_first_dialogue() -> void:
	_frame_talk(2.2)
	GameState.start_dialogue(SAU_FIRST, _after_sau_first, sau.on_dialogue_line)

func _after_sau_first() -> void:
	_end_talk()
	GameState.set_flag("talked_sau")
	door.enabled = not door.is_open
	if float(GameState.get_flag("sau_trust", 0)) >= 1.0:
		GameState.narrate(["Người kể chuyện|Bà Sáu không nói thêm, nhưng ánh mắt đã bớt lạnh đi đôi chút."])
	else:
		GameState.narrate(["Người kể chuyện|Bà Sáu quay đi. Từ lúc ấy, Lâm luôn có cảm giác bị ai đó dõi theo."])
	GameState.set_objective("Mở cánh cửa gỗ sồi", door)

## Lần đầu gặp — câu trả lời của người chơi làm bà tin (sau_trust tăng) hoặc nghi Lâm.
const SAU_FIRST := {
	"start": "hello",
	"nodes": {
		"hello": {"speaker": "Bà Sáu", "anim": "look",
			"text": "Biệt thự Lumière không tiếp khách đã mười năm nay. Cậu là ai?",
			"choices": [
				{"text": "Tôi là em trai của Lan. Tôi đến tìm chị ấy.", "next": "lan", "add": {"sau_trust": 1}},
				{"text": "Tôi là thợ ảnh, được mời đến chụp biệt thự.", "next": "lie", "add": {"sau_trust": -1}},
				{"text": "Bà có biết ai đã gửi lá thư này không?", "next": "letter", "requires": "read_letter"},
			]},
		"lan": {"speaker": "Bà Sáu", "text": "...Lan.", "next": "lan2"},
		"lan2": {"speaker": "Bà Sáu",
			"text": "Đã lâu lắm rồi không ai gọi cái tên ấy trong căn nhà này.", "next": "ask"},
		"lie": {"speaker": "Bà Sáu", "text": "Không ai mời ai đến đây cả. Ông chủ đã đi vắng từ lâu.", "next": "lie2"},
		"lie2": {"speaker": "Bà Sáu", "text": "Cậu nói dối tệ lắm, cậu trẻ ạ.", "next": "ask"},
		"letter": {"speaker": "Bà Sáu", "anim": "look", "text": "Nét chữ này... Không. Tôi không biết.", "next": "letter2"},
		"letter2": {"speaker": "", "flag": "sau_saw_letter",
			"text": "(Bà ta nhìn lá thư lâu hơn mức cần thiết.)", "next": "ask"},
		"ask": {"speaker": "Bà Sáu", "text": "Vậy rốt cuộc cậu muốn gì ở đây?",
			"choices": [
				{"text": "Cho tôi vào xưởng vẽ.", "next": "studio"},
				{"text": "Chị tôi đã ở đâu trong căn nhà này?", "next": "where", "flag": "asked_sau_lan"},
			]},
		"studio": {"if": ["sau_trust", 1], "then": "studio_ok", "else": "studio_no"},
		"studio_ok": {"speaker": "Bà Sáu", "anim": "point",
			"text": "Cậu đã có chìa thì tôi không cản. Nhưng nghe tôi: đừng nhìn bức tranh trong đó quá lâu.",
			"flag": "sau_warned", "next": "curfew"},
		"studio_no": {"speaker": "Bà Sáu", "anim": "point",
			"text": "Xưởng của ông Henri khoá từ mùa sương năm ấy. Cậu muốn vào thì tự chịu.", "next": "curfew"},
		"where": {"if": ["sau_trust", 1], "then": "where_ok", "else": "where_no"},
		"where_ok": {"speaker": "Bà Sáu",
			"text": "Cô ấy hay ngồi trong xưởng vẽ, làm mẫu cho ông Henri. Rồi một đêm...", "next": "where_ok2"},
		"where_ok2": {"speaker": "Bà Sáu", "anim": "point", "flag": "sau_told_studio",
			"text": "...cô ấy bước vào căn phòng kia, và không bao giờ bước ra nữa.", "next": "curfew"},
		"where_no": {"speaker": "Bà Sáu", "text": "Tôi không nhớ những chuyện không liên quan đến tôi.", "next": "curfew"},
		"curfew": {"speaker": "Bà Sáu",
			"text": "Đèn trong nhà tắt lúc nửa đêm. Đừng để tôi thấy cậu ngoài hành lang sau giờ đó.", "next": "lam"},
		"lam": {"speaker": "Lâm", "text": "(Bà ấy biết nhiều hơn những gì đang nói.)", "end": true},
	},
}

## Những lần nói chuyện sau
const SAU_AGAIN := {
	"start": "pick",
	"nodes": {
		"pick": {"if": ["saw_portrait", true], "then": "portrait", "else": "trust"},
		"portrait": {"speaker": "Bà Sáu", "anim": "look",
			"text": "Cậu đã nhìn thấy nó rồi, phải không? Vậy thì cậu cũng hiểu vì sao tôi không muốn nói.", "end": true},
		"trust": {"if": ["sau_trust", 1], "then": "kind", "else": "cold"},
		"kind": {"speaker": "Bà Sáu", "text": "Nhớ lời tôi: đừng nhìn bức tranh quá lâu.", "end": true},
		"cold": {"speaker": "Bà Sáu", "text": "Tôi đã nói những gì cần nói rồi.", "end": true},
	},
}
