## The station map (FR-STN-01): one button for every cell of Station.MAP_SIZE.
class_name StationMap
extends GridContainer

## The player picked the cell at [param cell].
signal cell_selected(cell: Vector2i)

const _CELL_SIZE := Vector2(112, 104)
const _FONT_SIZE := 18
const _EMPTY_COLOR := Color(0.6, 0.6, 0.65)
const _UNBUILT_COLOR := Color(0.75, 0.75, 0.75)
const _WORKING_COLOR := Color(0.6, 1.3, 0.75)
const _DAMAGED_COLOR := Color(1.7, 1.15, 0.4)
const _STOPPED_COLOR := Color(1.9, 0.55, 0.45)

var _group := ButtonGroup.new()


func _ready() -> void:
	columns = Station.MAP_SIZE.x
	for y in Station.MAP_SIZE.y:
		for x in Station.MAP_SIZE.x:
			add_child(_newCell(Vector2i(x, y)))


## The button of [param cell], or null when it is off the map.
func cellAt(cell: Vector2i) -> Button:
	if not Rect2i(Vector2i.ZERO, Station.MAP_SIZE).has_point(cell):
		return null
	return get_child(cell.y * Station.MAP_SIZE.x + cell.x) as Button


## The picture in [param cell], or null when it is off the map.
func iconAt(_cell: Vector2i) -> FacilityIcon:
	return null


## Shows the facilities of [param station]. [param tasks] gives the building
## progress of unfinished ones.
func showStation(station: Station, tasks: Array[Task]) -> void:
	for y in Station.MAP_SIZE.y:
		for x in Station.MAP_SIZE.x:
			var cell := Vector2i(x, y)
			var facility := station.getFacilityAt(cell)
			var button := cellAt(cell)
			button.text = _cellText(facility, tasks)
			button.self_modulate = _cellColor(facility)


## Leaves no cell picked.
func clearSelection() -> void:
	var pressedCell := _group.get_pressed_button()
	if pressedCell != null:
		pressedCell.set_pressed_no_signal(false)


func _newCell(cell: Vector2i) -> Button:
	var button := Button.new()
	button.custom_minimum_size = _CELL_SIZE
	button.toggle_mode = true
	button.button_group = _group
	button.clip_text = true
	button.add_theme_font_size_override("font_size", _FONT_SIZE)
	button.pressed.connect(func() -> void: cell_selected.emit(cell))
	return button


func _cellText(facility: Facility, tasks: Array[Task]) -> String:
	if facility == null:
		return ""
	var lines := [UiText.facility(facility.spec.name)]
	if not facility.built:
		lines.append("建造中")
		lines.append(UiText.percent(_buildProgress(facility, tasks) * 100.0))
		return "\n".join(lines)
	if facility.damage > 0:
		lines.append("損壞 %d%%" % facility.damage)
	if facility is ManualFacility:
		var operator := (facility as ManualFacility).operator
		lines.append("無人操作" if operator == null else "操作者 " + operator.id)
	return "\n".join(lines)


func _buildProgress(facility: Facility, tasks: Array[Task]) -> float:
	var targetId := CommandPanel.targetIdOf(facility.position)
	for task in tasks:
		if (task.kind == TaskKind.BUILD and task.targetId == targetId
				and task.status != TaskStatus.CANCELED):
			return task.progress
	return 0.0


func _cellColor(facility: Facility) -> Color:
	if facility == null:
		return _EMPTY_COLOR
	if not facility.built:
		return _UNBUILT_COLOR
	if not facility.isOperating():
		return _STOPPED_COLOR
	return _DAMAGED_COLOR if facility.damage > 0 else _WORKING_COLOR
