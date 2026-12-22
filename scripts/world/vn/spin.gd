extends Node3D
## Quạt trần quay chậm.
@export var speed := 2.5
func _process(delta: float) -> void:
	rotate_y(speed * delta)
