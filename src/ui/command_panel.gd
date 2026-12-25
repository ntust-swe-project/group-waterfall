## Where the player gives commands: pick a target on the map, then a priority,
## then what to do (FR-CTL-01, UI-06).
##
## Building calls Station.requestBuild() first, which reserves the supply and
## places the unbuilt facility, then submits the BUILD task for it (FR-STN-02,
## FR-STN-22). TaskDispatcher does not call requestBuild() itself.
class_name CommandPanel
extends VBoxContainer

## The player pressed a command button, whether or not a task came out of it.
signal command_given

## No cell is picked.
const NO_TARGET := Vector2i(-1, -1)

const _BUILD_BUTTON_SIZE := Vector2(182, 66)

var target: Vector2i = NO_TARGET

var _station: Station = null
var _dispatcher: TaskDispatcher = null
# FacilitySpec -> its build button.
var _buildButtons: Dictionary = {}

@onready var _targetLabel: Label = %TargetLabel
@onready var _priority: OptionButton = %PriorityPicker
@onready var _colonist: OptionButton = %ColonistPicker
@onready var _buildRow: HBoxContainer = %BuildButtons
@onready var _repair: Button = %RepairButton
@onready var _operate: Button = %OperateButton
@onready var _message: Label = %CommandMessage


func _ready() -> void:
	_message.add_theme_color_override("font_color", Palette.DANGER)
	for priority in range(TaskDispatcher.MIN_PRIORITY, TaskDispatcher.MAX_PRIORITY + 1):
		_priority.add_item(str(priority), priority)
	_repair.pressed.connect(_giveWork.bind(TaskKind.REPAIR))
	_operate.pressed.connect(_giveWork.bind(TaskKind.OPERATE))


## The targetId TaskDispatcher uses for the facility at [param cell].
static func targetIdOf(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x, cell.y]


## The cell [param targetId] stands for, or NO_TARGET when it is not a cell.
static func cellOfTargetId(targetId: String) -> Vector2i:
	var parts := targetId.split(",")
	return Vector2i(parts[0].to_int(), parts[1].to_int()) if parts.size() == 2 else NO_TARGET


## Works with [param session] from now on, with no target picked.
func open(session: GameSession) -> void:
	_station = session.clock.station
	_dispatcher = session.dispatcher
	target = NO_TARGET
	_message.text = ""
	_colonist.clear()
	_colonist.add_item("自動分派")
	for colonist: Colonist in session.colonists:
		_colonist.add_item(session.names[colonist.id])
		_colonist.set_item_metadata(-1, colonist.id)
	for button: Button in _buildButtons.values():
		_buildRow.remove_child(button)
		button.queue_free()
	_buildButtons.clear()
	for spec in FacilityCatalog.all(session.clock.config):
		var button := Button.new()
		button.text = "%s\n%d 物資" % [UiText.facility(spec.name), spec.buildCost]
		button.theme_type_variation = "PictureButton"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 20)
		button.custom_minimum_size = _BUILD_BUTTON_SIZE
		button.add_child(FacilityIcon.pictureOf(spec))
		button.pressed.connect(_build.bind(spec))
		_buildRow.add_child(button)
		_buildButtons[spec] = button
	_resetOptions()


## Picks [param cell] and sets the priority back to 3 (UI-06).
func selectTarget(cell: Vector2i) -> void:
	target = cell
	_message.text = ""
	_resetOptions()
	refresh()


## The build button of the facility kind [param specName], or null.
func buildButton(specName: String) -> Button:
	for spec: FacilitySpec in _buildButtons:
		if spec.name == specName:
			return _buildButtons[spec]
	return null


## Updates the target text and which buttons can be pressed.
func refresh() -> void:
	if target == NO_TARGET:
		_targetLabel.text = "請先點選地圖上的格子"
	else:
		_targetLabel.text = "目標：" + UiText.place(_station, target)
	for spec: FacilitySpec in _buildButtons:
		var button: Button = _buildButtons[spec]
		button.disabled = not _canBuild(spec)
		(button.get_child(0) as FacilityIcon).modulate.a = 0.35 if button.disabled else 1.0
	_repair.disabled = not _canWork(TaskKind.REPAIR)
	_operate.disabled = not _canWork(TaskKind.OPERATE)


func _resetOptions() -> void:
	_priority.select(_priority.get_item_index(Task.DEFAULT_PRIORITY))
	_colonist.select(0)


func _canBuild(spec: FacilitySpec) -> bool:
	return (target != NO_TARGET and _station.getFacilityAt(target) == null
		and _station.canBuild(spec))


# REPAIR needs a damaged facility, OPERATE a manual one nobody operates; both
# only while no such work is already under way there. The player may take over
# a farm that is operated automatically (FR-CTL-15).
func _canWork(kind: int) -> bool:
	if target == NO_TARGET:
		return false
	var facility := _station.getFacilityAt(target)
	if kind == TaskKind.OPERATE and _dispatcher.isAutoOperated(targetIdOf(target)):
		return facility.isOperating()
	if _hasOpenTask(kind):
		return false
	if facility == null or not facility.built:
		return false
	if kind == TaskKind.REPAIR:
		return facility.damage > 0
	return facility is ManualFacility and (facility as ManualFacility).isAssignable()


func _hasOpenTask(kind: int) -> bool:
	var targetId := targetIdOf(target)
	return _dispatcher.getTasks().any(func(task: Task) -> bool:
		return (task.kind == kind and task.targetId == targetId
			and task.status != TaskStatus.COMPLETED and task.status != TaskStatus.CANCELED))


# requestBuild() refuses a taken cell, no target or too little supply itself.
func _build(spec: FacilitySpec) -> void:
	var facility := _station.requestBuild(spec, target)
	if facility != null and _submit(TaskKind.BUILD) == null:
		_station.cancelBuild(facility)
	command_given.emit()


func _giveWork(kind: int) -> void:
	if not _canWork(kind):
		return
	_submit(kind)
	command_given.emit()


# Submits a task on the target with the picked options; null when refused.
func _submit(kind: int) -> Task:
	var chosen: Variant = _colonist.get_selected_metadata()
	var colonistId: String = "" if chosen == null else chosen
	var task := _dispatcher.submitPlayerTask(
		kind, targetIdOf(target), _priority.get_selected_id(), colonistId)
	if task == null:
		_message.text = "無法下令，請換一個執行者或目標"
	else:
		_message.text = ""
	return task
