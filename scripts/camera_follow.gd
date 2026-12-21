extends Camera3D

@export var target: Node3D                   # nhân vật để camera đi theo
@export var offset := Vector3(0, 8, 6)       # cao 8m, lùi sau 6m → góc nhìn chéo
@export var smooth := 5.0                    # độ mượt khi đi theo

func _ready() -> void:
	if target:
		global_position = target.global_position + offset
		look_at(target.global_position + Vector3(0, 1, 0))

func _process(delta: float) -> void:
	if target == null:
		return
	var wanted := target.global_position + offset
	global_position = global_position.lerp(wanted, smooth * delta)
