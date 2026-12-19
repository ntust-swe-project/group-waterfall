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
	# TODO(agent, PR A3): store the values and work out daysSurvived.


## A settlement of [param clock]'s current state (FR-CORE-13).
static func fromGame(clock: GameClock) -> Settlement:
	# TODO(agent, PR A3)
	return Settlement.new()


## days × 10 + built × 2 + automated × 5 + integrity + alive colonists × 10,
## with the weights from the config file (FR-CORE-14, NFR-07).
func computeScore() -> int:
	# TODO(agent, PR A3)
	return 0
