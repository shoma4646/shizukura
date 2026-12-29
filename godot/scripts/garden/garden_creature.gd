class_name GardenCreature
extends MeshInstance3D
## 庭園のドット絵1体。道順をもらうと往復し、もらわなければその場で動く。

const SHADOW_HEIGHT := 0.055

## 全員が同じ板を使う。別々に持つと、数が増えたときにまとめて描けない。
static var _quad: QuadMesh
static var _shadow_quad: QuadMesh
static var _shadow_material: StandardMaterial3D

## 歩く速さ（マス/秒）。
var speed: float = 0.0
var route: PackedVector3Array
## 次の行き先を返す関数。道順を決めず、気ままに歩かせるときに使う。
var wander: Callable

var _target: Vector3
var _next: int = 1
var _step: int = 1
var _rest: float = 0.0


## 絵の位置と動きの速さを決める。
func setup(cell: Array, material: Material, frame_rate: float, phase: float) -> void:
	if _quad == null:
		_quad = QuadMesh.new()
	mesh = _quad
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 絵の大きさはシェーダーで決まるため、画面外の判定に使う範囲は別に渡す
	custom_aabb = AABB(Vector3(-2.0, -0.5, -3.0), Vector3(4.0, 4.0, 4.0))
	change_cell(cell)
	set_instance_shader_parameter("frame_rate", frame_rate)
	set_instance_shader_parameter("phase", phase)


## 足元の影を足す。
func add_shadow(texture: Texture2D, width: float) -> void:
	if _shadow_quad == null:
		_shadow_material = StandardMaterial3D.new()
		_shadow_material.albedo_texture = texture
		_shadow_material.albedo_color = Color(0.03, 0.01, 0.06, 0.62)
		_shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow_quad = QuadMesh.new()
		_shadow_quad.orientation = PlaneMesh.FACE_Y
		_shadow_quad.size = Vector2(1.0, 0.6)
	var shadow := MeshInstance3D.new()
	shadow.mesh = _shadow_quad
	shadow.material_override = _shadow_material
	shadow.scale = Vector3(width, 1.0, width)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position.y = SHADOW_HEIGHT
	add_child(shadow)


## 絵の種類を差し替える。
func change_cell(cell: Array) -> void:
	set_instance_shader_parameter("cell", Vector4(cell[0], cell[1], cell[2], cell[3]))


## 行き先の向きに絵を合わせる。
func face(point: Vector3) -> void:
	if absf(point.x - position.x) > 0.05:
		set_instance_shader_parameter("flip", 1.0 if point.x < position.x else 0.0)


## 道順の端から端まで往復させる。
func patrol(points: PackedVector3Array, walk_speed: float) -> void:
	route = points
	speed = walk_speed
	position = route[0]
	face(route[1])
	_target = route[1]


## 行き先を選ぶ関数を渡し、気ままに歩かせる。
func roam(chooser: Callable, walk_speed: float) -> void:
	wander = chooser
	speed = walk_speed
	_target = position


func _process(delta: float) -> void:
	if speed <= 0.0:
		return
	if _rest > 0.0:
		_rest -= delta
		return
	position = position.move_toward(_target, speed * delta)
	if position.is_equal_approx(_target):
		_choose_target()


func _choose_target() -> void:
	if wander.is_valid():
		_target = wander.call(position)
		_rest = randf() * 0.5
	else:
		if _next + _step < 0 or _next + _step >= route.size():
			_step = -_step
		_next += _step
		_target = route[_next]
	face(_target)
