## Creates, orders and hands out tasks (SDS class-colonist-control).
## Skeleton for B4: every method is empty or returns a default.
class_name TaskDispatcher
extends RefCounted

## Seconds before a player command takes effect (FR-CTL-04).
var instructionDelaySeconds: float = 1.0
var station: Station = null
var colonists: Array = []


func _init(p_station: Station = null, p_colonists: Array = []) -> void:
	station = p_station
	colonists = p_colonists


## Every task the dispatcher knows (not in the UML; added for B4, see SDS).
func getTasks() -> Array[Task]:
	return []


## Moves delays and task progress on by [param delta] seconds
## (not in the UML; added for B4, see SDS).
func tick(delta: float) -> void:
	pass


func submitPlayerTask(kind: int, targetId: String, priority: int = Task.DEFAULT_PRIORITY,
		colonistId: String = "") -> Task:
	return null


func activateAfterDelay(taskId: String) -> void:
	pass


## Creates the automatic EAT and REST tasks a colonist needs
## (FR-COL-13, FR-COL-28). Skeleton.
func checkSelfCare(colonistId: String) -> void:
	pass


func dispatch() -> void:
	pass


func interruptAndSaveProgress(taskId: String) -> void:
	pass


func resumeTask(taskId: String) -> void:
	pass


func cancelTask(taskId: String) -> void:
	pass


func settleReservation(taskId: String, outcome: int) -> void:
	pass
