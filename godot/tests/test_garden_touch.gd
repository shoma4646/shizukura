extends SceneTree
## 指の操作の確認。godot --headless -s tests/test_garden_touch.gd で動かし、失敗すると終了コードが1になる。

var _garden: DigGarden
var _failures: int = 0


func _initialize() -> void:
	_garden = load("res://scenes/dig_garden.tscn").instantiate()
	root.add_child(_garden)
	_run()


func _run() -> void:
	await process_frame
	# 掘れた瞬間に床の面で見直すと、マスの奥寄りを触ったときに隣まで掘れてしまう
	_check(await _stroke([Vector2(7.0, 6.65), Vector2(7.02, 6.65)]) == 1, "マスの奥寄りを押して少し動かしても1マス")
	# 高さは土の上の面で数えるので、手前の側面は0.35マスほど手前になる
	_check(await _stroke([Vector2(6.0, 7.7), Vector2(8.0, 7.7)]) == 2, "見えている土の側面を横になぞると、残りの2マスも掘れる")
	_check(await _stroke([Vector2(9.0, 9.7), Vector2(13.0, 9.7)]) == 5, "奥寄りを横になぞると、なぞった5マスだけ")
	_check(await _stroke([Vector2(3.0, 3.0), Vector2(5.0, 3.0)]) == 0, "道に届かない土からなぞると掘らない")
	_check(await _stroke([Vector2(6.0, 11.0), Vector2(5.0, 12.0)]) == 3, "斜めになぞると、角のマスも掘ってつながる")
	_check(await _pinch() == 0, "2本指では掘らない")
	print("失敗 %d件" % _failures if _failures > 0 else "すべて成功")
	quit(1 if _failures > 0 else 0)


func _check(is_ok: bool, what: String) -> void:
	print("  ", "OK " if is_ok else "NG ", what)
	if not is_ok:
		_failures += 1


## マスの座標を順になぞり、掘れた数を返す。
func _stroke(tiles: Array[Vector2]) -> int:
	_garden.camera.focus = Vector3.ZERO
	_garden.camera.refresh()
	_garden.sim.energy = GardenSim.ENERGY_MAX
	var before := _garden.sim.dug_count
	_touch(0, tiles[0], true)
	await create_timer(GardenTouch.PENDING_SECONDS * 2.0).timeout
	for tile in tiles.slice(1):
		_drag(0, tile)
	await process_frame
	_touch(0, tiles[-1], false)
	await process_frame
	return _garden.sim.dug_count - before


func _pinch() -> int:
	var before := _garden.sim.dug_count
	_touch(0, Vector2(8.0, 7.0), true)
	_touch(1, Vector2(10.0, 5.0), true)
	_drag(1, Vector2(11.0, 4.0))
	await create_timer(GardenTouch.PENDING_SECONDS * 2.0).timeout
	_touch(1, Vector2(11.0, 4.0), false)
	_touch(0, Vector2(8.0, 7.0), false)
	await process_frame
	return _garden.sim.dug_count - before


func _touch(index: int, tile: Vector2, is_pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = _to_window(tile)
	event.pressed = is_pressed
	Input.parse_input_event(event)


func _drag(index: int, tile: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = _to_window(tile)
	Input.parse_input_event(event)


## 土の上の面にあるマスの場所を、ウィンドウの座標で返す。
func _to_window(tile: Vector2) -> Vector2:
	var point := _garden.camera.unproject_position(_garden.sim.map.to_world(tile, GardenStage.SOIL_TOP))
	return point * Vector2(root.size) / root.get_visible_rect().size
