## The end-of-run summary and score (FR-CORE-11～14; SDS class-station-crisis).
## GameClock creates one when the run ends.
class_name Settlement
extends RefCounted

## The day the run ended on.
var dayReached: int = 0
## 30 after a win, dayReached − 1 after a loss (FR-CORE-14).
var daysSurvived: int = 0
## Built facilities, automated and function facilities included (FR-CORE-13).
var builtCount: int = 0
var autoCount: int = 0
## Station integrity in percent, 0～100.
var integrity: float = 0.0
var aliveColonists: int = 0
## Score weights come from here (NFR-07).
var config: GameConfig


func _init(p_dayReached: int = 0, p_won: bool = false, p_builtCount: int = 0, p_autoCount: int = 0,
		p_integrity: float = 0.0, p_aliveColonists: int = 0, p_config: GameConfig = null) -> void:
	config = p_config if p_config != null else GameConfig.new()
	dayReached = p_dayReached
	daysSurvived = config.lastDay if p_won else maxi(0, p_dayReached - 1)
	builtCount = p_builtCount
	autoCount = p_autoCount
	integrity = p_integrity
	aliveColonists = p_aliveColonists


## A settlement of [param clock]'s current state (FR-CORE-13).
## A run still playing counts as not won.
static func fromGame(clock: GameClock) -> Settlement:
	var station := clock.station
	return Settlement.new(clock.day, clock.state == GameState.WON,
		station.getBuiltFacilities().size(), station.getAutoCount(),
		station.computeIntegrity(), clock.aliveCount(), clock.config)


## days × 10 + built × 2 + automated × 5 + integrity + alive colonists × 10,
## with the weights from the config file (FR-CORE-14, NFR-07). Integrity is
## rounded down to a whole percent (a tiny margin absorbs float error, so
## 80.0 never becomes 79), and the score is a whole number.
func computeScore() -> int:
	return (daysSurvived * config.scoreDayWeight
		+ builtCount * config.scoreBuiltWeight
		+ autoCount * config.scoreAutoWeight
		+ floori(integrity + 0.000001)
		+ aliveColonists * config.scoreColonistWeight)
