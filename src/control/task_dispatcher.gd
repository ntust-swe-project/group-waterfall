## Creates, orders and hands out tasks (SDS class-colonist-control).
##
## Not done yet, so these stay empty: activateAfterDelay() (the delay is
## handled inside tick()), interrupting running work and keeping its progress
## (interruptAndSaveProgress(), resumeTask(), FR-CTL-05～07), and food
## reservations (settleReservation(), FR-COL-10, FR-COL-26).
class_name TaskDispatcher
extends RefCounted

# Rule values. They move to the config file later (NFR-07).

## Seconds before a player command takes effect, initial value (FR-CTL-04).
const DEFAULT_INSTRUCTION_DELAY_SECONDS: float = 1.0
## Lowest priority of normal work (FR-CTL-02).
const MIN_PRIORITY: int = 1
## Highest priority of normal work (FR-CTL-02).
const MAX_PRIORITY: int = 5
## Priority shown on automatic EAT and REST tasks; they are still dispatched
## before every normal task (FR-COL-14, FR-CTL-03).
const SELF_CARE_PRIORITY: int = 5
## Satiety at or below this value asks for an EAT task (FR-COL-13).
const EAT_SATIETY_THRESHOLD: int = 8
## Available food (total minus reserved) needed to create an EAT task
## (FR-COL-13).
const EAT_MIN_AVAILABLE_FOOD: int = 1
## Stress at or above this value asks for a REST task (FR-COL-28).
const REST_STRESS_THRESHOLD: int = 38
## Kinds of work the player may order (FR-CTL-09).
const PLAYER_TASK_KINDS: Array[int] = [TaskKind.BUILD, TaskKind.REPAIR, TaskKind.OPERATE]

## Delays within this many seconds of their end count as over, so that float
## sums such as 0.9 + 0.1 still reach 1.0. Not a rule value.
const _TIME_EPSILON: float = 0.000001

## Seconds before a player command takes effect (FR-CTL-04).
var instructionDelaySeconds: float = DEFAULT_INSTRUCTION_DELAY_SECONDS
var station: Station = null
var colonists: Array = []

# Every task, in creation order.
var _tasks: Array[Task] = []
# creationOrder of the next task; also makes task ids unique.
var _nextCreationOrder: int = 1
# Task id -> seconds a PENDING_DELAY task has waited so far.
var _delayElapsed: Dictionary = {}
# Task id -> colonist the player asked for. Only recorded for now; choosing
# that colonist comes with FR-CTL-10.
var _requestedColonistIds: Dictionary = {}


func _init(p_station: Station = null, p_colonists: Array = []) -> void:
	station = p_station
	colonists = p_colonists


## Every task the dispatcher knows, in creation order (not in the UML; added
## for B4, see SDS). The array is a copy; the tasks in it are not.
func getTasks() -> Array[Task]:
	return _tasks.duplicate()


## Moves delays on by [param delta] seconds (not in the UML; added for B4,
## see SDS). A player task becomes QUEUED once it has waited
## [member instructionDelaySeconds] (FR-CTL-04). It does not call dispatch().
func tick(delta: float) -> void:
	var step := maxf(delta, 0.0)
	for task in _tasks:
		if task.status != TaskStatus.PENDING_DELAY:
			continue
		var waited: float = _delayElapsed.get(task.id, 0.0) + step
		if waited >= instructionDelaySeconds - _TIME_EPSILON:
			_delayElapsed.erase(task.id)
			task.status = TaskStatus.QUEUED
		else:
			_delayElapsed[task.id] = waited


## Creates a player task of [param kind] on [param targetId] (FR-CTL-02,
## FR-CTL-04, FR-CTL-09). Returns null and creates nothing when
## [param kind] is not BUILD, REPAIR or OPERATE, or [param priority] is not
## in MIN_PRIORITY..MAX_PRIORITY. The task starts as PENDING_DELAY.
func submitPlayerTask(kind: int, targetId: String, priority: int = Task.DEFAULT_PRIORITY,
		colonistId: String = "") -> Task:
	if not (kind in PLAYER_TASK_KINDS):
		return null
	if priority < MIN_PRIORITY or priority > MAX_PRIORITY:
		return null
	var task := _addTask(kind, priority, TaskStatus.PENDING_DELAY)
	task.targetId = targetId
	_delayElapsed[task.id] = 0.0
	if colonistId != "":
		_requestedColonistIds[task.id] = colonistId
	return task


func activateAfterDelay(taskId: String) -> void:
	pass


## Creates the automatic EAT and REST tasks [param colonistId] needs
## (FR-COL-13, FR-COL-28). A dead or unknown colonist gets none. Each task
## belongs to the colonist from the start, has SELF_CARE_PRIORITY
## (FR-COL-14) and is QUEUED at once, without the player delay
## (SDS 設計說明 2). A colonist never has two unfinished tasks of the same
## kind (SDS 設計說明 5).
func checkSelfCare(colonistId: String) -> void:
	var colonist := _findColonist(colonistId)
	if colonist == null or not colonist.isAlive:
		return
	if (colonist.satiety <= EAT_SATIETY_THRESHOLD
			and _availableFood() >= EAT_MIN_AVAILABLE_FOOD
			and not _hasUnfinishedTask(colonistId, TaskKind.EAT)):
		_addSelfCareTask(TaskKind.EAT, colonistId)
	if (colonist.stress >= REST_STRESS_THRESHOLD
			and not _hasUnfinishedTask(colonistId, TaskKind.REST)):
		_addSelfCareTask(TaskKind.REST, colonistId)


## Hands a QUEUED task to every living colonist with no task in progress
## (FR-CTL-03, FR-CTL-11).
##
## A colonist's own REST task comes first, also for a collapsed colonist
## (FR-COL-14, FR-COL-22). EAT tasks stay QUEUED for now, because eating
## needs a food reservation first (FR-COL-10, FR-COL-26). Then normal work
## goes to colonists that canAcceptNormalWork(): higher priority first, and
## the earlier task first within the same priority (FR-CTL-03).
func dispatch() -> void:
	for colonist: Colonist in colonists:
		if colonist == null or not colonist.isAlive or _hasTaskInProgress(colonist):
			continue
		var task := _nextOwnTask(colonist.id, TaskKind.REST)
		if task == null and colonist.canAcceptNormalWork():
			task = _nextNormalTask()
		if task != null:
			_assign(task, colonist)


func interruptAndSaveProgress(taskId: String) -> void:
	pass


func resumeTask(taskId: String) -> void:
	pass


## Cancels the task [param taskId] so it is never handed out again
## (FR-CTL-09). A colonist doing it counts as having no task in progress
## from then on. Unknown, completed or already canceled tasks are left as
## they are.
func cancelTask(taskId: String) -> void:
	var task := _findTask(taskId)
	if task == null or _hasEnded(task):
		return
	task.cancel()
	_delayElapsed.erase(task.id)


func settleReservation(taskId: String, outcome: int) -> void:
	pass


## Creates a task with the next creationOrder and a unique id, and keeps it.
func _addTask(kind: int, priority: int, status: int) -> Task:
	var task := Task.new(kind)
	task.creationOrder = _nextCreationOrder
	task.id = "task-%d" % _nextCreationOrder
	_nextCreationOrder += 1
	task.priority = priority
	task.status = status
	_tasks.append(task)
	return task


func _addSelfCareTask(kind: int, colonistId: String) -> void:
	var task := _addTask(kind, SELF_CARE_PRIORITY, TaskStatus.QUEUED)
	task.assignedColonistId = colonistId


func _assign(task: Task, colonist: Colonist) -> void:
	task.assignedColonistId = colonist.id
	task.status = TaskStatus.RUNNING
	colonist.startTask(task)


## Earliest QUEUED task of [param kind] that belongs to [param colonistId].
func _nextOwnTask(colonistId: String, kind: int) -> Task:
	for task in _tasks:
		if (task.kind == kind and task.status == TaskStatus.QUEUED
				and task.assignedColonistId == colonistId):
			return task
	return null


## QUEUED normal task with the highest priority, the earliest one on a tie
## (FR-CTL-03). _tasks is in creation order, so the first best one wins.
func _nextNormalTask() -> Task:
	var best: Task = null
	for task in _tasks:
		if task.isSelfCare() or task.status != TaskStatus.QUEUED:
			continue
		if best == null or task.priority > best.priority:
			best = task
	return best


func _hasUnfinishedTask(colonistId: String, kind: int) -> bool:
	for task in _tasks:
		if task.kind == kind and task.assignedColonistId == colonistId and not _hasEnded(task):
			return true
	return false


func _hasTaskInProgress(colonist: Colonist) -> bool:
	return colonist.currentTask != null and not _hasEnded(colonist.currentTask)


## Food that can still be reserved, F - R (FR-COL-13). 0 without a station.
func _availableFood() -> int:
	if station == null:
		return 0
	return station.getSupply()["available"]


func _findColonist(colonistId: String) -> Colonist:
	for colonist: Colonist in colonists:
		if colonist != null and colonist.id == colonistId:
			return colonist
	return null


func _findTask(taskId: String) -> Task:
	for task in _tasks:
		if task.id == taskId:
			return task
	return null


static func _hasEnded(task: Task) -> bool:
	return task.status == TaskStatus.COMPLETED or task.status == TaskStatus.CANCELED
