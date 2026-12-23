class_name ItemDB
## Kho dữ liệu đồ vật: thêm đồ mới chỉ cần thêm một dòng ở đây.

const ITEMS := {
	"sketchbook": {
		"name": "Sổ ký hoạ của Lena",
		"desc": "Chín gương mặt người Valmont vẽ bằng bút chì, một bông hoa khô kẹp giữa, và một trang vẽ quầy quán trọ The Crooked Lantern có ghi: \"nhà của mình ở đây\". Mảnh giấy kẹp trong sổ: \"Đừng tin chiếc đồng hồ.\"",
		"icon": "res://assets/icons/letter.png",
	},
	"telegram": {
		"name": "Bức điện của cảnh sát Valmont",
		"desc": "\"KHÔNG CÓ AI TÊN LENA MORROW TỪNG ĐĂNG KÝ Ở ĐÂY. DUVAL.\" — Nhưng mọi lá thư của Lena đều đóng dấu bưu điện Valmont.",
		"icon": "res://assets/icons/letter.png",
	},
	"envelope": {
		"name": "Phong bì không ký tên",
		"desc": "Gửi đến Sài Gòn tuần trước. Bên trong là ảnh chị Lena — chụp năm 1953, nhưng chị không già đi một ngày nào. Mặt sau: \"Đến biệt thự Lumière trước đêm trăng tròn.\"",
		"icon": "res://assets/icons/photo_old.png",
	},
	"lena_letters": {
		"name": "Xấp thư của Lena",
		"desc": "Bảy lá thư chị viết cho Leon năm 1943, dán tem sẵn nhưng chưa từng được gửi. Lá cuối viết: \"Chị giấu chìa khoá phòng mình trong hộp trà sơn mài ở phòng khách, như hồi nhỏ hai đứa vẫn giấu kẹo.\"",
		"icon": "res://assets/icons/letter.png",
	},
	"bus_ticket": {
		"name": "Vé xe Sài Gòn – Đà Lạt",
		"desc": "Vé một chiều, ngày 2/9/1943, tên hành khách: Lena. Tìm thấy trong túi chiếc áo choàng ở sảnh.",
		"icon": "res://assets/icons/letter.png",
	},
	"key_brass": {
		"name": "Chìa khoá đồng khắc chữ L",
		"desc": "Lạnh ngắt, nằm dưới lớp trà khô. Đầu chìa khắc chữ \"L\" — chìa phòng của Lena trên lầu.",
		"icon": "res://assets/icons/key_brass.png",
	},
	"hairpin": {
		"name": "Kẹp tóc ngọc trai",
		"desc": "Chiếc kẹp tóc chị Lena hay cài. Đầu kẹp đủ mảnh để thử mở một ổ khoá nhỏ.",
		"icon": "res://assets/icons/hairpin.png",
	},
	"photo_old": {
		"name": "Tấm ảnh cũ",
		"desc": "Hai chị em đứng trước biệt thự Lumière, năm 1943. Mặt sau, nét chữ của Lena run rẩy: \"Đừng quay lại.\"",
		"icon": "res://assets/icons/photo_old.png",
	},
}

static func get_item(id: String) -> Dictionary:
	var d: Dictionary = ITEMS.get(id, {"name": id, "desc": "", "icon": ""}).duplicate()
	d["id"] = id
	return d
