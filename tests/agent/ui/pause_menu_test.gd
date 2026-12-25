# Agent-written UI tests (Claude Code) for the pause menu: TC-UI-10 (UI-15,
# SRS v1.1 draft, 施家瑋 2026-12-25). Written before the implementation, so
# they fail at first.
extends GdUnitTestSuite

const MENU_BUTTONS := ["ResumeButton", "HomeButton", "SettingsButton", "AgainButton", "QuitButton"]


func _open() -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	assert_bool(ScreenProbe.start_quiet(screen)).is_true()
	await await_idle_frame()
	await await_idle_frame()
	screen.refresh()
	return screen


func _button(screen: MainScreen, node_name: String) -> Button:
	return screen.get_node_or_null("%" + node_name) as Button


func _press(screen: MainScreen, node_name: String) -> bool:
	return ScreenProbe.press(_button(screen, node_name))


func _pressEscape(screen: MainScreen) -> void:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	screen.get_viewport().push_input(event)


# 暫停按鈕在右上角；選單的五個按鈕都只有圖案，名稱在滑鼠停留時顯示
func test_the_menu_has_pictures_only() -> void:
	var screen := await _open()
	for node_name: String in MENU_BUTTONS:
		assert_bool(_press(screen, node_name)).is_false()
	var pause := _button(screen, "PauseButton")
	assert_object(pause).is_not_null()
	if pause == null:
		return
	assert_str(pause.text).is_empty()
	var rect := pause.get_global_rect()
	assert_float(rect.end.x).is_equal_approx((screen.get_node("%TaskCard") as Control).get_global_rect().end.x, 0.5)
	assert_float(rect.end.y).is_less((screen.get_node("%CommandCard") as Control).get_global_rect().position.y)

	assert_bool(_press(screen, "PauseButton")).is_true()
	await await_idle_frame()
	var names := {}
	for node_name: String in MENU_BUTTONS:
		var button := _button(screen, node_name)
		assert_bool(button.is_visible_in_tree()).is_true()
		names[button.tooltip_text] = true
	# 由左到右，設定在正中間
	for i in range(1, MENU_BUTTONS.size()):
		assert_float(_button(screen, MENU_BUTTONS[i]).global_position.x).is_greater(
			_button(screen, MENU_BUTTONS[i - 1]).global_position.x)
	assert_array(names.keys()).is_equal(["繼續", "回主選單", "設定", "重來一局", "退出遊戲"])
	assert_array(Array(ScreenProbe.texts(screen)).filter(
		func(text: String) -> bool: return text != "")).is_empty()


# 暫停時時間停住；看不到遊戲畫面，也不能下令（訪談 F-5）；繼續後從原處開始
func test_pause_stops_the_run_and_hides_it() -> void:
	var screen := await _open()
	var layer := screen.get_node("%ColonistLayer") as ColonistLayer
	var clock := screen.session.clock
	screen._process(0.5)
	_press(screen, "PauseButton")
	assert_bool(screen.isPaused).is_true()
	assert_bool((screen.get_node("%Game") as Control).is_visible_in_tree()).is_false()
	assert_bool(layer.can_process()).is_false()
	screen._process(3.0)
	screen.refresh()
	assert_float(clock.secondsInDay).is_equal_approx(0.5, 0.0001)
	assert_bool((screen.get_node("%Game") as Control).is_visible_in_tree()).is_false()

	assert_bool(_press(screen, "ResumeButton")).is_true()
	assert_bool(screen.isPaused).is_false()
	assert_bool((screen.get_node("%Game") as Control).is_visible_in_tree()).is_true()
	assert_bool(layer.can_process()).is_true()
	assert_object(screen.session.clock).is_same(clock)
	screen._process(0.5)
	assert_float(clock.secondsInDay).is_equal_approx(1.0, 0.0001)


# 重來一局：新的一場從第 1 天開始，不停在暫停
func test_again_starts_a_new_run() -> void:
	var screen := await _open()
	var before := screen.session
	screen.session.clock.day = 7
	_press(screen, "PauseButton")
	assert_bool(_press(screen, "AgainButton")).is_true()
	assert_object(screen.session).is_same(before)
	assert_bool(_press(screen, "ConfirmButton")).is_true()
	assert_object(screen.session).is_not_same(before)
	assert_int(screen.session.clock.day).is_equal(1)
	assert_bool(screen.isPaused).is_false()
	assert_bool((screen.get_node("%Game") as Control).is_visible_in_tree()).is_true()


# 回主選單和退出遊戲各做一次自己的事
func test_home_and_quit() -> void:
	var screen := await _open()
	var calls: Array[String] = []
	screen.openTitle = func() -> void: calls.append("title")
	screen.quitGame = func() -> void: calls.append("quit")
	_press(screen, "PauseButton")
	assert_bool(_press(screen, "HomeButton")).is_true()
	assert_array(calls).is_empty()
	assert_bool(_press(screen, "ConfirmButton")).is_true()
	assert_array(calls).is_equal(["title"])

	screen.startNewGame(1, GameConfig.new())
	_press(screen, "PauseButton")
	assert_bool(_press(screen, "QuitButton")).is_true()
	assert_array(calls).is_equal(["title"])
	assert_bool(_press(screen, "ConfirmButton")).is_true()
	assert_array(calls).is_equal(["title", "quit"])


# 施家瑋 2026-12-25：除了繼續，另外三個先問一次；取消或 Esc 回到選單，什麼都不做
func test_the_other_buttons_ask_first() -> void:
	var screen := await _open()
	var calls: Array[String] = []
	screen.openTitle = func() -> void: calls.append("title")
	screen.quitGame = func() -> void: calls.append("quit")
	var before := screen.session
	var questions := {
		"HomeButton": "確定是否回主選單？",
		"AgainButton": "確定是否重來一局？",
		"QuitButton": "確定是否退出遊戲？",
	}
	_press(screen, "PauseButton")
	for node_name: String in questions:
		for useEscape: bool in [false, true]:
			assert_bool(_press(screen, node_name)).is_true()
			assert_array(Array(ScreenProbe.texts(screen)).filter(
				func(text: String) -> bool: return text != "")).is_equal([questions[node_name]])
			# 選單的按鈕這時不能按；預設選在取消，按 Enter 不會誤觸
			assert_bool(_press(screen, "ResumeButton")).is_false()
			var cancel := _button(screen, "CancelLeaveButton")
			assert_object(cancel).is_not_null()
			if cancel == null:
				return
			assert_bool(cancel.has_focus()).is_true()
			if useEscape:
				_pressEscape(screen)
			else:
				assert_bool(_press(screen, "CancelLeaveButton")).is_true()
			assert_bool(screen.isPaused).is_true()
			assert_bool(_button(screen, node_name).is_visible_in_tree()).is_true()
			assert_bool(_press(screen, "ConfirmButton")).is_false()
	assert_array(calls).is_empty()
	assert_object(screen.session).is_same(before)

	# 確認到一半沒有離開，下次開選單時從選單開始
	_press(screen, "ResumeButton")
	_press(screen, "PauseButton")
	assert_bool(_button(screen, "ResumeButton").is_visible_in_tree()).is_true()


# Esc 開關選單；結算畫面沒有暫停
func test_escape_opens_and_closes_the_menu() -> void:
	var screen := await _open()
	_pressEscape(screen)
	assert_bool(screen.isPaused).is_true()
	_pressEscape(screen)
	assert_bool(screen.isPaused).is_false()

	screen.session.clock.endGame(GameState.WON)
	screen.refresh()
	_pressEscape(screen)
	assert_bool(screen.isPaused).is_false()
	assert_bool((screen.get_node("%SettlementScreen") as Control).visible).is_true()


# 連點兩下不會直接確認：「確定」不在剛才點的按鈕的位置
func test_a_double_click_does_not_confirm() -> void:
	var screen := await _open()
	for node_name: String in ["HomeButton", "AgainButton", "QuitButton"]:
		_press(screen, "PauseButton")
		await await_idle_frame()
		var clicked := _button(screen, node_name).get_global_rect()
		_press(screen, node_name)
		await await_idle_frame()
		await await_idle_frame()
		var confirm := _button(screen, "ConfirmButton").get_global_rect()
		assert_float(confirm.size.x).is_greater(100.0)
		assert_bool(confirm.intersects(clicked)).override_failure_message(node_name).is_false()
		_press(screen, "CancelLeaveButton")
		_press(screen, "ResumeButton")
