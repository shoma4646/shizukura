class_name GardenTouch
extends Node
## 指の操作を、掘る、画面を動かす、広げ縮めに分ける。

## 指が触れたマス。掘れるかどうかは受け取る側が決める。
signal dig_requested(tile: Vector2i)

enum Mode { NONE, PENDING, DIG, PAN, PINCH }

## 2本目の指を待つ時間（秒）。すぐ掘ると、広げ縮めのたびに1マス掘ってしまう。
const PENDING_SECONDS := 0.09
## 指がこれだけ動いたら、待たずに掘り始める（px）。
const PENDING_DISTANCE := 14.0
## なぞった線をたどる細かさ（マス）。粗いと、速くなぞったときにマスを飛ばす。
const TRACE_STEP := 0.25
const WHEEL_RATIO := 1.1

var camera: GardenCamera
var map: GardenMap
## 指を置いたマスから掘り始められるかを返す関数。
var can_dig: Callable

var _mode: Mode = Mode.NONE
var _fingers: Dictionary[int, Vector2] = {}
var _pending: float = 0.0
var _pressed_at: Vector2
var _traced: Vector2
var _last_tile: Vector2i
## なぞり始めたときに開いていたマス。
var _open_at_start: Array[Vector2i] = []


func _process(delta: float) -> void:
	if _mode == Mode.PENDING:
		_pending -= delta
		if _pending <= 0.0:
			_begin_dig()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		_on_drag(event)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom(event.position, WHEEL_RATIO)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom(event.position, 1.0 / WHEEL_RATIO)


## 指を置いた場所にあるマス。土は上の面、掘った場所は床の面で見分ける。
func tile_at(screen: Vector2) -> Vector2i:
	return _tile_among(screen, map.open_tiles())


func _tile_among(screen: Vector2, open_tiles: Array[Vector2i]) -> Vector2i:
	var top := _to_tile(camera.plane_point(screen, GardenStage.SOIL_TOP))
	if top not in open_tiles:
		return top
	return _to_tile(camera.plane_point(screen, 0.0))


func _to_tile(point: Vector3) -> Vector2i:
	return Vector2i((Vector2(point.x, point.z) + (Vector2(map.size) - Vector2.ONE) * 0.5).round())


func _on_touch(event: InputEventScreenTouch) -> void:
	if not event.pressed:
		_fingers.erase(event.index)
		if _mode == Mode.PENDING and not event.canceled:
			_begin_dig()
		# 広げ縮めのあとに残った指では掘らない
		_mode = Mode.PAN if _mode == Mode.PINCH and _fingers.size() == 1 else Mode.NONE
		if _fingers.size() >= 2:
			_mode = Mode.PINCH
		return
	_fingers[event.index] = event.position
	if _fingers.size() > 1:
		_mode = Mode.PINCH
		return
	_pressed_at = event.position
	if can_dig.call(tile_at(event.position)):
		_mode = Mode.PENDING
		_pending = PENDING_SECONDS
	else:
		_mode = Mode.PAN


func _on_drag(event: InputEventScreenDrag) -> void:
	var before := _fingers[event.index]
	if _mode == Mode.PINCH:
		_pinch(event.index, event.position)
	_fingers[event.index] = event.position
	match _mode:
		Mode.PENDING:
			if event.position.distance_to(_pressed_at) > PENDING_DISTANCE:
				_begin_dig()
				_trace_to(event.position)
		Mode.DIG:
			_trace_to(event.position)
		Mode.PAN:
			camera.drag(before, event.position)


func _begin_dig() -> void:
	_mode = Mode.DIG
	_traced = _pressed_at
	# 掘れた瞬間に床の面へ切り替えると、同じ指の位置で奥のマスまで掘ってしまう
	_open_at_start = map.open_tiles()
	_last_tile = tile_at(_pressed_at)
	dig_requested.emit(_last_tile)


func _trace_to(screen: Vector2) -> void:
	var tile_width := get_viewport().get_visible_rect().size.x / camera.tiles_across
	var steps := ceili(_traced.distance_to(screen) / (tile_width * TRACE_STEP))
	for step in range(1, steps + 1):
		_visit(_tile_among(_traced.lerp(screen, float(step) / steps), _open_at_start))
	_traced = screen


func _visit(tile: Vector2i) -> void:
	if tile == _last_tile:
		return
	var move := tile - _last_tile
	# 斜めになぞると、角のマスを掘らない限り次のマスに届かない
	if move.x != 0 and move.y != 0 and not map.is_open(tile):
		var corners: Array[Vector2i] = [_last_tile + Vector2i(move.x, 0), _last_tile + Vector2i(0, move.y)]
		if not corners.any(map.is_open):
			dig_requested.emit(corners[0] if map.is_soil(corners[0]) else corners[1])
	_last_tile = tile
	dig_requested.emit(tile)


func _pinch(index: int, position: Vector2) -> void:
	var others := _fingers.keys().filter(func(key: int) -> bool: return key != index)
	var anchor := _fingers[others[0]]
	var before := _fingers[index]
	camera.drag((before + anchor) * 0.5, (position + anchor) * 0.5)
	camera.zoom((position + anchor) * 0.5, position.distance_to(anchor) / maxf(before.distance_to(anchor), 1.0))
