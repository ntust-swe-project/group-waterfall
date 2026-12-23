## Creates, orders and hands out tasks (SDS class-colonist-control).
##
## Not done yet, so these stay empty: activateAfterDelay() (the delay is
## handled inside tick()) and resumeTask() (dispatch() resumes PAUSED tasks
## itself, FR-CTL-13).
##
## Food for eating is reserved here through the station (IF-03, FR-COL-26):
## the dispatcher keeps the SupplyReservation of every EAT task until it is
## consumed or released with settleReservation() (FR-COL-27).
##
## Damaged facilities get their REPAIR task through Station.repair_needed
## (FR-STN-16, IF-03), and finished BUILD and REPAIR work is reported back to
## the station (FR-STN-16, FR-STN-22).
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
## Units of food an EAT task reserves before eating starts (FR-COL-10,
## FR-COL-26).
const EAT_RESERVED_FOOD: int = 1
## Seconds of eating before the food is used up (FR-COL-10).
const EAT_DURATION_SECONDS: float = 8.0
## Satiety gained when eating is finished; the Colonist setter keeps it at
## most MAX_SATIETY (FR-COL-10, FR-COL-03).
const EAT_SATIETY_GAIN: int = 12
## Stress at or above this value asks for a REST task (FR-COL-28).
const REST_STRESS_THRESHOLD: int = 38
## Seconds of work a BUILD task takes at efficiency 1.0. The SRS leaves it
## open; initial value decided in the SDS (FR-STN-02, FR-COL-16).
const BUILD_WORK_SECONDS: float = 10.0
## Seconds of work a REPAIR task takes at efficiency 1.0. The SRS leaves it
## open; initial value decided in the SDS (FR-STN-16, FR-COL-16).
const REPAIR_WORK_SECONDS: float = 10.0
## Priority of the REPAIR task a damaged facility gets (FR-STN-16,
## FR-CTL-02).
const AUTO_REPAIR_PRIORITY: int = 3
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
## Waiting reason when the colonist the player asked for has died
## (FR-CTL-10, FR-CTL-12, FR-COL-24, UI-10, SDS 4.1.2).
const WAITING_REASON_REQUESTED_COLONIST_DEAD: String = "指定的殖民者已死亡"
## Waiting reason when the target facility is automated or a function
## facility, which nobody operates (FR-CTL-12, UI-10, FR-STN-05, FR-STN-07,
## IF-03).
const WAITING_REASON_FACILITY_NOT_MANUAL: String = "目標設施不需要人工操作"
## Waiting reason when someone else operates the target facility (FR-CTL-12,
## UI-10, FR-STN-05, IF-03).
const WAITING_REASON_FACILITY_OCCUPIED: String = "目標設施已有其他操作者"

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
## Statuses of an EAT or REST task that waits for its colonist: QUEUED, or
## PAUSED if someone interrupted it. Not a rule value.
const _SELF_CARE_WAITING_STATUSES: Array[int] = [TaskStatus.QUEUED, TaskStatus.PAUSED]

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
# Task id -> SupplyReservation an EAT task holds and has not settled yet
# (FR-COL-26, FR-COL-27).
var _foodReservations: Dictionary = {}


func _init(p_station: Station = null, p_colonists: Array = []) -> void:
	station = p_station
	colonists = p_colonists
	if station != null:
		station.repair_needed.connect(requestRepair)


## Every task the dispatcher knows, in creation order (not in the UML; added
## for B4, see SDS). The array is a copy; the tasks in it are not.
func getTasks() -> Array[Task]:
	return _tasks.duplicate()


## Moves delays on by [param delta] seconds (not in the UML; added for B4,
## see SDS). A player task becomes QUEUED once it has waited
## [member instructionDelaySeconds] (FR-CTL-04). A RUNNING EAT task eats for
## [param delta] seconds and is finished after EAT_DURATION_SECONDS
## (FR-COL-10, FR-COL-27). A RUNNING BUILD or REPAIR task progresses with the
## efficiency of its colonist (FR-COL-16). It does not call dispatch() or updateVitals().
func tick(delta: float) -> void:
	var step := maxf(delta, 0.0)
	for task in _tasks:
		if task.kind == TaskKind.EAT and task.status == TaskStatus.RUNNING:
			_advanceEating(task, step)
			continue
		if task.kind in [TaskKind.BUILD, TaskKind.REPAIR] and task.status == TaskStatus.RUNNING:
			_advanceWork(task, step)
			continue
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
## in MIN_PRIORITY..MAX_PRIORITY, or a REPAIR target already has an unfinished
## REPAIR task (FR-STN-23). The task starts as PENDING_DELAY.
##
## With [param colonistId] the player names the colonist that does the work
## (FR-CTL-10), and the task only ever goes to that colonist. Null and nothing
## created when that colonist is unknown or dead, or no facility is at
## [param targetId] ("x,y"). For OPERATE the facility must also be operating,
## and the station records the colonist as operator; null when it refuses.
func submitPlayerTask(kind: int, targetId: String, priority: int = Task.DEFAULT_PRIORITY,
		colonistId: String = "") -> Task:
	if not (kind in PLAYER_TASK_KINDS):
		return null
	if priority < MIN_PRIORITY or priority > MAX_PRIORITY:
		return null
	if kind == TaskKind.REPAIR and _hasUnfinishedRepair(_facilityOf(targetId)):
		return null
	if colonistId != "" and not _acceptRequestedColonist(kind, targetId, colonistId):
		return null
	var task := _addTask(kind, priority, TaskStatus.PENDING_DELAY)
	task.targetId = targetId
	_delayElapsed[task.id] = 0.0
	if colonistId != "":
		_requestedColonistIds[task.id] = colonistId
	return task


## Creates the REPAIR task of the damaged [param facility], unless it already
## has an unfinished one, also one the player ordered (FR-STN-16, FR-STN-23).
## Connected to Station.repair_needed. The task is QUEUED at once, without
## the player delay, with AUTO_REPAIR_PRIORITY.
func requestRepair(facility: Facility) -> void:
	if _hasUnfinishedRepair(facility):
		return
	var repair := _addTask(TaskKind.REPAIR, AUTO_REPAIR_PRIORITY, TaskStatus.QUEUED)
	repair.targetId = "%d%s%d" % [facility.position.x, _TARGET_ID_SEPARATOR, facility.position.y]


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
## 1. Facilities lose operators who died (FR-STN-06). Work of colonists who
##    died goes back to the queue with its progress; work the player gave to
##    them by name becomes WAITING instead (FR-CTL-10, FR-CTL-12). Their EAT and REST
##    tasks are canceled and the food an EAT task reserved is released
##    (FR-COL-24, FR-COL-27).
## 2. Idle colonists get work, task by task (SDS 4.1.2): EAT and REST tasks
##    first, the earlier one first, each to its owner, also when collapsed
##    (FR-COL-14, FR-COL-22, FR-CTL-06); then normal tasks in dispatch
##    order, each to the most efficient idle colonist that
##    canAcceptNormalWork() (FR-CTL-11).
## 3. Then running normal work is interrupted: by the colonist's own EAT or
##    REST task (FR-COL-14, FR-CTL-05), or by a normal task of strictly
##    higher priority (FR-CTL-05, FR-CTL-06). Idle colonists are served
##    first, so nobody is interrupted while an idle colonist could take the
##    task. EAT and REST tasks never interrupt each other (FR-CTL-06).
##
## An EAT task starts only after the station reserved EAT_RESERVED_FOOD for
## it (FR-COL-10, FR-COL-26). When that fails the EAT task is CANCELED, not
## WAITING, and interrupts nothing (FR-COL-14, FR-CTL-05, FR-CTL-12).
##
## Dispatch order is QUEUED, PAUSED and WAITING tasks together, higher
## priority first, then the earlier task (FR-CTL-03, FR-CTL-13). A PAUSED
## task resumes from its progress (FR-CTL-07). An OPERATE task whose target
## facility is missing, needs no operator, is not operating or is operated by
## someone else is marked WAITING when its turn comes and is skipped, so it
## blocks nothing (FR-CTL-12, FR-STN-05). A facility keeps its operator while
## the OPERATE task is interrupted by EAT or REST, so the task goes back to
## that colonist, and loses it once the operator does other normal work
## (FR-STN-06).
func dispatch() -> void:
	_releaseTasksOfDeadColonists()
	_assignIdleColonists()
	# Each interruption either uses up an EAT or REST task or raises the
	# priority the interrupted colonist works on, so this ends.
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
## from then on. Food an EAT task reserved is released, so satiety does not
## change (FR-COL-27). The facility of an OPERATE task loses its operator when
## that is the colonist of this task (FR-STN-06, FR-CTL-10). The site of a
## BUILD task is removed and its reserved supply released (FR-STN-22).
## Unknown, completed or already canceled tasks are left as they are.
func cancelTask(taskId: String) -> void:
	var task := _findTask(taskId)
	if task == null or _hasEnded(task):
		return
	task.cancel()
	settleReservation(task.id, ReservationOutcome.RELEASE)
	_delayElapsed.erase(task.id)
	_releaseOperatorOf(task)
	if task.kind == TaskKind.BUILD:
		var site := _facilityOf(task.targetId)
		if site != null:
			station.cancelBuild(site)
	_requestedColonistIds.erase(task.id)
	var holder := _holderOf(task)
	if holder != null:
		holder.pauseCurrentTask()


## Settles the food reservation of the EAT task [param taskId] once
## (FR-COL-27, IF-03). [param outcome] CONSUME spends it (F and R drop by
## one), RELEASE gives it back (only R drops). Afterwards the task's
## reservedSupply is 0. Returns false, and leaves F and R as they are, when
## the task holds no reservation (it was never reserved or is already
## settled) or [param outcome] is neither. Satiety and the task status are
## not changed here.
func settleReservation(taskId: String, outcome: int) -> bool:
	var reservation: SupplyReservation = _foodReservations.get(taskId)
	if reservation == null or station == null:
		return false
	if outcome != ReservationOutcome.CONSUME and outcome != ReservationOutcome.RELEASE:
		return false
	_foodReservations.erase(taskId)
	var task := _findTask(taskId)
	if task != null:
		task.reservedSupply = 0
	if outcome == ReservationOutcome.CONSUME:
		return station.consumeSupply(reservation)
	return station.releaseSupply(reservation)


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
## progress (FR-CTL-07, FR-CTL-13); any other task starts RUNNING. The
## station records who operates the target of an OPERATE task (FR-STN-05). A
## colonist who gets normal work no longer operates the facility of an
## interrupted OPERATE task; EAT and REST keep it (FR-STN-06).
func _assign(task: Task, colonist: Colonist) -> void:
	if not task.isSelfCare():
		for other in _tasks:
			if (other != task and not _hasEnded(other)
					and other.assignedColonistId == colonist.id):
				_releaseOperatorOf(other)
	if task.kind == TaskKind.OPERATE and _operatorFor(task) == null:
		station.assignOperator(_facilityOf(task.targetId), colonist)
	task.assignedColonistId = colonist.id
	if task.status == TaskStatus.PAUSED:
		task.resume()
	else:
		task.status = TaskStatus.RUNNING
		task.waitingReason = ""
	colonist.startTask(task)


## Step 1 of dispatch() (FR-COL-24). Work requested for a dead colonist waits
## (see _holdTasksOfDeadRequestedColonists()). Any other normal task a dead
## colonist was doing goes back to QUEUED with no assignedColonistId and the
## same progress, so anyone may take it. Unfinished EAT and REST tasks of
## dead colonists are canceled, because the dead do not eat or rest, and the
## food an EAT task reserved is released without raising satiety (FR-COL-27).
func _releaseTasksOfDeadColonists() -> void:
	_releaseDeadOperators()
	_holdTasksOfDeadRequestedColonists()
	for colonist: Colonist in colonists:
		if colonist == null or colonist.isAlive:
			continue
		var task := colonist.currentTask
		if task != null and not task.isSelfCare() and task.status in _ACTIVE_STATUSES:
			colonist.pauseCurrentTask()
			task.status = TaskStatus.QUEUED
			task.assignedColonistId = ""
		for selfCare in _tasks:
			if (selfCare.isSelfCare() and selfCare.assignedColonistId == colonist.id
					and not _hasEnded(selfCare)):
				selfCare.cancel()
				settleReservation(selfCare.id, ReservationOutcome.RELEASE)
		if colonist.currentTask != null and _hasEnded(colonist.currentTask):
			colonist.pauseCurrentTask()


## Marks every unfinished task whose requested colonist is dead as WAITING,
## also when its player delay is not over yet (FR-CTL-10, FR-CTL-12,
## FR-COL-24). The progress is kept. The task stays bound to the dead
## colonist, so it goes to nobody else and keeps waiting until it is canceled.
func _holdTasksOfDeadRequestedColonists() -> void:
	for task in _tasks:
		if _hasEnded(task) or not _requestedColonistIds.has(task.id):
			continue
		var requested := _findColonist(_requestedColonistIds[task.id])
		if requested == null or requested.isAlive:
			continue
		if requested.currentTask == task:
			requested.pauseCurrentTask()
		_delayElapsed.erase(task.id)
		task.assignedColonistId = ""
		task.markWaiting(WAITING_REASON_REQUESTED_COLONIST_DEAD)


## Releases every operator who has died, also one whose OPERATE task was
## interrupted at that moment (FR-STN-06, FR-COL-24).
func _releaseDeadOperators() -> void:
	if station == null:
		return
	for facility in station.getBuiltFacilities():
		var manual := facility as ManualFacility
		if manual != null and manual.operator != null and not manual.operator.isAlive:
			station.releaseOperator(manual)


## Releases the operator of the facility of the OPERATE task [param task] when
## it is the colonist requested for [param task], or the one who took it
## (FR-STN-06, FR-CTL-10). Other kinds of work change nothing. An operator that came from another task is left
## alone, also when the same colonist now operates the facility for that task.
func _releaseOperatorOf(task: Task) -> void:
	if task.kind != TaskKind.OPERATE:
		return
	var colonistId: String = _requestedColonistIds.get(task.id, task.assignedColonistId)
	var facility := _facilityOf(task.targetId) as ManualFacility
	if colonistId == "" or facility == null or facility.operator == null:
		return
	if facility.operator.id != colonistId:
		return
	var current := facility.operator.currentTask
	if (current != null and current != task and current.kind == TaskKind.OPERATE
			and current.status in _ACTIVE_STATUSES
			and _facilityOf(current.targetId) == facility):
		return
	station.releaseOperator(facility)


## Step 2 of dispatch(): goes through the tasks in order and picks an idle
## colonist for each (SDS 4.1.2, FR-CTL-03, FR-CTL-06, FR-CTL-11,
## FR-COL-14).
func _assignIdleColonists() -> void:
	_assignSelfCareToIdleOwners()
	_assignNormalWorkToIdleColonists()


## Gives waiting EAT and REST tasks to their owners that are idle, the
## earlier task first across all colonists (FR-CTL-06). An EAT task whose
## food cannot be reserved is CANCELED (FR-COL-14, FR-CTL-12).
func _assignSelfCareToIdleOwners() -> void:
	# _tasks is in creation order.
	for task in _tasks:
		if not task.isSelfCare() or not (task.status in _SELF_CARE_WAITING_STATUSES):
			continue
		var owner := _findColonist(task.assignedColonistId)
		if not _isIdle(owner):
			continue
		if _hasFoodFor(task):
			_assign(task, owner)
		else:
			task.cancel()


## Gives normal tasks in dispatch order to the most efficient idle colonist
## (SDS 4.1.2, FR-CTL-03, FR-CTL-11). An OPERATE task that someone could take
## but whose target is not ready is marked WAITING and skipped (FR-CTL-12).
func _assignNormalWorkToIdleColonists() -> void:
	for task in _dispatchQueue():
		if task.isSelfCare() or not (task.status in _DISPATCHABLE_STATUSES):
			continue
		var worker := _mostEfficientIdleColonistFor(task)
		if worker != null and _isTargetReady(task, worker):
			_assign(task, worker)


## Idle colonist that may take normal work and [param task] (FR-CTL-10) with
## the highest efficiency for its kind (SDS 4.1.2, FR-CTL-11), the first in
## [member colonists] on a tie. The operator of the target of an OPERATE task
## comes before everyone else (FR-STN-05). Null when there is none.
func _mostEfficientIdleColonistFor(task: Task) -> Colonist:
	var operator := _operatorFor(task)
	var best: Colonist = null
	var bestEfficiency := 0.0
	for colonist: Colonist in colonists:
		if not _isIdle(colonist) or not colonist.canAcceptNormalWork():
			continue
		if not _mayGoTo(task, colonist):
			continue
		if colonist == operator:
			return colonist
		var efficiency := colonist.calculateEfficiency(task.kind)
		if best == null or efficiency > bestEfficiency:
			best = colonist
			bestEfficiency = efficiency
	return best


## Step 3 of dispatch(). Every colonist doing normal work that has its own
## EAT or REST task ready to start is interrupted for it, also from
## priority 5 work (FR-COL-14, FR-CTL-05). Otherwise the first normal task
## in dispatch order that some colonist may take interrupts the colonist
## doing the lowest priority work below it (FR-CTL-05, FR-CTL-06). A
## colonist who is eating or resting is never interrupted (FR-CTL-06).
## Returns true when anything was interrupted.
func _interruptForBetterWork() -> bool:
	var interrupted := false
	for colonist: Colonist in colonists:
		if not _isDoingNormalWork(colonist):
			continue
		var selfCare := _takeSelfCareTask(colonist)
		if selfCare != null:
			interruptAndSaveProgress(colonist.currentTask.id)
			_assign(selfCare, colonist)
			interrupted = true
	if interrupted:
		return true

	for task in _dispatchQueue():
		if task.isSelfCare() or not (task.status in _DISPATCHABLE_STATUSES):
			continue
		var worker := _lowestPriorityWorkerFor(task)
		if worker == null or not _isTargetReady(task, worker):
			continue
		interruptAndSaveProgress(worker.currentTask.id)
		_assign(task, worker)
		return true
	return false


## Living colonist that may take normal work, is doing normal work of lower
## priority than [param task] (FR-CTL-05, FR-CTL-06) and may take
## [param task] (FR-CTL-10). The one with the lowest priority work wins, the
## first in [member colonists] on a tie. The operator of the target of an
## OPERATE task comes before everyone else (FR-STN-05). Null when there is
## none.
func _lowestPriorityWorkerFor(task: Task) -> Colonist:
	var operator := _operatorFor(task)
	var best: Colonist = null
	for colonist: Colonist in colonists:
		if not _isDoingNormalWork(colonist) or not colonist.canAcceptNormalWork():
			continue
		if not _mayGoTo(task, colonist):
			continue
		var running := colonist.currentTask.priority
		if running >= task.priority:
			continue
		if colonist == operator:
			return colonist
		if best == null or running < best.currentTask.priority:
			best = colonist
	return best


func _isDoingNormalWork(colonist: Colonist) -> bool:
	if colonist == null or not colonist.isAlive or colonist.currentTask == null:
		return false
	var task := colonist.currentTask
	return not task.isSelfCare() and task.status in _ACTIVE_STATUSES


## The EAT or REST task [param colonist] should do next, ready to start, or
## null (FR-COL-14, FR-CTL-03, FR-CTL-06). The earliest waiting one wins,
## EAT and REST alike. An EAT task needs its food reserved first
## (FR-COL-10, FR-COL-26); when that fails it is CANCELED, not WAITING, and
## the next one is tried (FR-COL-14, FR-CTL-12).
func _takeSelfCareTask(colonist: Colonist) -> Task:
	var task := _nextOwnSelfCareTask(colonist.id)
	while task != null and not _hasFoodFor(task):
		task.cancel()
		task = _nextOwnSelfCareTask(colonist.id)
	return task


## Earliest QUEUED or PAUSED EAT or REST task that belongs to
## [param colonistId]. [member _tasks] is in creation order.
func _nextOwnSelfCareTask(colonistId: String) -> Task:
	for task in _tasks:
		if (task.isSelfCare() and task.status in _SELF_CARE_WAITING_STATUSES
				and task.assignedColonistId == colonistId):
			return task
	return null


## True when [param task] may start as far as food goes: it is not EAT, it
## already holds its reservation (a PAUSED EAT task), or the station has
## just reserved EAT_RESERVED_FOOD for it (FR-COL-10, FR-COL-26).
func _hasFoodFor(task: Task) -> bool:
	if task.kind != TaskKind.EAT or _foodReservations.has(task.id):
		return true
	if station == null:
		return false
	var reservation := station.reserveSupply(EAT_RESERVED_FOOD)
	if reservation == null:
		return false
	_foodReservations[task.id] = reservation
	task.reservedSupply = reservation.amount
	return true


## Moves the RUNNING EAT task [param task] on by [param seconds]
## (FR-COL-10). Once it has run EAT_DURATION_SECONDS its reservation is
## consumed (F - 1, R - 1), the colonist gains EAT_SATIETY_GAIN satiety and
## the task is COMPLETED (FR-COL-27). Before that satiety does not change.
## A dead eater does not eat on; the next dispatch() releases the food
## (FR-COL-24). Eating with no reservation left gives no satiety: the task
## is CANCELED instead (FR-COL-10).
func _advanceEating(task: Task, seconds: float) -> void:
	var eater := _findColonist(task.assignedColonistId)
	if eater == null or not eater.isAlive:
		return
	task.progress = minf(1.0, task.progress + seconds / EAT_DURATION_SECONDS)
	if task.progress * EAT_DURATION_SECONDS < EAT_DURATION_SECONDS - _TIME_EPSILON:
		return
	task.progress = 1.0
	if settleReservation(task.id, ReservationOutcome.CONSUME):
		eater.satiety += EAT_SATIETY_GAIN
		task.complete()
	else:
		task.cancel()


## Moves the RUNNING BUILD or REPAIR task [param task] on by [param seconds]
## of work at the efficiency of its colonist (FR-COL-16, SDS 設計說明 3).
## When the work is done the task is COMPLETED and the station finishes the
## repair (FR-STN-16) or the build (FR-STN-02, FR-STN-22). A dead or collapsed
## colonist does not work on; the next dispatch() takes the task away
## (FR-COL-22, FR-COL-24).
func _advanceWork(task: Task, seconds: float) -> void:
	var worker := _findColonist(task.assignedColonistId)
	if worker == null or not worker.canAcceptNormalWork():
		return
	var workSeconds := REPAIR_WORK_SECONDS if task.kind == TaskKind.REPAIR else BUILD_WORK_SECONDS
	var gained := seconds * worker.calculateEfficiency(task.kind) / workSeconds
	task.progress = minf(1.0, task.progress + gained)
	if task.progress * workSeconds < workSeconds - _TIME_EPSILON:
		return
	task.progress = 1.0
	task.complete()
	var facility := _facilityOf(task.targetId)
	if facility == null:
		return
	if task.kind == TaskKind.REPAIR:
		station.completeRepair(facility)
	else:
		station.completeBuild(facility)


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


## Operator of the target facility of the OPERATE task [param task], or null
## when nobody operates it or [param task] is other work (FR-STN-05).
func _operatorFor(task: Task) -> Colonist:
	if task.kind != TaskKind.OPERATE:
		return null
	var facility := _facilityOf(task.targetId) as ManualFacility
	return facility.operator if facility != null else null


## True when [param worker] can do [param task] now (FR-CTL-12). Only OPERATE
## tasks are checked: their target must be a manual facility that is operating
## and has no operator other than [param worker] (FR-STN-05, IF-03).
## Otherwise the task is marked WAITING with the reason; a WAITING task whose
## facility can be used again goes back to QUEUED.
func _isTargetReady(task: Task, worker: Colonist) -> bool:
	if task.kind != TaskKind.OPERATE:
		return true
	var facility := _facilityOf(task.targetId)
	var reason := ""
	if facility == null:
		reason = WAITING_REASON_NO_FACILITY
	elif not facility is ManualFacility:
		reason = WAITING_REASON_FACILITY_NOT_MANUAL
	elif not facility.isOperating():
		reason = WAITING_REASON_FACILITY_NOT_OPERATING
	elif _operatorFor(task) != null and _operatorFor(task) != worker:
		reason = WAITING_REASON_FACILITY_OCCUPIED
	if reason != "":
		task.markWaiting(reason)
		return false
	if task.status == TaskStatus.WAITING:
		task.status = TaskStatus.QUEUED
		task.waitingReason = ""
	return true


## Checks a player's choice of colonist for work of [param kind] on the
## facility at [param targetId] (FR-CTL-10). False when the colonist is unknown
## or dead, or the facility is missing. A BUILD target need not be built yet
## and a REPAIR target need not be operating. An OPERATE target must be
## operating, and the station records the colonist as its operator; false when
## the station refuses (FR-STN-05).
func _acceptRequestedColonist(kind: int, targetId: String, colonistId: String) -> bool:
	var colonist := _findColonist(colonistId)
	if colonist == null or not colonist.isAlive:
		return false
	var facility := _facilityOf(targetId)
	if facility == null:
		return false
	if kind != TaskKind.OPERATE:
		return true
	return facility.isOperating() and station.assignOperator(facility, colonist)


## True when [param facility] has a REPAIR task that has not ended
## (FR-STN-23). False for null, a target with no facility.
func _hasUnfinishedRepair(facility: Facility) -> bool:
	if facility == null:
		return false
	for task in _tasks:
		if (task.kind == TaskKind.REPAIR and not _hasEnded(task)
				and _facilityOf(task.targetId) == facility):
			return true
	return false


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


## True for a living colonist with no unfinished current task (FR-CTL-11).
func _isIdle(colonist: Colonist) -> bool:
	if colonist == null or not colonist.isAlive:
		return false
	return colonist.currentTask == null or _hasEnded(colonist.currentTask)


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
