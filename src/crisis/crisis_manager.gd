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

var seed: int = 0
## Coefficient for the current day; 1.0 on day 1 (FR-CRI-10). Never shown to
## the player (FR-CRI-14).
var coefficient: float = 1.0
## Actual intensity of the current day: baseIntensity(day) × coefficient
## (FR-CRI-10). Set by onNewDay().
var intensity: float = 0.0
## Every random draw goes through here (NFR-08). Tests may replace it.
var random: CrisisRandom


func _init(p_seed: int = 0) -> void:
	seed = p_seed
	random = CrisisRandom.new(p_seed)


## One new instance of each of the 4 crisis kinds (FR-CRI-05), in this order:
## MeteorStrike, CommInterference, EquipmentFailure, ColonistDeterioration.
## Skeleton only: not implemented yet.
static func allCrisisTypes() -> Array[Crisis]:
	return []


## Base intensity of [param _day], rising every day; day 30 is 5 times day 1
## (FR-CRI-04). Skeleton only: not implemented yet.
func baseIntensity(_day: int) -> float:
	return 0.0


## Picks one crisis kind with random.nextIndex(4), in the order of
## allCrisisTypes(), and returns a new instance (FR-CRI-05).
## Skeleton only: not implemented yet.
func pickCrisis() -> Crisis:
	return null


## Builds the wave of [param _day]: triggerSecond from random.nextFloat() ×
## DAY_SECONDS, and at least one crisis (FR-CRI-01, 02).
## Skeleton only: not implemented yet.
func scheduleWave(_day: int) -> Wave:
	return null


## Start of [param _day]: sets intensity and schedules the day's wave.
## Skeleton only: not implemented yet.
func onNewDay(_day: int) -> void:
	pass


## Fires the wave when [param _secondsInDay] reaches its triggerSecond.
## Skeleton only: not implemented yet.
func tick(_secondsInDay: float) -> void:
	pass


## End of a day: computes the coefficient for the next day from
## [param _metrics], kept in 0.7～1.3 and within 0.1 of today's, stores it in
## coefficient (FR-CRI-10～13). A better metric never gives a
## lower coefficient. Skeleton only: not implemented yet.
func evaluateDevelopment(_metrics: DevelopmentMetrics) -> void:
	pass
