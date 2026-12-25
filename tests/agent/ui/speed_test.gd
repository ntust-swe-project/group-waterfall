# Agent-written UI tests (Claude Code) for the game speed: TC-UI-09
# (FR-CORE-16, SRS v1.1 draft, 施家瑋 2026-12-25). Written before the
# implementation, so they fail at first.
extends GdUnitTestSuite

const FARM := Vector2i(2, 3)


func _open() -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	assert_bool(ScreenProbe.start_quiet(screen)).is_true()
	await await_idle_frame()
	await await_idle_frame()
	screen.refresh()
	return screen


func _slider(screen: MainScreen) -> HSlider:
	return screen.get_node_or_null("%SpeedSlider") as HSlider


# 1～5 倍、每格 0.5、預設 1 倍，旁邊寫出目前的倍速
func test_speed_goes_from_1_to_5_in_halves() -> void:
	var screen := await _open()
	var slider := _slider(screen)
	assert_object(slider).is_not_null()
	if slider == null:
		return
	assert_bool(slider.is_visible_in_tree()).is_true()
	assert_float(screen.speed).is_equal(1.0)
	assert_float(slider.value).is_equal(1.0)
	assert_str(ScreenProbe.label(screen, "SpeedLabel").text).is_equal("1 倍")
	var expected := {0.0: 1.0, 1.5: 1.5, 2.0: 2.0, 2.7: 2.5, 5.0: 5.0, 9.0: 5.0}
	for wanted: float in expected:
		slider.value = wanted
		assert_float(screen.speed).is_equal(expected[wanted])
	slider.value = 2.5
	assert_str(ScreenProbe.label(screen, "SpeedLabel").text).is_equal("2.5 倍")


# 倍速只改變時間：同樣的真實時間，遊戲時間是 N 倍；走路也一起變快
func test_time_and_walks_follow_the_speed() -> void:
	var screen := await _open()
	var layer := screen.get_node("%ColonistLayer") as ColonistLayer
	if _slider(screen) == null:
		fail("no speed slider")
		return
	var clock := screen.session.clock
	screen._process(0.1)
	assert_float(clock.secondsInDay).is_equal_approx(0.1, 0.0001)
	_slider(screen).value = 2.5
	screen._process(0.1)
	assert_float(clock.secondsInDay).is_equal_approx(0.35, 0.0001)

	_slider(screen).value = 1.0
	ScreenProbe.press((screen.get_node("%StationMap") as StationMap).cellAt(FARM))
	ScreenProbe.choose(screen.get_node("%ColonistPicker") as OptionButton, 1)
	ScreenProbe.press(screen.get_node("%OperateButton") as Button)
	for i in 12:
		screen.advance(0.1)
	var normal := _walked(layer)
	_slider(screen).value = 4.0
	assert_float(normal).is_greater(0.0)
	assert_float(_walked(layer) / normal).is_equal_approx(4.0, 0.1)


# 開局速度（設定）：每一場都從它開始；遊戲中用滑桿改的只影響這一場
func test_every_run_begins_at_the_start_speed() -> void:
	const PATH := "user://test_start_speed.cfg"
	var screen := await _open()
	var settings := GameSettings.new()
	settings.startSpeed = 2.5
	settings.save(PATH)
	screen.settingsPath = PATH
	for run in 2:
		screen.startNewGame(run, GameConfig.new())
		assert_float(screen.speed).is_equal(2.5)
		assert_float(_slider(screen).value).is_equal(2.5)
		assert_str(ScreenProbe.label(screen, "SpeedLabel").text).is_equal("2.5 倍")
		screen._process(0.1)
		assert_float(screen.session.clock.secondsInDay).is_equal_approx(0.25, 0.0001)
		_slider(screen).value = 4.0
	DirAccess.remove_absolute(PATH)
	assert_float(GameSettings.fromFile(PATH).startSpeed).is_equal(1.0)


# How far A walks in 0.1 real seconds, corners included.
func _walked(layer: ColonistLayer) -> float:
	var result := 0.0
	var sprite := layer.spriteOf("A")
	for i in 20:
		var before := sprite.position + sprite.offset
		layer._process(0.005)
		result += (sprite.position + sprite.offset).distance_to(before)
	return result
