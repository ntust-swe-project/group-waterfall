## One piece of work for a colonist (SDS class-colonist-control).
class_name Task
extends RefCounted

## Default priority of normal work (FR-CTL-02).
const DEFAULT_PRIORITY: int = 3

var id: String = ""
var kind: int = TaskKind.BUILD
var status: int = TaskStatus.QUEUED
## 1 (lowest) to 5 (highest) for normal work (FR-CTL-02).
var priority: int = DEFAULT_PRIORITY
var targetId: String = ""
## Colonist doing or owning this task; "" when nobody has it yet.
var assignedColonistId: String = ""
## Order of creation, for ties in dispatch order (FR-CTL-03).
var creationOrder: int = 0
## 0.0 to 1.0 (SDS class-colonist-control 設計說明 3).
var progress: float = 0.0
var waitingReason: String = ""
var reservedSupply: int = 0


## [param p_status] is the status the task starts its life in: QUEUED, or
## PENDING_DELAY for player tasks (FR-CTL-04).
func _init(p_kind: int = TaskKind.BUILD, p_status: int = TaskStatus.QUEUED) -> void:
	kind = p_kind
	status = p_status


## True for EAT and REST, worked out from [member kind] so a task can never
## be marked as self-care against its kind (SDS 設計說明 1, FR-COL-14).
func isSelfCare() -> bool:
	return kind == TaskKind.EAT or kind == TaskKind.REST


## Queues a PENDING_DELAY task once its player delay is over (FR-CTL-04).
## Tasks in any other status are left as they are.
func activate() -> void:
	if status == TaskStatus.PENDING_DELAY:
		status = TaskStatus.QUEUED


## Starts a QUEUED or WAITING task and clears [member waitingReason]
## (FR-CTL-03, FR-CTL-12). A PAUSED task goes on with [method resume]
## instead. Tasks in any other status are left as they are.
func start() -> void:
	if status == TaskStatus.QUEUED or status == TaskStatus.WAITING:
		status = TaskStatus.RUNNING
		waitingReason = ""


## Stops a RUNNING or MOVING task so it can be handed out again later
## (FR-CTL-05, FR-CTL-07). [member progress] is kept as it is. Tasks in any
## other status are left as they are.
func pause() -> void:
	if status == TaskStatus.RUNNING or status == TaskStatus.MOVING:
		status = TaskStatus.PAUSED


## Goes on with a PAUSED task from its saved [member progress]
## (FR-CTL-07, FR-CTL-13). Tasks in any other status are left as they are.
func resume() -> void:
	if status == TaskStatus.PAUSED:
		status = TaskStatus.RUNNING


## Puts a PAUSED task back in the queue, so that another colonist can take it
## (FR-COL-24). [member progress] is kept as it is. Tasks in any other status
## are left as they are.
func requeue() -> void:
	if status == TaskStatus.PAUSED:
		status = TaskStatus.QUEUED


## Marks the task as waiting because it cannot be done now, and keeps
## [param reason] for the player (FR-CTL-12, UI-10). Completed or canceled
## tasks are left as they are.
func markWaiting(reason: String) -> void:
	if status == TaskStatus.COMPLETED or status == TaskStatus.CANCELED:
		return
	status = TaskStatus.WAITING
	waitingReason = reason


## Puts a WAITING task back in the queue because it can be done again, and
## clears [member waitingReason] (FR-CTL-12). Tasks in any other status are
## left as they are.
func stopWaiting() -> void:
	if status == TaskStatus.WAITING:
		status = TaskStatus.QUEUED
		waitingReason = ""


## Marks the task as finished.
func complete() -> void:
	status = TaskStatus.COMPLETED


## Marks the task as canceled, so it is never handed out again (FR-CTL-09).
func cancel() -> void:
	status = TaskStatus.CANCELED
