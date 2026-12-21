class_name ItemDB
## Kho dữ liệu đồ vật: thêm đồ mới chỉ cần thêm một dòng ở đây.

const ITEMS := {
	"letter": {
		"name": "Lá thư không ký tên",
		"desc": "Nét chữ nghiêng quen thuộc của chị Lan. Giấy đã ngả vàng, mép thư có vết nến chảy.",
		"icon": "res://assets/icons/letter.png",
	},
	"key_brass": {
		"name": "Chìa khoá đồng",
		"desc": "Lạnh ngắt. Trên đầu chìa có khắc một chữ \"L\" nhỏ.",
		"icon": "res://assets/icons/key_brass.png",
	},
	"hairpin": {
		"name": "Kẹp tóc ngọc trai",
		"desc": "Chiếc kẹp tóc chị Lan hay cài. Đầu kẹp đủ mảnh để thử mở một ổ khoá nhỏ.",
		"icon": "res://assets/icons/hairpin.png",
	},
	"photo_old": {
		"name": "Tấm ảnh cũ",
		"desc": "Hai chị em đứng trước biệt thự Lumière, năm 1943. Mặt sau ghi: \"Đừng quay lại.\"",
		"icon": "res://assets/icons/photo_old.png",
	},
}

static func get_item(id: String) -> Dictionary:
	var d: Dictionary = ITEMS.get(id, {"name": id, "desc": "", "icon": ""}).duplicate()
	d["id"] = id
	return d
