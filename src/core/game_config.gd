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
## A production facility pays back its build cost within this many days
## (FR-STN-10): daily output = ceil(build cost ÷ payback days).
var paybackDays: int = 10
var manualFarmCost: int = 4
var autoFarmCost: int = 8
var commCost: int = 6
## Integrity lost per point of damage, k in max(0, 100 − k × sum) (FR-STN-13).
var integrityLossPerDamage: float = 0.2
## Most integrity one crisis event may take, in percentage points (FR-STN-18).
var maxDropPerEvent: float = 20.0
## Chain damage (FR-STN-17).
var dailyDecay: int = 10
var chainThreshold: int = 50
var chainDamage: int = 5

# Crisis (SRS 3.3).
var intensityRatio: float = 5.0
var day1BaseIntensity: float = 20.0
var minCoefficient: float = 0.7
var maxCoefficient: float = 1.3
var maxDailyChange: float = 0.1
## How long a colonist crisis lasts (FR-CRI-09).
var colonistCrisisSeconds: float = 30.0


## The config in [param path]; defaults for anything missing, and all
## defaults when the file does not exist.
static func fromFile(path: String = DEFAULT_PATH) -> GameConfig:
	# TODO(agent, PR A3)
	return GameConfig.new()


## A config with the keys of [param values] set; other fields keep defaults.
static func fromDict(values: Dictionary) -> GameConfig:
	# TODO(agent, PR A3)
	return GameConfig.new()
