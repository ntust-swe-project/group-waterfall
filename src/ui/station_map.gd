## The station map (FR-STN-01): one button for every cell of Station.MAP_SIZE.
class_name StationMap
extends GridContainer

## The player picked the cell at [param cell].
signal cell_selected(cell: Vector2i)


## The button of [param cell], or null when it is off the map.
func cellAt(_cell: Vector2i) -> Button:
	return null


## Shows the facilities of [param station]. [param tasks] gives the building
## progress of unfinished ones.
func showStation(_station: Station, _tasks: Array[Task]) -> void:
	pass


## Leaves no cell picked.
func clearSelection() -> void:
	pass
