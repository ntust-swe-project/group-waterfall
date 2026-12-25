# Agent-written UI tests (Claude, claude.ai) for when the music changes and for
# the volume in the settings: UI-18 (SRS v1.1 draft, 張晏碩 2026-12-25).
# Written before the implementation, so they fail at first, except
# test_siren_at_the_crisis, which was added after it (PR #48 review).
extends GdUnitTestSuite

const TITLE_SCENE := "res://src/ui/title_screen.tscn"
const TEST_PATH := "user://test_audio_page.cfg"


func after_test() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(TEST_PATH)
	AudioServer.set_bus_mute(0, false)
	AudioServer.set_bus_volume_db(0, 0.0)


func _open() -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	assert_bool(ScreenProbe.start_quiet(screen)).is_true()
	await await_idle_frame()
	screen.refresh()
	return screen


# 首頁播首頁音樂
func test_title_music() -> void:
	scene_runner(TITLE_SCENE)
	await await_idle_frame()
	assert_str(GameAudio.currentMusic).is_equal(GameAudioPlayer.TITLE)


# 開局播遊戲音樂，失敗時換失敗音樂
func test_game_then_lose() -> void:
	var screen := await _open()
	assert_str(GameAudio.currentMusic).is_equal(GameAudioPlayer.GAME)
	screen.session.clock.endGame(GameState.LOST, FailReason.CONTACT_LOST)
	screen.refresh()
	assert_str(GameAudio.currentMusic).is_equal(GameAudioPlayer.LOSE)


# 勝利時換勝利音樂；再來一局又回到遊戲音樂
func test_win_then_again() -> void:
	var screen := await _open()
	screen.session.clock.endGame(GameState.WON)
	screen.refresh()
	assert_str(GameAudio.currentMusic).is_equal(GameAudioPlayer.WIN)
	ScreenProbe.start_quiet(screen)
	assert_str(GameAudio.currentMusic).is_equal(GameAudioPlayer.GAME)


# 設定頁的音量：顯示存檔的值，拉動後立即生效並存檔，0 是靜音
func test_volume_slider() -> void:
	var saved := GameSettings.new()
	saved.volume = 0.6
	saved.save(TEST_PATH)
	var screen := await _open()
	var page := screen.get_node("%SettingsPage") as SettingsPage
	page.window = auto_free(Window.new())
	page.window.size = Vector2i(1920, 1080)
	page.path = TEST_PATH
	page.screenSize = func() -> Vector2i: return Vector2i(1920, 1080)
	ScreenProbe.press(screen.get_node("%PauseButton") as Button)
	assert_bool(ScreenProbe.press(screen.get_node("%SettingsButton") as Button)).is_true()
	var slider := page.get_node("%VolumeSlider") as HSlider
	assert_float(slider.value).is_equal_approx(0.6, 0.001)
	# The value is written beside the slider, as UI-18 counts it (PR #48 review).
	var shown := page.get_node_or_null("%VolumeValue") as Label
	assert_object(shown).is_not_null()
	if shown == null:
		return
	assert_str(shown.text).is_equal("60%")

	slider.value = 0.3
	assert_str(shown.text).is_equal("30%")
	assert_float(GameSettings.fromFile(TEST_PATH).volume).is_equal_approx(0.3, 0.001)
	assert_float(AudioServer.get_bus_volume_db(0)).is_equal_approx(linear_to_db(0.3), 0.01)
	slider.value = 0.0
	assert_str(shown.text).is_equal("0%")
	assert_bool(AudioServer.is_bus_mute(0)).is_true()
	assert_float(GameSettings.fromFile(TEST_PATH).volume).is_equal(0.0)


# 危機發生的那一刻響一次警報，之前不會響（day 1 沒有危機，day 2 才有）
func test_siren_at_the_crisis() -> void:
	var screen := await _open()
	var start: int = GameAudio.played.get(GameAudioPlayer.SIREN, 0)
	var history := screen.session.clock.crisisManager.history
	for i in 150:
		screen.advance(1.0)
		var sirens: int = GameAudio.played.get(GameAudioPlayer.SIREN, 0) - start
		assert_int(sirens).override_failure_message(
			"%d sirens after %d waves at second %d" % [sirens, history.size(), i + 1]).is_equal(history.size())
		if not history.is_empty():
			break
	assert_bool(history.is_empty()).override_failure_message("no crisis came").is_false()
