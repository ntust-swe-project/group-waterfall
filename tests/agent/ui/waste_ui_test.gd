# Agent-written UI tests (Claude Code) for waste, the recycler and the solar
# storm: TC-UI-06 (UI-11, UI-12; SRS v1.1 draft). Written before the screen
# shows them, so they fail at first.
extends GdUnitTestSuite

const EMPTY := Vector2i(0, 0)
const COMM := Vector2i(5, 4)
const AUTO := Vector2i(0, 7)


func _open(config: GameConfig = null) -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	var started := ScreenProbe.start_quiet(screen, config)
	assert_bool(started).override_failure_message("startNewGame() made no session").is_true()
	return screen if started else null


# TC-UI-06（UI-12）：廢棄物數量持續顯示；9 時沒有提醒，10 時有
func test_waste_is_shown() -> void:
	var config := GameConfig.new()
	config.wastePerFacility = 9
	var screen := _open(config)
	if screen == null:
		return
	var station := screen.session.clock.station
	var label := ScreenProbe.label(screen, "WasteLabel")
	var alert := ScreenProbe.label(screen, "WasteAlert")
	assert_str(label.text).is_equal("廢棄物 0")
	assert_bool(label.is_visible_in_tree()).is_true()
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM), AUTO)

	station.collectProduction()
	screen.refresh()
	assert_str(label.text).is_equal("廢棄物 9")
	assert_bool(alert.is_visible_in_tree()).is_false()

	config.wastePerFacility = 1
	station.collectProduction()
	screen.refresh()
	assert_str(label.text).is_equal("廢棄物 10")
	assert_bool(alert.is_visible_in_tree()).is_true()
	assert_str(alert.text).contains("廢棄物")
	assert_str(alert.text).contains("1 座")


# FR-STN-02、FR-STN-26：從地圖蓋出回收站
func test_build_a_recycler() -> void:
	var screen := _open()
	if screen == null:
		return
	ScreenProbe.press((screen.get_node("%StationMap") as StationMap).cellAt(EMPTY))
	var button := (screen.get_node("%CommandPanel") as CommandPanel).buildButton(FacilityCatalog.RECYCLER)
	assert_object(button).is_not_null()
	if button == null:
		return
	assert_str(button.text).contains("回收站")
	assert_bool(ScreenProbe.press(button)).is_true()
	for i in 400:
		screen.advance(0.1)
	assert_bool(screen.session.clock.station.getFacilityAt(EMPTY).isOperating()).is_true()
	assert_str((screen.get_node("%StationMap") as StationMap).iconAt(EMPTY).kind).is_equal(FacilityCatalog.RECYCLER)


# UI-11、FR-CRI-15：太陽風暴的提醒寫出影響，每座受損的設施都有特效
func test_solar_storm_alert_and_effects() -> void:
	var screen := _open()
	if screen == null:
		return
	var clock := screen.session.clock
	clock.station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM), AUTO)
	var storm := SolarStorm.new()
	storm.severity = 20
	var wave := Wave.new(1, 20.0)
	wave.crises.append(storm)
	clock.crisisManager.currentWave = wave

	screen.advance(20.0)

	var alert := ScreenProbe.label(screen, "CrisisAlert")
	assert_bool(alert.is_visible_in_tree()).is_true()
	assert_str(alert.text).contains("太陽風暴")
	assert_str(alert.text).contains("2 座")
	var effects := screen.get_node("%CrisisEffects") as CrisisEffects
	assert_array(effects.hitCells()).contains_exactly_in_any_order([COMM, AUTO])
	effects.advance(5.0)
	assert_bool(effects.isActive()).is_false()
