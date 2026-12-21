extends Node3D
## Giá đỡ camera: bám theo nhân vật, kéo nửa phải màn hình để xoay.

@export var target: CharacterBody3D
@export var follow_smooth := 8.0      # độ mượt khi bám theo
@export var rotate_speed := 0.006     # độ nhạy xoay (radian mỗi pixel)
@export var height := 1.0             # điểm nhìn: ngang ngực nhân vật

@onready var arm: SpringArm3D = $SpringArm3D

var _touch_index := -1

func _ready() -> void:
	if target:
		global_position = target.global_position + Vector3.UP * height
		arm.add_excluded_object(target.get_rid())   # camera không va vào chính nhân vật

func _process(delta: float) -> void:
	if target:
		var wanted := target.global_position + Vector3.UP * height
		global_position = global_position.lerp(wanted, follow_smooth * delta)

func _unhandled_input(event: InputEvent) -> void:
	var half := get_viewport().get_visible_rect().size.x * 0.5
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1 and event.position.x >= half:
			_touch_index = event.index
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
	elif event is InputEventScreenDrag and event.index == _touch_index:
		rotation.y -= event.relative.x * rotate_speed
