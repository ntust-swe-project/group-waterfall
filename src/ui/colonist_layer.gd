## The colonists on top of the station map. Display only: a colonist is drawn
## at the cell of the work it is doing, or in the crew quarters below the map.
## Nobody walks, and nothing here changes when work starts.
class_name ColonistLayer
extends Control

## Free space at the left of the crew quarters, for its name.
const _QUARTERS_LEFT := 130.0
const _QUARTERS_SPACING := 90.0
## Space between the right side of a cell and the first colonist in it, and
## from one colonist in a cell to the next.
const _CELL_RIGHT := 2.0
const _CELL_SPACING := 26.0

var _colonists: Array = []
var _map: StationMap = null
var _quarters: Control = null
# Colonist id -> its picture, and the cell it works at.
var _sprites: Dictionary[String, ColonistSprite] = {}
var _cells: Dictionary[String, Vector2i] = {}


## Shows [param colonists] from now on, on the cells of [param map] or, with
## no work on the map, in [param quarters].
func open(colonists: Array, map: StationMap, quarters: Control) -> void:
	_colonists = colonists
	_map = map
	_quarters = quarters
	for sprite: ColonistSprite in _sprites.values():
		remove_child(sprite)
		sprite.queue_free()
	_sprites.clear()
	_cells.clear()
	for colonist: Colonist in colonists:
		var sprite := ColonistSprite.new(colonist.id, Palette.colonist(_sprites.size()))
		_sprites[colonist.id] = sprite
		add_child(sprite)


## Moves every colonist to where it is now.
func refresh() -> void:
	var taken: Dictionary[Vector2i, int] = {}
	for i in _colonists.size():
		var colonist: Colonist = _colonists[i]
		var sprite := _sprites[colonist.id]
		sprite.pose = ColonistSprite.poseOf(colonist)
		var cell := _workCell(colonist, sprite.pose)
		_cells[colonist.id] = cell
		var feet := _quartersPlace(i)
		if cell != CommandPanel.NO_TARGET:
			feet = _cellPlace(cell, taken.get(cell, 0))
			taken[cell] = taken.get(cell, 0) + 1
		sprite.position = feet - global_position - Vector2(ColonistSprite.SIZE.x / 2.0, ColonistSprite.SIZE.y)


## Lets everyone walk for [param _delta] seconds.
func advance(_delta: float) -> void:
	pass


## The picture of the colonist [param colonistId], or null.
func spriteOf(colonistId: String) -> ColonistSprite:
	return _sprites.get(colonistId)


## The cell the colonist [param colonistId] works at, or CommandPanel.NO_TARGET
## while it is in the crew quarters.
func cellOf(colonistId: String) -> Vector2i:
	return _cells.get(colonistId, CommandPanel.NO_TARGET)


func _workCell(colonist: Colonist, pose: int) -> Vector2i:
	if pose in [ColonistSprite.Pose.BUILD, ColonistSprite.Pose.REPAIR, ColonistSprite.Pose.OPERATE]:
		return CommandPanel.cellOfTargetId(colonist.currentTask.targetId)
	return CommandPanel.NO_TARGET


# Where the feet of colonist number [param index] are in the quarters.
func _quartersPlace(index: int) -> Vector2:
	var rect := _quarters.get_global_rect()
	return rect.position + Vector2(_QUARTERS_LEFT + index * _QUARTERS_SPACING, rect.size.y - 6.0)


# Where the feet are at [param cell], with [param others] already there:
# on the ground of the facility's picture, at its right side.
func _cellPlace(cell: Vector2i, others: int) -> Vector2:
	var rect := _map.cellAt(cell).get_global_rect()
	return rect.position + Vector2(
		rect.size.x - _CELL_RIGHT - ColonistSprite.SIZE.x / 2.0 - others * _CELL_SPACING,
		_map.iconAt(cell).groundY())
