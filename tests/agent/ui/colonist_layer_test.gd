# Agent-written UI tests (Claude Code) for the colonists drawn on the map.
# Written before they are implemented (only empty methods exist), so they fail
# at first.
extends GdUnitTestSuite

const EMPTY := Vector2i(0, 0)
const FARM := Vector2i(2, 3)
const COMM := Vector2i(5, 4)


func _open(config: GameConfig = null) -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	var started := ScreenProbe.start_quiet(screen, config)
	assert_bool(started).override_failure_message("startNewGame() made no session").is_true()
	return screen if started else null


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


func _center(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


# 開局沒有工作：三個人站在地圖上不同的空格，不在居住艙（施家瑋 2026-12-25）
func test_idle_colonists_are_on_the_map() -> void:
	var screen := _open()
	if screen == null:
		return
	await await_idle_frame()
	await await_idle_frame()
	screen.refresh()
	assert_object(_layer(screen).spriteOf("Z")).is_null()
	var cells := {}
	for id: String in ["A", "B", "C"]:
		var sprite := _layer(screen).spriteOf(id)
		assert_object(sprite).is_not_null()
		if sprite == null:
			return
		assert_bool(_layer(screen).cellOf(id) == CommandPanel.NO_TARGET).is_true()
		assert_int(sprite.pose).is_equal(ColonistSprite.Pose.IDLE)
		for y in Station.MAP_SIZE.y:
			for x in Station.MAP_SIZE.x:
				if _map(screen).cellAt(Vector2i(x, y)).get_global_rect().has_point(_center(sprite)):
					cells[Vector2i(x, y)] = id
	assert_int(cells.size()).is_equal(3)
	for taken: Vector2i in [FARM, COMM, Station.DEFAULT_QUARTERS]:
		assert_bool(cells.has(taken)).is_false()


# 工作一開始就直接出現在工作的格子，姿勢和工作一致；其他人不動
func test_working_colonist_is_at_the_right_cell() -> void:
	var screen := _open()
	if screen == null:
		return
	screen.session.clock.station.getFacilityAt(COMM).takeDamage(90)
	await await_idle_frame()
	await await_idle_frame()

	_order(screen, FARM, "OperateButton", 3)
	_order(screen, COMM, "RepairButton", 2)

	for expected: Array in [["C", FARM, ColonistSprite.Pose.OPERATE], ["B", COMM, ColonistSprite.Pose.REPAIR]]:
		var sprite := _layer(screen).spriteOf(expected[0])
		assert_object(sprite).is_not_null()
		if sprite == null:
			return
		assert_bool(_layer(screen).cellOf(expected[0]) == expected[1]).is_true()
		assert_int(sprite.pose).is_equal(expected[2])
		assert_bool(_map(screen).cellAt(expected[1]).get_global_rect().has_point(_center(sprite))).is_true()
	assert_bool(_layer(screen).cellOf("A") == CommandPanel.NO_TARGET).is_true()


# 建造中的人在工地；蓋好後離開
func test_builder_leaves_when_the_work_is_done() -> void:
	var screen := _open()
	if screen == null:
		return
	ScreenProbe.press(_map(screen).cellAt(EMPTY))
	ScreenProbe.choose(screen.get_node("%ColonistPicker") as OptionButton, 1)
	ScreenProbe.press((screen.get_node("%CommandPanel") as CommandPanel).buildButton(FacilityCatalog.COMM))

	# 指令送達前（FR-CTL-04）還沒開始工作，不出現在工地
	screen.advance(0.5)
	assert_bool(_layer(screen).cellOf("A") == CommandPanel.NO_TARGET).is_true()
	for i in 10:
		screen.advance(0.1)
	assert_bool(_layer(screen).cellOf("A") == EMPTY).is_true()
	if _layer(screen).spriteOf("A") == null:
		return
	assert_int(_layer(screen).spriteOf("A").pose).is_equal(ColonistSprite.Pose.BUILD)

	for i in 400:
		screen.advance(0.1)
	assert_bool(_layer(screen).cellOf("A") == CommandPanel.NO_TARGET).is_true()


# 兩個人在同一格工作時不重疊
func test_two_colonists_in_one_cell_stand_apart() -> void:
	var screen := _open()
	if screen == null:
		return
	await await_idle_frame()
	await await_idle_frame()
	_order(screen, FARM, "OperateButton", 1)
	screen.session.clock.station.getFacilityAt(FARM).takeDamage(90)
	_order(screen, FARM, "RepairButton", 2)
	if _layer(screen).spriteOf("A") == null:
		fail("no pictures")
		return
	assert_bool(_layer(screen).cellOf("A") == FARM).is_true()
	assert_bool(_layer(screen).cellOf("B") == FARM).is_true()
	assert_float(_center(_layer(screen).spriteOf("A")).x).is_not_equal(
		_center(_layer(screen).spriteOf("B")).x)


# FR-COL-14、FR-COL-22、FR-COL-24：進食、休息、崩潰、死亡各有自己的姿勢
func test_every_state_has_its_pose() -> void:
	var colonist := Colonist.new()
	assert_int(ColonistSprite.poseOf(colonist)).is_equal(ColonistSprite.Pose.IDLE)
	for expected: Array in [
			[TaskKind.BUILD, ColonistSprite.Pose.BUILD],
			[TaskKind.REPAIR, ColonistSprite.Pose.REPAIR],
			[TaskKind.OPERATE, ColonistSprite.Pose.OPERATE],
			[TaskKind.EAT, ColonistSprite.Pose.EAT],
			[TaskKind.REST, ColonistSprite.Pose.REST]]:
		colonist.currentTask = Task.new(expected[0])
		assert_int(ColonistSprite.poseOf(colonist)).is_equal(ColonistSprite.Pose.IDLE)
		colonist.currentTask.start()
		assert_int(ColonistSprite.poseOf(colonist)).is_equal(expected[1])
	colonist.currentTask = null
	colonist.stress = 50
	assert_int(ColonistSprite.poseOf(colonist)).is_equal(ColonistSprite.Pose.COLLAPSED)
	colonist.hp = 0
	assert_int(ColonistSprite.poseOf(colonist)).is_equal(ColonistSprite.Pose.DEAD)


# 進食時站在原地，不去居住艙
func test_eating_colonist_stays_where_it_is() -> void:
	var screen := _open()
	if screen == null:
		return
	await await_idle_frame()
	await await_idle_frame()
	screen.refresh()
	var before := _center(_layer(screen).spriteOf("A"))
	screen.session.colonists[0].satiety = TaskDispatcher.EAT_SATIETY_THRESHOLD
	for i in 3:
		screen.advance(0.1)
	var sprite := _layer(screen).spriteOf("A")
	assert_object(sprite).is_not_null()
	if sprite == null:
		return
	assert_int(sprite.pose).is_equal(ColonistSprite.Pose.EAT)
	_layer(screen).advance(5.0)
	assert_vector(_center(sprite) + sprite.offset).is_equal_approx(before, Vector2.ONE)
	assert_bool(_layer(screen).cellOf("A") == CommandPanel.NO_TARGET).is_true()


# FR-CORE-15：再玩一場時換成新的三個人，沒有上一場的殘留
func test_new_game_replaces_the_pictures() -> void:
	var screen := _open()
	if screen == null:
		return
	_order(screen, FARM, "OperateButton", 1)
	assert_bool(_layer(screen).cellOf("A") == FARM).is_true()

	ScreenProbe.start_quiet(screen)

	assert_bool(_layer(screen).cellOf("A") == CommandPanel.NO_TARGET).is_true()
	assert_int(_layer(screen).find_children("*", "ColonistSprite", true, false).size()).is_equal(3)


# FR-CTL-06：殖民者小人與特效不擋滑鼠，地圖格子照樣點得到
func test_pictures_let_clicks_through() -> void:
	var screen := _open()
	if screen == null:
		return
	var pictures := screen.find_children("*", "ColonistSprite", true, false)
	pictures.append_array(screen.find_children("*", "FacilityIcon", true, false))
	pictures.append(screen.get_node("%ColonistLayer"))
	pictures.append(screen.get_node("%CrisisEffects"))
	# 地圖 3 人、64 格、兩層；側面板 3 個人像、4 個建造按鈕
	assert_int(pictures.size()).is_equal(3 + 64 + 2 + 3 + 4)
	for picture: Control in pictures:
		assert_int(picture.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
