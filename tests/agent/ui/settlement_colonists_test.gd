# Agent-written UI tests (Claude Code) for the colonists and the way back to the
# title screen on the settlement screen: TC-UI-14 (UI-19, SRS v1.1 draft, 施家瑋
# 2026-12-25). Written before the implementation, so they fail at first.
extends GdUnitTestSuite

## Longer than the opening animation lasts.
const LONG_ENOUGH := 10.0


func _open() -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	assert_bool(ScreenProbe.start_quiet(screen)).is_true()
	return screen


func _settlement(screen: MainScreen) -> SettlementScreen:
	return screen.get_node("%SettlementScreen") as SettlementScreen


## The rows of the colonists, each as its texts joined with spaces.
func _rows(screen: MainScreen) -> Array[String]:
	var result: Array[String] = []
	var list := screen.get_node_or_null("%ColonistResults")
	assert_object(list).override_failure_message("no %ColonistResults").is_not_null()
	if list == null:
		return result
	for row in list.get_children():
		result.append(" ".join(ScreenProbe.texts(row)))
	return result


func _end(screen: MainScreen, state: int) -> void:
	var clock := screen.session.clock
	clock.endGame(state, FailReason.STATION_DESTROYED)
	screen.refresh()


# 每位殖民者一列：名字、狀態、HP、飽食度、壓力，和結束當下一致
func test_every_colonist_has_a_row() -> void:
	var screen := _open()
	var people := screen.session.colonists
	var names := screen.session.names
	people[0].hp = 83
	people[0].satiety = 12
	people[0].stress = 7
	people[1].stress = 50
	people[2].satiety = 0
	people[2].hp = 0
	_end(screen, GameState.LOST)

	assert_array(_rows(screen)).is_equal([
		"%s 存活 HP 83 飽食 12 壓力 7" % names[people[0].id],
		"%s 心理崩潰 HP 100 飽食 30 壓力 50" % names[people[1].id],
		"%s 死亡 HP 0 飽食 0 壓力 0" % names[people[2].id]])
	# 崩潰的人仍算存活，原本的指標不變（FR-CORE-10、FR-CORE-13）
	assert_str(ScreenProbe.label(screen, "MetricsLabel").text).contains("存活殖民者 2")


# 勝利也有；重複更新不會多出幾列；下一場是新的名字與數值
func test_rows_belong_to_the_run_that_ended() -> void:
	var screen := _open()
	screen.session.colonists[0].hp = 40
	_end(screen, GameState.WON)
	screen.refresh()
	var first := _rows(screen)
	assert_int(first.size()).is_equal(3)

	screen.startNewGame(99)
	screen.set_process(false)
	_end(screen, GameState.LOST)
	var second := _rows(screen)
	assert_int(second.size()).is_equal(3)
	for i in second.size():
		var colonist: Colonist = screen.session.colonists[i]
		assert_str(second[i]).is_equal(
			"%s 存活 HP 100 飽食 30 壓力 0" % screen.session.names[colonist.id])
	assert_array(second).is_not_equal(first)


# 開場動畫結束後完整可見，整張卡片在畫面內
func test_rows_can_be_seen_after_the_animation() -> void:
	var screen := _open()
	_end(screen, GameState.LOST)
	assert_int(_rows(screen).size()).is_equal(3)
	var list := screen.get_node_or_null("%ColonistResults") as Control
	if list == null:
		return
	assert_float(list.modulate.a).is_less(1.0)
	_settlement(screen).advance(LONG_ENOUGH)
	assert_float(list.modulate.a).is_equal(1.0)
	await await_idle_frame()
	await await_idle_frame()
	var card := (_settlement(screen).get_child(0) as Control).get_global_rect()
	assert_float(card.size.y).is_greater(100.0)
	assert_bool(Rect2(Vector2.ZERO, Vector2(1920, 1080)).encloses(card)).override_failure_message(
		"%s is not on the screen" % card).is_true()


# 「回主選單」按一次就回首頁，不詢問、不開新局；遊戲中按不到
func test_back_to_the_title_screen() -> void:
	var screen := _open()
	var calls: Array[String] = []
	screen.openTitle = func() -> void: calls.append("title")
	var button := screen.get_node_or_null("%ResultHomeButton") as Button
	assert_object(button).is_not_null()
	if button == null:
		return
	assert_str(button.text).is_equal("回主選單")
	assert_bool(ScreenProbe.press(button)).is_false()

	_end(screen, GameState.LOST)
	var ended := screen.session
	assert_bool(ScreenProbe.press(button)).is_true()
	assert_array(calls).is_equal(["title"])
	assert_object(screen.session).is_same(ended)
	assert_bool(_settlement(screen).is_visible_in_tree()).is_true()
