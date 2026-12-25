## Game flow: days, win and loss (SRS 3.1; SDS class-station-crisis, seq-crisis).
##
## tick(delta) moves the run on: CrisisManager.tick() and a failure check every
## step; at the end of a day Station.dailyDecay(), another failure check,
## CrisisManager.onDayEnd(), then a win after the last day or the next day.
class_name GameClock
extends RefCounted

## Where the opening facilities stand on the 8×8 map without
## config.randomStart. Not next to each other, so chain damage (FR-STN-17) does
## not pass between them.
const START_FARM_POSITION := Vector2i(2, 3)
const START_COMM_POSITION := Vector2i(5, 4)
## Lets time added in steps such as 0.1 still reach a day end or the
## communication limit despite float rounding.
const TIME_EPSILON := 0.000001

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
## [param p_config] defaults to GameConfig.fromFile(). Keeps the colonists
## already set with setColonists().
func startNewGame(seed: int = 0, p_config: GameConfig = null) -> void:
	config = p_config if p_config != null else GameConfig.fromFile()
	day = 1
	secondsInDay = 0.0
	state = GameState.PLAYING
	failReason = -1
	commDownSeconds = 0.0
	settlement = null
	station = Station.new(config.startSupply, config)
	var cells := _startCells(seed)
	station.quarters = cells[2]
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM, config), cells[0])
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.COMM, config), cells[1])
	crisisManager = CrisisManager.new(seed, config)
	crisisManager.station = station
	crisisManager.colonists = colonists
	crisisManager.stopCheck = checkFailure
	crisisManager.onNewDay(day)


# The cells of the farm, the communication facility and the crew quarters
# (FR-STN-29). Random ones never touch each other, also not at a corner. The
# random source is its own, so the layout never changes the crises (NFR-08).
func _startCells(seed: int) -> Array[Vector2i]:
	if not config.randomStart:
		return [START_FARM_POSITION, START_COMM_POSITION, Station.DEFAULT_QUARTERS]
	var random := RandomNumberGenerator.new()
	random.seed = hash("layout %d" % seed)
	var left: Array[Vector2i] = []
	for y in Station.MAP_SIZE.y:
		for x in Station.MAP_SIZE.x:
			left.append(Vector2i(x, y))
	var result: Array[Vector2i] = []
	for i in 3:
		var picked: Vector2i = left[random.randi_range(0, left.size() - 1)]
		result.append(picked)
		left = left.filter(func(cell: Vector2i) -> bool:
			return maxi(absi(cell.x - picked.x), absi(cell.y - picked.y)) > 1)
	return result


## Moves the run on by [param delta] seconds (FR-CORE-01, 02, 05, 06).
## Does nothing once the run has ended.
##
## A long [param delta] is cut at every day end, so each day gets its own
## crisis tick, daily decay and day-end evaluation. The run stops in the same
## call as soon as a failure condition holds (FR-CORE-06), also part way
## through a wave: the crisis manager checks after each crisis event
## (seq-crisis). The rest of [param delta] is dropped. Colonist vitals are not moved on here: the main
## loop of B4／B6 calls Colonist.updateVitals() (decided 2026-12-19).
func tick(delta: float) -> void:
	var remaining := delta
	while remaining > 0.0 and state == GameState.PLAYING:
		var toDayEnd := config.dayLengthSeconds - secondsInDay
		var dayEnds := remaining >= toDayEnd - TIME_EPSILON
		var step := toDayEnd if dayEnds else remaining
		# The communication state at the start of the step counts for all of it.
		if station.isCommDown():
			commDownSeconds += step
		else:
			commDownSeconds = 0.0
		secondsInDay = config.dayLengthSeconds if dayEnds else secondsInDay + step
		remaining -= step
		# A crisis event may already have ended the run (stopCheck).
		crisisManager.tick(secondsInDay)
		if state != GameState.PLAYING or checkFailure():
			return
		if dayEnds:
			_endDay()


## Sets the colonists of this run, for GameClock and CrisisManager both
## (IF-07, IF-08). An empty list never counts as "all colonists dead".
func setColonists(list: Array) -> void:
	colonists = list
	if crisisManager != null:
		crisisManager.colonists = list


## Ends the run as lost if a failure condition holds now (FR-CORE-06～10).
## Returns true when it ended the run. When several hold at once the first
## of integrity, communication, colonists is the reason.
func checkFailure() -> bool:
	if state != GameState.PLAYING:
		return false
	if station.computeIntegrity() < config.failIntegrity:
		endGame(GameState.LOST, FailReason.STATION_DESTROYED)
	elif commDownSeconds >= config.commDownLimitSeconds - TIME_EPSILON:
		endGame(GameState.LOST, FailReason.CONTACT_LOST)
	elif not colonists.is_empty() and aliveCount() == 0:
		endGame(GameState.LOST, FailReason.ALL_COLONISTS_DEAD)
	else:
		return false
	return true


## Ends the run with [param p_state] and [param reason] (-1 for a win), and
## creates the settlement (FR-CORE-05, 06, 11). A lost run also writes the
## debug log line of its last day, which onDayEnd() has not written yet
## (NFR-09).
func endGame(p_state: int, reason: int = -1) -> void:
	state = p_state
	failReason = reason if p_state == GameState.LOST else -1
	if p_state == GameState.LOST and crisisManager != null:
		crisisManager.writeDebugLog(day)
	settlement = Settlement.fromGame(self)


## Colonists still alive; a collapsed colonist counts as alive (FR-CORE-10, IF-08).
func aliveCount() -> int:
	return ColonistRoster.aliveCount(colonists)


# Day end (seq-crisis): the day's production and waste, daily decay, damage
# from waste, a failure check, the crisis manager's day end, then a win after the last day or the next day.
func _endDay() -> void:
	# The day's output first: a facility that was operating today produces
	# even if tonight's decay stops it (FR-STN-09, FR-STN-15).
	station.collectProduction()
	station.dailyDecay()
	station.applyWasteDamage()
	if checkFailure():
		return
	crisisManager.onDayEnd(day)
	if day >= config.lastDay:
		endGame(GameState.WON)
		return
	day += 1
	secondsInDay = 0.0
	crisisManager.onNewDay(day)
