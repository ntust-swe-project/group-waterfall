## Schedules one wave a day and tunes its strength (SRS 3.3, SDS
## class-station-crisis, seq-crisis). GameClock calls onNewDay(), tick() and
## onDayEnd(); it never touches Wave directly.
class_name CrisisManager
extends RefCounted

## Default length of a game day in seconds (FR-CORE-02) and default largest
## daily change of the coefficient (FR-CRI-13). The values in use come from
## config (dayLengthSeconds, maxDailyChange); these stay for the HW5 tests.
const DAY_SECONDS := 60.0
const MAX_DAILY_CHANGE := 0.1
## Most crises in one wave, so a wave of small colonist crises stays short.
const MAX_CRISES_PER_WAVE := 3
## Most damage one facility crisis may ask for (FR-STN-18).
const MAX_FACILITY_SEVERITY := 100
## Where each development metric counts as fully good (score 1); at or below
## the low end it counts as fully bad (score 0). Integrity below 25 loses the
## game (FR-CORE-08); a run starts with 10 supply and 3 colonists (FR-STN-21,
## FR-COL-17). Not in the config file: NFR-07 does not list them.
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
## Rule values (NFR-07): base intensity, coefficient bounds, day length and
## colonist crisis length. Set by _init().
var config: GameConfig
## Every wave that has fired this run, in order (NFR-08: two runs with the same
## seed give the same history).
var history: Array[Wave] = []
## Asked after each crisis of a wave; true stops the rest of the wave.
## GameClock sets it to its checkFailure() (seq-crisis, FR-CORE-06).
var stopCheck: Callable = Callable()
## Where writeDebugLog() writes; tests may point it elsewhere (NFR-09).
var debugLogPath: String = "user://debug_log.csv"

## First line of the debug log: day, base intensity, coefficient and the 4
## development metrics (NFR-09).
const DEBUG_LOG_HEADER := "day,base_intensity,coefficient,supply,integrity,auto_count,alive_colonists"


func _init(p_seed: int = 0, p_config: GameConfig = null) -> void:
	seed = p_seed
	config = p_config if p_config != null else GameConfig.new()
	random = CrisisRandom.new(p_seed)


## One new instance of each of the 5 crisis kinds (FR-CRI-05), in this order:
## MeteorStrike, CommInterference, EquipmentFailure, ColonistDeterioration,
## SolarStorm.
static func allCrisisTypes() -> Array[Crisis]:
	return [MeteorStrike.new(), CommInterference.new(), EquipmentFailure.new(), ColonistDeterioration.new(),
		SolarStorm.new()]


## Base intensity of [param day], rising linearly every day; the last day is
## config.intensityRatio (5) times day 1 (FR-CRI-04). Day 1 is
## config.day1BaseIntensity (20 damage points, so day 30 is 100, the most one
## facility crisis may do, FR-STN-18; tuned by play testing, NFR-10).
## Days outside 1～lastDay use the nearest end.
func baseIntensity(day: int) -> float:
	var last := maxi(2, config.lastDay)
	var d := clampi(day, 1, last)
	return config.day1BaseIntensity * (1.0 + (config.intensityRatio - 1.0) * (d - 1) / float(last - 1))


## Picks one crisis kind with random.nextIndex(), in the order of
## allCrisisTypes(), and returns a new instance (FR-CRI-05).
func pickCrisis() -> Crisis:
	var kinds := allCrisisTypes()
	return kinds[random.nextIndex(kinds.size())]


## Builds the wave of [param day]: triggerSecond from random.nextFloat() ×
## config.dayLengthSeconds, and at least one crisis (FR-CRI-01, 02). Crises are picked
## until their severities add up to baseIntensity(day) × coefficient
## (SRS 3.3), at most MAX_CRISES_PER_WAVE of them. A facility crisis asks for
## the rest of the intensity, at most 100; a colonist crisis gets level 1～3
## and lasts config.colonistCrisisSeconds (FR-CRI-09).
func scheduleWave(day: int) -> Wave:
	var second := random.nextFloat() * config.dayLengthSeconds
	if second >= config.dayLengthSeconds:
		second = 0.0
	var wave := Wave.new(day, second)
	wave.colonistCrisisSeconds = config.colonistCrisisSeconds
	var remaining := baseIntensity(day) * coefficient
	while wave.crises.is_empty() or (remaining > 0.0 and wave.crises.size() < MAX_CRISES_PER_WAVE):
		var crisis := pickCrisis()
		if crisis is ColonistDeterioration:
			(crisis as ColonistDeterioration).level = 1 + random.nextIndex(3)
			(crisis as ColonistDeterioration).durationSeconds = config.colonistCrisisSeconds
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


## Fires the wave once [param secondsInDay] reaches its triggerSecond, and
## adds it to history. stopCheck may cut the wave short.
func tick(secondsInDay: float) -> void:
	if currentWave == null or currentWave.triggered or secondsInDay < currentWave.triggerSecond:
		return
	currentWave.trigger(CrisisContext.new(random.rng, [], colonists, station), stopCheck)
	history.append(currentWave)


## End of [param day]: writes the debug log line of the day, then evaluates
## the station and colonists for tomorrow's coefficient (seq-crisis).
func onDayEnd(day: int) -> void:
	writeDebugLog(day)
	evaluateDevelopment(currentMetrics())


## Appends one line for [param day] to debugLogPath: day, base intensity,
## coefficient and the 4 development metrics (NFR-09). Never shown on screen
## (FR-CRI-14). Starts a new file, with a header line, on day 1 or when the
## file does not exist yet. A file that cannot be opened is reported and
## skipped: the debug log never stops the game.
func writeDebugLog(day: int) -> void:
	var fresh := day <= 1 or not FileAccess.file_exists(debugLogPath)
	var file := FileAccess.open(debugLogPath, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if file == null:
		push_warning("CrisisManager: cannot write %s (%s)." % [debugLogPath, error_string(FileAccess.get_open_error())])
		return
	if fresh:
		file.store_line(DEBUG_LOG_HEADER)
	else:
		file.seek_end()
	var m := currentMetrics()
	file.store_line("%d,%.3f,%.3f,%d,%.1f,%d,%d" % [
		day, baseIntensity(day), coefficient, m.supply, m.integrity, m.autoCount, m.aliveColonists])
	file.close()


## The development metrics of station and colonists right now (FR-CRI-11,
## IF-08): total supply, integrity, built automated facilities and living
## colonists (a collapsed colonist is alive). Defaults without a station.
func currentMetrics() -> DevelopmentMetrics:
	var alive := ColonistRoster.aliveCount(colonists)
	if station == null:
		return DevelopmentMetrics.new(0, 100.0, 0, alive)
	return DevelopmentMetrics.new(station.getSupply()["total"], station.computeIntegrity(), station.getAutoCount(), alive)


## End of a day: computes the coefficient for the next day from
## [param metrics], kept in config.minCoefficient～maxCoefficient (0.7～1.3)
## and within config.maxDailyChange (0.1) of today's, stores it in
## coefficient (FR-CRI-10～13). A better metric never gives a lower
## coefficient.
##
## Each metric becomes a score in 0～1 (see the *_GOOD / *_BAD constants); the
## average score s gives the target min + (max − min) × s, and the
## coefficient moves toward it by at most maxDailyChange.
func evaluateDevelopment(metrics: DevelopmentMetrics) -> void:
	var score := (
		_score(metrics.supply, 0.0, SUPPLY_GOOD)
		+ _score(metrics.integrity, INTEGRITY_BAD, INTEGRITY_GOOD)
		+ _score(metrics.autoCount, 0.0, AUTO_COUNT_GOOD)
		+ _score(metrics.aliveColonists, COLONISTS_BAD, COLONISTS_GOOD)
	) / 4.0
	var target := config.minCoefficient + (config.maxCoefficient - config.minCoefficient) * score
	var next := clampf(target, coefficient - config.maxDailyChange, coefficient + config.maxDailyChange)
	coefficient = clampf(next, config.minCoefficient, config.maxCoefficient)


## 0 at or below [param bad], 1 at or above [param good], linear in between.
static func _score(value: float, bad: float, good: float) -> float:
	return clampf((value - bad) / (good - bad), 0.0, 1.0)
