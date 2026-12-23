## Unfinished tasks with their state and, while they wait, the reason (UI-10).
## The player can cancel the picked one (FR-CTL-09).
class_name TaskList
extends VBoxContainer


## Works with [param dispatcher] from now on.
func open(_dispatcher: TaskDispatcher) -> void:
	pass


## Updates the list and keeps the picked task picked.
func refresh() -> void:
	pass
