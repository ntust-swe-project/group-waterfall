## The colonists on top of the station map. Display only: a colonist is drawn
## at the cell of the work it is doing, and in the crew quarters while it rests
## or has collapsed. Without work it strolls between empty cells, it eats where
## it stands, and the dead stay where they died (UI-14).
##
## Only the picture walks. The work starts at once, the position of a sprite is
## where its colonist works, and ColonistSprite.offset is how far the picture
## still has to go.
class_name ColonistLayer
extends Control

## Space between the right side of a cell and the first colonist in it, and
## from one colonist in a cell to the next.
const _CELL_RIGHT := 8.0
const _CELL_SPACING := 26.0
## Walking speed in pixels per second; a longer walk is faster, so that none
## takes more than _LONGEST_WALK seconds.
const _WALK_SPEED := 700.0
const _LONGEST_WALK := 1.0
## Idle colonists: their speed, how long they stand still between two walks,
## and how many cells away the next place is at most.
const _STROLL_SPEED := 70.0
const _SHORTEST_STAND := 1.0
const _LONGEST_STAND := 5.0
const _STROLL_CELLS := 3


# A walk that is not over yet, in the coordinates of the layer.
class Walk:
	var points := PackedVector2Array()
	var speed := 0.0

## Picks where idle colonists walk. Its own source, so that pictures never
## change the crises of a run (NFR-08).
var random := RandomNumberGenerator.new()

var _colonists: Array = []
var _map: StationMap = null
# Colonist id -> its picture, and the cell it works at.
var _sprites: Dictionary[String, ColonistSprite] = {}
var _cells: Dictionary[String, Vector2i] = {}
var _walks: Dictionary[String, Walk] = {}
# Colonist id -> where on the map it stands or strolls to while it has no
# cell, and the seconds until it walks on.
var _spots: Dictionary[String, Vector2] = {}
var _stands: Dictionary[String, float] = {}


## Shows [param colonists] on [param map] from now on.
func open(colonists: Array, map: StationMap) -> void:
	_colonists = colonists
	_map = map
	for sprite: ColonistSprite in _sprites.values():
		remove_child(sprite)
		sprite.queue_free()
	_sprites.clear()
	_cells.clear()
	_walks.clear()
	_spots.clear()
	_stands.clear()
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
	for colonist: Colonist in _colonists:
		var sprite := _sprites[colonist.id]
		sprite.pose = ColonistSprite.poseOf(colonist)
		var cell := _workCell(colonist, sprite.pose)
		if cell == CommandPanel.NO_TARGET:
			_stayOnMap(sprite)
			continue
		var feet := _cellPlace(cell, taken.get(cell, 0))
		taken[cell] = taken.get(cell, 0) + 1
		_place(sprite, cell, feet - global_position)


## Lets everyone walk for [param delta] seconds. Who has stood long enough
## without work strolls on.
func advance(delta: float) -> void:
	for id: String in _spots:
		if not _walks.has(id) and _sprites[id].pose == ColonistSprite.Pose.IDLE:
			_stands[id] -= delta
			if _stands[id] <= 0.0:
				_stroll(id)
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


## The cell the colonist [param colonistId] works or rests at, or
## CommandPanel.NO_TARGET without either.
func cellOf(colonistId: String) -> Vector2i:
	return _cells.get(colonistId, CommandPanel.NO_TARGET)


# Puts [param sprite] at [param feet], in [param cell]. It walks there from
# where it is drawn when the cell is a new one.
func _place(sprite: ColonistSprite, cell: Vector2i, feet: Vector2) -> void:
	var id := sprite.colonistId
	var drawn := _drawnFeet(sprite)
	sprite.position = feet - ColonistSprite.FEET
	sprite.isStrolling = false
	_spots.erase(id)
	if _cells.has(id) and _cells[id] != cell:
		_walks[id] = _walkFrom(drawn, feet)
	elif _walks.has(id):
		# The place in the cell moves a little when its text changes.
		_walks[id].points[-1] = feet
	_cells[id] = cell
	_showWalk(id)


# Keeps [param sprite], which has no cell, where it is, or on its stroll. A new
# run starts at any empty cell. Only idle colonists move out of the way of a
# facility.
func _stayOnMap(sprite: ColonistSprite) -> void:
	var id := sprite.colonistId
	var isIdle := sprite.pose == ColonistSprite.Pose.IDLE
	if not _cells.has(id):
		_spots[id] = _newSpot(id, Vector2.ZERO, Station.MAP_SIZE.x)
	elif not _spots.has(id) or (not isIdle and _walks.has(id)):
		_spots[id] = _drawnFeet(sprite) - _mapOrigin()
		_walks.erase(id)
	if not _stands.has(id) or not _walks.has(id) and _stands[id] <= 0.0:
		_stands[id] = random.randf_range(_SHORTEST_STAND, _LONGEST_STAND)
	_cells[id] = CommandPanel.NO_TARGET
	sprite.position = _spots[id] + _mapOrigin() - ColonistSprite.FEET
	_showWalk(id)
	if isIdle and not _mayStandAt(_spots[id]):
		_stroll(id)


# Sends the idle colonist [param id] to another place nearby.
func _stroll(id: String) -> void:
	var sprite := _sprites[id]
	var drawn := _drawnFeet(sprite)
	_spots[id] = _newSpot(id, drawn - _mapOrigin(), _STROLL_CELLS)
	var feet := _spots[id] + _mapOrigin()
	sprite.position = feet - ColonistSprite.FEET
	sprite.isStrolling = true
	_walks[id] = _walkFrom(drawn, feet)
	_walks[id].speed = _STROLL_SPEED
	_stands[id] = 0.0
	_showWalk(id)


# A place in an empty cell at most [param reach] cells from [param from] where
# nobody else stands, or on a corridor when there is none.
func _newSpot(id: String, from: Vector2, reach: int) -> Vector2:
	var others := _spots.keys().filter(func(other: String) -> bool: return other != id).map(
		func(other: String) -> Vector2i: return _map.cellAtPoint(_spots[other]))
	var center := _map.cellAtPoint(from)
	var choices: Array[Vector2i] = []
	for y in Station.MAP_SIZE.y:
		for x in Station.MAP_SIZE.x:
			var cell := Vector2i(x, y)
			var away := (cell - center).abs()
			if (cell != center and maxi(away.x, away.y) <= reach
					and _map.isEmptyAt(cell) and not cell in others):
				choices.append(cell)
	if choices.is_empty():
		var end := _map.rectOf(Station.MAP_SIZE - Vector2i.ONE).end
		return Vector2(random.randf_range(0.0, end.x), _map.nearestCorridors(from).y)
	var rect := _map.rectOf(choices[random.randi_range(0, choices.size() - 1)])
	return rect.position + Vector2(
		random.randf_range(ColonistSprite.SIZE.x * 0.6, rect.size.x - ColonistSprite.SIZE.x * 0.6),
		random.randf_range(rect.size.y * 0.6, rect.size.y - 12.0))


func _mayStandAt(spot: Vector2) -> bool:
	return _map.isEmptyAt(_map.cellAtPoint(spot)) or _map.isCorridor(spot)


func _mapOrigin() -> Vector2:
	return _map.global_position - global_position


# Where the feet of [param sprite] are drawn, in the coordinates of the layer.
func _drawnFeet(sprite: ColonistSprite) -> Vector2:
	return sprite.position + sprite.offset + ColonistSprite.FEET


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
	if pose in [ColonistSprite.Pose.REST, ColonistSprite.Pose.COLLAPSED]:
		return Station.QUARTERS
	return CommandPanel.NO_TARGET


# Where the feet are at [param cell], with [param others] already there:
# on the ground of the facility's picture, at its right side.
func _cellPlace(cell: Vector2i, others: int) -> Vector2:
	var rect := _map.cellAt(cell).get_global_rect()
	return rect.position + Vector2(
		rect.size.x - _CELL_RIGHT - ColonistSprite.SIZE.x / 2.0 - others * _CELL_SPACING,
		_map.iconAt(cell).groundY())
