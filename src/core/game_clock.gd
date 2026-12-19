## Game flow: days, win and loss (SRS 3.1; SDS class-station-crisis, seq-crisis).
##
## tick(delta) moves the run on: CrisisManager.tick() and a failure check every
## step; at the end of a day Station.dailyDecay(), another failure check,
## CrisisManager.onDayEnd(), then a win after the last day or the next day.
class_name GameClock
extends RefCounted

## Where the opening facilities stand on the 8×8 map. Not next to each other,
## so chain damage (FR-STN-17) does not pass between them.
const START_FARM_POSITION := Vector2i(2, 3)
const START_COMM_POSITION := Vector2i(5, 4)

var day: int = 0
## Seconds into the current day, 0 ≤ secondsInDay < config.dayLengthSeconds.
var secondsInDay: float = 0.0
## GameState value.
var state: int = GameState.PLAYING
## FailReason value, or -1 while the run has not been lost.
var failReason: int = -1
## Seconds the communication has been down without a break (FR-CORE-09).
var commDownSeconds: float = 0.0
var station: Station = null
var crisisManager: CrisisManager = null
## Colonists of this run. Set by the caller until ColonistFactory comes (B6).
var colonists: Array = []
var config: GameConfig = null
## Created by endGame() (FR-CORE-11).
var settlement: Settlement = null


## Starts a run: day 1, a new Station with the opening supply, one manual farm
## and one communication facility, both built and undamaged, and a new
## CrisisManager with [param seed] (FR-CORE-01, FR-STN-19, FR-STN-21, NFR-08).
## [param p_config] defaults to GameConfig.fromFile().
func startNewGame(seed: int = 0, p_config: GameConfig = null) -> void:
	config = p_config if p_config != null else GameConfig.new()
	day = 1
	station = Station.new(config.startSupply)
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), START_FARM_POSITION)
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.COMM), START_COMM_POSITION)
	# TODO(agent, PR A3): state, crisisManager, onNewDay(1), debug log.


## Moves the run on by [param delta] seconds (FR-CORE-01, 02, 05, 06).
## Does nothing once the run has ended.
func tick(delta: float) -> void:
	# TODO(agent, PR A3)
	pass


## Sets the colonists of this run, for GameClock and CrisisManager both
## (IF-07, IF-08). An empty list never counts as "all colonists dead".
func setColonists(list: Array) -> void:
	# TODO(agent, PR A3)
	pass


## Ends the run as lost if a failure condition holds now (FR-CORE-06～10).
## Returns true when it ended the run.
func checkFailure() -> bool:
	# TODO(agent, PR A3)
	return false


## Ends the run with [param p_state] and [param reason] (-1 for a win), and
## creates the settlement (FR-CORE-05, 06, 11).
func endGame(p_state: int, reason: int = -1) -> void:
	# TODO(agent, PR A3)
	pass


## Colonists still alive; a collapsed colonist counts as alive (FR-CORE-10, IF-08).
func aliveCount() -> int:
	# TODO(agent, PR A3)
	return 0
