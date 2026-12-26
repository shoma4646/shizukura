extends Node3D
## 教室の試作。床をタップすると幽霊が漂っていき、近づいた学生が逃げ出す。

const RESPAWN_SECONDS := 1.6

## タップを受け付ける床の範囲（部屋の中心からの距離、m）。
@export var floor_half_extent: float = 2.2

@onready var _camera: Camera3D = $Camera
@onready var _student: Student = $Student
@onready var _ghost: Ghost = $Ghost


func _ready() -> void:
	_student.escaped.connect(_on_student_escaped)


func _process(_delta: float) -> void:
	var near := _student.visible and _ghost.can_scare(_student.position)
	if near:
		_student.scare()
	_ghost.is_scaring = near or _student.state == Student.State.SCARED


func _unhandled_input(event: InputEvent) -> void:
	# タッチはエンジンがマウス操作にも変換するため、マウス側だけを見れば両方に効く
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var hit: Variant = floor_point(click.position)
	if hit != null:
		_ghost.drift_to(hit)


## 画面上の位置を床の座標に変換する。部屋の外ならnullを返す。
func floor_point(screen_position: Vector2) -> Variant:
	var origin := _camera.project_ray_origin(screen_position)
	var direction := _camera.project_ray_normal(screen_position)
	var hit: Variant = Plane.PLANE_XZ.intersects_ray(origin, direction)
	if hit == null:
		return null
	if maxf(absf(hit.x), absf(hit.z)) > floor_half_extent:
		return null
	return hit


func _on_student_escaped() -> void:
	_student.visible = false
	_student.set_process(false)
	await get_tree().create_timer(RESPAWN_SECONDS).timeout
	# 幽霊が入口にいる間に戻すと、入った直後に驚いて出ていくのを繰り返す
	while _ghost.can_scare(_student.entrance()):
		await get_tree().process_frame
	_student.restart()
	_student.visible = true
	_student.set_process(true)
