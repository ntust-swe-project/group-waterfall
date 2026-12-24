## The station map (FR-STN-01): one button for every cell of Station.MAP_SIZE,
## each with a FacilityIcon behind its text.
class_name StationMap
extends GridContainer

## The player picked the cell at [param cell].
signal cell_selected(cell: Vector2i)

const _CELL_SIZE := Vector2(112, 108)
const _FONT_SIZE := 16
## Space below the last line of text.
const _TEXT_BOTTOM := 3.0
## The most lines of text a cell can have: name, damage, operator.
const _MAX_LINES := 3

var _group := ButtonGroup.new()
var _lineHeight := 0.0
# One Theme for every number of lines: it moves the text to the bottom of the
# cell, below the picture.
var _cellThemes: Array[Theme] = []


func _ready() -> void:
	_lineHeight = ThemeDB.fallback_font.get_height(_FONT_SIZE)
	for lines in _MAX_LINES + 1:
		_cellThemes.append(_newCellTheme(_textTop(lines)))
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
func iconAt(cell: Vector2i) -> FacilityIcon:
	var button := cellAt(cell)
	return null if button == null else button.get_child(0) as FacilityIcon


## Shows the facilities of [param station]. [param tasks] gives the building
## progress of unfinished ones.
func showStation(station: Station, tasks: Array[Task]) -> void:
	for y in Station.MAP_SIZE.y:
		for x in Station.MAP_SIZE.x:
			var cell := Vector2i(x, y)
			var facility := station.getFacilityAt(cell)
			var button := cellAt(cell)
			var text := _cellText(facility, tasks)
			if button.text != text:
				button.text = text
				_placeText(button, iconAt(cell), text.count("\n") + 1)
			iconAt(cell).showFacility(facility, _buildProgress(facility, tasks))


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
	button.add_child(FacilityIcon.new())
	_placeText(button, button.get_child(0) as FacilityIcon, 0)
	button.pressed.connect(func() -> void: cell_selected.emit(cell))
	return button


# Where the first of [param lines] lines of text starts.
func _textTop(lines: int) -> float:
	return _CELL_SIZE.y - _TEXT_BOTTOM - lines * _lineHeight


func _placeText(button: Button, icon: FacilityIcon, lines: int) -> void:
	button.theme = _cellThemes[mini(lines, _MAX_LINES)]
	icon.textTop = _textTop(lines)
	icon.lineHeight = _lineHeight
	icon.queue_redraw()


# See-through boxes, so that the picture behind the button can be seen.
func _newCellTheme(textTop: float) -> Theme:
	var result := Theme.new()
	result.set_font_size("font_size", "Button", _FONT_SIZE)
	result.set_constant("outline_size", "Button", 5)
	result.set_color("font_outline_color", "Button", Color(0.02, 0.04, 0.09))
	for state: Array in [
			["normal", Color.TRANSPARENT, 0], ["hover", Palette.ACCENT, 2], ["pressed", Color.WHITE, 3]]:
		var box := GameTheme.box(Color(state[1], 0.10 if state[2] > 0 else 0.0), state[1], state[2], 6, Vector2.ZERO)
		box.content_margin_top = textTop
		box.content_margin_bottom = _TEXT_BOTTOM
		result.set_stylebox(state[0], "Button", box)
	return result


func _cellText(facility: Facility, tasks: Array[Task]) -> String:
	if facility == null:
		return ""
	var lines := [UiText.facility(facility.spec.name)]
	if not facility.built:
		lines.append("建造中 " + UiText.percent(_buildProgress(facility, tasks) * 100.0))
		return "\n".join(lines)
	if facility.damage > 0:
		lines.append("損壞 %d%%" % facility.damage)
	if facility is ManualFacility:
		var operator := (facility as ManualFacility).operator
		lines.append("無人操作" if operator == null else "操作者 " + operator.id)
	return "\n".join(lines)


func _buildProgress(facility: Facility, tasks: Array[Task]) -> float:
	if facility == null or facility.built:
		return 0.0
	var targetId := CommandPanel.targetIdOf(facility.position)
	for task in tasks:
		if (task.kind == TaskKind.BUILD and task.targetId == targetId
				and task.status != TaskStatus.CANCELED):
			return task.progress
	return 0.0
