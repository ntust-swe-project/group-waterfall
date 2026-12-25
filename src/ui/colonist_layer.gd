## The colonists on top of the station map. Display only: a colonist is drawn
## at the cell of the work it is doing, or in the crew quarters below the map.
##
## Only the picture walks. The work starts at once, the position of a sprite is
## where its colonist works, and ColonistSprite.offset is how far the picture
## still has to go.
class_name ColonistLayer
extends Control

## Free space at the left of the crew quarters, for its name.
const _QUARTERS_LEFT := 130.0
const _QUARTERS_SPACING := 90.0
## Space between the right side of a cell and the first colonist in it, and
## from one colonist in a cell to the next.
const _CELL_RIGHT := 8.0
const _CELL_SPACING := 26.0
## Walking speed in pixels per second; a longer walk is faster, so that none
## takes more than _LONGEST_WALK seconds.
const _WALK_SPEED := 700.0
const _LONGEST_WALK := 1.0


# A walk that is not over yet, in the coordinates of the layer.
class Walk:
	var points := PackedVector2Array()
	var speed := 0.0

## Picks where idle colonists walk. Its own source, so that pictures never
## change the crises of a run (NFR-08).
var random := RandomNumberGenerator.new()

var _colonists: Array = []
var _map: StationMap = null
var _quarters: Control = null
# Colonist id -> its picture, and the cell it works at.
var _sprites: Dictionary[String, ColonistSprite] = {}
var _cells: Dictionary[String, Vector2i] = {}
var _walks: Dictionary[String, Walk] = {}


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
	_walks.clear()
	for colonist: Colonist in colonists:
		var sprite := ColonistSprite.new(colonist.id, Palette.colonist(_sprites.size()))
		_sprites[colonist.id] = sprite
		add_child(sprite)


# In game time: with --time-scale the work is over sooner, so walks are too.
func _process(delta: float) -> void:
	advance(delta)


## Moves every colonist to where it is now.
func refresh() -> void:
	var taken: Dictionary[Vector2i, int] = {}
	for i in _colonists.size():
		var colonist: Colonist = _colonists[i]
		var sprite := _sprites[colonist.id]
		sprite.pose = ColonistSprite.poseOf(colonist)
		var cell := _workCell(colonist, sprite.pose)
		var feet := _quartersPlace(i)
		if cell != CommandPanel.NO_TARGET:
			feet = _cellPlace(cell, taken.get(cell, 0))
			taken[cell] = taken.get(cell, 0) + 1
		_place(sprite, cell, feet - global_position)


## Lets everyone walk for [param delta] seconds.
func advance(delta: float) -> void:
	for id: String in _walks.keys():
		var walk := _walks[id]
		var left := walk.speed * delta
		while walk.points.size() > 1 and left > 0.0:
			var step := walk.points[0].distance_to(walk.points[1])
			if step > left:
				walk.points[0] = walk.points[0].move_toward(walk.points[1], left)
				break
			left -= step
			walk.points.remove_at(0)
		_showWalk(id)


## The picture of the colonist [param colonistId], or null.
func spriteOf(colonistId: String) -> ColonistSprite:
	return _sprites.get(colonistId)


## The cell the colonist [param colonistId] works at, or CommandPanel.NO_TARGET
## while it is in the crew quarters.
func cellOf(colonistId: String) -> Vector2i:
	return _cells.get(colonistId, CommandPanel.NO_TARGET)


# Puts [param sprite] at [param feet], in [param cell]. It walks there from
# where it is drawn when the cell is a new one; the dead do not walk.
func _place(sprite: ColonistSprite, cell: Vector2i, feet: Vector2) -> void:
	var id := sprite.colonistId
	var drawn := sprite.position + sprite.offset + ColonistSprite.FEET
	sprite.position = feet - ColonistSprite.FEET
	if sprite.pose == ColonistSprite.Pose.DEAD:
		_walks.erase(id)
	elif _cells.has(id) and _cells[id] != cell:
		_walks[id] = _walkFrom(drawn, feet)
	elif _walks.has(id):
		# The place in the cell moves a little when its text changes.
		_walks[id].points[-1] = feet
	_cells[id] = cell
	_showWalk(id)


func _showWalk(id: String) -> void:
	var sprite := _sprites[id]
	sprite.offset = Vector2.ZERO
	if not _walks.has(id):
		return
	if _walks[id].points.size() < 2:
		_walks.erase(id)
		return
	sprite.offset = _walks[id].points[0] - sprite.position - ColonistSprite.FEET


# Out of the cell to its corridor, along the corridors, and into the new cell.
func _walkFrom(from: Vector2, to: Vector2) -> Walk:
	var origin := _map.global_position - global_position
	var start := _map.nearestCorridors(from - origin) + origin
	var end := _map.nearestCorridors(to - origin) + origin
	var walk := Walk.new()
	walk.points = [from, Vector2(from.x, start.y)]
	if start.y != end.y:
		walk.points.append_array([Vector2(end.x, start.y), end])
	walk.points.append_array([Vector2(to.x, end.y), to])
	var length := 0.0
	for i in walk.points.size() - 1:
		length += walk.points[i].distance_to(walk.points[i + 1])
	walk.speed = maxf(_WALK_SPEED, length / _LONGEST_WALK)
	return walk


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
