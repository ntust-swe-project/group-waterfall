# Agent-written UI tests (Claude Code) for the pictures on the map: facility
# icons, the build and damage bars, and the colonist bars.
# Written before the pictures are implemented (only empty methods exist), so
# they fail at first.
extends GdUnitTestSuite

const EMPTY := Vector2i(0, 0)
const FARM := Vector2i(2, 3)
const COMM := Vector2i(5, 4)


func _open(config: GameConfig = null) -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	var started := ScreenProbe.start_quiet(screen, config)
	assert_bool(started).override_failure_message("startNewGame() made no session").is_true()
	return screen if started else null


func _icon(screen: MainScreen, cell: Vector2i) -> FacilityIcon:
	return (screen.get_node("%StationMap") as StationMap).iconAt(cell)


# FR-STN-01、FR-STN-08：每一格有自己的圖示，種類和設施一致
func test_icon_shows_the_facility_kind() -> void:
	var screen := _open()
	if screen == null:
		return
	assert_object(_icon(screen, Vector2i(-1, 0))).is_null()
	assert_object(_icon(screen, EMPTY)).is_not_null()
	if _icon(screen, EMPTY) == null:
		return
	assert_str(_icon(screen, EMPTY).kind).is_empty()
	assert_str(_icon(screen, FARM).kind).is_equal(FacilityCatalog.MANUAL_FARM)
	assert_str(_icon(screen, COMM).kind).is_equal(FacilityCatalog.COMM)

	screen.session.clock.station.placeBuilt(
		FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM), EMPTY)
	screen.refresh()

	assert_str(_icon(screen, EMPTY).kind).is_equal(FacilityCatalog.AUTO_FARM)


# FR-STN-02、FR-CTL-07：建造進度條跟著 BUILD 工作的進度，蓋好後消失
func test_build_bar_follows_the_task() -> void:
	var screen := _open()
	if screen == null:
		return
	ScreenProbe.press((screen.get_node("%StationMap") as StationMap).cellAt(EMPTY))
	ScreenProbe.press((screen.get_node("%CommandPanel") as CommandPanel).buildButton(FacilityCatalog.COMM))
	var task := screen.session.dispatcher.getTasks()[0]
	var icon := _icon(screen, EMPTY)
	assert_object(icon).is_not_null()
	if icon == null:
		return
	assert_int(icon.bar).is_equal(FacilityIcon.Bar.BUILD)
	assert_float(icon.barRatio).is_equal(0.0)

	for i in 50:
		screen.advance(0.1)
	assert_float(task.progress).is_between(0.01, 0.99)
	assert_float(icon.barRatio).is_equal_approx(task.progress, 0.0001)
	assert_bool(icon.isWorking).is_false()

	for i in 400:
		screen.advance(0.1)
	assert_int(task.status).is_equal(TaskStatus.COMPLETED)
	assert_int(icon.bar).is_equal(FacilityIcon.Bar.NONE)
	assert_bool(icon.isWorking).is_true()


# FR-STN-14、FR-STN-16：損壞進度條跟著損壞程度，修好後消失
func test_damage_bar_follows_the_damage() -> void:
	var screen := _open()
	if screen == null:
		return
	var station := screen.session.clock.station
	var icon := _icon(screen, FARM)
	assert_object(icon).is_not_null()
	if icon == null:
		return
	assert_int(icon.bar).is_equal(FacilityIcon.Bar.NONE)

	for damage: int in [30, 70]:
		station.getFacilityAt(FARM).damage = damage
		screen.refresh()
		assert_int(icon.bar).is_equal(FacilityIcon.Bar.DAMAGE)
		assert_float(icon.barRatio).is_equal_approx(damage / 100.0, 0.0001)
	assert_int(_icon(screen, COMM).bar).is_equal(FacilityIcon.Bar.NONE)

	station.completeRepair(station.getFacilityAt(FARM))
	screen.refresh()
	assert_int(icon.bar).is_equal(FacilityIcon.Bar.NONE)


# FR-STN-06、FR-STN-07、FR-STN-15：只有真的在運作的設施才有動態
func test_only_working_facilities_move() -> void:
	var screen := _open()
	if screen == null:
		return
	var station := screen.session.clock.station
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM), EMPTY)
	screen.refresh()
	if _icon(screen, FARM) == null:
		fail("no icon")
		return
	assert_bool(_icon(screen, FARM).isWorking).is_false()
	assert_bool(_icon(screen, COMM).isWorking).is_true()
	assert_bool(_icon(screen, EMPTY).isWorking).is_true()

	station.assignOperator(station.getFacilityAt(FARM), screen.session.colonists[0])
	station.getFacilityAt(COMM).damage = 100
	station.getFacilityAt(EMPTY).damage = 99
	screen.refresh()

	assert_bool(_icon(screen, FARM).isWorking).is_true()
	assert_bool(_icon(screen, COMM).isWorking).is_false()
	assert_bool(_icon(screen, EMPTY).isWorking).is_true()


# UI-04、UI-09：每位殖民者的 HP、飽食度、壓力數值條跟著數值變，互不影響
func test_colonist_bars_follow_the_values() -> void:
	var screen := _open()
	if screen == null:
		return
	var panel := screen.get_node("%ColonistPanel") as ColonistPanel
	var hp := panel.barOf("A", ColonistPanel.BAR_HP)
	var satiety := panel.barOf("A", ColonistPanel.BAR_SATIETY)
	var stress := panel.barOf("A", ColonistPanel.BAR_STRESS)
	assert_object(hp).is_not_null()
	if hp == null:
		return
	assert_object(panel.barOf("Z", ColonistPanel.BAR_HP)).is_null()
	assert_float(hp.ratio()).is_equal(1.0)
	assert_float(satiety.ratio()).is_equal(1.0)
	assert_float(stress.ratio()).is_equal(0.0)

	var colonist: Colonist = screen.session.colonists[0]
	colonist.hp = 40
	colonist.satiety = 15
	colonist.stress = 10
	screen.refresh()

	assert_float(hp.ratio()).is_equal_approx(0.4, 0.0001)
	assert_float(satiety.ratio()).is_equal_approx(0.5, 0.0001)
	assert_float(stress.ratio()).is_equal_approx(0.2, 0.0001)
	assert_float(panel.barOf("B", ColonistPanel.BAR_HP).ratio()).is_equal(1.0)


# UI-09：數值條的警示色和文字提醒用同一個門檻
func test_colonist_bars_warn_with_the_alerts() -> void:
	var screen := _open()
	if screen == null:
		return
	var panel := screen.get_node("%ColonistPanel") as ColonistPanel
	if panel.barOf("A", ColonistPanel.BAR_HP) == null:
		fail("no bars")
		return
	var colonist: Colonist = screen.session.colonists[0]
	colonist.satiety = Colonist.LOW_SATIETY_THRESHOLD
	screen.refresh()
	assert_bool(panel.barOf("A", ColonistPanel.BAR_SATIETY).isWarning).is_false()
	assert_bool(panel.barOf("A", ColonistPanel.BAR_STRESS).isWarning).is_false()

	colonist.satiety = Colonist.LOW_SATIETY_THRESHOLD - 1
	colonist.stress = Colonist.COLLAPSE_STRESS_THRESHOLD
	screen.refresh()

	assert_bool(panel.barOf("A", ColonistPanel.BAR_SATIETY).isWarning).is_true()
	assert_bool(panel.barOf("A", ColonistPanel.BAR_STRESS).isWarning).is_true()
