## Every starting rule value of subsystems A owns (core flow, station, crisis)
## in one place (NFR-07). GameConfig.fromFile() reads res://config/game_config.json;
## anything the file leaves out keeps the default below. Colonist and
## TaskDispatcher values move here in PR B4.
class_name GameConfig
extends RefCounted

const DEFAULT_PATH := "res://config/game_config.json"

# Core flow (SRS 3.1).
## Real seconds in one game day (FR-CORE-02).
var dayLengthSeconds: float = 60.0
## Surviving to the end of this day wins (FR-CORE-05).
var lastDay: int = 30
## Integrity below this loses the run (FR-CORE-08).
var failIntegrity: float = 25.0
## Seconds of continuous communication loss that lose the run (FR-CORE-09).
var commDownLimitSeconds: float = 120.0
## Score weights (FR-CORE-14).
var scoreDayWeight: int = 10
var scoreBuiltWeight: int = 2
var scoreAutoWeight: int = 5
var scoreColonistWeight: int = 10

# Station (SRS 3.2).
## Opening supply (FR-STN-21).
var startSupply: int = 10
## True: the first facilities and the crew quarters stand somewhere else in
## every run (FR-STN-29). False: always at the same cells.
var randomStart: bool = true
## A production facility pays back its build cost within this many days
## (FR-STN-10): daily output = ceil(build cost ÷ payback days).
var paybackDays: int = 10
var manualFarmCost: int = 4
var autoFarmCost: int = 8
var commCost: int = 6
var recyclerCost: int = 6
## Integrity lost per point of damage, k in max(0, 100 − k × sum) (FR-STN-13).
var integrityLossPerDamage: float = 0.2
## Most integrity one crisis event may take, in percentage points (FR-STN-18).
var maxDropPerEvent: float = 20.0
## Chain damage (FR-STN-17).
var dailyDecay: int = 10
var chainThreshold: int = 50
var chainDamage: int = 5
## Waste one facility leaves on a day it produced (FR-STN-25).
var wastePerFacility: int = 1
## Waste one recycler clears a day (FR-STN-26).
var recyclePerDay: int = 5
## Every this many units of waste damage one facility a day, by wasteDamage
## (FR-STN-27).
var wastePerHit: int = 10
var wasteDamage: int = 10

# Crisis (SRS 3.3).
var intensityRatio: float = 5.0
var day1BaseIntensity: float = 20.0
var minCoefficient: float = 0.7
var maxCoefficient: float = 1.3
var maxDailyChange: float = 0.1
## How long a colonist crisis lasts (FR-CRI-09).
var colonistCrisisSeconds: float = 30.0


## The config in [param path]; defaults for anything missing, and all
## defaults when the file does not exist or is not a JSON object.
static func fromFile(path: String = DEFAULT_PATH) -> GameConfig:
	if not FileAccess.file_exists(path):
		return GameConfig.new()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_warning("GameConfig: %s is not a JSON object; using the defaults." % path)
		return GameConfig.new()
	return fromDict(parsed)


## A config with the keys of [param values] set; other fields keep defaults.
## JSON gives every number as a float, so int fields are converted. Unknown
## keys are reported and skipped.
static func fromDict(values: Dictionary) -> GameConfig:
	var config := GameConfig.new()
	var fields := {}
	for property in config.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			fields[property.name] = property.type
	for key in values:
		if not fields.has(key):
			push_warning("GameConfig: unknown key \"%s\" ignored." % key)
			continue
		var value: Variant = values[key]
		match fields[key]:
			TYPE_INT:
				value = int(value)
			TYPE_FLOAT:
				value = float(value)
		config.set(key, value)
	return config
