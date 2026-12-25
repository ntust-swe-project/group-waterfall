## The station map (FR-STN-01): one button for every cell of Station.MAP_SIZE,
## each with a FacilityIcon behind its text. The cells touch and share one
## floor, so the map looks like a station; the cell under the mouse gets a
## frame.
class_name StationMap
extends GridContainer

## The player picked the cell at [param cell].
signal cell_selected(cell: Vector2i)

const _CELL_SIZE := Vector2(115, 111)
## Corridors run along every second border between cells, so every cell has
## one at a side and one above or below it.
const _CELLS_PER_BLOCK := 2
const _CORRIDOR_WIDTH := 12.0
const _LIGHT_SPACING := 23.0
const _PLATE_SIZE := Vector2(92, 55.5)
const _FONT_SIZE := 16
## Space below the last line of text.
const _TEXT_BOTTOM := 9.0
## Space below the picture in a cell without text.
const _GROUND_SPACE := 10.0
## The most lines of text a cell can have: damage, no operator.
const _MAX_LINES := 2

## The cell of the crew quarters of the station shown.
var quarters: Vector2i = Station.DEFAULT_QUARTERS

var _group := ButtonGroup.new()
var _lineHeight := 0.0
# One Theme for every number of lines: it moves the text to the bottom of the
# cell, below the picture.
var _cellThemes: Array[Theme] = []


func _ready() -> void:
	_lineHeight = ThemeDB.fallback_font.get_height(_FONT_SIZE)
	for lines in _MAX_LINES + 1:
		_cellThemes.append(_newCellTheme(_textTop(lines)))
	add_theme_constant_override("h_separation", 0)
	add_theme_constant_override("v_separation", 0)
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


## The cell that [param point] of the map is in.
func cellAtPoint(point: Vector2) -> Vector2i:
	return Vector2i((point / _CELL_SIZE).floor())


## Where [param cell] is on the map.
func rectOf(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell) * _CELL_SIZE, _CELL_SIZE)


## Where the outer wall is on the screen. It stands around the cells.
func hullRect() -> Rect2:
	return get_global_transform() * _hull()


## True when nothing stands in [param cell]: no facility, built or not, and
## not the crew quarters.
func isEmptyAt(cell: Vector2i) -> bool:
	var icon := iconAt(cell)
	return icon != null and icon.kind == ""


## True when [param point] is on a corridor.
func isCorridor(point: Vector2) -> bool:
	var away := (point - nearestCorridors(point)).abs()
	return minf(away.x, away.y) <= _CORRIDOR_WIDTH / 2.0


## Where the corridors nearest to [param point] cross: x is the one that runs
## up and down, y the one that runs left and right.
func nearestCorridors(point: Vector2) -> Vector2:
	var block := _CELL_SIZE * _CELLS_PER_BLOCK
	return ((point / block).round() * block).clamp(Vector2.ZERO, _CELL_SIZE * Vector2(Station.MAP_SIZE))


func _hull() -> Rect2:
	return Rect2(Vector2.ZERO, _CELL_SIZE * Vector2(Station.MAP_SIZE)).grow(_CORRIDOR_WIDTH / 2.0)


# The floor under all cells. It never changes, so it is drawn only once.
func _draw() -> void:
	var whole := _CELL_SIZE * Vector2(Station.MAP_SIZE)
	var hull := _hull()
	draw_style_box(GameTheme.box(Palette.FLOOR, Palette.METAL_DARK, 3, 10, Vector2.ZERO), hull)
	# Plates laid like bricks, so that their seams do not show the cells.
	var row := 0
	while row * _PLATE_SIZE.y < whole.y:
		var y := row * _PLATE_SIZE.y
		draw_line(Vector2(0, y), Vector2(whole.x, y), Palette.FLOOR_SEAM, 1.0)
		var x := _PLATE_SIZE.x * (0.5 if row % 2 == 0 else 1.0)
		while x < whole.x:
			draw_line(Vector2(x, y), Vector2(x, y + _PLATE_SIZE.y), Palette.FLOOR_SEAM, 1.0)
			x += _PLATE_SIZE.x
		row += 1
	var block := _CELL_SIZE * _CELLS_PER_BLOCK
	for i in Station.MAP_SIZE.y / _CELLS_PER_BLOCK + 1:
		_drawCorridor(Vector2(0, i * block.y), Vector2(whole.x, i * block.y))
	for i in Station.MAP_SIZE.x / _CELLS_PER_BLOCK + 1:
		_drawCorridor(Vector2(i * block.x, 0), Vector2(i * block.x, whole.y))


func _drawCorridor(from: Vector2, to: Vector2) -> void:
	draw_line(from, to, Palette.CORRIDOR, _CORRIDOR_WIDTH)
	for i in int(from.distance_to(to) / _LIGHT_SPACING):
		draw_circle(from.move_toward(to, (i + 0.5) * _LIGHT_SPACING), 1.3, Color(Palette.ACCENT, 0.45))


## Shows the facilities of [param station]. [param tasks] gives the building
## progress of unfinished ones.
func showStation(station: Station, tasks: Array[Task]) -> void:
	quarters = station.quarters
	for y in Station.MAP_SIZE.y:
		for x in Station.MAP_SIZE.x:
			var cell := Vector2i(x, y)
			if cell == station.quarters:
				iconAt(cell).showQuarters()
				continue
			var facility := station.getFacilityAt(cell)
			var button := cellAt(cell)
			var text := _cellText(facility)
			var lines := 0 if text == "" else text.count("\n") + 1
			# The building progress is a bar without text, as high as a line.
			if facility != null and not facility.built:
				lines = 1
			if button.text != text or iconAt(cell).textTop != _textTop(lines):
				button.text = text
				_placeText(button, iconAt(cell), lines)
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
	return _CELL_SIZE.y - _TEXT_BOTTOM - maxf(lines * _lineHeight, _GROUND_SPACE)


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


# Only problems are written; the picture tells which facility it is.
func _cellText(facility: Facility) -> String:
	if facility == null or not facility.built:
		return ""
	var lines := PackedStringArray()
	if facility.damage > 0:
		lines.append("損壞 %d%%" % facility.damage)
	# Without an operator it produces nothing (FR-STN-06); who works there is
	# seen in the picture.
	if facility is ManualFacility and (facility as ManualFacility).operator == null:
		lines.append("無人操作")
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
