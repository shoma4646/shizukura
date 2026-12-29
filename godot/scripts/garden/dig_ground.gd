class_name DigGround
extends GardenGround
## 掘ると形が変わる地面。掘ったマスの周りだけを、別スレッドで作り直す。

## 1区画の大きさ（px）。小さいほど作り直しは速く、描画命令は増える。
const DIG_CHUNK := 48
## 縁の丸みの大きさ（px）と、それが届く範囲。
const ROUNDNESS := 4.2
const REACH := 14
## 掘った形とみなす境目と、そこから外側へ苔が付く範囲。
const DUG_LEVEL := 0.47
const INNER_LEVEL := 0.37
const RIM_LEVEL := 0.17
const KEEP := 255
const SHADES := 5
const TILE := GardenMap.PIXELS_PER_TILE

@export var soil_texture: Texture2D
@export var soil_glow_texture: Texture2D
@export var floor_texture: Texture2D
@export var floor_glow_texture: Texture2D
@export var floor_shape_texture: Texture2D
@export var edge_texture: Texture2D
@export var moss_texture: Texture2D
@export var ramps: JSON

## 掘ってから見た目が変わるまでの時間（ms）の最大。軽さの計測に使う。
var slowest_rebuild_ms: float = 0.0

var _margin: Vector2i
var _chunks: Dictionary[Vector2i, MeshInstance3D] = {}
var _waiting: Array[Vector2i] = []
var _task: int = -1
## 掘った時刻（マイクロ秒）。順番待ちの中で一番古いものと、作業中のもの。
var _queued_at: int = 0
var _started_at: int = 0
## 作業中のスレッドが書き、終わってから本体が読む。
var _traced: Dictionary[Vector2i, Array] = {}
var _open: PackedByteArray
var _weights: PackedFloat32Array
var _soil: PackedByteArray
var _soil_shape: PackedByteArray
var _floor: PackedByteArray
var _floor_glow: PackedByteArray
var _floor_shape: PackedByteArray
var _edge: PackedByteArray
var _moss: PackedByteArray
var _path_ramp: PackedByteArray
var _moss_ramp: PackedByteArray
var _color: PackedByteArray
var _glow: PackedByteArray
var _shape: PackedByteArray
var _color_texture: ImageTexture
var _glow_texture: ImageTexture
var _shape_view: ImageTexture


## 最初の地面を作る。終わるまで待つ。
func prepare(map: GardenMap) -> void:
	_margin = map.margin
	_size = (map.size + _margin * 2) * TILE
	_soil = _bytes(soil_texture)
	_soil_shape = _bytes(shape_texture)
	_floor = _bytes(floor_texture)
	_floor_glow = _bytes(floor_glow_texture)
	_floor_shape = _bytes(floor_shape_texture)
	_edge = _bytes(edge_texture)
	_moss = _bytes(moss_texture)
	_path_ramp = _flatten(ramps.data["path"])
	_moss_ramp = _flatten(ramps.data["moss"])
	_weights = _roundness_table()
	_color = _soil.duplicate()
	_glow = _bytes(soil_glow_texture)
	_shape = _soil_shape.duplicate()
	_heights.resize(_size.x * _size.y)
	for index in _heights.size():
		_heights[index] = _soil_shape[index * 4]
	_open.resize((_size.x / TILE) * (_size.y / TILE))
	var tiles := map.open_tiles()
	for tile in tiles:
		_mark_open(tile)
	for tile in tiles:
		_repaint(_dirty_area(tile))
	_color_texture = _show("ground_color", _color)
	_glow_texture = _show("ground_glow", _glow)
	_shape_view = _show("ground_shape", _shape)
	_build_all_chunks()


## 掘ったマスを伝える。見た目は数コマ遅れて変わる。
func open_tile(tile: Vector2i) -> void:
	if _waiting.is_empty():
		_queued_at = Time.get_ticks_usec()
	_waiting.append(tile)


## 掘った分がすべて見た目に出たか。
func is_settled() -> bool:
	return _task < 0 and _waiting.is_empty()


func _process(_delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_apply()
	if _task < 0 and not _waiting.is_empty():
		var tiles := _waiting.duplicate()
		_waiting.clear()
		_started_at = _queued_at
		_task = WorkerThreadPool.add_task(_rebuild.bind(tiles), true, "掘った地面を作り直す")


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## 別スレッドで動く。ノードと描画には触らない。
func _rebuild(tiles: Array[Vector2i]) -> void:
	_traced.clear()
	for tile in tiles:
		_mark_open(tile)
	for tile in tiles:
		var area := _dirty_area(tile)
		_repaint(area)
		# 側面は隣のドットの高さで決まるため、1px外側の区画も作り直す
		var touched := area.grow(1)
		for y in range(touched.position.y / DIG_CHUNK, (touched.end.y - 1) / DIG_CHUNK + 1):
			for x in range(touched.position.x / DIG_CHUNK, (touched.end.x - 1) / DIG_CHUNK + 1):
				_traced[Vector2i(x, y)] = []
	for key: Vector2i in _traced:
		_traced[key] = _trace_chunk(_chunk_area(key)).commit_to_arrays()


func _apply() -> void:
	for key: Vector2i in _traced:
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _traced[key])
		_chunks[key].mesh = mesh
	_color_texture.update(_to_image(_color))
	_glow_texture.update(_to_image(_glow))
	_shape_view.update(_to_image(_shape))
	slowest_rebuild_ms = maxf(slowest_rebuild_ms, (Time.get_ticks_usec() - _started_at) / 1000.0)


func _build_all_chunks() -> void:
	var keys: Array[Vector2i] = []
	for y in ceili(float(_size.y) / DIG_CHUNK):
		for x in ceili(float(_size.x) / DIG_CHUNK):
			keys.append(Vector2i(x, y))
	var results: Array[Array] = []
	results.resize(keys.size())
	var trace := func(index: int) -> void:
		results[index] = _trace_chunk(_chunk_area(keys[index])).commit_to_arrays()
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(trace, keys.size(), -1, true))
	for index in keys.size():
		var chunk := MeshInstance3D.new()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, results[index])
		chunk.mesh = mesh
		chunk.material_override = material
		add_child(chunk)
		_chunks[keys[index]] = chunk


func _chunk_area(key: Vector2i) -> Rect2i:
	return Rect2i(key * DIG_CHUNK, Vector2i.ONE * DIG_CHUNK).intersection(Rect2i(Vector2i.ZERO, _size))


func _dirty_area(tile: Vector2i) -> Rect2i:
	return Rect2i((tile + _margin) * TILE, Vector2i.ONE * TILE).grow(REACH)


func _mark_open(tile: Vector2i) -> void:
	var at := tile + _margin
	_open[at.y * (_size.x / TILE) + at.x] = 1


## 掘った形を決め、色、光、高さを選び直す。1ドットずつ回るため、関数に分けず一度に書く。
func _repaint(area: Rect2i) -> void:
	var columns := _size.x / TILE
	for y in range(area.position.y, area.end.y):
		var row := y / TILE
		var up := _weights[(y % TILE) * 3]
		var level := _weights[(y % TILE) * 3 + 1]
		var down := _weights[(y % TILE) * 3 + 2]
		for x in range(area.position.x, area.end.x):
			var index := y * _size.x + x
			var at := index * 4
			if _edge[at] == KEEP:
				continue
			var column := x / TILE
			var openness := 0.0
			for side in 3:
				var tile := row * columns + column + side - 1
				openness += _weights[(x % TILE) * 3 + side] * (
					_open[tile - columns] * up + _open[tile] * level + _open[tile + columns] * down
				)
			var shape := openness + _edge[at] / 500.0 - 0.25
			if shape > DUG_LEVEL:
				_paint_floor(index, 1.0 - openness, x + y)
			elif shape > RIM_LEVEL and _soil_shape[at + 2] == 1:
				_paint_rim(index, shape > INNER_LEVEL)


func _paint_floor(index: int, near: float, diagonal: int) -> void:
	var at := index * 4
	var fixed := _floor_shape[at + 2]
	var level := _floor_shape[at] if fixed == 2 or near < 0.1 else 0
	_heights[index] = level
	_shape[at + 1] = _floor_shape[at + 1]
	for channel in 3:
		_glow[at + channel] = _floor_glow[at + channel]
	if fixed == 2 or (fixed == 1 and near < 0.1):
		_copy(_floor, at, at)
	elif near + _edge[at + 2] * 0.7 / 255.0 > 0.86:
		_copy(_moss_ramp, _moss[at + 2] * 3, at)
	else:
		var checker := (diagonal % 2 - 0.5) * 0.3
		var tone := clampf(_edge[at + 1] / 255.0 - near * 0.55, 0.0, 1.0)
		_copy(_path_ramp, clampi(int(tone * SHADES + checker), 0, SHADES - 1) * 3, at)


## 掘った縁の土に苔を付ける。
func _paint_rim(index: int, is_inner: bool) -> void:
	var at := index * 4
	var packed := _moss[at]
	_heights[index] = _soil_shape[at] + packed / 8
	if is_inner:
		_copy(_moss_ramp, _moss[at + 1] * 3, at)
	elif packed % 8 > 0:
		_copy(_moss_ramp, (packed % 8 - 1) * 3, at)


func _copy(source: PackedByteArray, from: int, to: int) -> void:
	_color[to] = source[from]
	_color[to + 1] = source[from + 1]
	_color[to + 2] = source[from + 2]


## マスの四角をぼかしたときの、左隣、自分、右隣のマスの効き方。1マスの中の位置ごとに並べる。
func _roundness_table() -> PackedFloat32Array:
	var table := PackedFloat32Array()
	table.resize(TILE * 3)
	for offset in TILE:
		var total := 0.0
		for distance in range(-REACH, REACH + 1):
			var strength := exp(-0.5 * pow(distance / ROUNDNESS, 2.0))
			table[offset * 3 + floori(float(offset + distance) / TILE) + 1] += strength
			total += strength
		for side in 3:
			table[offset * 3 + side] /= total
	return table


func _bytes(texture: Texture2D) -> PackedByteArray:
	var image := texture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image.get_data()


func _flatten(colors: Array) -> PackedByteArray:
	var flat := PackedByteArray()
	for color: Array in colors:
		flat.append_array(PackedByteArray(color))
	return flat


func _to_image(data: PackedByteArray) -> Image:
	return Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGBA8, data)


func _show(parameter: String, data: PackedByteArray) -> ImageTexture:
	var texture := ImageTexture.create_from_image(_to_image(data))
	material.set_shader_parameter(parameter, texture)
	return texture
