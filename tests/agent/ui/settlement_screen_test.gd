# Agent-written UI tests (Claude Code) for the settlement screen: TC-CORE-10,
# TC-CORE-11 step 2, TC-CORE-13.
# Written before the screen is implemented, so they fail at first.
extends GdUnitTestSuite


func _open() -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	var started := ScreenProbe.start_quiet(screen)
	assert_bool(started).override_failure_message("startNewGame() made no session").is_true()
	return screen if started else null


## Loses the run on day 12: 4 more farms at 100% damage take 80 points of
## integrity, down to 20.
func _lose_on_day_12(screen: MainScreen) -> void:
	var clock := screen.session.clock
	clock.day = 12
	for x in 4:
		var farm := clock.station.placeBuilt(
			FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM), Vector2i(x * 2, 7))
		farm.takeDamage(100)
	screen.advance(0.1)


func _settlement(screen: MainScreen) -> Control:
	return screen.get_node("%SettlementScreen") as Control


# TC-CORE-10（FR-CORE-11、FR-CORE-12、UI-07）
func test_settlement_shows_result_and_day() -> void:
	var screen := _open()
	if screen == null:
		return
	assert_bool(_settlement(screen).is_visible_in_tree()).is_false()

	# 步驟 1：第 12 天完整度失敗
	_lose_on_day_12(screen)
	var texts := "\n".join(ScreenProbe.texts(screen))
	assert_bool(_settlement(screen).is_visible_in_tree()).is_true()
	assert_bool((screen.get_node("%Game") as Control).is_visible_in_tree()).is_false()
	for part: String in ["失敗", "第 12 天", "太空站毀損"]:
		assert_str(texts).contains(part)
	assert_str(texts).not_contains("勝利")

	# 步驟 2：重新開局，撐過第 30 天
	assert_bool(ScreenProbe.start_quiet(screen)).is_true()
	assert_bool(_settlement(screen).is_visible_in_tree()).is_false()
	screen.session.clock.day = 30
	screen.advance(60.0)
	texts = "\n".join(ScreenProbe.texts(screen))
	for part: String in ["勝利", "第 30 天"]:
		assert_str(texts).contains(part)
	for part: String in ["失敗", "太空站毀損", "失去聯繫", "全員死亡"]:
		assert_str(texts).not_contains(part)


# FR-CORE-12：另外兩種失敗條件也要看得出是哪一條
func test_other_fail_reasons() -> void:
	var screen := _open()
	if screen == null:
		return
	for reason: Array in [[FailReason.CONTACT_LOST, "失去聯繫"], [FailReason.ALL_COLONISTS_DEAD, "全員死亡"]]:
		ScreenProbe.start_quiet(screen)
		screen.session.clock.endGame(GameState.LOST, reason[0])
		screen.refresh()
		assert_str("\n".join(ScreenProbe.texts(screen))).contains(reason[1])


# TC-CORE-11 步驟 2（FR-CORE-13、FR-CORE-14）：畫面上的指標與總分和 Settlement 一致
func test_settlement_metrics_on_screen() -> void:
	var screen := _open()
	if screen == null:
		return
	_lose_on_day_12(screen)
	var settlement := screen.session.clock.settlement
	assert_int(settlement.builtCount).is_equal(6)

	assert_str(ScreenProbe.label(screen, "MetricsLabel").text).is_equal(
		"太空站規模 6\n自動化設施 4\n完整度 20%\n存活殖民者 3")
	assert_str(ScreenProbe.label(screen, "ScoreLabel").text).is_equal(
		"總分 %d" % settlement.computeScore())


# TC-CORE-13（FR-CORE-15）：按一次就開新局，上一場沒有殘留
func test_restart_from_settlement() -> void:
	var screen := _open()
	if screen == null:
		return
	var cell := (screen.get_node("%StationMap") as StationMap).cellAt(Vector2i(0, 0))
	cell.button_pressed = true
	ScreenProbe.press(cell)
	screen.session.colonists[0].hp = 50
	_lose_on_day_12(screen)

	assert_bool(ScreenProbe.press(screen.get_node("%RestartButton") as Button)).is_true()

	var clock := screen.session.clock
	assert_bool(_settlement(screen).is_visible_in_tree()).is_false()
	assert_str(ScreenProbe.label(screen, "DayLabel").text).is_equal("第 1 天")
	assert_int(clock.day).is_equal(1)
	assert_int(clock.station.getSupply()["total"]).is_equal(10)
	assert_int(clock.station.getSupply()["reserved"]).is_equal(0)
	assert_float(clock.station.integrity).is_equal(100.0)
	assert_int(clock.station.getBuiltFacilities().size()).is_equal(2)
	assert_int(screen.session.colonists.size()).is_equal(3)
	for colonist: Colonist in screen.session.colonists:
		assert_int(colonist.hp).is_equal(100)
		assert_int(colonist.satiety).is_equal(30)
		assert_int(colonist.stress).is_equal(0)
		assert_bool(colonist.isAlive).is_true()
	assert_array(screen.session.dispatcher.getTasks()).is_empty()
	assert_bool(cell.button_pressed).is_false()
	assert_bool((screen.get_node("%CommandPanel") as CommandPanel).target == CommandPanel.NO_TARGET).is_true()
	assert_str((screen.get_node("%StationMap") as StationMap).cellAt(Vector2i(0, 7)).text).is_empty()
