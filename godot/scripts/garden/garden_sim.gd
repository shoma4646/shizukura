class_name GardenSim
extends RefCounted
## 掘れる庭園のルール。掘る→草が生える→使い魔が食べて増える、だけを扱い、画面は持たない。

signal dug(tile: Vector2i)
## 光る土を掘って、草の種が出た。
signal seed_opened(tile: Vector2i, kind: String)
## 掘る元気が足りなくて掘れなかった。
signal tired(tile: Vector2i)
## 草の育ち具合が変わった。
signal plant_changed(tile: Vector2i, stage: Stage)
signal imp_born(imp: Imp)
signal imp_died(imp: Imp)
signal imp_ate(imp: Imp, tile: Vector2i)

enum Stage { NONE, SPROUT, GROWN }

const DIRECTIONS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const ENERGY_MAX := 30.0
const ENERGY_PER_SECOND := 1.7
## 壁1面に接する草が育ちきるまでの目安（秒）。
const PLANT_SECONDS := 5.5
const SPROUT_AT := 0.35
const STARVE_SECONDS := 26.0
## 食べてから次に食べるまでの時間（秒）。無いと、生えたそばから食べ尽くされて草が見えない。
const FULL_SECONDS := 7.0
const MEALS_TO_SPLIT := 2
const IMP_LIMIT := 80
const HATCH_CHANCE := 0.45
## 使い魔がこの数を下回ると、魔女が1匹ずつ呼び足す。
const IMP_MINIMUM := 3
const CALL_SECONDS := 6.0
const SCENT_SECONDS := 0.25
const SCENT_REACH := 9
const FAR := 9999


## 使い魔1匹。位置の単位はマス。
class Imp:
	var kind: String
	var position: Vector2
	var target: Vector2
	var last_tile: Vector2i
	var speed: float
	var hunger: float = FULL_SECONDS
	var meals: int = 0


var map: GardenMap
var energy: float = ENERGY_MAX
var imps: Array[Imp] = []
var dug_count: int = 0
## 計測用。trueの間は増えも飢えもせず、使い魔の数が変わらない。
var is_population_fixed: bool = false

var _random := RandomNumberGenerator.new()
var _growth: Dictionary[Vector2i, float] = {}
var _kinds: Dictionary[Vector2i, String] = {}
## 光る土から生えた草は食べられても生え直す。それ以外の草は1回だけ生える。
var _rooted: Dictionary[Vector2i, bool] = {}
var _pace: Dictionary[Vector2i, float] = {}
var _scent: Dictionary[Vector2i, int] = {}
var _scent_wait: float = 0.0
var _call_wait: float = 0.0


func _init(garden: GardenMap, random_seed: int = 0) -> void:
	map = garden
	if random_seed == 0:
		_random.randomize()
	else:
		_random.seed = random_seed


## 最初の使い魔を呼ぶ。signalをつないでから呼び出す。
func start() -> void:
	for offset in [-1, 0, 1]:
		add_imp("*", map.home + Vector2i(offset, 1))


## 掘れるのは、すでに開いている場所の隣の土だけ。
func can_dig(tile: Vector2i) -> bool:
	if not map.is_soil(tile):
		return false
	return DIRECTIONS.any(func(direction: Vector2i) -> bool: return map.is_open(tile + direction))


## 1マス掘る。掘れたらtrueを返す。
func dig(tile: Vector2i) -> bool:
	if not can_dig(tile):
		return false
	if energy < 1.0:
		tired.emit(tile)
		return false
	energy -= 1.0
	dug_count += 1
	var kind := map.letter(tile)
	map.open_tile(tile)
	dug.emit(tile)
	if GardenMap.SEEDS.contains(kind):
		seed_opened.emit(tile, kind)
		_sow(tile, kind, true)
		if _random.randf() < HATCH_CHANCE and _can_add_imp():
			add_imp(kind, tile)
	return true


func stage(tile: Vector2i) -> Stage:
	var growth: float = _growth.get(tile, 0.0)
	if growth >= 1.0:
		return Stage.GROWN
	return Stage.SPROUT if growth >= SPROUT_AT else Stage.NONE


## 草の種類。map.jsonの記号で返す。
func plant_kind(tile: Vector2i) -> String:
	return _kinds.get(tile, "")


func grown_count() -> int:
	return _growth.values().count(1.0)


func add_imp(kind: String, tile: Vector2i) -> void:
	var imp := Imp.new()
	imp.kind = kind
	imp.position = Vector2(tile) + _jitter()
	imp.target = imp.position
	imp.last_tile = tile
	imp.speed = _random.randf_range(1.5, 2.0)
	imps.append(imp)
	imp_born.emit(imp)


func remove_imp(imp: Imp) -> void:
	imps.erase(imp)
	imp_died.emit(imp)


## 計測用。育ちきった草を植える。
func plant_grown(tile: Vector2i, kind: String) -> void:
	_sow(tile, kind, true)
	_set_growth(tile, 1.0)


func step(delta: float) -> void:
	energy = minf(energy + ENERGY_PER_SECOND * delta, ENERGY_MAX)
	_grow_plants(delta)
	_scent_wait -= delta
	if _scent_wait <= 0.0:
		_scent_wait = SCENT_SECONDS
		_spread_scent()
	for imp: Imp in imps.duplicate():
		_step_imp(imp, delta)
	_call_wait = _call_wait + delta if imps.size() < IMP_MINIMUM else 0.0
	if _call_wait >= CALL_SECONDS:
		_call_wait = 0.0
		add_imp("*", map.home + Vector2i.DOWN)


func _can_add_imp() -> bool:
	return imps.size() < IMP_LIMIT and not is_population_fixed


func _sow(tile: Vector2i, kind: String, rooted: bool) -> void:
	_kinds[tile] = kind
	_rooted[tile] = rooted
	_pace[tile] = _random.randf_range(0.8, 1.3)
	_growth[tile] = 0.0


func _set_growth(tile: Vector2i, value: float) -> void:
	var before := stage(tile)
	_growth[tile] = minf(value, 1.0)
	if stage(tile) != before:
		plant_changed.emit(tile, stage(tile))


## 土の壁に囲まれた細い道ほど早く育つ。壁が無くなると育たない。
func _grow_plants(delta: float) -> void:
	for tile: Vector2i in _growth:
		if _growth[tile] < 1.0:
			var walls := _soil_walls(tile)
			if walls > 0:
				_set_growth(tile, _growth[tile] + delta * walls * 0.5 * _pace[tile] / PLANT_SECONDS)


func _soil_walls(tile: Vector2i) -> int:
	var walls := 0
	for direction in DIRECTIONS:
		if map.is_soil(tile + direction):
			walls += 1
	return walls


## 食べごろの草までの歩数を広げる。
func _spread_scent() -> void:
	_scent.clear()
	var queue: Array[Vector2i] = []
	for tile: Vector2i in _growth:
		if _growth[tile] >= 1.0:
			_scent[tile] = 0
			queue.append(tile)
	var head := 0
	while head < queue.size():
		var tile := queue[head]
		head += 1
		var distance := _scent[tile] + 1
		if distance > SCENT_REACH:
			break
		for direction in DIRECTIONS:
			var next := tile + direction
			if not _scent.has(next) and map.is_open(next):
				_scent[next] = distance
				queue.append(next)


func _step_imp(imp: Imp, delta: float) -> void:
	imp.position = imp.position.move_toward(imp.target, imp.speed * delta)
	var tile := Vector2i(imp.position.round())
	imp.hunger += delta
	if stage(tile) == Stage.GROWN and imp.hunger > FULL_SECONDS:
		_eat(imp, tile)
	elif imp.hunger > STARVE_SECONDS and not is_population_fixed:
		_starve(imp, tile)
		return
	if imp.position.is_equal_approx(imp.target):
		imp.target = Vector2(_next_tile(imp, tile)) + _jitter()
		imp.last_tile = tile


func _eat(imp: Imp, tile: Vector2i) -> void:
	var kind := _kinds[tile]
	imp_ate.emit(imp, tile)
	_set_growth(tile, 0.0)
	if not _rooted[tile]:
		_forget(tile)
	imp.hunger = 0.0
	imp.meals += 1
	# 草に余裕があるときだけ増える。限界まで増えると、飢えて減るのを繰り返す
	if imp.meals >= MEALS_TO_SPLIT and _can_add_imp() and grown_count() * 2 >= imps.size():
		imp.meals = 0
		# 生まれる子の色は、最後に食べた草に合わせる
		add_imp(kind, tile)


func _starve(imp: Imp, tile: Vector2i) -> void:
	remove_imp(imp)
	if not _growth.has(tile) and _soil_walls(tile) > 0:
		_sow(tile, imp.kind, false)


func _forget(tile: Vector2i) -> void:
	_growth.erase(tile)
	_kinds.erase(tile)
	_rooted.erase(tile)
	_pace.erase(tile)


func _next_tile(imp: Imp, tile: Vector2i) -> Vector2i:
	var closest := tile
	var distance: int = _scent.get(tile, FAR)
	var choices: Array[Vector2i] = []
	for direction in DIRECTIONS:
		var next := tile + direction
		if not map.is_open(next):
			continue
		if imp.hunger > FULL_SECONDS and _scent.get(next, FAR) < distance:
			distance = _scent[next]
			closest = next
		if next != imp.last_tile:
			choices.append(next)
	if closest != tile:
		return closest
	if choices.is_empty():
		return imp.last_tile if map.is_open(imp.last_tile) else tile
	return choices[_random.randi_range(0, choices.size() - 1)]


## 重なって1匹に見えないよう、マスの中で少しずらす。
func _jitter() -> Vector2:
	return Vector2(_random.randf_range(-0.22, 0.22), _random.randf_range(-0.08, 0.22))
