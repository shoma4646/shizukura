class_name Student
extends Node3D
## 懐中電灯を持って教室を見回る学生。幽霊を見ると、すくんでから逃げる。

signal escaped

enum State { WALK, SCARED, FLEE }

const FRAME_COLUMNS := 4
const ROW_DOWN := 0
const ROW_SIDE := 1
const ROW_UP := 2
const ROW_SCARED := 3

## 懐中電灯の光源を体の前に出す距離（m）。体の内側に置くと自分の影で光が消える。
const FLASHLIGHT_REACH := 0.35

@export var walk_speed: float = 0.9
@export var flee_speed: float = 2.6
@export var scared_seconds: float = 1.1
## 入口から始まる巡回路。逃げるときは寄り道を省いて逆にたどる。
@export var route: PackedVector3Array

var state: State = State.WALK

var _target_index: int = 1
var _animation_time: float = 0.0
var _scared_left: float = 0.0
var _facing: Vector3 = Vector3.LEFT

@onready var _sprite: Sprite3D = $Sprite
@onready var _flashlight: SpotLight3D = $Flashlight


func _ready() -> void:
	restart()


func _process(delta: float) -> void:
	_animation_time += delta
	match state:
		State.WALK:
			_advance(walk_speed, delta)
		State.SCARED:
			_scared_left -= delta
			if _scared_left <= 0.0:
				_start_fleeing()
		State.FLEE:
			_advance(flee_speed, delta)
	_update_sprite()
	_update_flashlight(delta)


## 入口の位置。
func entrance() -> Vector3:
	return route[0]


## 入口に戻して巡回をやり直す。
func restart() -> void:
	state = State.WALK
	_target_index = 1
	if not route.is_empty():
		position = route[0]


## 驚かせる。巡回中だけ効く。
func scare() -> void:
	if state != State.WALK:
		return
	state = State.SCARED
	_scared_left = scared_seconds


func _advance(speed: float, delta: float) -> void:
	if route.size() < 2:
		return
	var target := route[_target_index]
	var offset := target - position
	if offset.length() > 0.01:
		_facing = offset.normalized()
	position = position.move_toward(target, speed * delta)
	if not position.is_equal_approx(target):
		return
	if state == State.WALK:
		_target_index = (_target_index + 1) % route.size()
	elif _target_index == 0:
		escaped.emit()
	else:
		_target_index = maxi(_first_visit(target) - 1, 0)


## 直前と次の巡回点のうち、入口に近いほうへ向かう。
func _start_fleeing() -> void:
	state = State.FLEE
	var previous := route[posmod(_target_index - 1, route.size())]
	_target_index = mini(_first_visit(previous), _first_visit(route[_target_index]))


## 同じ点を何度も通る巡回路で、逃げ道が遠回りにならないよう最初に通る番号を返す。
func _first_visit(point: Vector3) -> int:
	return route.find(point)


func _update_sprite() -> void:
	var frames_per_second := 7.0
	var row := ROW_SIDE
	if state == State.SCARED:
		row = ROW_SCARED
		frames_per_second = 16.0
	elif absf(_facing.x) < absf(_facing.z):
		row = ROW_DOWN if _facing.z > 0.0 else ROW_UP
	if state == State.FLEE:
		frames_per_second = 14.0
	# 横向きの絵は左向きで描いてある
	_sprite.flip_h = row == ROW_SIDE and _facing.x > 0.0
	var column := int(_animation_time * frames_per_second) % FRAME_COLUMNS
	_sprite.frame = row * FRAME_COLUMNS + column


func _update_flashlight(delta: float) -> void:
	var direction := (_facing + Vector3.DOWN * 0.42).normalized()
	var goal := Basis.looking_at(direction)
	_flashlight.basis = _flashlight.basis.slerp(goal, minf(delta * 7.0, 1.0)).orthonormalized()
	var forward := -_flashlight.basis.z
	forward.y = 0.0
	_flashlight.position = (
		forward.normalized() * FLASHLIGHT_REACH + Vector3.UP * _flashlight.position.y
	)
