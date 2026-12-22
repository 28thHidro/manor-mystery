class_name ManorLayout
## Sơ đồ biệt thự Lumière — một nguồn dữ liệu duy nhất cho:
##   • manor_builder.gd  dựng tường, sàn, cửa, cầu thang 3D
##   • map_view.gd       vẽ bản đồ kiểu bản vẽ kỹ thuật
## Toạ độ (mét): X đông(+)/tây(−), Z nam(+)/bắc(−). Cổng ở phía nam, nhà ở phía bắc.
## rect = [x0, z0, x1, z1]. Cạnh: "n" (z0), "s" (z1), "w" (x0), "e" (x1).

const FLOORS := {
	"cellar": {"name": "Hầm", "y": -4.0, "order": 0},
	"ground": {"name": "Tầng trệt", "y": 0.0, "order": 1},
	"first": {"name": "Lầu 1", "y": 4.6, "order": 2},
	"attic": {"name": "Gác mái", "y": 9.2, "order": 3},
}

## wall/floor: tên vật liệu trong manor_builder. h: chiều cao tường.
## open: [[cạnh, từ, đến]] đoạn không xây tường (từ/đến theo trục chạy dọc cạnh).
## holes: lỗ trên sàn cho cầu thang. light: màu + độ sáng đèn trần.
const ROOMS := [
	# ---------------- Sân vườn ----------------
	{"id": "road", "name": "Con dốc trước cổng", "floor": "ground", "rect": [-16, 24, 16, 31],
		"outdoor": true, "ground": "gravel"},
	{"id": "garden", "name": "Vườn trước", "floor": "ground", "rect": [-16, 0, 16, 24],
		"outdoor": true, "ground": "grass"},
	# ---------------- Tầng trệt ----------------
	{"id": "foyer", "name": "Sảnh chính", "floor": "ground", "rect": [-4, -10.5, 4, 0], "h": 9.2,
		"wall": "green", "floor_mat": "marble", "open": [["n", -4, 4]], "light": [Color(1, 0.8, 0.55), 1.6]},
	{"id": "hall_back", "name": "Hành lang sau", "floor": "ground", "rect": [-4, -12, 4, -10.5],
		"wall": "green", "floor_mat": "marble", "open": [["s", -4, 4]]},
	{"id": "drawing", "name": "Phòng khách", "floor": "ground", "rect": [-14, -8, -4, 0],
		"wall": "red", "floor_mat": "parquet2", "light": [Color(1, 0.7, 0.45), 1.0]},
	{"id": "library", "name": "Thư viện", "floor": "ground", "rect": [-14, -18, -4, -8],
		"wall": "green", "floor_mat": "parquet", "light": [Color(0.9, 0.75, 0.55), 0.8]},
	{"id": "dining", "name": "Phòng ăn", "floor": "ground", "rect": [4, -8, 14, 0],
		"wall": "cream", "floor_mat": "parquet2", "light": [Color(1, 0.78, 0.5), 1.0]},
	{"id": "kitchen", "name": "Nhà bếp", "floor": "ground", "rect": [4, -18, 14, -8],
		"wall": "plaster", "floor_mat": "kitchen", "holes": [[11.6, -16.5, 13.6, -9.5]],
		"light": [Color(0.95, 0.8, 0.6), 0.8]},
	{"id": "study", "name": "Phòng làm việc", "floor": "ground", "rect": [-4, -18, 4, -12],
		"wall": "blue", "floor_mat": "parquet", "light": [Color(0.9, 0.75, 0.55), 0.7]},
	# ---------------- Lầu 1 ----------------
	{"id": "gallery", "name": "Hành lang tranh", "floor": "first", "rect": [-14, -13, 14, -10.5],
		"wall": "red", "floor_mat": "parquet", "open": [["s", -4, 4]], "light": [Color(1, 0.75, 0.5), 0.8]},
	{"id": "lena_room", "name": "Phòng của Lena", "floor": "first", "rect": [-14, -10.5, -4, 0],
		"wall": "lena_paper", "floor_mat": "lena_floor", "light": [Color(1, 0.8, 0.62), 0.12], "detailed": true},
	{"id": "music", "name": "Phòng nhạc", "floor": "first", "rect": [4, -10.5, 14, 0],
		"wall": "blue", "floor_mat": "parquet2", "light": [Color(0.8, 0.8, 1.0), 0.7]},
	{"id": "master", "name": "Phòng ngủ chính", "floor": "first", "rect": [-14, -18, -2, -13],
		"wall": "red", "floor_mat": "parquet", "light": [Color(1, 0.7, 0.45), 0.6]},
	{"id": "attic_stair", "name": "Cầu thang gác mái", "floor": "first", "rect": [-2, -18, 6, -13],
		"wall": "plaster", "floor_mat": "planks"},
	{"id": "guest", "name": "Phòng khách trọ", "floor": "first", "rect": [6, -18, 14, -13],
		"wall": "green", "floor_mat": "parquet", "light": [Color(1, 0.8, 0.6), 0.6]},
	# ---------------- Gác mái ----------------
	{"id": "attic", "name": "Gác mái", "floor": "attic", "rect": [-14, -18, 14, 0], "h": 1.2,
		"wall": "planks_wall", "floor_mat": "planks", "holes": [[-1.2, -17.6, 5.6, -16.2]],
		"light": [Color(0.8, 0.7, 0.55), 0.5], "roof": true},
	# ---------------- Hầm ----------------
	{"id": "cellar", "name": "Hầm rượu", "floor": "cellar", "rect": [4, -18, 14, -8], "h": 4.0,
		"wall": "cellar", "floor_mat": "cellar", "light": [Color(0.7, 0.6, 0.45), 0.5]},
]

## Cửa: [tầng, x, z, rộng, cao, loại, id]
## loại: arch (vòm trống), open (cửa mở sẵn), locked / lockpick (có khoá), front (cửa chính), gate
const DOORS := [
	["ground", 0.0, 0.0, 2.0, 3.2, "front", "FrontDoor"],
	["ground", -4.0, -4.0, 1.4, 2.8, "open", ""],
	["ground", 4.0, -4.0, 1.4, 2.8, "open", ""],
	["ground", -4.0, -11.25, 1.2, 2.6, "arch", ""],
	["ground", 4.0, -11.25, 1.2, 2.6, "open", ""],
	["ground", -2.6, -12.0, 1.2, 2.6, "open", ""],
	["ground", -9.0, -8.0, 1.8, 2.9, "arch", ""],
	["ground", 7.0, -8.0, 1.2, 2.6, "open", ""],
	["first", -9.0, -10.5, 1.2, 2.6, "locked", "LenaDoor"],
	["first", 9.0, -10.5, 1.2, 2.6, "open", ""],
	["first", -8.0, -13.0, 1.2, 2.6, "open", ""],
	["first", 0.0, -13.0, 1.2, 2.6, "lockpick", "AtticDoor"],
	["first", 10.0, -13.0, 1.2, 2.6, "open", ""],
]

## Cầu thang: [từ, đến, rộng] — chạy thẳng theo trục X hoặc Z
const STAIRS := [
	[Vector3(0, 0, -2.6), Vector3(0, 4.6, -10.5), 2.4],          # cầu thang chính ở sảnh
	[Vector3(-1.2, 4.6, -16.9), Vector3(5.6, 9.2, -16.9), 1.3],   # lên gác mái
	[Vector3(12.6, 0, -9.6), Vector3(12.6, -4.0, -16.5), 1.9],    # xuống hầm
]

## Lan can: [tầng, x0, z0, x1, z1]
const RAILINGS := [
	["first", -4, -10.5, -1.2, -10.5],
	["first", 1.2, -10.5, 4, -10.5],
	["attic", -1.2, -16.2, 5.6, -16.2],
	["attic", -1.2, -17.6, -1.2, -16.2],
	["ground", 11.6, -16.5, 11.6, -9.6],
	["ground", 11.6, -16.5, 13.6, -16.5],
]

## Cửa sổ trên tường ngoài: [tầng, cạnh của phòng, id phòng, vị trí dọc cạnh]
const WINDOWS := [
	["ground", "s", "drawing", -11.5], ["ground", "s", "drawing", -6.5], ["ground", "w", "drawing", -4.0],
	["ground", "s", "dining", 6.5], ["ground", "s", "dining", 11.5], ["ground", "e", "dining", -4.0],
	["ground", "w", "library", -13.0], ["ground", "n", "library", -9.0],
	["ground", "e", "kitchen", -13.0], ["ground", "n", "kitchen", 7.0],
	["ground", "n", "study", 0.0],
	["first", "s", "lena_room", -11.0], ["first", "s", "lena_room", -7.0], ["first", "w", "lena_room", -4.5],
	["first", "s", "music", 7.0], ["first", "s", "music", 11.0], ["first", "e", "music", -4.0],
	["first", "n", "master", -10.0], ["first", "w", "master", -15.5],
	["first", "n", "guest", 10.0],
	["ground", "s", "foyer", -2.8], ["ground", "s", "foyer", 2.8],
]

static func floor_y(f: String) -> float:
	return FLOORS[f]["y"]

## Phòng chứa điểm (x, z) ở tầng gần độ cao y nhất
static func room_at(pos: Vector3) -> Dictionary:
	var best := {}
	var best_dy := 99.0
	for r in ROOMS:
		var rc: Array = r["rect"]
		if pos.x < rc[0] or pos.x > rc[2] or pos.z < rc[1] or pos.z > rc[3]:
			continue
		var fy: float = floor_y(r["floor"])
		var h: float = r.get("h", 4.6) + (3.2 if r.get("roof", false) else 0.0)
		if pos.y < fy - 1.0 or pos.y > fy + h:
			continue
		var dy := absf(pos.y - fy)
		if dy < best_dy:
			best_dy = dy
			best = r
	return best

static func floor_of(pos: Vector3) -> String:
	var r := room_at(pos)
	return r.get("floor", "ground")
