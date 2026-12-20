## One piece of work for a colonist (SDS class-colonist-control).
## Skeleton fields and methods from the UML; behaviour comes with B4.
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


## True for EAT and REST (SDS 設計說明 1). Skeleton.
func isSelfCare() -> bool:
	return false


func pause() -> void:
	pass


func resume() -> void:
	pass


func markWaiting(reason: String) -> void:
	pass


func complete() -> void:
	pass


func cancel() -> void:
	pass
