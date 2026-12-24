## The colonists on top of the station map. Display only: a colonist is drawn
## at the cell of the work it is doing, or in the crew quarters below the map.
## Nobody walks, and nothing here changes when work starts.
class_name ColonistLayer
extends Control


## Shows [param colonists] from now on, on the cells of [param map] or, with
## no work on the map, in [param quarters].
func open(_colonists: Array, _map: StationMap, _quarters: Control) -> void:
	pass


## Moves every colonist to where it is now.
func refresh() -> void:
	pass


## The picture of the colonist [param colonistId], or null.
func spriteOf(_colonistId: String) -> ColonistSprite:
	return null


## The cell the colonist [param colonistId] works at, or CommandPanel.NO_TARGET
## while it is in the crew quarters.
func cellOf(_colonistId: String) -> Vector2i:
	return CommandPanel.NO_TARGET
