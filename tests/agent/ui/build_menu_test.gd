# Agent-written UI tests (Claude Code) for building: TC-UI-05, and the build
# command from the map to the finished facility (FR-STN-02, FR-STN-22).
# Written before the screen is implemented, so they fail at first.
extends GdUnitTestSuite

const EMPTY := Vector2i(0, 0)
const FARM := Vector2i(2, 3)


func _open(config: GameConfig = null) -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	var started := ScreenProbe.start_quiet(screen, config)
	assert_bool(started).override_failure_message("startNewGame() made no session").is_true()
	return screen if started else null


func _panel(screen: MainScreen) -> CommandPanel:
	return screen.get_node("%CommandPanel") as CommandPanel


# TC-UI-05（FR-STN-03、FR-STN-24）：成本 5；可用 4 停用、可用 5 可按、總量 5 預留 1 停用
func test_build_button_disabled_when_supply_insufficient() -> void:
	for supply: Array in [[4, 0, true], [5, 0, false], [5, 1, true]]:
		var config := GameConfig.new()
		config.manualFarmCost = 5
		config.startSupply = supply[0]
		var screen := _open(config)
		if screen == null:
			return
		var station := screen.session.clock.station
		if supply[1] > 0:
			assert_object(station.reserveSupply(supply[1])).is_not_null()
		ScreenProbe.press((screen.get_node("%StationMap") as StationMap).cellAt(EMPTY))
		screen.refresh()
		var button := _panel(screen).buildButton(FacilityCatalog.MANUAL_FARM)
		assert_object(button).is_not_null()
		if button == null:
			return
		assert_bool(button.disabled).override_failure_message(
			"supply %d, reserved %d" % [supply[0], supply[1]]).is_equal(supply[2])
		if supply[2]:
			# Even a press that gets through makes no command.
			button.pressed.emit()
			assert_array(screen.session.dispatcher.getTasks()).is_empty()
			assert_object(station.getFacilityAt(EMPTY)).is_null()


# FR-STN-02、FR-STN-22：選空地 → 按建造 → 預留物資、產生 BUILD 工作 → 完成後設施運作
func test_build_from_map_to_finished_facility() -> void:
	var screen := _open()
	if screen == null:
		return
	var station := screen.session.clock.station
	ScreenProbe.press((screen.get_node("%StationMap") as StationMap).cellAt(EMPTY))
	assert_bool(ScreenProbe.press(_panel(screen).buildButton(FacilityCatalog.COMM))).is_true()

	var tasks := screen.session.dispatcher.getTasks()
	assert_int(tasks.size()).is_equal(1)
	if tasks.size() != 1:
		return
	assert_int(tasks[0].kind).is_equal(TaskKind.BUILD)
	assert_str(tasks[0].targetId).is_equal("0,0")
	assert_int(station.getSupply()["reserved"]).is_equal(6)
	assert_bool(station.getFacilityAt(EMPTY).built).is_false()
	assert_str((screen.get_node("%StationMap") as StationMap).cellAt(EMPTY).text).contains("建造中")

	for i in 400:
		screen.advance(0.1)

	assert_int(tasks[0].status).is_equal(TaskStatus.COMPLETED)
	assert_bool(station.getFacilityAt(EMPTY).isOperating()).is_true()
	assert_dict(station.getSupply()).is_equal({"total": 4, "reserved": 0, "available": 4})
	assert_str((screen.get_node("%StationMap") as StationMap).cellAt(EMPTY).text).contains("通訊設施")
	assert_str((screen.get_node("%StationMap") as StationMap).cellAt(EMPTY).text).not_contains("建造中")


# 已有設施的格子不能再蓋
func test_cannot_build_on_taken_cell() -> void:
	var screen := _open()
	if screen == null:
		return
	ScreenProbe.press((screen.get_node("%StationMap") as StationMap).cellAt(FARM))
	var button := _panel(screen).buildButton(FacilityCatalog.MANUAL_FARM)
	assert_object(button).is_not_null()
	if button == null:
		return
	assert_bool(button.disabled).is_true()


# FR-CTL-10：指定的殖民者死亡時不建立工作，也不留下預留的物資和蓋到一半的設施
func test_refused_build_leaves_nothing() -> void:
	var screen := _open()
	if screen == null:
		return
	ScreenProbe.press((screen.get_node("%StationMap") as StationMap).cellAt(EMPTY))
	ScreenProbe.choose(screen.get_node("%ColonistPicker") as OptionButton, 1)
	screen.session.colonists[0].hp = 0
	assert_bool(ScreenProbe.press(_panel(screen).buildButton(FacilityCatalog.MANUAL_FARM))).is_true()

	assert_array(screen.session.dispatcher.getTasks()).is_empty()
	assert_object(screen.session.clock.station.getFacilityAt(EMPTY)).is_null()
	assert_int(screen.session.clock.station.getSupply()["reserved"]).is_equal(0)
	assert_str(ScreenProbe.label(screen, "CommandMessage").text).is_not_empty()
