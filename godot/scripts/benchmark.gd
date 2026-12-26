extends Node
## 実機での軽さを測る。部屋数と効果を変えながら順に計測し、結果を一覧で出す。

const ROOM_PITCH := 5.6
const WARMUP_SECONDS := 1.5
const MEASURE_SECONDS := 5.0
const GRID_PITCH_DEGREES := -62.0
## これより長くかかったコマをカクつきと数える。60fpsの1コマの1.5倍。
const HITCH_MS := 25.0

const MAIN_SCENE := preload("res://scenes/main.tscn")
const CLASSROOM_SCENE := preload("res://scenes/classroom.tscn")
const GHOST_SCENE := preload("res://scenes/ghost.tscn")
const STUDENT_SCENE := preload("res://scenes/student.tscn")

## 計測する条件。per_sideは1辺の部屋数、offは止める効果の名前、scaleは描く縦横の倍率。
const CASES: Array[Dictionary] = [
	{"label": "1部屋 すべてあり", "per_side": 1, "off": []},
	{"label": "1部屋 ボケなし", "per_side": 1, "off": ["blur"]},
	{"label": "16部屋 すべてあり", "per_side": 4, "off": []},
	{"label": "16部屋 ボケなし", "per_side": 4, "off": ["blur"]},
	{"label": "16部屋 影なし", "per_side": 4, "off": ["shadow"]},
	{"label": "16部屋 全部なし", "per_side": 4, "off": ["blur", "shadow", "glow"]},
	{"label": "1部屋 負荷テスト（画素4倍）", "per_side": 1, "off": [], "scale": 2.0},
	{"label": "16部屋 負荷テスト（画素4倍）", "per_side": 4, "off": [], "scale": 2.0},
]

var _stage: Node3D

@onready var _status: Label = %Status
@onready var _results: Label = %Results


func _ready() -> void:
	DisplayServer.screen_set_keep_on(true)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var lines := PackedStringArray()
	for index in CASES.size():
		var case := CASES[index]
		_status.text = "計測中 %d/%d  %s" % [index + 1, CASES.size(), case["label"]]
		_build_stage(case)
		await get_tree().create_timer(WARMUP_SECONDS).timeout
		lines.append("%s\n    %s" % [case["label"], await _measure()])
		_results.text = "\n".join(lines)
	_status.text = "計測おわり。この画面をスクリーンショットしてください"
	print("BENCHMARK\n", _results.text)


func _measure() -> String:
	var viewport := get_viewport().get_viewport_rid()
	var frames := 0
	var hitches := 0
	var gpu_total := 0.0
	var started := Time.get_ticks_usec()
	var previous := started
	while previous - started < MEASURE_SECONDS * 1_000_000.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		frames += 1
		if (now - previous) / 1000.0 > HITCH_MS:
			hitches += 1
		previous = now
		gpu_total += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
	var fps := frames / ((previous - started) / 1_000_000.0)
	var summary := "%.0f fps  カクつき %.1f%%" % [fps, 100.0 * hitches / frames]
	# GPU時間を返さない描画ドライバーでは0になり、速いと誤読されるため出さない
	if gpu_total > 0.0:
		summary += "  GPU %.1f ms" % (gpu_total / frames)
	return summary


func _build_stage(case: Dictionary) -> void:
	if _stage != null:
		_stage.free()
	_stage = MAIN_SCENE.instantiate()
	add_child(_stage)
	var per_side: int = case["per_side"]
	for x in per_side:
		for z in per_side:
			if x > 0 or z > 0:
				_add_room(Vector3(x, 0.0, z) * ROOM_PITCH, (x + z) % 2 == 0)
	if per_side > 1:
		_frame_grid(per_side)
	_disable_effects(case["off"])
	get_viewport().scaling_3d_scale = case.get("scale", 1.0)


func _add_room(offset: Vector3, haunted: bool) -> void:
	var room: Node3D = CLASSROOM_SCENE.instantiate()
	room.position = offset
	# 地面は1部屋目のものが全体を覆う。重ねると塗りの負荷が実際より増える
	room.get_node("Shell/Yard").free()
	_stage.add_child(room)
	if haunted:
		var ghost: Ghost = GHOST_SCENE.instantiate()
		ghost.position = offset
		_stage.add_child(ghost)
		return
	var student: Student = STUDENT_SCENE.instantiate()
	# 配列は全インスタンスで共有されるため、複製しないとずれが積み重なる
	var route := student.route.duplicate()
	for index in route.size():
		route[index] += offset
	student.route = route
	_stage.add_child(student)


func _frame_grid(per_side: int) -> void:
	var camera: FitCamera = _stage.get_node("Camera")
	var span := (per_side - 1) * ROOM_PITCH
	camera.rotation_degrees.x = GRID_PITCH_DEGREES
	camera.look_target = Vector3(span * 0.5, 0.5, span * 0.5)
	camera.framed_bounds = camera.framed_bounds.expand(Vector3(span + 2.7, 0.0, span + 2.7))
	camera.fit()
	var yard: Node3D = _stage.get_node("Classroom/Shell/Yard")
	yard.position += Vector3(span, 0.0, span) * 0.5
	# 引いたカメラでも月明かりの影が消えない距離まで伸ばす
	var moon: DirectionalLight3D = _stage.get_node("Moon")
	moon.directional_shadow_max_distance = camera.position.distance_to(camera.look_target) + span


func _disable_effects(names: Array) -> void:
	if "blur" in names:
		(_stage.get_node("Camera") as Camera3D).attributes = null
	if "glow" in names:
		var world: WorldEnvironment = _stage.get_node("Environment")
		world.environment = world.environment.duplicate()
		world.environment.glow_enabled = false
	if "shadow" in names:
		for light: Light3D in _stage.find_children("*", "Light3D", true, false):
			light.shadow_enabled = false
