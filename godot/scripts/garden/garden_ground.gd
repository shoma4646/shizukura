class_name GardenGround
extends Node3D
## 高さの絵を1ドットずつ立体に起こし、庭園の地面を作る。

## 1区画の大きさ（px）。Mobileの描画では1つのメッシュに当たる灯りが8個までなので、小さく分ける。
const CHUNK := 96
const PIXEL := 1.0 / GardenMap.PIXELS_PER_TILE
const LIGHT_PIXELS_PER_TILE := 4
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

@export var shape_texture: Texture2D
@export var material: ShaderMaterial

var _heights: PackedByteArray
var _size: Vector2i


## 地面を作る。lampsは床を照らす小さな灯りで、[位置, 色, 広がり（マス）]の並び。
func build(lamps: Array) -> void:
	var image := shape_texture.get_image()
	image.convert(Image.FORMAT_RGB8)
	_size = image.get_size()
	var data := image.get_data()
	_heights.resize(_size.x * _size.y)
	for index in _heights.size():
		_heights[index] = data[index * 3]
	material.set_shader_parameter("plant_light", _bake_light(lamps))
	for y in range(0, _size.y, CHUNK):
		for x in range(0, _size.x, CHUNK):
			var chunk := MeshInstance3D.new()
			chunk.mesh = _trace_chunk(Rect2i(x, y, CHUNK, CHUNK).intersection(Rect2i(Vector2i.ZERO, _size))).commit()
			chunk.material_override = material
			add_child(chunk)


func _height(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= _size.x or y >= _size.y:
		return 0
	return _heights[y * _size.x + x]


func _trace_chunk(area: Rect2i) -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_tops(surface, area)
	for side in SIDES:
		_add_sides(surface, area, side)
	surface.index()
	return surface


## 同じ高さが続く範囲を、横、縦の順に1枚へまとめる。
func _add_tops(surface: SurfaceTool, area: Rect2i) -> void:
	var growing := {}
	for y in range(area.position.y, area.end.y + 1):
		var row := {}
		if y < area.end.y:
			var x := area.position.x
			while x < area.end.x:
				var level := _height(x, y)
				var start := x
				while x < area.end.x and _height(x, y) == level:
					x += 1
				var key := Vector3i(start, x, level)
				row[key] = growing.get(key, y)
		for key: Vector3i in growing:
			if not row.has(key):
				_add_top(surface, Rect2i(key.x, growing[key], key.y - key.x, y - growing[key]), key.z)
		growing = row


func _add_top(surface: SurfaceTool, area: Rect2i, level: int) -> void:
	var corners: Array[Vector2i] = [
		area.position, Vector2i(area.end.x, area.position.y), area.end, Vector2i(area.position.x, area.end.y)
	]
	for index: int in [0, 1, 2, 0, 2, 3]:
		surface.set_normal(Vector3.UP)
		surface.set_uv(Vector2(corners[index]) / Vector2(_size))
		surface.set_uv2(Vector2.ZERO)
		surface.add_vertex(_point(corners[index], level))


## 隣より高いところに、側面の板を張る。
func _add_sides(surface: SurfaceTool, area: Rect2i, side: Vector2i) -> void:
	var step := Vector2i(absi(side.y), absi(side.x))
	var across := Vector2i.ONE - step
	var length := area.size.x * step.x + area.size.y * step.y
	for line in area.size.x * across.x + area.size.y * across.y:
		var start := area.position + across * line
		var begin := 0
		while begin < length:
			var here := start + step * begin
			var top := _height(here.x, here.y)
			var bottom := _height(here.x + side.x, here.y + side.y)
			var end := begin + 1
			while end < length:
				var next := start + step * end
				if _height(next.x, next.y) != top or _height(next.x + side.x, next.y + side.y) != bottom:
					break
				end += 1
			if top > bottom:
				_add_side(surface, here, step * (end - begin), side, top, bottom)
			begin = end


func _add_side(
	surface: SurfaceTool, from: Vector2i, span: Vector2i, side: Vector2i, top: int, bottom: int
) -> void:
	var edge := Vector2i(maxi(side.x, 0), maxi(side.y, 0))
	var a := from + edge
	var b := a + span
	# どちら向きの面でも、外から見て時計回りになるように並べる
	if side.x < 0 or side.y > 0:
		var swap := a
		a = b
		b = swap
	var inward := Vector2(from) + Vector2(0.5, 0.5)
	var normal := Vector3(side.x, 0.0, side.y)
	var corners: Array = [[a, bottom], [b, bottom], [b, top], [a, top]]
	for index: int in [0, 1, 2, 0, 2, 3]:
		var corner: Vector2i = corners[index][0]
		var level: int = corners[index][1]
		var along := Vector2(corner) * Vector2(span.sign()) + inward * (Vector2.ONE - Vector2(span.sign()))
		surface.set_normal(normal)
		surface.set_uv(along / Vector2(_size))
		surface.set_uv2(Vector2(corner.x + corner.y, level) / 48.0)
		surface.add_vertex(_point(corner, level))


func _point(pixel: Vector2i, level: int) -> Vector3:
	var flat := (Vector2(pixel) - Vector2(_size) * 0.5) * PIXEL
	return Vector3(flat.x, level * PIXEL, flat.y)


## 草の灯りは数が多く、1つずつ光源にすると重いので、粗い絵にまとめて床へ足す。
func _bake_light(lamps: Array) -> ImageTexture:
	var size := _size / GardenMap.PIXELS_PER_TILE * LIGHT_PIXELS_PER_TILE
	var light := PackedVector3Array()
	light.resize(size.x * size.y)
	for lamp: Array in lamps:
		var flat := Vector2(lamp[0].x, lamp[0].z) * LIGHT_PIXELS_PER_TILE + Vector2(size) * 0.5
		var color := Vector3(lamp[1].r, lamp[1].g, lamp[1].b)
		var reach: float = lamp[2] * LIGHT_PIXELS_PER_TILE
		var box := Rect2i(Vector2i(flat - Vector2.ONE * reach * 2.0), Vector2i.ONE * int(reach * 4.0 + 1.0))
		box = box.intersection(Rect2i(Vector2i.ZERO, size))
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var distance := Vector2(x + 0.5, y + 0.5).distance_to(flat) / reach
				light[y * size.x + x] += color * exp(-distance * distance * 2.0)
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	for y in size.y:
		for x in size.x:
			var value := light[y * size.x + x]
			image.set_pixel(x, y, Color(value.x, value.y, value.z).clamp())
	return ImageTexture.create_from_image(image)
