class_name PlantLight
extends RefCounted
## 草や小物の小さな灯りを、粗い1枚の絵にまとめて床へ足す。草が増減するたびに、その周りだけ足し引きする。

const PIXELS_PER_TILE := GardenGround.LIGHT_PIXELS_PER_TILE

var texture: ImageTexture

var _size: Vector2i
var _light: PackedFloat32Array
var _is_dirty: bool = true


## tilesは、飾りの余白も含めたマス数。
func _init(tiles: Vector2i) -> void:
	_size = tiles * PIXELS_PER_TILE
	_light.resize(_size.x * _size.y * 3)
	texture = ImageTexture.create_from_image(_to_image())


## 灯りを足す。strengthを負にすると、同じ灯りを消せる。
func add(at: Vector3, color: Color, spread: float, strength: float = 1.0) -> void:
	var center := Vector2(at.x, at.z) * PIXELS_PER_TILE + Vector2(_size) * 0.5
	var reach := spread * PIXELS_PER_TILE
	var box := Rect2i(Vector2i(center - Vector2.ONE * reach * 2.0), Vector2i.ONE * int(reach * 4.0 + 1.0))
	box = box.intersection(Rect2i(Vector2i.ZERO, _size))
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var distance := Vector2(x + 0.5, y + 0.5).distance_squared_to(center) / (reach * reach)
			var amount := exp(-distance * 2.0) * strength
			var index := (y * _size.x + x) * 3
			_light[index] += color.r * amount
			_light[index + 1] += color.g * amount
			_light[index + 2] += color.b * amount
	_is_dirty = true


## 変わった分を絵へ反映する。1コマに1回だけ呼ぶ。
func refresh() -> void:
	if _is_dirty:
		_is_dirty = false
		texture.update(_to_image())


func _to_image() -> Image:
	var image := Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGBF, _light.to_byte_array())
	image.convert(Image.FORMAT_RGBA8)
	return image
