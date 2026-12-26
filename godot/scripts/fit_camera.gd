class_name FitCamera
extends Camera3D
## 画面の縦横比が変わっても、部屋全体が収まるように距離を決める。

## 画面に収める範囲（m）。
@export var framed_bounds: AABB = AABB(Vector3(-2.7, 0.0, -2.7), Vector3(5.4, 2.6, 5.4))
@export var look_target: Vector3 = Vector3(0.0, 0.85, 0.0)
## 範囲の外側に残す余白の割合。
@export var margin: float = 0.02

## ピントの合う範囲を、注視点から前後に何mとるか。
@export var focus_depth: float = 2.3


func _ready() -> void:
	get_viewport().size_changed.connect(fit)
	fit()


## 今の画面に合わせて、カメラの位置とピントを決め直す。
func fit() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	keep_aspect = Camera3D.KEEP_HEIGHT
	var slope_y := tan(deg_to_rad(fov) * 0.5) / (1.0 + margin)
	var slope_x := slope_y * viewport_size.x / viewport_size.y
	var distance := 0.0
	# 手前の角ほど大きく写るため、角ごとに必要な距離を出して最大をとる
	for index in 8:
		var corner := (framed_bounds.get_endpoint(index) - look_target) * basis
		var needed := maxf(absf(corner.x) / slope_x, absf(corner.y) / slope_y)
		distance = maxf(distance, needed + corner.z)
	position = look_target + basis.z * distance
	var blur := attributes as CameraAttributesPractical
	if blur != null:
		blur.dof_blur_far_distance = distance + focus_depth
		blur.dof_blur_near_distance = maxf(distance - focus_depth, 0.1)
