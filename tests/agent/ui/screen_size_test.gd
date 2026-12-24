# Agent-written UI test (Claude Code) for NFR-06. The stretch settings keep the
# logical size at 1920×1080 for every window size, so the screen fits a window
# of 1280×720 or 2560×1440 exactly when it fits 1920×1080. The real windows are
# checked by hand with screenshots.
# This one guards the new pictures: it passes before them and must stay so.
extends GdUnitTestSuite


func _open(config: GameConfig = null) -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	var started := ScreenProbe.start_quiet(screen, config)
	assert_bool(started).override_failure_message("startNewGame() made no session").is_true()
	return screen if started else null


# NFR-06、IF-04～06：資訊最多的時候，畫面仍放得進 1920×1080
func test_fullest_screen_fits() -> void:
	var screen := _open()
	if screen == null:
		return
	var station := screen.session.clock.station
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM), Vector2i(3, 3))
	for cell: Vector2i in [Vector2i(2, 3), Vector2i(3, 3), Vector2i(5, 4)]:
		station.getFacilityAt(cell).takeDamage(100)
	screen.session.colonists[0].satiety = 4
	screen.session.colonists[1].stress = 50
	screen.session.colonists[2].hp = 0
	ScreenProbe.press((screen.get_node("%StationMap") as StationMap).cellAt(Vector2i(3, 3)))
	ScreenProbe.press((screen.get_node("%ColonistPanel") as ColonistPanel).buttonOf("A"))
	screen.refresh()
	await await_idle_frame()
	await await_idle_frame()

	var needed := (screen.get_node("%Game") as Control).get_combined_minimum_size()
	assert_float(needed.x).is_less_equal(1920.0)
	assert_float(needed.y).is_less_equal(1080.0)
