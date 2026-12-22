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
@export var play_intro := true

func _ready() -> void:
	GameState.flag_changed.connect(_on_flag)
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
			GameState.set_objective("Mở cánh cửa gỗ sồi", door)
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
