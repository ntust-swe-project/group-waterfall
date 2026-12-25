# Agent-written UI tests (Claude Code) for colonists walking on the map. Only
# the picture walks: work still starts at once (SRS has no walking time).
# Written before walking is implemented (only empty members exist), so they
# fail at first.
extends GdUnitTestSuite

const FARM := Vector2i(2, 3)
const COMM := Vector2i(5, 4)
## No walk takes longer than this.
const LONGEST := 15.0
const STEP := 0.05


func _open() -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	var started := ScreenProbe.start_quiet(screen)
	assert_bool(started).override_failure_message("startNewGame() made no session").is_true()
	# Containers place the map in the first frames.
	await await_idle_frame()
	await await_idle_frame()
	screen.refresh()
	return screen


func _layer(screen: MainScreen) -> ColonistLayer:
	return screen.get_node("%ColonistLayer") as ColonistLayer


func _map(screen: MainScreen) -> StationMap:
	return screen.get_node("%StationMap") as StationMap


## Orders colonist number [param index] to do the work of [param button] at
## [param cell], and runs until the order has arrived.
func _order(screen: MainScreen, cell: Vector2i, button: String, index: int) -> void:
	ScreenProbe.press(_map(screen).cellAt(cell))
	ScreenProbe.choose(screen.get_node("%ColonistPicker") as OptionButton, index)
	assert_bool(ScreenProbe.press(screen.get_node("%" + button) as Button)).is_true()
	for i in 12:
		screen.advance(0.1)


## The cell the feet of [param id] are drawn in.
func _cellAt(screen: MainScreen, id: String) -> Vector2i:
	for y in Station.MAP_SIZE.y:
		for x in Station.MAP_SIZE.x:
			if _map(screen).cellAt(Vector2i(x, y)).get_global_rect().has_point(_feet(screen, id)):
				return Vector2i(x, y)
	return CommandPanel.NO_TARGET


## Where the feet of [param id] are drawn.
func _feet(screen: MainScreen, id: String) -> Vector2:
	var sprite := _layer(screen).spriteOf(id)
	return sprite.global_position + sprite.offset + Vector2(sprite.size.x / 2.0, sprite.size.y)


# 從閒晃的地方走到工作格：從原地出發、一步一步靠近，最後走到
func test_colonist_walks_to_its_work() -> void:
	var screen := await _open()
	var start := _feet(screen, "A")

	_order(screen, FARM, "OperateButton", 1)

	assert_bool(_layer(screen).cellOf("A") == FARM).is_true()
	assert_vector(_feet(screen, "A")).is_equal_approx(start, Vector2.ONE)
	var before := _feet(screen, "A")
	var moves := 0
	for i in ceili(LONGEST / STEP) + 1:
		_layer(screen).advance(STEP)
		var now := _feet(screen, "A")
		assert_float(now.distance_to(before)).is_less(20.0)
		moves += 1 if now != before else 0
		before = now
	assert_int(moves).is_greater(10)
	assert_vector(_layer(screen).spriteOf("A").offset).is_equal(Vector2.ZERO)
	assert_bool(_map(screen).cellAt(FARM).get_global_rect().has_point(_feet(screen, "A"))).is_true()


# FR-CTL-04：走路只是畫面，小人還在路上時工作照樣開始、進度照樣增加
func test_work_does_not_wait_for_the_walk() -> void:
	var screen := await _open()
	screen.session.clock.station.getFacilityAt(COMM).takeDamage(90)
	_order(screen, COMM, "RepairButton", 2)

	assert_vector(_layer(screen).spriteOf("B").offset).is_not_equal(Vector2.ZERO)
	var task: Task = screen.session.colonists[1].currentTask
	assert_object(task).is_not_null()
	assert_int(task.status).is_equal(TaskStatus.RUNNING)
	var progress := task.progress
	screen.advance(1.0)
	assert_float(task.progress).is_greater(progress)


# 沿著走道走，不穿過別的格子
func test_colonists_keep_to_the_corridors() -> void:
	var screen := await _open()
	screen.session.clock.station.getFacilityAt(COMM).takeDamage(90)
	_order(screen, FARM, "OperateButton", 1)
	_order(screen, COMM, "RepairButton", 2)
	var seen := {"A": {}, "B": {}}
	# 出發的格子和工作的格子以外，都只走走道
	var allowed := {"A": [_cellAt(screen, "A"), FARM], "B": [_cellAt(screen, "B"), COMM]}
	for i in ceili(LONGEST / STEP) + 1:
		_layer(screen).advance(STEP)
		for id: String in seen:
			for y in Station.MAP_SIZE.y:
				for x in Station.MAP_SIZE.x:
					var room := _map(screen).cellAt(Vector2i(x, y)).get_global_rect().grow(-7.0)
					if room.has_point(_feet(screen, id)):
						seen[id][Vector2i(x, y)] = true
	for id: String in seen:
		assert_bool(seen[id].has(allowed[id][1])).is_true()
		for cell: Vector2i in seen[id]:
			assert_array(allowed[id]).contains([cell])


# 走到一半換工作：從現在的位置繼續走，不會跳回去
func test_new_work_on_the_way_does_not_jump() -> void:
	var screen := await _open()
	screen.session.clock.station.getFacilityAt(COMM).takeDamage(90)
	_order(screen, FARM, "OperateButton", 2)
	_layer(screen).advance(0.3)
	var halfway := _feet(screen, "B")
	assert_vector(_layer(screen).spriteOf("B").offset).is_not_equal(Vector2.ZERO)

	# FR-CTL-05：優先度較高的維修會中斷操作
	ScreenProbe.press(_map(screen).cellAt(COMM))
	ScreenProbe.choose(screen.get_node("%PriorityPicker") as OptionButton, 4)
	ScreenProbe.choose(screen.get_node("%ColonistPicker") as OptionButton, 2)
	assert_bool(ScreenProbe.press(screen.get_node("%RepairButton") as Button)).is_true()
	for i in 12:
		screen.advance(0.1)

	assert_bool(_layer(screen).cellOf("B") == COMM).is_true()
	assert_vector(_feet(screen, "B")).is_equal_approx(halfway, Vector2.ONE)
	for i in ceili(LONGEST / STEP) + 1:
		_layer(screen).advance(STEP)
	assert_vector(_layer(screen).spriteOf("B").offset).is_equal(Vector2.ZERO)


# 死亡的人不會自己走回去；新的一場也不從上一場的位置走過來
func test_the_dead_and_a_new_run_do_not_walk() -> void:
	var screen := await _open()
	_order(screen, FARM, "OperateButton", 1)
	_layer(screen).advance(0.05)
	assert_vector(_layer(screen).spriteOf("A").offset).is_not_equal(Vector2.ZERO)
	screen.session.colonists[0].hp = 0
	screen.refresh()
	assert_vector(_layer(screen).spriteOf("A").offset).is_equal(Vector2.ZERO)

	screen.session.clock.station.getFacilityAt(COMM).takeDamage(90)
	_order(screen, COMM, "RepairButton", 2)
	_layer(screen).advance(0.05)
	assert_vector(_layer(screen).spriteOf("B").offset).is_not_equal(Vector2.ZERO)
	ScreenProbe.start_quiet(screen)
	for id: String in ["A", "B", "C"]:
		assert_vector(_layer(screen).spriteOf(id).offset).is_equal(Vector2.ZERO)


# 地板相連：相鄰的格子之間沒有縫
func test_the_floor_has_no_gaps() -> void:
	var screen := await _open()
	var cell := _map(screen).cellAt(Vector2i(3, 3)).get_global_rect()
	assert_float(_map(screen).cellAt(Vector2i(4, 3)).get_global_rect().position.x).is_equal_approx(cell.end.x, 0.01)
	assert_float(_map(screen).cellAt(Vector2i(3, 4)).get_global_rect().position.y).is_equal_approx(cell.end.y, 0.01)


# 施家瑋 2026-12-25：前往任務的速度是閒晃的 2 倍
func test_walking_to_work_is_twice_as_fast_as_strolling() -> void:
	var screen := await _open()
	for i in 200:
		if _layer(screen).spriteOf("A").offset.length() > 60.0:
			break
		_layer(screen).advance(STEP)
	var strolling := _walked(screen, "A")
	assert_float(strolling).is_greater(10.0)

	_order(screen, FARM, "OperateButton", 1)
	assert_float(_layer(screen).spriteOf("A").offset.length()).is_greater(100.0)
	assert_float(_walked(screen, "A") / strolling).is_equal_approx(2.0, 0.1)


## How far [param id] walks in half a second, corners included.
func _walked(screen: MainScreen, id: String) -> float:
	var result := 0.0
	for i in 50:
		var before := _feet(screen, id)
		_layer(screen).advance(0.01)
		result += _feet(screen, id).distance_to(before)
	return result
