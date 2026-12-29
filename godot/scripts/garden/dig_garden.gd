class_name DigGarden
extends GardenStage
## 掘れる庭園。ルール（GardenSim）の出来事を、庭園の絵と指の操作につなぐ。

const MAP_PATH := "res://assets/dig/map.json"
## 光る土の記号ごとの、草、使い魔、灯りの色。
const KINDS := {
	"*": ["grass_leaf", "imp_leaf", MINT],
	"F": ["grass_fire", "imp_fire", EMBER],
	"W": ["grass_water", "imp_water", AZURE],
}
const SEED_LIGHT := 0.5
const SEED_SPREAD := 0.8
const PLANT_LIGHT := 0.62
const PLANT_SPREAD := 1.15
const SOIL_DUST := Color(0.62, 0.44, 0.42)
const DUST_COUNT := 14
const CRUMB_COUNT := 5
const VIBRATE_MS := 12
## 1コマが長引いたときに、ルールを進める時間の上限（秒）。
const LONGEST_STEP := 0.1

## 場面を読み直したあと、すぐ計測を始めるか。遊んだ庭のままだと、掘った数で結果が変わる。
static var _is_measuring_next: bool = false

@export var random_seed: int = 0

var sim: GardenSim

var _light: PlantLight
var _imp_views: Dictionary[GardenSim.Imp, GardenCreature] = {}
var _plant_views: Dictionary[Vector2i, GardenCreature] = {}

@onready var ground: DigGround = $Ground
@onready var camera: GardenCamera = $Camera
@onready var _touch: GardenTouch = $Touch
@onready var _dust: GPUParticles3D = $Dust
@onready var _hud: DigHud = $Hud
@onready var _benchmark: DigBenchmark = $Benchmark


func _ready() -> void:
	_map = GardenMap.new(MAP_PATH)
	_load_cells()
	ground.prepare(_map)
	_light = PlantLight.new(_map.size + _map.margin * 2)
	ground.material.set_shader_parameter("plant_light", _light.texture)
	for kind: String in KINDS:
		for tile in _map.find_tiles(kind):
			_light.add(_map.to_world(tile), KINDS[kind][2] * SEED_LIGHT, SEED_SPREAD)
	_place_props()
	_touch.camera = camera
	_touch.map = _map
	_start_sim()
	_touch.can_dig = sim.can_dig
	_touch.dig_requested.connect(sim.dig)
	if _is_measuring_next:
		_is_measuring_next = false
		_start_benchmark()
	_hud.measure_requested.connect(_on_measure_requested)
	_hud.restart_requested.connect(get_tree().reload_current_scene)


func _process(delta: float) -> void:
	sim.step(minf(delta, LONGEST_STEP))
	for imp: GardenSim.Imp in _imp_views:
		var view := _imp_views[imp]
		view.face(_map.to_world(imp.target))
		view.position = _map.to_world(imp.position)
	_light.refresh()
	_hud.show_state(sim.energy / GardenSim.ENERGY_MAX, sim.imps.size(), sim.grown_count())


## 計測用。使い魔をちょうどこの数にする。
func crowd(count: int) -> void:
	while sim.imps.size() > count:
		sim.remove_imp(sim.imps.back())
	var tiles := _map.open_tiles()
	while sim.imps.size() < count:
		sim.add_imp(KINDS.keys().pick_random(), tiles.pick_random())


func _on_measure_requested() -> void:
	_is_measuring_next = true
	get_tree().reload_current_scene()


func _start_benchmark() -> void:
	# 計測中に触ると条件が変わる
	_touch.queue_free()
	_benchmark.run(self, _hud)


func _start_sim() -> void:
	sim = GardenSim.new(_map, random_seed)
	sim.dug.connect(_on_dug)
	sim.tired.connect(func(_tile: Vector2i) -> void: _hud.show_tired())
	sim.plant_changed.connect(_on_plant_changed)
	sim.imp_born.connect(_on_imp_born)
	sim.imp_died.connect(_on_imp_died)
	sim.imp_ate.connect(_on_imp_ate)
	sim.seed_opened.connect(_on_seed_opened)
	sim.start()


func _place_props() -> void:
	var home := Vector2(_map.home)
	_place("shelf", home + Vector2(-1.0, -1.15), 0.0)
	_place("cauldron", home + Vector2(1.2, -0.6), 6.0, 0.0, 1.5)
	_place("witch", home + Vector2(0.0, 0.45), 4.0, 0.0, 1.2)
	for offset: Vector2 in [Vector2(-1.2, 0.75), Vector2(1.25, 0.95)]:
		_place("candles", home + offset, 7.0)
		_light.add(_map.to_world(home + offset), EMBER * 0.7, 0.9)
	# 掘ると足場が無くなるので、小物は塀の外にだけ置く
	for tile: Vector2 in [
		Vector2(-2.6, -2.2), Vector2(16.9, -1.0), Vector2(-2.7, 19.8), Vector2(16.6, 19.6), Vector2(6.9, -2.4)
	]:
		_place("crystal", tile, 0.0, SOIL_TOP)
		_light.add(_map.to_world(tile), VIOLET * 0.75, 1.3)


func _on_dug(tile: Vector2i) -> void:
	ground.open_tile(tile)
	_burst(_map.to_world(tile, SOIL_TOP), SOIL_DUST, DUST_COUNT)
	Input.vibrate_handheld(VIBRATE_MS)


func _on_seed_opened(tile: Vector2i, kind: String) -> void:
	var color: Color = KINDS[kind][2]
	_light.add(_map.to_world(tile), color * SEED_LIGHT, SEED_SPREAD, -1.0)
	_burst(_map.to_world(tile, SOIL_TOP), color, DUST_COUNT)


func _on_plant_changed(tile: Vector2i, stage: GardenSim.Stage) -> void:
	var look: Array = KINDS[sim.plant_kind(tile)]
	match stage:
		GardenSim.Stage.SPROUT:
			_plant_views[tile] = _place("sprout_leaf", _wall_spot(tile), 3.5)
			_pop(_plant_views[tile], 0.3)
		GardenSim.Stage.GROWN:
			if not _plant_views.has(tile):
				_plant_views[tile] = _place(look[0], _wall_spot(tile), 3.5)
			_plant_views[tile].change_cell(_cells[look[0]])
			_pop(_plant_views[tile], 0.55)
			_light.add(_map.to_world(tile), look[2] * PLANT_LIGHT, PLANT_SPREAD)
		GardenSim.Stage.NONE:
			_plant_views[tile].queue_free()
			_plant_views.erase(tile)
			_light.add(_map.to_world(tile), look[2] * PLANT_LIGHT, PLANT_SPREAD, -1.0)


func _on_imp_born(imp: GardenSim.Imp) -> void:
	var view := _place(KINDS[imp.kind][1], imp.position, randf_range(8.0, 10.0), 0.0, 0.7)
	_imp_views[imp] = view
	_pop(view, 0.2)


func _on_imp_died(imp: GardenSim.Imp) -> void:
	_burst(_imp_views[imp].position + Vector3.UP * 0.3, KINDS[imp.kind][2], CRUMB_COUNT)
	_imp_views[imp].queue_free()
	_imp_views.erase(imp)


func _on_imp_ate(imp: GardenSim.Imp, tile: Vector2i) -> void:
	_burst(_map.to_world(tile, 0.4), KINDS[sim.plant_kind(tile)][2], CRUMB_COUNT)
	_pop(_imp_views[imp], 0.7)


## 小さい状態から、少し弾んで元の大きさに戻す。
func _pop(view: GardenCreature, from: float) -> void:
	view.scale = Vector3.ONE * from
	view.create_tween().tween_property(view, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 土や草のかけらを散らす。
func _burst(at: Vector3, color: Color, count: int) -> void:
	var flags := GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY | GPUParticles3D.EMIT_FLAG_COLOR
	for index in count:
		var away := Vector3(randf_range(-1.0, 1.0), randf_range(1.0, 2.6), randf_range(-1.0, 1.0))
		var spot := at + Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4))
		_dust.emit_particle(Transform3D(Basis.IDENTITY, spot), away, color, Color.WHITE, flags)
