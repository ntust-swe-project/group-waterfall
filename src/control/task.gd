## One piece of work for a colonist (SDS class-colonist-control).
## pause(), resume() and markWaiting() stay empty until interrupting work
## (FR-CTL-05～07) and waiting reasons (FR-CTL-12) are added.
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


func _init(p_kind: int = TaskKind.BUILD) -> void:
	kind = p_kind


## True for EAT and REST, worked out from [member kind] so a task can never
## be marked as self-care against its kind (SDS 設計說明 1, FR-COL-14).
func isSelfCare() -> bool:
	return kind == TaskKind.EAT or kind == TaskKind.REST


func pause() -> void:
	pass


func resume() -> void:
	pass


func markWaiting(reason: String) -> void:
	pass


## Marks the task as finished.
func complete() -> void:
	status = TaskStatus.COMPLETED


## Marks the task as canceled, so it is never handed out again (FR-CTL-09).
func cancel() -> void:
	status = TaskStatus.CANCELED
