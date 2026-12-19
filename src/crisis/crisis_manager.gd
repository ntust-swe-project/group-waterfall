## Schedules one wave a day and tunes its strength (SRS 3.3, SDS
## class-station-crisis, seq-crisis). GameClock calls onNewDay(), tick() and
## onDayEnd(); it never touches Wave directly.
class_name CrisisManager
extends RefCounted

## Length of a game day in seconds (FR-CORE-02). Moves to the config file (NFR-07).
const DAY_SECONDS := 60.0
## Day 30 base intensity ÷ day 1 base intensity (FR-CRI-04).
const INTENSITY_RATIO := 5.0
const MIN_COEFFICIENT := 0.7
const MAX_COEFFICIENT := 1.3
## Largest change of the coefficient from one day to the next (FR-CRI-13).
const MAX_DAILY_CHANGE := 0.1
## Base intensity of day 1, in damage points: day 30 is then 100, the most one
## facility crisis may do (FR-STN-18). Tuned by play testing (NFR-10).
const DAY1_BASE_INTENSITY := 20.0
const LAST_DAY := 30
## Most crises in one wave, so a wave of small colonist crises stays short.
const MAX_CRISES_PER_WAVE := 3
## Most damage one facility crisis may ask for (FR-STN-18).
const MAX_FACILITY_SEVERITY := 100
## Where each development metric counts as fully good (score 1); at or below
## the low end it counts as fully bad (score 0). Integrity below 25 loses the
## game (FR-CORE-08); a run starts with 10 supply and 3 colonists (FR-STN-21,
## FR-COL-17). All move to the config file (NFR-07).
const SUPPLY_GOOD := 20.0
const INTEGRITY_BAD := 25.0
const INTEGRITY_GOOD := 100.0
const AUTO_COUNT_GOOD := 3.0
const COLONISTS_BAD := 1.0
const COLONISTS_GOOD := 3.0

var seed: int = 0
## Coefficient for the current day; 1.0 on day 1 (FR-CRI-10). Never shown to
## the player (FR-CRI-14).
var coefficient: float = 1.0
## Actual intensity of the current day: baseIntensity(day) × coefficient
## (FR-CRI-10). Set by onNewDay().
var intensity: float = 0.0
## Every random draw goes through here (NFR-08). Tests may replace it.
var random: CrisisRandom
## The wave of the current day, set by onNewDay().
var currentWave: Wave = null
## What the crises act on. GameClock sets them when a run starts (PR A3).
var station: Station = null
var colonists: Array = []
## Rule values (NFR-07). Set by _init().
var config: GameConfig
## Every wave that has fired this run, in order (NFR-08: two runs with the same
## seed give the same history).
var history: Array[Wave] = []
## Where writeDebugLog() writes; tests may point it elsewhere (NFR-09).
var debugLogPath: String = "user://debug_log.csv"


func _init(p_seed: int = 0, p_config: GameConfig = null) -> void:
	seed = p_seed
	config = p_config if p_config != null else GameConfig.new()
	random = CrisisRandom.new(p_seed)


## One new instance of each of the 4 crisis kinds (FR-CRI-05), in this order:
## MeteorStrike, CommInterference, EquipmentFailure, ColonistDeterioration.
static func allCrisisTypes() -> Array[Crisis]:
	return [MeteorStrike.new(), CommInterference.new(), EquipmentFailure.new(), ColonistDeterioration.new()]


## Base intensity of [param day], rising linearly every day; day 30 is 5 times
## day 1 (FR-CRI-04). Days outside 1～30 use the nearest end.
func baseIntensity(day: int) -> float:
	var d := clampi(day, 1, LAST_DAY)
	return DAY1_BASE_INTENSITY * (1.0 + (INTENSITY_RATIO - 1.0) * (d - 1) / float(LAST_DAY - 1))


## Picks one crisis kind with random.nextIndex(4), in the order of
## allCrisisTypes(), and returns a new instance (FR-CRI-05).
func pickCrisis() -> Crisis:
	var kinds := allCrisisTypes()
	return kinds[random.nextIndex(kinds.size())]


## Builds the wave of [param day]: triggerSecond from random.nextFloat() ×
## DAY_SECONDS, and at least one crisis (FR-CRI-01, 02). Crises are picked
## until their severities add up to baseIntensity(day) × coefficient
## (SRS 3.3), at most MAX_CRISES_PER_WAVE of them. A facility crisis asks for
## the rest of the intensity, at most 100; a colonist crisis gets level 1～3.
func scheduleWave(day: int) -> Wave:
	var second := random.nextFloat() * DAY_SECONDS
	if second >= DAY_SECONDS:
		second = 0.0
	var wave := Wave.new(day, second)
	var remaining := baseIntensity(day) * coefficient
	while wave.crises.is_empty() or (remaining > 0.0 and wave.crises.size() < MAX_CRISES_PER_WAVE):
		var crisis := pickCrisis()
		if crisis is ColonistDeterioration:
			(crisis as ColonistDeterioration).level = 1 + random.nextIndex(3)
			crisis.severity = (crisis as ColonistDeterioration).level
		else:
			crisis.severity = clampi(ceili(remaining), 1, MAX_FACILITY_SEVERITY)
		remaining -= crisis.severity
		wave.crises.append(crisis)
	return wave


## Start of [param day]: sets intensity to baseIntensity(day) × coefficient
## (FR-CRI-10) and schedules the day's wave.
func onNewDay(day: int) -> void:
	intensity = baseIntensity(day) * coefficient
	currentWave = scheduleWave(day)


## Fires the wave once [param secondsInDay] reaches its triggerSecond.
func tick(secondsInDay: float) -> void:
	if currentWave == null or currentWave.triggered or secondsInDay < currentWave.triggerSecond:
		return
	currentWave.trigger(CrisisContext.new(random.rng, [], colonists, station))


## End of [param day]: writes the debug log line of the day, then evaluates
## the station and colonists for tomorrow's coefficient (seq-crisis).
func onDayEnd(day: int) -> void:
	# TODO(agent, PR A3)
	pass


## Appends one line for [param day] to debugLogPath: day, base intensity,
## coefficient and the 4 development metrics (NFR-09). Never shown on screen
## (FR-CRI-14). Starts a new file on day 1.
func writeDebugLog(day: int) -> void:
	# TODO(agent, PR A3)
	pass


## The development metrics of station and colonists right now (FR-CRI-11, IF-08).
func currentMetrics() -> DevelopmentMetrics:
	# TODO(agent, PR A3)
	return DevelopmentMetrics.new()


## End of a day: computes the coefficient for the next day from
## [param metrics], kept in 0.7～1.3 and within 0.1 of today's, stores it in
## coefficient (FR-CRI-10～13). A better metric never gives a lower
## coefficient.
##
## Each metric becomes a score in 0～1 (see the *_GOOD / *_BAD constants); the
## average score s gives the target 0.7 + 0.6 × s, and the coefficient moves
## toward it by at most 0.1.
func evaluateDevelopment(metrics: DevelopmentMetrics) -> void:
	var score := (
		_score(metrics.supply, 0.0, SUPPLY_GOOD)
		+ _score(metrics.integrity, INTEGRITY_BAD, INTEGRITY_GOOD)
		+ _score(metrics.autoCount, 0.0, AUTO_COUNT_GOOD)
		+ _score(metrics.aliveColonists, COLONISTS_BAD, COLONISTS_GOOD)
	) / 4.0
	var target := MIN_COEFFICIENT + (MAX_COEFFICIENT - MIN_COEFFICIENT) * score
	var next := clampf(target, coefficient - MAX_DAILY_CHANGE, coefficient + MAX_DAILY_CHANGE)
	coefficient = clampf(next, MIN_COEFFICIENT, MAX_COEFFICIENT)


## 0 at or below [param bad], 1 at or above [param good], linear in between.
static func _score(value: float, bad: float, good: float) -> float:
	return clampf((value - bad) / (good - bad), 0.0, 1.0)
