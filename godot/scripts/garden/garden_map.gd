class_name GardenMap
extends RefCounted
## 庭園のマス目。map.jsonを読み、マスと3D空間の座標を結び付ける。

const PIXELS_PER_TILE := 24
const SOLID := "#R*"

var rows: PackedStringArray
var size: Vector2i
var home: Vector2i


func _init(path: String) -> void:
	var data: Dictionary = (load(path) as JSON).data
	rows = PackedStringArray(data["rows"])
	size = Vector2i(rows[0].length(), rows.size())
	home = Vector2i(data["home"][0], data["home"][1])


## マスの記号。範囲の外は土として扱う。
func letter(tile: Vector2i) -> String:
	if not Rect2i(Vector2i.ZERO, size).has_point(tile):
		return "#"
	return rows[tile.y][tile.x]


func is_open(tile: Vector2i) -> bool:
	return not SOLID.contains(letter(tile))


## マスの中心の座標。小数も渡せる。庭園の中央が原点になる。
func to_world(tile: Vector2, height: float = 0.0) -> Vector3:
	var center := (Vector2(size) - Vector2.ONE) * 0.5
	return Vector3(tile.x - center.x, height, tile.y - center.y)


## 指定した記号のマスをすべて返す。
func find_tiles(letters: String) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			if letters.contains(rows[y][x]):
				found.append(Vector2i(x, y))
	return found
