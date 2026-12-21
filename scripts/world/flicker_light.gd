extends OmniLight3D
## Ánh nến chập chờn.

@export var flicker_amount := 0.25
@export var flicker_speed := 7.0

var _base := 1.0
var _noise := FastNoiseLite.new()
var _t := 0.0

func _ready() -> void:
	_base = light_energy
	_noise.seed = randi()
	_noise.frequency = 0.8

func _process(delta: float) -> void:
	_t += delta * flicker_speed
	light_energy = _base * (1.0 + _noise.get_noise_1d(_t) * flicker_amount * 2.0)
