class_name DigBenchmark
extends Node
## 掘れる庭園の軽さを実機で測る。使い魔の数と効果を変えながら、同じ庭で順に計測する。

const WARMUP_SECONDS := 1.0
const DIG_INTERVAL := 0.1
## 計測の前に開けておくマスの数。
const OPENED := 110
## これより長くかかったコマをカクつきと数える。60fpsの1コマの1.5倍。
const HITCH_MS := 25.0

## 計測する条件。impsは使い魔の数、digは掘り続けるか、blurは端のボケ、scaleは描く縦横の倍率。
const CASES: Array[Dictionary] = [
	{"label": "使い魔20匹", "imps": 20},
	{"label": "使い魔80匹（この版の上限）", "imps": 80},
	{"label": "使い魔80匹 掘り続ける", "imps": 80, "dig": true},
	{"label": "使い魔80匹 庭全体を映す", "imps": 80, "across": 16.0},
	{"label": "使い魔80匹 ボケなし", "imps": 80, "blur": false},
	{"label": "使い魔200匹", "imps": 200},
	{"label": "使い魔200匹 負荷テスト（画素4倍）", "imps": 200, "scale": 2.0},
]

## 1つの条件を測る長さ（秒）。
@export var measure_seconds: float = 4.0

var _garden: DigGarden
var _hud: DigHud
var _blur: CameraAttributes


## 計測を始める。毎回同じ条件になるよう、まだ掘っていない庭を渡す。終わったあとの庭は計測用の姿のまま残る。
func run(garden: DigGarden, hud: DigHud) -> void:
	_garden = garden
	_hud = hud
	_blur = garden.camera.attributes
	garden.sim.is_population_fixed = true
	_hud.show_report("庭を準備中", true)
	_open_garden()
	while not garden.ground.is_settled():
		await get_tree().process_frame
	var lines := PackedStringArray()
	for index in CASES.size():
		var case := CASES[index]
		_hud.show_report("計測中 %d/%d  %s\n%s" % [index + 1, CASES.size(), case["label"], "\n".join(lines)], true)
		_apply(case)
		await get_tree().create_timer(WARMUP_SECONDS).timeout
		lines.append("%s\n    %s" % [case["label"], await _measure(case.get("dig", false))])
	_apply(CASES[0])
	var report := "計測おわり。この画面をスクリーンショットしてください\n" + "\n".join(lines)
	_hud.show_report(report, false)
	print("BENCHMARK\n", report)


## 家から近い順に掘り広げ、壁ぎわを草で埋める。
func _open_garden() -> void:
	for count in OPENED:
		_dig_next()
	for tile in _garden.sim.map.open_tiles():
		if _garden.sim.plant_kind(tile) == "" and tile.distance_to(_garden.sim.map.home) > 1.5:
			_garden.sim.plant_grown(tile, "*")


## 掘れる土のうち、家に一番近い1マスを掘る。
func _dig_next() -> void:
	var sim := _garden.sim
	var best := Vector2i(-1, -1)
	for y in sim.map.size.y:
		for x in sim.map.size.x:
			var tile := Vector2i(x, y)
			# 市松の片方を残し、草の生える壁ぎわを作る
			if (x % 3 == 0 and y % 3 == 0) or not sim.can_dig(tile):
				continue
			if best.x < 0 or tile.distance_squared_to(sim.map.home) < best.distance_squared_to(sim.map.home):
				best = tile
	if best.x >= 0:
		sim.energy = GardenSim.ENERGY_MAX
		sim.dig(best)


func _apply(case: Dictionary) -> void:
	_garden.crowd(case["imps"])
	_garden.camera.attributes = _blur if case.get("blur", true) else null
	_garden.camera.tiles_across = case.get("across", 10.0)
	_garden.camera.refresh()
	_garden.ground.slowest_rebuild_ms = 0.0
	get_viewport().scaling_3d_scale = case.get("scale", 1.0)


func _measure(is_digging: bool) -> String:
	var frames := 0
	var hitches := 0
	var slowest := 0.0
	var next_dig := 0.0
	var started := Time.get_ticks_usec()
	var previous := started
	while previous - started < measure_seconds * 1_000_000.0:
		if is_digging and (previous - started) / 1_000_000.0 >= next_dig:
			next_dig += DIG_INTERVAL
			_dig_next()
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var spent := (now - previous) / 1000.0
		frames += 1
		slowest = maxf(slowest, spent)
		if spent > HITCH_MS:
			hitches += 1
		previous = now
	var fps := frames / ((previous - started) / 1_000_000.0)
	var summary := "%.0f fps  カクつき %.1f%%  最長 %.0f ms" % [fps, 100.0 * hitches / frames, slowest]
	if is_digging:
		summary += "\n    掘ってから変わるまで %.0f ms" % _garden.ground.slowest_rebuild_ms
	return summary
