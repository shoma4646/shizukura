class_name GardenCamera
extends Camera3D
## 庭園を見下ろすカメラ。横に映すマス数と、見ている場所を指で変える。

const NARROWEST := 6.0
const WIDEST := 16.0
## 画面が庭より大きくても、端が切り欠きや指に隠れないよう、これだけは動かせる（マス）。
const SLACK := 2.5

## 庭の大きさ（マス）。
@export var garden_size: Vector2 = Vector2(15.0, 19.0)
## 横に映すマス数。
@export var tiles_across: float = 10.0
## ピントの合う範囲を、見ている場所から前後に何マスとるか。
@export var focus_depth: float = 6.6

## 見ている床の場所。
var focus: Vector3 = Vector3.ZERO


func _ready() -> void:
	keep_aspect = Camera3D.KEEP_HEIGHT
	get_viewport().size_changed.connect(refresh)
	refresh()


## 画面上の場所を、指定した高さの平面の座標に変える。
func plane_point(screen: Vector2, height: float) -> Vector3:
	var hit: Variant = Plane(Vector3.UP, height).intersects_ray(project_ray_origin(screen), project_ray_normal(screen))
	return hit if hit != null else focus


## 指が触れている床が、指と一緒に動くようにずらす。
func drag(from: Vector2, to: Vector2) -> void:
	focus += plane_point(from, 0.0) - plane_point(to, 0.0)
	refresh()


## 指の間の場所を中心に広げ縮めする。ratioが1より大きいと寄る。
func zoom(at: Vector2, ratio: float) -> void:
	var before := plane_point(at, 0.0)
	tiles_across = clampf(tiles_across / ratio, NARROWEST, WIDEST)
	refresh()
	focus += before - plane_point(at, 0.0)
	refresh()


## 今の画面の形に合わせて、位置とピントを決め直す。
func refresh() -> void:
	var screen := get_viewport().get_visible_rect().size
	var half := Vector2(tiles_across, tiles_across * screen.y / screen.x / basis.z.y) * 0.5
	var reach := (garden_size * 0.5 + Vector2.ONE * 0.5 - half).max(Vector2(0.0, SLACK))
	focus.x = clampf(focus.x, -reach.x, reach.x)
	focus.z = clampf(focus.z, -reach.y, reach.y)
	var distance := half.x / (tan(deg_to_rad(fov) * 0.5) * screen.x / screen.y)
	position = focus + basis.z * distance
	var blur := attributes as CameraAttributesPractical
	if blur != null:
		blur.dof_blur_far_distance = distance + focus_depth
		blur.dof_blur_near_distance = maxf(distance - focus_depth, 0.1)
