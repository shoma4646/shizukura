class_name Ghost
extends Node3D
## タップした場所へ漂っていく浮遊霊。

const FRAME_COLUMNS := 4
const ROW_IDLE := 0
const ROW_SCARE := 1

@export var float_speed: float = 1.7
@export var scare_radius: float = 1.35

## trueの間は脅かす絵になり、光が強まる。
var is_scaring: bool = false

var _time: float = 0.0
var _destination: Vector3

@onready var _sprite: Sprite3D = $Sprite
@onready var _light: OmniLight3D = $Light
@onready var _sprite_height: float = _sprite.position.y
@onready var _light_energy: float = _light.light_energy


func _ready() -> void:
	_destination = position


func _process(delta: float) -> void:
	_time += delta
	var offset := _destination - position
	if absf(offset.x) > 0.05:
		_sprite.flip_h = offset.x > 0.0
	position = position.move_toward(_destination, float_speed * delta)
	_sprite.position.y = _sprite_height + sin(_time * 2.2) * 0.06
	var row := ROW_SCARE if is_scaring else ROW_IDLE
	_sprite.frame = row * FRAME_COLUMNS + int(_time * 5.0) % FRAME_COLUMNS
	var goal := _light_energy * (2.2 if is_scaring else 1.0 + sin(_time * 3.1) * 0.12)
	_light.light_energy = lerpf(_light.light_energy, goal, minf(delta * 8.0, 1.0))


func drift_to(point: Vector3) -> void:
	_destination = point


func can_scare(target: Vector3) -> bool:
	return position.distance_to(target) <= scare_radius
