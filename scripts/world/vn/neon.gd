extends OmniLight3D
## Đèn tuýp cũ: thỉnh thoảng chớp tắt. tube = mesh ống đèn để đổi độ sáng theo.
@export var tube_path: NodePath
var _base := 1.0
var _t := 0.0
var _next := 3.0
var _blink := 0.0
var _tube: MeshInstance3D
func _ready() -> void:
	_base = light_energy
	if tube_path:
		_tube = get_node_or_null(tube_path)
	_next = randf_range(2.0, 6.0)
func _process(delta: float) -> void:
	_t += delta
	if _t > _next:
		_blink = randf_range(0.15, 0.6)
		_t = 0.0
		_next = randf_range(3.0, 9.0)
	var on := 1.0
	if _blink > 0.0:
		_blink -= delta
		on = 0.15 if fmod(_blink * 23.0, 1.0) > 0.45 else 1.0
	light_energy = _base * on
	if _tube and _tube.material_override:
		(_tube.material_override as StandardMaterial3D).emission_energy_multiplier = 2.5 * on
