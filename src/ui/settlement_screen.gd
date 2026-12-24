## The end of a run: result, day, reason, the 4 figures and the score
## (FR-CORE-11～14, UI-07), and a button for a new run (FR-CORE-15).
class_name SettlementScreen
extends CenterContainer

signal restart_requested

@onready var _result: Label = %ResultLabel
@onready var _reason: Label = %ReasonLabel
@onready var _metrics: Label = %MetricsLabel
@onready var _score: Label = %ScoreLabel


func _ready() -> void:
	(%RestartButton as Button).pressed.connect(restart_requested.emit)


## [param info] is MainScreen.coreInfo().
func showResult(info: Dictionary) -> void:
	var settlement: Settlement = info["settlement"]
	var won: bool = info["state"] == GameState.WON
	_result.text = "%s　第 %d 天" % ["勝利" if won else "失敗", settlement.dayReached]
	_reason.text = UiText.failReason(info["failReason"])
	_reason.visible = not won
	_metrics.text = "太空站規模 %d\n自動化設施 %d\n完整度 %s\n存活殖民者 %d" % [
		settlement.builtCount, settlement.autoCount,
		UiText.percent(settlement.integrity), settlement.aliveColonists]
	_score.text = "總分 %d" % settlement.computeScore()


## Moves the opening animation on by [param delta] seconds. The labels hold the
## final text all the time; only how they appear is animated.
func advance(_delta: float) -> void:
	pass


## True until the opening animation has ended.
func isAnimating() -> bool:
	return false


## The score the player sees right now; it counts up to the final one.
func shownScore() -> int:
	return -1
