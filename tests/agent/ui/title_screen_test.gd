# Agent-written UI tests (Claude Code) for the title screen: start and quit by
# mouse and by keyboard. The SRS has no requirement for a title screen; it only
# leads to MainScreen, which starts the run (FR-CORE-01, NFR-02).
# Written before the screen is implemented (only the nodes exist), so they fail
# at first.
extends GdUnitTestSuite

const SCENE := "res://src/ui/title_screen.tscn"

var _opened := 0
var _quit := 0


func _open() -> TitleScreen:
	_opened = 0
	_quit = 0
	var screen := scene_runner(SCENE).scene() as TitleScreen
	screen.openGame = func() -> void: _opened += 1
	screen.quitGame = func() -> void: _quit += 1
	await await_idle_frame()
	return screen


func _button(screen: TitleScreen, node_name: String) -> Button:
	return screen.get_node("%" + node_name) as Button


## Presses and releases [param key] the way the window hands it to the screen.
func _type(screen: TitleScreen, key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		screen.get_viewport().push_input(event)


# 遊戲從封面開始；封面後面接的是主畫面
func test_the_game_opens_with_the_title() -> void:
	assert_str(ProjectSettings.get_setting("application/run/main_scene")).is_equal(SCENE)
	var next: Node = auto_free((load(TitleScreen.GAME_SCENE) as PackedScene).instantiate())
	assert_bool(next is MainScreen).is_true()


# 封面有名稱、目標（VISION §7：撐過第 30 天）、開始和離開
func test_title_shows_name_goal_and_choices() -> void:
	var screen := await _open()
	assert_str((screen.get_node("%TitleLabel") as Label).text).is_equal("孤星前哨")
	assert_str("\n".join(ScreenProbe.texts(screen))).not_contains("CRISIS")
	assert_str((screen.get_node("%GoalLabel") as Label).text).contains(
		"%d 天" % GameConfig.new().lastDay)
	var texts := "\n".join(ScreenProbe.texts(screen))
	for part: String in ["開始遊戲", "設定", "離開"]:
		assert_str(texts).contains(part)
	# 不放玩法說明和按鍵提示（施家瑋 2026-12-25 決定）
	for part: String in ["安排工作", "Enter", "Esc", "↑"]:
		assert_str(texts).not_contains(part)
	# FR-CRI-14：沒有難度可選，也不提難度
	assert_str(texts).not_contains("難度")


func test_buttons_start_and_quit() -> void:
	var screen := await _open()
	assert_bool(ScreenProbe.press(_button(screen, "StartButton"))).is_true()
	assert_array([_opened, _quit]).is_equal([1, 0])
	assert_bool(ScreenProbe.press(_button(screen, "QuitButton"))).is_true()
	assert_array([_opened, _quit]).is_equal([1, 1])


# 一打開就選好「開始遊戲」，按 Enter 就能開始
func test_enter_starts_the_game() -> void:
	var screen := await _open()
	assert_bool(_button(screen, "StartButton").has_focus()).is_true()
	_type(screen, KEY_ENTER)
	assert_array([_opened, _quit]).is_equal([1, 0])


# 上下鍵換選項，Enter 執行選到的那一個
func test_arrow_keys_choose() -> void:
	var screen := await _open()
	_type(screen, KEY_DOWN)
	_type(screen, KEY_DOWN)
	assert_bool(_button(screen, "QuitButton").has_focus()).is_true()
	for i in 2:
		_type(screen, KEY_UP)
	assert_bool(_button(screen, "StartButton").has_focus()).is_true()
	for i in 2:
		_type(screen, KEY_DOWN)
	_type(screen, KEY_ENTER)
	assert_array([_opened, _quit]).is_equal([0, 1])


func test_escape_quits() -> void:
	var screen := await _open()
	_type(screen, KEY_ESCAPE)
	assert_array([_opened, _quit]).is_equal([0, 1])


# 滑鼠移到選項上時，選取跟著過去，不會同時有兩個選項亮著
func test_mouse_and_keyboard_share_one_choice() -> void:
	var screen := await _open()
	_button(screen, "QuitButton").mouse_entered.emit()
	assert_bool(_button(screen, "QuitButton").has_focus()).is_true()
	assert_bool(_button(screen, "StartButton").has_focus()).is_false()


# NFR-06：選單完整放得進 1920×1080
func test_menu_fits_the_screen() -> void:
	var screen := await _open()
	await await_idle_frame()
	var menu := (screen.get_node("%Menu") as Control).get_global_rect()
	assert_float(menu.size.x).is_greater(200.0)
	assert_bool(Rect2(0, 0, 1920, 1080).encloses(menu)).is_true()


# 施家瑋 2026-12-25：首頁也有設定，比暫停選單多一個開局速度；選了就存檔
func test_settings_on_the_title_screen() -> void:
	const PATH := "user://test_title_settings.cfg"
	var screen := await _open()
	var page := screen.get_node_or_null("%SettingsPage") as SettingsPage
	assert_object(page).is_not_null()
	if page == null:
		return
	page.window = auto_free(Window.new())
	page.window.size = Vector2i(1920, 1080)
	page.path = PATH
	page.screenSize = func() -> Vector2i: return Vector2i(1920, 1080)
	assert_bool(page.is_visible_in_tree()).is_false()
	assert_bool(ScreenProbe.press(_button(screen, "SettingsButton"))).is_true()
	await await_idle_frame()
	assert_bool(page.is_visible_in_tree()).is_true()
	assert_bool(_button(screen, "StartButton").is_visible_in_tree()).is_false()
	var menu := (screen.get_node("%Menu") as Control).get_global_rect()
	assert_bool(Rect2(0, 0, 1920, 1080).encloses(menu)).is_true()
	var texts := "\n".join(ScreenProbe.texts(screen))
	for part: String in ["視窗模式", "解析度", "開局速度"]:
		assert_str(texts).contains(part)

	var picker := page.get_node("%StartSpeedPicker") as OptionButton
	var items: Array[String] = []
	for i in picker.item_count:
		items.append(picker.get_item_text(i))
	assert_array(items).is_equal(
		["1 倍", "1.5 倍", "2 倍", "2.5 倍", "3 倍", "3.5 倍", "4 倍", "4.5 倍", "5 倍"])
	assert_str(picker.text).is_equal("1 倍")
	ScreenProbe.choose(picker, 3)
	var saved := GameSettings.fromFile(PATH)
	assert_float(saved.startSpeed).is_equal(2.5)
	# 只選速度時不記視窗，下次開啟不會動到視窗
	assert_bool(saved.hasWindow).is_false()

	# Esc 先回到選單，不會直接離開遊戲；再打開時顯示存過的速度
	_type(screen, KEY_ESCAPE)
	assert_array([_opened, _quit]).is_equal([0, 0])
	assert_bool(_button(screen, "StartButton").is_visible_in_tree()).is_true()
	ScreenProbe.press(_button(screen, "SettingsButton"))
	assert_str(picker.text).is_equal("2.5 倍")
	DirAccess.remove_absolute(PATH)
