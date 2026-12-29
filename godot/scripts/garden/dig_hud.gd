class_name DigHud
extends CanvasLayer
## 掘れる庭園の画面表示。数と、掘る元気と、計測の結果を出す。

signal measure_requested
signal restart_requested

## 画面の端から空ける幅（px）。切り欠きや角の丸みの分は別に足す。
const PADDING := 36
const HINT_SECONDS := 9.0
const TIRED_COLOR := Color(1.0, 0.42, 0.36)

var _tired_tween: Tween
var _is_measured: bool = false

@onready var _frame: MarginContainer = %Frame
@onready var _counts: Label = %Label
@onready var _energy: ProgressBar = %Energy
@onready var _hint: Label = %Hint
@onready var _measure: Button = %Measure
@onready var _report: PanelContainer = %Report
@onready var _report_text: Label = %Text


func _ready() -> void:
	_measure.pressed.connect(_on_measure_pressed)
	get_viewport().size_changed.connect(_fit)
	_fit()
	var tween := create_tween()
	tween.tween_interval(HINT_SECONDS)
	tween.tween_property(_hint, "modulate:a", 0.0, 1.0)


func show_state(energy: float, imps: int, plants: int) -> void:
	_energy.value = energy
	_counts.text = "使い魔 %d   草 %d" % [imps, plants]


## 元気が足りないことを、ゲージの色で知らせる。
func show_tired() -> void:
	if _tired_tween != null:
		_tired_tween.kill()
	_energy.modulate = TIRED_COLOR
	_tired_tween = create_tween()
	_tired_tween.tween_property(_energy, "modulate", Color.WHITE, 0.5)


## 計測の途中経過か結果を出す。計測後の庭は遊べないので、ボタンをやり直しに変える。
func show_report(text: String, is_running: bool) -> void:
	_hint.hide()
	_report.show()
	_report_text.text = text
	_measure.disabled = is_running
	_is_measured = true
	_measure.text = "計測中" if is_running else "はじめから"


func _on_measure_pressed() -> void:
	if _is_measured:
		restart_requested.emit()
	else:
		measure_requested.emit()


func _fit() -> void:
	var window := Vector2(DisplayServer.window_get_size())
	var ratio := get_viewport().get_visible_rect().size / window
	var safe := Rect2(0.0, 0.0, window.x, window.y)
	# パソコンでは画面全体に対する値が返り、ウィンドウとは合わない
	if OS.has_feature("mobile"):
		safe = Rect2(DisplayServer.get_display_safe_area())
	_frame.add_theme_constant_override("margin_left", int(safe.position.x * ratio.x) + PADDING)
	_frame.add_theme_constant_override("margin_top", int(safe.position.y * ratio.y) + PADDING)
	_frame.add_theme_constant_override("margin_right", int((window.x - safe.end.x) * ratio.x) + PADDING)
	_frame.add_theme_constant_override("margin_bottom", int((window.y - safe.end.y) * ratio.y) + PADDING)
