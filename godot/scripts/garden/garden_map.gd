class_name GardenMap
extends RefCounted
## 庭園のマス目。map.jsonを読み、マスと3D空間の座標を結び付ける。

const PIXELS_PER_TILE := 24
const SOLID := "#R*FW"
## 光る土の記号。掘ると草の種が出る。
const SEEDS := "*FW"

var rows: PackedStringArray
var size: Vector2i
var home: Vector2i
## 遊ぶ範囲の外側にある飾りのマス数。
var margin: Vector2i


func _init(path: String) -> void:
	var data: Dictionary = (load(path) as JSON).data
	rows = PackedStringArray(data["rows"])
	size = Vector2i(rows[0].length(), rows.size())
	home = Vector2i(data["home"][0], data["home"][1])
	margin = Vector2i(data["margin"][0], data["margin"][1])


## マスの記号。範囲の外は土として扱う。
func letter(tile: Vector2i) -> String:
	if not Rect2i(Vector2i.ZERO, size).has_point(tile):
		return "#"
	return rows[tile.y][tile.x]


func is_open(tile: Vector2i) -> bool:
	return not SOLID.contains(letter(tile))


## 掘れる土か。岩と、範囲の外は掘れない。
func is_soil(tile: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(tile) and not is_open(tile) and letter(tile) != "R"


func open_tile(tile: Vector2i) -> void:
	var row := rows[tile.y]
	rows[tile.y] = row.substr(0, tile.x) + "." + row.substr(tile.x + 1)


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


func open_tiles() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			if is_open(Vector2i(x, y)):
				found.append(Vector2i(x, y))
	return found
