class_name Colonist
extends RefCounted

# Vital rule values. They move to the config file later (NFR-07).

## Starting HP (FR-COL-02).
const INITIAL_HP: int = 100
## Starting satiety (FR-COL-02).
const INITIAL_SATIETY: int = 30
## Starting stress (FR-COL-02).
const INITIAL_STRESS: int = 0
## Lowest HP (FR-COL-03).
const MIN_HP: int = 0
## Highest HP (FR-COL-03).
const MAX_HP: int = 100
## Lowest satiety (FR-COL-03).
const MIN_SATIETY: int = 0
## Highest satiety (FR-COL-03).
const MAX_SATIETY: int = 30
## Lowest stress (FR-COL-03).
const MIN_STRESS: int = 0
## Highest stress (FR-COL-03).
const MAX_STRESS: int = 50
## Seconds between satiety losses (FR-COL-04).
const SATIETY_DECAY_INTERVAL_SECONDS: float = 20.0
## Satiety lost every interval (FR-COL-04).
const SATIETY_DECAY_AMOUNT: int = 1
## Seconds between HP losses while satiety is 0 (FR-COL-06).
const STARVATION_INTERVAL_SECONDS: float = 3.0
## HP lost every interval while satiety is 0 (FR-COL-06).
const STARVATION_HP_DAMAGE: int = 1
## Accumulated work seconds per stress gain (FR-COL-07).
const WORK_STRESS_INTERVAL_SECONDS: float = 20.0
## Stress gained every work interval (FR-COL-07).
const WORK_STRESS_AMOUNT: int = 1
## Rest seconds per stress loss (FR-COL-11).
const REST_STRESS_INTERVAL_SECONDS: float = 5.0
## Stress lost every rest interval (FR-COL-11).
const REST_STRESS_RELIEF: int = 1
## Rest seconds per HP recovery (FR-COL-12).
const REST_HP_INTERVAL_SECONDS: float = 10.0
## HP recovered every rest interval (FR-COL-12).
const REST_HP_RECOVERY: int = 1
## Seconds between crisis effects (FR-COL-19).
const CRISIS_TICK_INTERVAL_SECONDS: float = 10.0
## HP lost per impact level D every crisis tick, i.e. 2D (FR-COL-19).
const CRISIS_HP_DAMAGE_PER_LEVEL: int = 2
## Stress gained per impact level D every crisis tick, i.e. D (FR-COL-19).
const CRISIS_STRESS_PER_LEVEL: int = 1

## Timers within this many seconds of their interval count as due, so that
## float sums such as 2.9 + 0.1 still reach 3.0. Not a rule value.
const _TIME_EPSILON: float = 0.000001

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

# Collapse, rest and death rule values. They move to the config file later
# (NFR-07).

## Stress at or above this value starts a mental collapse (FR-COL-22).
const COLLAPSE_STRESS_THRESHOLD: int = 50
## Stress below this value ends a mental collapse (FR-COL-23).
const COLLAPSE_RECOVERY_STRESS_THRESHOLD: int = 30
## A running REST task is completed once stress is at or below this value
## (FR-COL-25).
const REST_COMPLETE_STRESS_THRESHOLD: int = 20
## The colonist dies when HP reaches this value (FR-COL-24).
const DEATH_HP: int = 0

var id: String = ""
## Kept in MIN_HP..MAX_HP on every assignment (FR-COL-03). Reaching DEATH_HP
## kills the colonist at once, and death is final (FR-COL-24).
var hp: int = INITIAL_HP:
	set(value):
		hp = clampi(value, MIN_HP, MAX_HP)
		if hp <= DEATH_HP:
			isAlive = false
## Kept in MIN_SATIETY..MAX_SATIETY on every assignment (FR-COL-03).
var satiety: int = INITIAL_SATIETY:
	set(value):
		satiety = clampi(value, MIN_SATIETY, MAX_SATIETY)
## Kept in MIN_STRESS..MAX_STRESS on every assignment (FR-COL-03).
## Collapse starts and ends at the moment stress crosses its thresholds
## (FR-COL-22, FR-COL-23), and a running REST task is completed when stress
## drops low enough (FR-COL-25).
var stress: int = INITIAL_STRESS:
	set(value):
		var previous := stress
		stress = clampi(value, MIN_STRESS, MAX_STRESS)
		_updateCollapse()
		if stress < previous:
			_completeRestIfDone()
var buildSkill: int = 0
var repairSkill: int = 0
var productionSkill: int = 0
var tolerance: int = 0
var isAlive: bool = true
var isCollapsed: bool = false
var currentCrisisImpact: int = 0
var currentTask: Task = null

# Seconds accumulated towards the next tick of each periodic rule.
var _satietyDecaySeconds: float = 0.0
var _starvationSeconds: float = 0.0
var _workSeconds: float = 0.0
var _restStressSeconds: float = 0.0
var _restHpSeconds: float = 0.0
var _crisisTickSeconds: float = 0.0
# Crisis level L of the active crisis, 0 when there is none (FR-COL-18).
var _crisisLevel: int = 0
# Seconds left of the active crisis, 0 when there is none (FR-COL-19).
var _crisisRemainingSeconds: float = 0.0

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
##
## Time is advanced from one rule tick to the next, so a long
## [param elapsedSeconds] gives the same result as many short calls: for
## example starvation starts counting only once satiety has reached 0, and a
## crisis stops hurting at the moment it ends.
##
## Working and resting are checked again at every tick, so rest stops at the
## moment its REST task is completed (FR-COL-25). A dead colonist changes no
## more values, also for the rest of the call in which it dies (FR-COL-24).
func updateVitals(elapsedSeconds: float) -> void:
	if not isAlive or elapsedSeconds <= 0.0:
		return
	var remaining := elapsedSeconds
	while remaining > _TIME_EPSILON and isAlive:
		var working := _isWorking()
		var resting := _isResting()
		var step := minf(remaining, _secondsToNextTick(working, resting))
		_advanceTimers(step, working, resting)
		_applyDueTicks()
		remaining -= step


## Starts a crisis effect of [param level] for [param durationSeconds]
## (FR-COL-18, IF-07).
##
## The impact D is max(0, L - tolerance) (FR-COL-18). A crisis that arrives
## while one is active does not stack: the higher level is kept and the
## timing restarts from the new crisis (class-colonist-control, PR #7).
func receiveCrisis(level: int, durationSeconds: float) -> void:
	if _crisisActive():
		_crisisLevel = maxi(_crisisLevel, level)
	else:
		_crisisLevel = level
	_crisisRemainingSeconds = maxf(0.0, durationSeconds)
	_crisisTickSeconds = 0.0
	currentCrisisImpact = maxi(0, _crisisLevel - tolerance)
	if _crisisRemainingSeconds <= 0.0:
		endCrisisEffect()


## Ends the current crisis effect (FR-COL-19, FR-COL-20).
## The crisis HP and stress ticks stop, and the efficiency penalty goes away
## because the impact D is back to 0.
func endCrisisEffect() -> void:
	_crisisLevel = 0
	_crisisRemainingSeconds = 0.0
	_crisisTickSeconds = 0.0
	currentCrisisImpact = 0


## True when the colonist may be given normal work (SDS:
## Colonist.canAcceptNormalWork, FR-COL-22～25).
##
## False when the colonist is dead (FR-COL-24), collapsed (FR-COL-22), or
## still has an unfinished REST task, which keeps normal work back even after
## the collapse has ended (FR-COL-23, FR-COL-25).
func canAcceptNormalWork() -> bool:
	if not isAlive or isCollapsed:
		return false
	return not _hasUnfinishedRest()


## Starts [param task] (SDS: Colonist.startTask).
## Only makes it the current task; task dispatch comes in a later PR.
func startTask(task: Task) -> void:
	currentTask = task


## Pauses the current task and lets go of it, so the colonist has no current
## task afterwards (SDS: Colonist.pauseCurrentTask, FR-CTL-05, FR-CTL-07).
## Task.pause() keeps the progress; a task that has already ended is only
## let go of.
func pauseCurrentTask() -> void:
	if currentTask != null:
		currentTask.pause()
	currentTask = null


## True while a BUILD, REPAIR or OPERATE task is running (FR-COL-07).
## Moving to the target or having no task does not count as work.
func _isWorking() -> bool:
	if currentTask == null or currentTask.status != TaskStatus.RUNNING:
		return false
	return currentTask.kind in [TaskKind.BUILD, TaskKind.REPAIR, TaskKind.OPERATE]


## True while a REST task is running (FR-COL-11, FR-COL-12).
func _isResting() -> bool:
	if currentTask == null or currentTask.status != TaskStatus.RUNNING:
		return false
	return currentTask.kind == TaskKind.REST


## True while the current task is a REST task that has not ended yet
## (FR-COL-23, FR-COL-25). A canceled REST task counts as ended.
func _hasUnfinishedRest() -> bool:
	if currentTask == null or currentTask.kind != TaskKind.REST:
		return false
	return currentTask.status not in [TaskStatus.COMPLETED, TaskStatus.CANCELED]


## Starts a collapse when stress reaches COLLAPSE_STRESS_THRESHOLD
## (FR-COL-22) and ends it when stress falls below
## COLLAPSE_RECOVERY_STRESS_THRESHOLD (FR-COL-23). In between, the collapse
## state is kept as it is.
func _updateCollapse() -> void:
	if stress >= COLLAPSE_STRESS_THRESHOLD:
		isCollapsed = true
	elif stress < COLLAPSE_RECOVERY_STRESS_THRESHOLD:
		isCollapsed = false


## Completes the running REST task once stress has dropped to
## REST_COMPLETE_STRESS_THRESHOLD or below (FR-COL-25). The stress setter
## calls it only when stress went down, so a rest that is already at the
## floor of 0 is not ended by the clamp. Pausing and resuming normal work
## around the rest belongs to TaskDispatcher.
func _completeRestIfDone() -> void:
	if isAlive and _isResting() and stress <= REST_COMPLETE_STRESS_THRESHOLD:
		currentTask.complete()


func _crisisActive() -> bool:
	return _crisisLevel > 0


## HP recovers only while satiety is above 0 and no crisis is doing damage
## (FR-COL-12).
func _canRecoverHp() -> bool:
	return satiety > MIN_SATIETY and not (_crisisActive() and currentCrisisImpact > 0)


## Seconds until the next periodic rule is due, given the current state.
func _secondsToNextTick(working: bool, resting: bool) -> float:
	var next := SATIETY_DECAY_INTERVAL_SECONDS - _satietyDecaySeconds
	if satiety <= MIN_SATIETY:
		next = minf(next, STARVATION_INTERVAL_SECONDS - _starvationSeconds)
	if working:
		next = minf(next, WORK_STRESS_INTERVAL_SECONDS - _workSeconds)
	if resting:
		next = minf(next, REST_STRESS_INTERVAL_SECONDS - _restStressSeconds)
		if _canRecoverHp():
			next = minf(next, REST_HP_INTERVAL_SECONDS - _restHpSeconds)
	if _crisisActive():
		next = minf(next, CRISIS_TICK_INTERVAL_SECONDS - _crisisTickSeconds)
		next = minf(next, _crisisRemainingSeconds)
	return maxf(next, 0.0)


## Adds [param seconds] to every timer whose condition holds now.
func _advanceTimers(seconds: float, working: bool, resting: bool) -> void:
	_satietyDecaySeconds += seconds
	if satiety <= MIN_SATIETY:
		_starvationSeconds += seconds
	else:
		_starvationSeconds = 0.0
	if working:
		_workSeconds += seconds
	if resting:
		_restStressSeconds += seconds
		if _canRecoverHp():
			_restHpSeconds += seconds
	if _crisisActive():
		_crisisTickSeconds += seconds
		_crisisRemainingSeconds -= seconds


## Applies every rule whose timer has reached its interval.
## Stops right after a rule kills the colonist, so no later rule of the same
## moment changes a value (FR-COL-24).
func _applyDueTicks() -> void:
	if _crisisActive() and _isDue(_crisisTickSeconds, CRISIS_TICK_INTERVAL_SECONDS):
		_crisisTickSeconds = _consume(_crisisTickSeconds, CRISIS_TICK_INTERVAL_SECONDS)
		hp -= CRISIS_HP_DAMAGE_PER_LEVEL * currentCrisisImpact
		if not isAlive:
			return
		stress += CRISIS_STRESS_PER_LEVEL * currentCrisisImpact
	if _crisisActive() and _crisisRemainingSeconds <= _TIME_EPSILON:
		endCrisisEffect()
	if _isDue(_satietyDecaySeconds, SATIETY_DECAY_INTERVAL_SECONDS):
		_satietyDecaySeconds = _consume(_satietyDecaySeconds, SATIETY_DECAY_INTERVAL_SECONDS)
		satiety -= SATIETY_DECAY_AMOUNT
	if _isDue(_starvationSeconds, STARVATION_INTERVAL_SECONDS):
		_starvationSeconds = _consume(_starvationSeconds, STARVATION_INTERVAL_SECONDS)
		hp -= STARVATION_HP_DAMAGE
		if not isAlive:
			return
	if _isDue(_workSeconds, WORK_STRESS_INTERVAL_SECONDS):
		_workSeconds = _consume(_workSeconds, WORK_STRESS_INTERVAL_SECONDS)
		stress += WORK_STRESS_AMOUNT
	if _isDue(_restStressSeconds, REST_STRESS_INTERVAL_SECONDS):
		_restStressSeconds = _consume(_restStressSeconds, REST_STRESS_INTERVAL_SECONDS)
		stress -= REST_STRESS_RELIEF
	if _isDue(_restHpSeconds, REST_HP_INTERVAL_SECONDS):
		_restHpSeconds = _consume(_restHpSeconds, REST_HP_INTERVAL_SECONDS)
		hp += REST_HP_RECOVERY


static func _isDue(accumulated: float, interval: float) -> bool:
	return accumulated >= interval - _TIME_EPSILON


## Timer value left after one tick of [param interval].
static func _consume(accumulated: float, interval: float) -> float:
	return maxf(0.0, accumulated - interval)
