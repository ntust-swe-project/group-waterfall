## Creates, orders and hands out tasks (SDS class-colonist-control).
##
## Not done yet, so these stay empty: activateAfterDelay() (the delay is
## handled inside tick()), resumeTask() (dispatch() resumes PAUSED tasks
## itself, FR-CTL-13), and food reservations (settleReservation(),
## FR-COL-10, FR-COL-26).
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
## How a food reservation is settled (FR-COL-27): CONSUME when eating
## finishes, RELEASE when it is canceled or the colonist dies.
enum ReservationOutcome { CONSUME, RELEASE }
## Waiting reason when no facility is at the target position (FR-CTL-12,
## UI-10).
const WAITING_REASON_NO_FACILITY: String = "目標設施不存在"
## Waiting reason when the target facility is not operating (FR-CTL-12,
## UI-10, FR-STN-15).
const WAITING_REASON_FACILITY_NOT_OPERATING: String = "目標設施無法運作"

## Delays within this many seconds of their end count as over, so that float
## sums such as 0.9 + 0.1 still reach 1.0. Not a rule value.
const _TIME_EPSILON: float = 0.000001
## Separates x and y in a facility targetId such as "2,3". Not a rule value.
const _TARGET_ID_SEPARATOR: String = ","
## Statuses of tasks that wait to be handed out: QUEUED, PAUSED by an
## interruption (FR-CTL-13) and WAITING (FR-CTL-12). Not a rule value.
const _DISPATCHABLE_STATUSES: Array[int] = [
	TaskStatus.QUEUED, TaskStatus.PAUSED, TaskStatus.WAITING,
]
## Statuses of a task a colonist is doing now. Not a rule value.
const _ACTIVE_STATUSES: Array[int] = [TaskStatus.RUNNING, TaskStatus.MOVING]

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
# Task id -> colonist the player asked for; such a task only goes to that
# colonist (FR-CTL-10).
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
##
## With [param colonistId] the player names the colonist that uses the
## target facility (FR-CTL-10): null and nothing created when that colonist
## is unknown or dead, or the facility at [param targetId] ("x,y") is
## missing or not operating, or the station refuses the operator. Otherwise
## the station records the colonist as operator, and the task only ever goes
## to that colonist.
func submitPlayerTask(kind: int, targetId: String, priority: int = Task.DEFAULT_PRIORITY,
		colonistId: String = "") -> Task:
	if not (kind in PLAYER_TASK_KINDS):
		return null
	if priority < MIN_PRIORITY or priority > MAX_PRIORITY:
		return null
	if colonistId != "" and not _assignRequestedOperator(targetId, colonistId):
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


## Hands out tasks (FR-CTL-03, FR-CTL-05, FR-CTL-06, FR-CTL-11～13,
## FR-COL-14, FR-COL-24). It does not move time on; call it after tick().
##
## 1. Work of colonists who died goes back to the queue with its progress
##    (FR-COL-24).
## 2. Every living colonist with no task in progress gets one: its own REST
##    task first, also when collapsed (FR-COL-14, FR-COL-22); otherwise, if
##    it canAcceptNormalWork(), the first normal task in dispatch order.
## 3. Then running normal work is interrupted: by the colonist's own REST
##    task (FR-COL-14, FR-CTL-05), or by a normal task of strictly higher
##    priority (FR-CTL-05, FR-CTL-06). Idle colonists are served first, so
##    nobody is interrupted while an idle colonist could take the task.
##
## Dispatch order is QUEUED, PAUSED and WAITING tasks together, higher
## priority first, then the earlier task (FR-CTL-03, FR-CTL-13). A PAUSED
## task resumes from its progress (FR-CTL-07). An OPERATE task whose target
## facility is missing or not operating is marked WAITING when its turn
## comes and is skipped, so it blocks nothing (FR-CTL-12).
##
## EAT tasks stay QUEUED for now, because eating needs a food reservation
## first (FR-COL-10, FR-COL-26).
func dispatch() -> void:
	_releaseTasksOfDeadColonists()
	_assignIdleColonists()
	# Each interruption either uses up a REST task or raises the priority the
	# interrupted colonist works on, so this ends.
	while _interruptForBetterWork():
		_assignIdleColonists()


## Interrupts the RUNNING or MOVING task [param taskId] and keeps its
## progress (FR-CTL-05, FR-CTL-07). The task becomes PAUSED and the colonist
## doing it has no current task any more. Other tasks are left as they are.
func interruptAndSaveProgress(taskId: String) -> void:
	var task := _findTask(taskId)
	if task == null or not (task.status in _ACTIVE_STATUSES):
		return
	var holder := _holderOf(task)
	if holder != null:
		holder.pauseCurrentTask()
	else:
		task.pause()


func resumeTask(taskId: String) -> void:
	pass


## Cancels the task [param taskId] so it is never handed out again
## (FR-CTL-09). A colonist doing it lets go of it and has no current task
## from then on. Unknown, completed or already canceled tasks are left as
## they are.
func cancelTask(taskId: String) -> void:
	var task := _findTask(taskId)
	if task == null or _hasEnded(task):
		return
	task.cancel()
	_delayElapsed.erase(task.id)
	_requestedColonistIds.erase(task.id)
	var holder := _holderOf(task)
	if holder != null:
		holder.pauseCurrentTask()


func settleReservation(taskId: String, outcome: int) -> bool:
	return false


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


## Gives [param task] to [param colonist]. A PAUSED task is resumed from its
## progress (FR-CTL-07, FR-CTL-13); any other task starts RUNNING.
func _assign(task: Task, colonist: Colonist) -> void:
	task.assignedColonistId = colonist.id
	if task.status == TaskStatus.PAUSED:
		task.resume()
	else:
		task.status = TaskStatus.RUNNING
		task.waitingReason = ""
	colonist.startTask(task)


## Step 1 of dispatch() (FR-COL-24). The normal task a dead colonist was
## doing goes back to QUEUED with no assignedColonistId and the same
## progress; a player's choice of that colonist is dropped, so anyone may
## take it. Unfinished EAT and REST tasks of dead colonists are canceled,
## because the dead do not eat or rest.
func _releaseTasksOfDeadColonists() -> void:
	for colonist: Colonist in colonists:
		if colonist == null or colonist.isAlive:
			continue
		var task := colonist.currentTask
		if task != null and not task.isSelfCare() and task.status in _ACTIVE_STATUSES:
			colonist.pauseCurrentTask()
			task.status = TaskStatus.QUEUED
			task.assignedColonistId = ""
			_requestedColonistIds.erase(task.id)
		for selfCare in _tasks:
			if (selfCare.isSelfCare() and selfCare.assignedColonistId == colonist.id
					and not _hasEnded(selfCare)):
				selfCare.cancel()
		if colonist.currentTask != null and _hasEnded(colonist.currentTask):
			colonist.pauseCurrentTask()


## Step 2 of dispatch(): one task for every living colonist with no task in
## progress (FR-CTL-03, FR-CTL-11, FR-COL-14).
func _assignIdleColonists() -> void:
	for colonist: Colonist in colonists:
		if colonist == null or not colonist.isAlive or _hasTaskInProgress(colonist):
			continue
		var task := _nextOwnTask(colonist.id, TaskKind.REST)
		if task == null and colonist.canAcceptNormalWork():
			task = _nextNormalTaskFor(colonist, MIN_PRIORITY - 1)
		if task != null:
			_assign(task, colonist)


## Step 3 of dispatch(). Every colonist doing normal work that has its own
## QUEUED REST task is interrupted for it (FR-COL-14, FR-CTL-05). Otherwise
## the first normal task in dispatch order that some colonist may take
## interrupts the colonist doing the lowest priority work below it
## (FR-CTL-05, FR-CTL-06). Returns true when anything was interrupted.
func _interruptForBetterWork() -> bool:
	var interrupted := false
	for colonist: Colonist in colonists:
		if not _isDoingNormalWork(colonist):
			continue
		var rest := _nextOwnTask(colonist.id, TaskKind.REST)
		if rest != null:
			interruptAndSaveProgress(colonist.currentTask.id)
			_assign(rest, colonist)
			interrupted = true
	if interrupted:
		return true

	for task in _dispatchQueue():
		if task.isSelfCare() or not (task.status in _DISPATCHABLE_STATUSES):
			continue
		var worker := _lowestPriorityWorkerFor(task)
		if worker == null or not _isTargetReady(task):
			continue
		interruptAndSaveProgress(worker.currentTask.id)
		_assign(task, worker)
		return true
	return false


## Living colonist that may take normal work, is doing normal work of lower
## priority than [param task] (FR-CTL-05, FR-CTL-06) and may take
## [param task] (FR-CTL-10). The one with the lowest priority work wins, the
## first in [member colonists] on a tie. Null when there is none.
func _lowestPriorityWorkerFor(task: Task) -> Colonist:
	var best: Colonist = null
	for colonist: Colonist in colonists:
		if not _isDoingNormalWork(colonist) or not colonist.canAcceptNormalWork():
			continue
		if not _mayGoTo(task, colonist):
			continue
		var running := colonist.currentTask.priority
		if running >= task.priority:
			continue
		if best == null or running < best.currentTask.priority:
			best = colonist
	return best


func _isDoingNormalWork(colonist: Colonist) -> bool:
	if colonist == null or not colonist.isAlive or colonist.currentTask == null:
		return false
	var task := colonist.currentTask
	return not task.isSelfCare() and task.status in _ACTIVE_STATUSES


## Earliest QUEUED task of [param kind] that belongs to [param colonistId].
func _nextOwnTask(colonistId: String, kind: int) -> Task:
	for task in _tasks:
		if (task.kind == kind and task.status == TaskStatus.QUEUED
				and task.assignedColonistId == colonistId):
			return task
	return null


## First normal task in dispatch order with priority above
## [param abovePriority] that [param colonist] may take and that can be done
## now (FR-CTL-03, FR-CTL-10, FR-CTL-12, FR-CTL-13), or null. OPERATE tasks
## passed over because of their target are marked WAITING on the way.
func _nextNormalTaskFor(colonist: Colonist, abovePriority: int) -> Task:
	for task in _dispatchQueue():
		if task.isSelfCare() or not (task.status in _DISPATCHABLE_STATUSES):
			continue
		if task.priority <= abovePriority or not _mayGoTo(task, colonist):
			continue
		if _isTargetReady(task):
			return task
	return null


## Every task, higher priority first, then the earlier one (FR-CTL-03).
func _dispatchQueue() -> Array[Task]:
	var queue := _tasks.duplicate()
	queue.sort_custom(func(a: Task, b: Task) -> bool:
		if a.priority != b.priority:
			return a.priority > b.priority
		return a.creationOrder < b.creationOrder)
	return queue


## False when the player gave [param task] to another colonist (FR-CTL-10).
func _mayGoTo(task: Task, colonist: Colonist) -> bool:
	var requested: String = _requestedColonistIds.get(task.id, "")
	return requested == "" or requested == colonist.id


## True when [param task] can be done now (FR-CTL-12). Only OPERATE tasks are
## checked: their target facility must exist and be operating. Otherwise the
## task is marked WAITING with the reason; a WAITING task whose facility
## works again goes back to QUEUED.
func _isTargetReady(task: Task) -> bool:
	if task.kind != TaskKind.OPERATE:
		return true
	var facility := _facilityOf(task.targetId)
	var reason := ""
	if facility == null:
		reason = WAITING_REASON_NO_FACILITY
	elif not facility.isOperating():
		reason = WAITING_REASON_FACILITY_NOT_OPERATING
	if reason != "":
		task.markWaiting(reason)
		return false
	if task.status == TaskStatus.WAITING:
		task.status = TaskStatus.QUEUED
		task.waitingReason = ""
	return true


## Checks a player's choice of colonist for the facility at [param targetId]
## and records it with the station (FR-CTL-10). False when the colonist is
## unknown or dead, the facility is missing or not operating, or the station
## refuses the operator.
func _assignRequestedOperator(targetId: String, colonistId: String) -> bool:
	var colonist := _findColonist(colonistId)
	if colonist == null or not colonist.isAlive:
		return false
	var facility := _facilityOf(targetId)
	if facility == null or not facility.isOperating():
		return false
	return station.assignOperator(facility, colonist)


## Facility at the "x,y" position [param targetId], or null when there is no
## station, the id cannot be read, or nothing is there.
func _facilityOf(targetId: String) -> Facility:
	if station == null:
		return null
	var parts := targetId.split(_TARGET_ID_SEPARATOR)
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return null
	return station.getFacilityAt(Vector2i(parts[0].to_int(), parts[1].to_int()))


## Colonist whose current task is [param task], or null.
func _holderOf(task: Task) -> Colonist:
	for colonist: Colonist in colonists:
		if colonist != null and colonist.currentTask == task:
			return colonist
	return null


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
