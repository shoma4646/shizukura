extends SceneTree
## 掘れる庭園のルールの確認。godot --headless -s tests/test_garden_sim.gd で動かし、失敗すると終了コードが1になる。

const MAP_PATH := "res://assets/dig/map.json"
const STEP := 0.05

var _failures: int = 0


func _initialize() -> void:
	_test_dig_only_next_to_open()
	_test_rock_and_outside()
	_test_energy_runs_out()
	_test_seed_grows_and_is_eaten()
	_test_plain_soil_grows_nothing()
	_test_never_dies_out()
	_test_more_seeds_more_imps()
	print("失敗 %d件" % _failures if _failures > 0 else "すべて成功")
	quit(1 if _failures > 0 else 0)


func _check(is_ok: bool, what: String) -> void:
	print("  ", "OK " if is_ok else "NG ", what)
	if not is_ok:
		_failures += 1


func _new_sim(random_seed: int) -> GardenSim:
	var sim := GardenSim.new(GardenMap.new(MAP_PATH), random_seed)
	sim.start()
	return sim


func _run(sim: GardenSim, seconds: float) -> void:
	for tick in int(seconds / STEP):
		sim.step(STEP)


func _dig_all(sim: GardenSim, tiles: Array[Vector2i]) -> bool:
	return tiles.all(sim.dig)


func _test_dig_only_next_to_open() -> void:
	var sim := _new_sim(1)
	_check(not sim.dig(Vector2i(7, 6)), "開いた場所から離れた土は掘れない")
	_check(sim.dig(Vector2i(7, 7)) and sim.dig(Vector2i(7, 6)), "隣から順には掘れる")
	_check(not sim.dig(Vector2i(7, 7)), "開いた場所は二度掘れない")


func _test_rock_and_outside() -> void:
	var sim := _new_sim(1)
	for x in range(5, 0, -1):
		sim.dig(Vector2i(x, 8))
	sim.dig(Vector2i(1, 7))
	_check(sim.map.letter(Vector2i(1, 6)) == "R" and not sim.dig(Vector2i(1, 6)), "岩は掘れない")
	sim.dig(Vector2i(0, 8))
	_check(sim.map.is_open(Vector2i(0, 8)) and not sim.dig(Vector2i(-1, 8)), "庭の外は掘れない")


func _test_energy_runs_out() -> void:
	var sim := _new_sim(1)
	sim.energy = 1.5
	var tired := [0]
	sim.tired.connect(func(_tile: Vector2i) -> void: tired[0] += 1)
	_check(sim.dig(Vector2i(7, 7)) and not sim.dig(Vector2i(7, 6)) and tired[0] == 1, "元気が切れると掘れず、知らせが出る")
	_run(sim, 1.0)
	_check(sim.dig(Vector2i(7, 6)), "元気は時間で戻る")


func _test_seed_grows_and_is_eaten() -> void:
	var sim := _new_sim(3)
	var eaten := [0]
	sim.imp_ate.connect(func(_imp: GardenSim.Imp, _tile: Vector2i) -> void: eaten[0] += 1)
	_check(_dig_all(sim, [Vector2i(9, 10), Vector2i(10, 10)]), "光る土まで掘れる")
	_check(sim.plant_kind(Vector2i(10, 10)) == "*", "光る土を掘ると種が出る")
	_run(sim, 60.0)
	_check(eaten[0] >= 2, "草が育って食べられ、また生える（%d回）" % eaten[0])


func _test_plain_soil_grows_nothing() -> void:
	var sim := _new_sim(1)
	sim.dig(Vector2i(7, 7))
	_check(sim.plant_kind(Vector2i(7, 7)) == "", "ふつうの土からは生えない")


func _test_never_dies_out() -> void:
	var sim := _new_sim(5)
	var empty := 0.0
	var longest := 0.0
	for tick in int(240.0 / STEP):
		sim.step(STEP)
		empty = empty + STEP if sim.imps.is_empty() else 0.0
		longest = maxf(longest, empty)
	_check(longest <= GardenSim.CALL_SECONDS + STEP, "使い魔が絶えても、すぐ呼び足される（最長%.1f秒）" % longest)


## 掘る量で庭のにぎわいが変わることを、数回の平均で確かめる。
func _test_more_seeds_more_imps() -> void:
	var averages: Array[float] = []
	var plants: Array[float] = []
	for limit: int in [0, 30, 80, 200]:
		var total := Vector2.ZERO
		for random_seed in range(1, 4):
			total += _play(random_seed, limit)
		averages.append(total.x / 3.0)
		plants.append(total.y / 3.0)
	print("  掘った数 0/30/80/200 → 使い魔の平均 ", averages, "  食べごろの草の平均 ", plants)
	_check(averages[0] < averages[1] and averages[1] < averages[2], "掘って草を増やすほど使い魔が増える")


## 光る土を優先して掘り、最後の1分の平均を（使い魔、食べごろの草）で返す。
func _play(random_seed: int, limit: int) -> Vector2:
	var sim := _new_sim(random_seed)
	var total := Vector2.ZERO
	var samples := 0
	for second in 240:
		if sim.dug_count < limit and sim.energy >= 1.0:
			_dig_toward_seed(sim)
			_dig_toward_seed(sim)
		_run(sim, 1.0)
		if second >= 180:
			total += Vector2(sim.imps.size(), sim.grown_count())
			samples += 1
	return total / samples


func _dig_toward_seed(sim: GardenSim) -> void:
	var best := Vector2i(-1, -1)
	var shortest := INF
	var seeds: Array[Vector2i] = []
	for kind in ["*", "F", "W"]:
		seeds.append_array(sim.map.find_tiles(kind))
	for y in sim.map.size.y:
		for x in sim.map.size.x:
			var tile := Vector2i(x, y)
			if sim.can_dig(tile):
				for target in seeds:
					if tile.distance_to(target) < shortest:
						shortest = tile.distance_to(target)
						best = tile
	if best.x >= 0:
		sim.dig(best)
