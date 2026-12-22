## Tầng trệt mẫu (thu nhỏ ~2/3, theo ảnh Identity V): nhà 18 x 12 m, phòng ~6 x 6 m.
## Cùng định dạng với ManorLayout để manor_builder dựng được.

const FLOORS := {
	"ground": {"name": "Tầng trệt", "y": 0.0, "order": 1},
	"first": {"name": "Lầu 1", "y": 4.0, "order": 2},
}

const ROOMS := [
	{"id": "foyer", "name": "Sảnh chính", "floor": "ground", "rect": [-3, -9, 3, 0], "h": 7.6,
		"wall": "trial_wall", "floor_mat": "trial_floor", "detailed": true, "ceiling": true, "ceiling_mat": "trial_ceiling",
		"light": [Color(0.75, 0.82, 1.0), 0.9]},
	{"id": "hall_back", "name": "Hành lang sau", "floor": "ground", "rect": [-3, -12, 3, -9], "h": 4.0,
		"wall": "trial_wall", "floor_mat": "trial_floor", "detailed": true, "ceiling": true, "ceiling_mat": "trial_ceiling",
		"light": [Color(0.8, 0.85, 1.0), 0.5]},
	{"id": "drawing", "name": "Phòng khách", "floor": "ground", "rect": [-9, -6, -3, 0], "h": 4.0,
		"wall": "trial_wall", "floor_mat": "parquet2", "detailed": true, "ceiling": true, "ceiling_mat": "trial_ceiling",
		"light": [Color(1.0, 0.82, 0.62), 0.7]},
	{"id": "library", "name": "Thư viện", "floor": "ground", "rect": [-9, -12, -3, -6], "h": 4.0,
		"wall": "trial_wall", "floor_mat": "parquet", "detailed": true, "ceiling": true, "ceiling_mat": "trial_ceiling",
		"light": [Color(0.95, 0.8, 0.6), 0.6]},
	{"id": "dining", "name": "Phòng ăn", "floor": "ground", "rect": [3, -6, 9, 0], "h": 4.0,
		"wall": "trial_wall", "floor_mat": "trial_floor", "detailed": true, "ceiling": true, "ceiling_mat": "trial_ceiling",
		"light": [Color(0.8, 0.85, 1.0), 0.7]},
	{"id": "kitchen", "name": "Nhà bếp", "floor": "ground", "rect": [3, -12, 9, -6], "h": 4.0,
		"wall": "plaster", "floor_mat": "kitchen", "detailed": true, "ceiling": true,
		"light": [Color(0.95, 0.85, 0.7), 0.6]},
]

const DOORS := [
	["ground", 0.0, 0.0, 1.8, 3.0, "front", "FrontDoor"],
	["ground", -3.0, -3.0, 1.3, 2.6, "open", ""],
	["ground", 3.0, -3.0, 1.3, 2.6, "open", ""],
	["ground", 0.0, -9.0, 2.4, 3.2, "arch", ""],
	["ground", -3.0, -10.5, 1.2, 2.6, "open", ""],
	["ground", 3.0, -10.5, 1.2, 2.6, "open", ""],
	["ground", -6.0, -6.0, 1.6, 2.8, "arch", ""],
	["ground", 6.0, -6.0, 1.2, 2.6, "open", ""],
]

const STAIRS := [
	[Vector3(0, 0, -1.5), Vector3(0, 4.0, -7.6), 2.2],
]

const RAILINGS := [
	["first", -3, -7.6, -1.1, -7.6],
	["first", 1.1, -7.6, 3, -7.6],
]

const WINDOWS := [
	["ground", "s", "drawing", -6.0], ["ground", "w", "drawing", -3.0],
	["ground", "s", "dining", 6.0], ["ground", "e", "dining", -3.0],
	["ground", "w", "library", -9.0], ["ground", "n", "library", -6.0],
	["ground", "e", "kitchen", -9.0], ["ground", "n", "kitchen", 6.0],
	["ground", "s", "foyer", -1.9], ["ground", "s", "foyer", 1.9],
]

static func floor_y(f: String) -> float:
	return FLOORS[f]["y"]

static func room_at(pos: Vector3) -> Dictionary:
	var best := {}
	var best_dy := 99.0
	for r in ROOMS:
		var rc: Array = r["rect"]
		if pos.x < rc[0] or pos.x > rc[2] or pos.z < rc[1] or pos.z > rc[3]:
			continue
		var fy: float = floor_y(r["floor"])
		var h: float = r.get("h", 4.0)
		if pos.y < fy - 1.0 or pos.y > fy + h:
			continue
		var dy := absf(pos.y - fy)
		if dy < best_dy:
			best_dy = dy
			best = r
	return best

static func floor_of(pos: Vector3) -> String:
	return room_at(pos).get("floor", "ground")
