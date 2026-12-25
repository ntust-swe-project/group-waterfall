# Agent-written UI tests (Claude Code) for the settings in the pause menu:
# TC-UI-11 (UI-16, SRS v1.1 draft, 施家瑋 2026-12-25). Written before the
# implementation (only empty members exist), so they fail at first.
# They use a Window of their own: headless runs have no real one.
extends GdUnitTestSuite

const TEST_PATH := "user://test_display.cfg"
const FULL_HD := Vector2i(1920, 1080)
const SMALL := Vector2i(1280, 720)


func after_test() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(TEST_PATH)


func _open() -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	assert_bool(ScreenProbe.start_quiet(screen)).is_true()
	var page := screen.get_node_or_null("%SettingsPage") as SettingsPage
	assert_object(page).is_not_null()
	if page == null:
		return null
	page.window = auto_free(Window.new())
	page.window.size = FULL_HD
	page.path = TEST_PATH
	page.screenSize = func() -> Vector2i: return FULL_HD
	ScreenProbe.press(screen.get_node("%PauseButton") as Button)
	assert_bool(ScreenProbe.press(screen.get_node("%SettingsButton") as Button)).is_true()
	return screen


func _picker(screen: MainScreen, node_name: String) -> OptionButton:
	return screen.get_node("%SettingsPage").get_node("%" + node_name) as OptionButton


func _items(picker: OptionButton) -> Array[String]:
	var result: Array[String] = []
	for i in picker.item_count:
		result.append(picker.get_item_text(i))
	return result


# 視窗、全螢幕兩種模式；解析度只列螢幕放得下的；一開始顯示現在的狀態
func test_the_page_shows_modes_and_sizes() -> void:
	var screen := await _open()
	if screen == null:
		return
	assert_bool(screen.isPaused).is_true()
	assert_bool((screen.get_node("%ResumeButton") as Button).is_visible_in_tree()).is_false()
	assert_array(_items(_picker(screen, "WindowModePicker"))).is_equal(["視窗", "全螢幕"])
	assert_str(_picker(screen, "WindowModePicker").text).is_equal("視窗")
	assert_array(_items(_picker(screen, "ResolutionPicker"))).is_equal(["1280 × 720", "1600 × 900", "1920 × 1080"])
	assert_str(_picker(screen, "ResolutionPicker").text).is_equal("1920 × 1080")


# 選了馬上生效，並存檔；全螢幕用螢幕的解析度，不能另外選；切回視窗時恢復原本的大小
func test_choices_take_effect_and_are_saved() -> void:
	var screen := await _open()
	if screen == null:
		return
	var window := (screen.get_node("%SettingsPage") as SettingsPage).window
	ScreenProbe.choose(_picker(screen, "ResolutionPicker"), 0)
	assert_vector(window.size).is_equal(SMALL)
	assert_vector(GameSettings.fromFile(TEST_PATH).windowSize).is_equal(SMALL)

	ScreenProbe.choose(_picker(screen, "WindowModePicker"), 1)
	assert_int(window.mode).is_equal(Window.MODE_FULLSCREEN)
	assert_bool(GameSettings.fromFile(TEST_PATH).isFullscreen).is_true()
	assert_bool(_picker(screen, "ResolutionPicker").disabled).is_true()
	assert_str(_picker(screen, "ResolutionPicker").text).is_equal("1920 × 1080")

	ScreenProbe.choose(_picker(screen, "WindowModePicker"), 0)
	assert_int(window.mode).is_equal(Window.MODE_WINDOWED)
	assert_vector(window.size).is_equal(SMALL)
	assert_bool(_picker(screen, "ResolutionPicker").disabled).is_false()
	assert_str(_picker(screen, "ResolutionPicker").text).is_equal("1280 × 720")


# 玩家自己拉過的視窗大小不在清單裡時，照實顯示
func test_a_size_that_is_not_on_the_list_is_shown() -> void:
	var screen := await _open()
	if screen == null:
		return
	ScreenProbe.press(screen.get_node("%SettingsPage").get_node("%SettingsBackButton") as Button)
	(screen.get_node("%SettingsPage") as SettingsPage).window.size = Vector2i(1500, 843)
	ScreenProbe.press(screen.get_node("%SettingsButton") as Button)
	assert_str(_picker(screen, "ResolutionPicker").text).is_equal("1500 × 843")


# 返回按鈕和 Esc 都回到暫停選單，遊戲仍暫停
func test_back_to_the_menu() -> void:
	var screen := await _open()
	if screen == null:
		return
	assert_bool(ScreenProbe.press(screen.get_node("%SettingsPage").get_node("%SettingsBackButton") as Button)).is_true()
	assert_bool((screen.get_node("%ResumeButton") as Button).is_visible_in_tree()).is_true()
	ScreenProbe.press(screen.get_node("%SettingsButton") as Button)
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	screen.get_viewport().push_input(event)
	assert_bool((screen.get_node("%ResumeButton") as Button).is_visible_in_tree()).is_true()
	assert_bool(screen.isPaused).is_true()


# 開局速度只在首頁的設定出現
func test_the_pause_menu_has_no_start_speed() -> void:
	var screen := await _open()
	if screen == null:
		return
	assert_str("\n".join(ScreenProbe.texts(screen))).not_contains("開局速度")


# 在暫停選單改視窗時，不會蓋掉首頁存的開局速度
func test_the_window_choice_keeps_the_start_speed() -> void:
	var before := GameSettings.new()
	before.startSpeed = 3.5
	before.save(TEST_PATH)
	var screen := await _open()
	if screen == null:
		return
	ScreenProbe.choose(_picker(screen, "ResolutionPicker"), 0)
	var saved := GameSettings.fromFile(TEST_PATH)
	assert_float(saved.startSpeed).is_equal(3.5)
	assert_vector(saved.windowSize).is_equal(SMALL)


# 存檔讀得回來；沒有檔案或內容壞掉的部分用預設值，而且不改視窗
func test_the_file() -> void:
	assert_bool(GameSettings.fromFile(TEST_PATH).hasWindow).is_false()
	var settings := GameSettings.new()
	settings.hasWindow = true
	settings.isFullscreen = true
	settings.windowSize = SMALL
	settings.startSpeed = 4.5
	settings.save(TEST_PATH)
	var loaded := GameSettings.fromFile(TEST_PATH)
	assert_bool(loaded.hasWindow).is_true()
	assert_bool(loaded.isFullscreen).is_true()
	assert_vector(loaded.windowSize).is_equal(SMALL)
	assert_float(loaded.startSpeed).is_equal(4.5)
	for broken: String in ["not a settings file [", "[window]\nsize=\"big\"\nfullscreen=3\n",
			"[window]\nsize=Vector2i(0, -5)\nfullscreen=false\n[game]\nstart_speed=\"fast\"\n"]:
		_write(broken)
		loaded = GameSettings.fromFile(TEST_PATH)
		assert_bool(loaded.hasWindow).override_failure_message(broken).is_false()
		assert_float(loaded.startSpeed).is_equal(1.0)
	# 超出範圍或不是 0.5 的倍數時，取最接近的可選值
	for speed: Array in [["99", 5.0], ["-1", 1.0], ["2.7", 2.5]]:
		_write("[game]\nstart_speed=%s\n" % speed[0])
		assert_float(GameSettings.fromFile(TEST_PATH).startSpeed).is_equal(speed[1])


func _write(text: String) -> void:
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


# 大螢幕才列得出更大的解析度；再小的螢幕也至少有一個選項
func test_sizes_fit_the_screen() -> void:
	assert_array(GameSettings.sizesFor(Vector2i(2560, 1440))).contains([Vector2i(2560, 1440)])
	assert_array(GameSettings.sizesFor(FULL_HD)).not_contains([Vector2i(2560, 1440)])
	assert_array(GameSettings.sizesFor(Vector2i(1366, 768))).is_equal([SMALL])
	assert_array(GameSettings.sizesFor(Vector2i(800, 600))).is_equal([SMALL])
