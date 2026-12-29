extends GardenStage
## 魔女の地下庭園の完成形の絵。遊びのルールは入っておらず、生き物は決まった動きをするだけ。

const MAP_PATH := "res://assets/garden/map.json"
const DIRECTIONS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
## 草の記号ごとの絵と灯りの色。
const PLANTS := {
	"g": ["grass_leaf", MINT],
	"f": ["grass_fire", EMBER],
	"w": ["grass_water", AZURE],
	"s": ["sprout_leaf", MINT],
}

@export var ember_mesh: Mesh

@onready var _ground: GardenGround = $Ground


func _ready() -> void:
	# 撮り直しても同じ絵になるよう、乱数を固定する
	seed(7)
	_map = GardenMap.new(MAP_PATH)
	_load_cells()
	var lamps: Array = []
	_plant_grass(lamps)
	_place_props(lamps)
	_ground.build(lamps)
	_place_witch()
	_place_creatures()


func _plant_grass(lamps: Array) -> void:
	for symbol: String in PLANTS:
		for tile in _map.find_tiles(symbol):
			_place(PLANTS[symbol][0], _wall_spot(tile), 3.5)
			lamps.append([_map.to_world(tile), PLANTS[symbol][1] * 0.62, 1.15])
	for tile in _map.find_tiles("*"):
		lamps.append([_map.to_world(tile), MINT * 0.5, 0.8])


func _place_props(lamps: Array) -> void:
	var home := Vector2(_map.home)
	_place("shelf", home + Vector2(-1.3, -1.15), 0.0)
	_place("cauldron", home + Vector2(1.55, -0.35), 6.0, 0.0, 1.5)
	for offset: Vector2 in [Vector2(-1.85, 0.75), Vector2(0.1, -1.3), Vector2(1.95, 1.1)]:
		_place("candles", home + offset, 7.0)
		lamps.append([_map.to_world(home + offset), EMBER * 0.7, 0.9])
	var crystals: Array[Vector2] = [
		Vector2(0.1, 0.4), Vector2(13.9, 8.6), Vector2(4.6, 12.8), Vector2(14.0, 17.3), Vector2(-2.6, -2.2),
		Vector2(16.9, -1.0), Vector2(-2.7, 19.8), Vector2(16.6, 19.6), Vector2(6.9, -2.4), Vector2(5.0, 20.3),
	]
	for tile in crystals:
		_place("crystal", tile, 0.0, SOIL_TOP)
		lamps.append([_map.to_world(tile), VIOLET * 0.75, 1.3])
	for tile: Vector2 in [Vector2(-0.45, 2.2), Vector2(14.3, 13.2)]:
		_place("lantern", tile, 5.0, SOIL_TOP)
		lamps.append([_map.to_world(tile), EMBER * 0.9, 1.4])


func _place_witch() -> void:
	_place("witch", Vector2(_map.home) + Vector2(0.0, 0.45), 4.0, 0.0, 1.2)


func _place_creatures() -> void:
	var stag := _place("stag", Vector2(2, 16), 5.0, 0.0, 1.9)
	stag.patrol(_path([Vector2(2.0, 16.4), Vector2(3.8, 15.6)]), 0.32)
	_add_lamp(stag, MINT, 1.5, 3.4, 1.5)
	var lion := _place("lion", Vector2(11, 3), 6.0, 0.0, 1.8)
	lion.patrol(_path([Vector2(9.9, 3.3), Vector2(11.4, 2.8)]), 0.3)
	_add_lamp(lion, FLAME, 2.4, 4.2, 1.1)
	_add_embers(lion, Vector3(0.0, 1.5, 0.0), 14)

	var trail := [Vector2(-3, 3), Vector2(3, 3.05), Vector2(3.1, 4.9), Vector2(1.1, 5), Vector2(1, 9), Vector2(3, 9)]
	for index in 3:
		var hunter := _place("hunter", Vector2.ZERO, 7.0, 0.0, 0.9)
		var start := [Vector2(2.4, 3.0), Vector2(0.9, 3.1), Vector2(-0.8, 3.0)][index] as Vector2
		hunter.patrol(_path([start] + trail.slice(1)), 0.34)
		if index < 2:
			_add_lamp(hunter, FLAME, 1.7, 3.8, 1.7)

	for points: Array in [
		[Vector2(10.6, 16.0), Vector2(12.4, 16.6)], [Vector2(12.6, 15.0), Vector2(11.0, 14.9)], [Vector2(12.2, 17.0), Vector2(10.4, 17.0)]
	]:
		_place("zombie", points[0], 4.0, 0.0, 0.9).patrol(_path(points), 0.16)
	_add_lamp(_creatures.get_child(-1), Color(0.7, 0.95, 0.4), 0.9, 3.4, 1.6)

	var imps := {
		"imp_leaf": [[2, 1], [5, 1], [6, 13], [8, 15], [2, 12], [9, 9], [1, 14], [12, 12]],
		"imp_fire": [[7, 5], [11, 6], [8, 4], [11, 7]],
		"imp_water": [[1, 7], [2, 9], [4, 17]],
	}
	for kind: String in imps:
		for tile: Array in imps[kind]:
			assert(_map.is_open(Vector2i(tile[0], tile[1])), "使い魔が土の中にいる: %s" % [tile])
			var imp := _place(kind, Vector2(tile[0], tile[1]), randf_range(8.0, 10.0), 0.0, 0.7)
			imp.roam(_next_step, randf_range(0.7, 1.0))


func _path(tiles: Array) -> PackedVector3Array:
	var points := PackedVector3Array()
	for tile: Vector2 in tiles:
		points.append(_map.to_world(tile))
	return points


## 今いるマスから、歩ける隣のマスを1つ選ぶ。
func _next_step(from: Vector3) -> Vector3:
	var origin := _map.to_world(Vector2.ZERO)
	var tile := Vector2i(roundi(from.x - origin.x), roundi(from.z - origin.z))
	var choices: Array[Vector2i] = []
	for direction in DIRECTIONS:
		if _map.is_open(tile + direction) and tile + direction != _map.home:
			choices.append(tile + direction)
	if choices.is_empty():
		return from
	var jitter := Vector2(randf_range(-0.14, 0.14), randf_range(0.05, 0.16))
	return _map.to_world(Vector2(choices.pick_random()) + jitter)


## 火の粉。
func _add_embers(parent: Node3D, offset: Vector3, amount: int) -> void:
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motion.emission_sphere_radius = 0.6
	motion.direction = Vector3.UP
	motion.spread = 25.0
	motion.gravity = Vector3(0.0, 0.25, -0.2)
	motion.initial_velocity_min = 0.15
	motion.initial_velocity_max = 0.5
	motion.color = Color(1.0, 0.55, 0.2)
	var embers := GPUParticles3D.new()
	embers.amount = amount
	embers.lifetime = 1.8
	embers.preprocess = 1.8
	embers.process_material = motion
	embers.draw_pass_1 = ember_mesh
	embers.position = offset
	parent.add_child(embers)
