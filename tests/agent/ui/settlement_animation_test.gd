# Agent-written UI tests (Claude Code) for the settlement animation: whatever
# moves, the numbers are right during and after it (FR-CORE-12～14).
# Written before the animation is implemented (only empty methods exist), so
# they fail at first.
extends GdUnitTestSuite

## Longer than the animation lasts.
const LONG_ENOUGH := 10.0


func _open(config: GameConfig = null) -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	var started := ScreenProbe.start_quiet(screen, config)
	assert_bool(started).override_failure_message("startNewGame() made no session").is_true()
	return screen if started else null


func _settlement(screen: MainScreen) -> SettlementScreen:
	return screen.get_node("%SettlementScreen") as SettlementScreen


## Loses on day 12 with integrity 20 and 6 facilities.
func _lose(screen: MainScreen) -> void:
	var clock := screen.session.clock
	clock.day = 12
	for x in 4:
		clock.station.placeBuilt(
			FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM), Vector2i(x * 2, 7)).takeDamage(100)
	screen.advance(0.1)


## How much of [param label] can be seen: 1 is all of it.
func _seen(label: Label) -> float:
	return label.modulate.a * label.self_modulate.a * label.visible_ratio


# 動畫中總分只會往上數、不超過正確的總分；結束後所有數字正確且完整可見
func test_numbers_are_right_after_the_animation() -> void:
	var screen := _open()
	if screen == null:
		return
	_lose(screen)
	var settlement := _settlement(screen)
	var score := screen.session.clock.settlement.computeScore()
	assert_int(score).is_greater(100)
	assert_bool(settlement.isAnimating()).is_true()
	assert_int(settlement.shownScore()).is_equal(0)

	var last := 0
	var steps := 0
	while settlement.isAnimating() and steps < 1000:
		settlement.advance(0.02)
		steps += 1
		assert_int(settlement.shownScore()).is_between(last, score)
		last = settlement.shownScore()

	assert_bool(settlement.isAnimating()).is_false()
	assert_int(settlement.shownScore()).is_equal(score)
	assert_str(ScreenProbe.label(screen, "ResultLabel").text).is_equal("失敗　第 12 天")
	assert_str(ScreenProbe.label(screen, "MetricsLabel").text).is_equal(
		"太空站規模 6\n自動化設施 4\n完整度 20%\n存活殖民者 3")
	assert_str(ScreenProbe.label(screen, "ScoreLabel").text).is_equal("總分 %d" % score)
	for node_name: String in ["ResultLabel", "ReasonLabel", "MetricsLabel", "ScoreLabel"]:
		assert_bool(ScreenProbe.label(screen, node_name).is_visible_in_tree()).is_true()
		assert_float(_seen(ScreenProbe.label(screen, node_name))).is_equal(1.0)
	# 結束後只有一個總分
	var scores := Array(ScreenProbe.texts(screen)).filter(
		func(text: String) -> bool: return text.begins_with("總分"))
	assert_array(scores).contains_exactly(["總分 %d" % score])


# 再次更新畫面不會重播動畫
func test_refresh_does_not_restart_the_animation() -> void:
	var screen := _open()
	if screen == null:
		return
	_lose(screen)
	assert_bool(_settlement(screen).isAnimating()).is_true()
	_settlement(screen).advance(LONG_ENOUGH)

	screen.refresh()

	assert_bool(_settlement(screen).isAnimating()).is_false()
	assert_int(_settlement(screen).shownScore()).is_equal(
		screen.session.clock.settlement.computeScore())


# FR-CORE-15：動畫播到一半就能再玩一場；下一場的結算重新播放，數字是新的
func test_restart_during_the_animation() -> void:
	var screen := _open()
	if screen == null:
		return
	_lose(screen)
	_settlement(screen).advance(0.3)
	assert_bool(_settlement(screen).isAnimating()).is_true()
	assert_bool(ScreenProbe.press(screen.get_node("%RestartButton") as Button)).is_true()
	assert_bool(_settlement(screen).is_visible_in_tree()).is_false()

	ScreenProbe.start_quiet(screen)
	screen.session.clock.day = 30
	screen.advance(60.0)
	var score := screen.session.clock.settlement.computeScore()

	assert_bool(_settlement(screen).isAnimating()).is_true()
	assert_int(_settlement(screen).shownScore()).is_equal(0)
	_settlement(screen).advance(LONG_ENOUGH)
	assert_int(_settlement(screen).shownScore()).is_equal(score)
	assert_str(ScreenProbe.label(screen, "ResultLabel").text).is_equal("勝利　第 30 天")
	assert_str(ScreenProbe.label(screen, "ScoreLabel").text).is_equal("總分 %d" % score)
