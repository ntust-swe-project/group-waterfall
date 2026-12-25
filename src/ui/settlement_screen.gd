## The end of a run: result, day, reason, the 4 figures and the score
## (FR-CORE-11～14, UI-07), how each colonist ended (UI-19), and the buttons for
## a new run (FR-CORE-15) and the title screen (UI-19).
##
## The labels hold the final text all the time. The opening animation only
## uncovers them one after the other; while the score is still covered,
## ScoreCounter counts up in its place.
class_name SettlementScreen
extends CenterContainer

signal restart_requested
signal home_requested

# When each part appears, in seconds from the start.
const _REASON_START := 0.5
const _METRICS_START := 0.8
const _COLONISTS_START := 1.6
const _SCORE_START := 2.0
const _END := 3.2
const _FADE_SECONDS := 0.4

const _PARTICLES := 70

const _ROW_FONT_SIZE := 26
# Wide enough for the longest name and for "心理崩潰"; then HP, satiety, stress.
const _ROW_WIDTHS: Array[float] = [170.0, 130.0, 110.0, 110.0, 110.0]

# The result on screen; another one starts the animation again.
var _shown: Settlement = null
var _finalScore := 0
var _won := false
var _time := 0.0

@onready var _result: Label = %ResultLabel
@onready var _reason: Label = %ReasonLabel
@onready var _metrics: Label = %MetricsLabel
@onready var _colonists: Control = %ColonistResults
@onready var _score: Label = %ScoreLabel
@onready var _counter: Label = %ScoreCounter


func _ready() -> void:
	(%RestartButton as Button).pressed.connect(restart_requested.emit)
	(%ResultHomeButton as Button).pressed.connect(home_requested.emit)


## [param info] is MainScreen.coreInfo(); [param colonists] and [param names] are
## those of the GameSession.
func showResult(info: Dictionary, colonists: Array, names: Dictionary[String, String]) -> void:
	var settlement: Settlement = info["settlement"]
	_won = info["state"] == GameState.WON
	_result.text = "%s　第 %d 天" % ["勝利" if _won else "失敗", settlement.dayReached]
	_result.add_theme_color_override("font_color", Palette.GOOD if _won else Palette.DANGER)
	_reason.text = UiText.failReason(info["failReason"])
	_reason.visible = not _won
	_metrics.text = "太空站規模 %d\n自動化設施 %d\n完整度 %s\n存活殖民者 %d" % [
		settlement.builtCount, settlement.autoCount,
		UiText.percent(settlement.integrity), settlement.aliveColonists]
	_finalScore = settlement.computeScore()
	_score.text = _scoreText(_finalScore)
	if settlement != _shown:
		_shown = settlement
		_listColonists(colonists, names)
		_time = 0.0
		_uncover()


## Moves the opening animation on by [param delta] seconds.
func advance(delta: float) -> void:
	_time += delta
	_uncover()
	queue_redraw()


## True until the opening animation has ended.
func isAnimating() -> bool:
	return _shown != null and _time < _END


## The score the player sees right now; it counts up to the final one.
func shownScore() -> int:
	return floori(_finalScore * ease(_part(_SCORE_START, _END), 0.4)) if isAnimating() else _finalScore


func _process(delta: float) -> void:
	if is_visible_in_tree():
		advance(RealTime.seconds(delta))


# One row for each colonist, in the colors of the map.
func _listColonists(colonists: Array, names: Dictionary[String, String]) -> void:
	for row in _colonists.get_children():
		_colonists.remove_child(row)
		row.queue_free()
	for i in colonists.size():
		var colonist: Colonist = colonists[i]
		var state := Palette.GOOD if colonist.isAlive else Palette.DANGER
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		_addCell(row, names[colonist.id], Palette.colonist(i))
		_addCell(row, UiText.outcome(colonist), Palette.WARNING if colonist.isCollapsed and colonist.isAlive else state)
		_addCell(row, "HP %d" % colonist.hp, Palette.TEXT)
		_addCell(row, "飽食 %d" % colonist.satiety, Palette.TEXT)
		_addCell(row, "壓力 %d" % colonist.stress, Palette.TEXT)
		_colonists.add_child(row)


func _addCell(row: HBoxContainer, text: String, color: Color) -> void:
	var cell := Label.new()
	cell.text = text
	cell.custom_minimum_size.x = _ROW_WIDTHS[row.get_child_count()]
	cell.add_theme_font_size_override("font_size", _ROW_FONT_SIZE)
	cell.add_theme_color_override("font_color", color)
	row.add_child(cell)


func _scoreText(score: int) -> String:
	return "總分 %d" % score


# How far the time is between [param from] and [param to], 0～1.
func _part(from: float, to: float) -> float:
	return clampf((_time - from) / (to - from), 0.0, 1.0)


func _uncover() -> void:
	_result.modulate.a = _part(0.0, _FADE_SECONDS)
	_result.pivot_offset = _result.size / 2.0
	_result.scale = Vector2.ONE * lerpf(1.6, 1.0, ease(_part(0.0, _FADE_SECONDS), 0.3))
	_reason.modulate.a = _part(_REASON_START, _REASON_START + _FADE_SECONDS)
	_metrics.visible_ratio = _part(_METRICS_START, _SCORE_START)
	_colonists.modulate.a = _part(_COLONISTS_START, _COLONISTS_START + _FADE_SECONDS)
	# self_modulate leaves the counter, a child of the label, alone.
	_score.self_modulate.a = 0.0 if isAnimating() else 1.0
	_counter.visible = isAnimating()
	_counter.modulate.a = _part(_SCORE_START, _SCORE_START + 0.2)
	_counter.text = _scoreText(shownScore())


# Sparks that rise after a win, wreckage that drifts after a loss.
func _draw() -> void:
	var light := Palette.GOOD if _won else Palette.DANGER
	SpaceBackground.drawGlow(self, size / 2.0, 900.0, Color(light, 0.30 * _part(0.0, 1.0)))
	for i in _PARTICLES:
		var column := fmod(i * 0.618034, 1.0)
		var speed := 0.05 + 0.07 * fmod(i * 0.377, 1.0)
		var way := fmod(i * 0.271 + _time * speed, 1.0)
		if _won:
			var color: Color = [Palette.GOOD, Palette.ACCENT, Palette.WARNING][i % 3]
			draw_circle(Vector2((column + 0.01 * sin(_time * 2.0 + i)) * size.x, (1.0 - way) * size.y),
				2.0 + 3.0 * fmod(i * 0.53, 1.0), Color(color, sin(way * PI) * _part(0.0, 1.0)))
		else:
			draw_set_transform(Vector2(way * size.x, column * size.y), _time * (speed * 12.0) + i)
			var side := 5.0 + 13.0 * fmod(i * 0.53, 1.0)
			draw_rect(Rect2(-side / 2.0, -side / 4.0, side, side / 2.0),
				Color(Palette.METAL_DARK, 0.8 * sin(way * PI) * _part(0.0, 1.0)))
	draw_set_transform(Vector2.ZERO)
