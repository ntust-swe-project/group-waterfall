class_name Colonist
extends RefCounted

# Efficiency rule values. They move to the config file later (NFR-07).
# Efficiency is counted in percentage points, 100 = 100%.

## Base efficiency before any deduction (FR-COL-16, FR-COL-21).
const BASE_EFFICIENCY_POINTS: int = 100
## Satiety below this value costs efficiency (FR-COL-05).
const LOW_SATIETY_THRESHOLD: int = 5
## Percentage points lost while satiety is low (FR-COL-05).
const LOW_SATIETY_PENALTY_POINTS: int = 20
## Stress above this value costs efficiency (FR-COL-08).
const HIGH_STRESS_THRESHOLD: int = 40
## Percentage points lost while stress is high (FR-COL-08).
const HIGH_STRESS_PENALTY_POINTS: int = 30
## Percentage points lost per crisis impact level D (FR-COL-20).
const CRISIS_PENALTY_POINTS_PER_LEVEL: int = 10
## Bonus per skill level, the coefficient is 1 + 0.1 * L (FR-COL-16).
const SKILL_BONUS_PER_LEVEL: float = 0.1
## Efficiency never goes below this ratio (FR-COL-21).
const MIN_EFFICIENCY: float = 0.0

var id: String = ""
var hp: int = 100
var satiety: int = 30
var stress: int = 0
var buildSkill: int = 0
var repairSkill: int = 0
var productionSkill: int = 0
var tolerance: int = 0
var isAlive: bool = true
var isCollapsed: bool = false
var currentCrisisImpact: int = 0
var currentTask: Task = null

## Work efficiency for [param taskKind] as a ratio, 1.0 = 100%
## (FR-COL-05, FR-COL-08, FR-COL-09, FR-COL-16, FR-COL-20, FR-COL-21).
##
## The hunger, stress and crisis deductions are added up first (FR-COL-09,
## FR-COL-21), then multiplied by the skill coefficient of the task kind
## (FR-COL-16). The result is never below 0 (FR-COL-21).
func calculateEfficiency(taskKind: int) -> float:
	var deductionPoints: int = 0
	if satiety < LOW_SATIETY_THRESHOLD:
		deductionPoints += LOW_SATIETY_PENALTY_POINTS
	if stress > HIGH_STRESS_THRESHOLD:
		deductionPoints += HIGH_STRESS_PENALTY_POINTS
	deductionPoints += currentCrisisImpact * CRISIS_PENALTY_POINTS_PER_LEVEL

	var basePoints: int = BASE_EFFICIENCY_POINTS - deductionPoints
	var skillCoefficient: float = 1.0 + SKILL_BONUS_PER_LEVEL * _skillLevelFor(taskKind)
	var efficiency: float = basePoints / 100.0 * skillCoefficient
	return maxf(MIN_EFFICIENCY, efficiency)


## Skill level that applies to [param taskKind] (FR-COL-15, FR-COL-16).
## EAT and REST have no matching skill, so they count as level 0
## (coefficient 1.0).
func _skillLevelFor(taskKind: int) -> int:
	match taskKind:
		TaskKind.BUILD:
			return buildSkill
		TaskKind.REPAIR:
			return repairSkill
		TaskKind.OPERATE:
			return productionSkill
		_:
			return 0


## Advances body and mind state by [param elapsedSeconds] (FR-COL-04, FR-COL-06,
## FR-COL-07, FR-COL-11, FR-COL-12, FR-COL-19).
## Skeleton only: not implemented yet.
func updateVitals(_elapsedSeconds: float) -> void:
	pass


## Starts a crisis effect of [param level] for [param durationSeconds]
## (FR-COL-18, IF-07). Skeleton only: not implemented yet.
func receiveCrisis(_level: int, _durationSeconds: float) -> void:
	pass


## Ends the current crisis effect (FR-COL-19, FR-COL-20).
## Skeleton only: not implemented yet.
func endCrisisEffect() -> void:
	pass
	
	
## Starts [param task] (SDS: Colonist.startTask). Skeleton for B2.
func startTask(task: Task) -> void:
	pass
