## Unfinished tasks with their state and, while they wait, the reason (UI-10).
## The player can cancel the picked one (FR-CTL-09).
class_name TaskList
extends VBoxContainer

signal task_canceled

var _dispatcher: TaskDispatcher = null
var _station: Station = null
# GameSession.names.
var _names: Dictionary[String, String] = {}
# Tasks in the list, in the order of its rows.
var _shown: Array[Task] = []

@onready var _items: ItemList = %TaskItems
@onready var _cancel: Button = %CancelButton


func _ready() -> void:
	_items.item_selected.connect(func(_index: int) -> void: _updateCancel())
	_cancel.pressed.connect(_cancelPicked)


## Works with [param dispatcher] from now on. [param station] names the targets,
## [param names] (GameSession.names) the colonists.
func open(dispatcher: TaskDispatcher, station: Station, names: Dictionary[String, String]) -> void:
	_names = names
	_dispatcher = dispatcher
	_station = station
	_shown.clear()
	_items.clear()


## Updates the list and keeps the picked task picked.
func refresh() -> void:
	var tasks := _dispatcher.getTasks().filter(func(task: Task) -> bool:
		return task.status != TaskStatus.COMPLETED and task.status != TaskStatus.CANCELED)
	# Rows are rebuilt only when the tasks change, so a click is never lost.
	if tasks != _shown:
		var picked := _picked()
		_shown = tasks
		_items.clear()
		for task in _shown:
			_items.add_item("")
		if picked in _shown:
			_items.select(_shown.find(picked))
	for i in _shown.size():
		_items.set_item_text(i, _rowText(_shown[i]))
	_updateCancel()


func _picked() -> Task:
	var rows := _items.get_selected_items()
	return null if rows.is_empty() else _shown[rows[0]]


# Eating and resting are the colonist's own (FR-COL-14), not the player's.
func _updateCancel() -> void:
	var task := _picked()
	_cancel.disabled = task == null or task.isSelfCare()


func _cancelPicked() -> void:
	var task := _picked()
	if task == null or task.isSelfCare():
		return
	_dispatcher.cancelTask(task.id)
	task_canceled.emit()


func _rowText(task: Task) -> String:
	var parts := PackedStringArray([UiText.taskKind(task.kind)])
	if not task.isSelfCare():
		parts[0] += " " + UiText.place(_station, CommandPanel.cellOfTargetId(task.targetId))
		parts.append("優先度 %d" % task.priority)
	if task.assignedColonistId != "":
		parts.append(_names[task.assignedColonistId])
	var status := UiText.taskStatus(task.status)
	if task.status == TaskStatus.WAITING:
		status += "：" + task.waitingReason
	elif task.kind in [TaskKind.BUILD, TaskKind.REPAIR] and task.progress > 0.0:
		status += " " + UiText.percent(task.progress * 100.0)
	parts.append(status)
	return "｜".join(parts)
