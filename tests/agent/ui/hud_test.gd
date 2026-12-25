# Agent-written UI tests (Claude Code) for the main screen: TC-CORE-03,
# TC-CORE-04, TC-CRI-03, TC-CRI-14, TC-UI-02, TC-UI-03, TC-UI-04.
# Written before the screen is implemented (only the scene layout and empty
# methods exist), so they fail at first.
extends GdUnitTestSuite

const FARM := Vector2i(2, 3)
const COMM := Vector2i(5, 4)


func _open(config: GameConfig = null) -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	var started := ScreenProbe.start_quiet(screen, config)
	assert_bool(started).override_failure_message("startNewGame() made no session").is_true()
	return screen if started else null


# TC-CORE-03（FR-CORE-03、UI-01）：開局顯示第 1 天，注入 60 秒後同一個節點顯示第 2 天
func test_day_label_shows_and_updates() -> void:
	var screen := _open()
	if screen == null:
		return
	var label := ScreenProbe.label(screen, "DayLabel")
	assert_bool(label.is_visible_in_tree()).is_true()
	assert_str(label.text).is_equal("第 1 天")

	screen.advance(60.0)

	assert_str(label.text).is_equal("第 2 天")
	assert_bool(label.is_visible_in_tree()).is_true()


# TC-CORE-04（FR-CORE-04）：IF-06 的資料沒有剩餘時間；第 1 天與第 29 天第 30 秒，
# 畫面上沒有時間格式的文字
func test_no_countdown_is_shown() -> void:
	var screen := _open()
	if screen == null:
		return
	assert_array(screen.coreInfo().keys()).contains_exactly_in_any_order(
		["day", "state", "failReason", "settlement"])
	var countdown := RegEx.create_from_string(
		"\\d+\\s*[:：]\\s*\\d{2}|剩餘\\s*\\d+|\\d+(\\.\\d+)?\\s*(秒|分鐘)|倒數")

	for day: int in [1, 29]:
		screen.session.clock.day = day
		screen.session.clock.secondsInDay = 0.0
		screen.session.clock.crisisManager.currentWave = null
		screen.advance(30.0)
		var texts := ScreenProbe.texts(screen)
		assert_array(texts).contains(["第 %d 天" % day])
		for text in texts:
			assert_object(countdown.search(text)).override_failure_message(
				"day %d shows a time: %s" % [day, text]).is_null()


# TC-CRI-03（FR-CRI-03、UI-11）：觸發前 0.1 秒沒有任何危機提示或音效，觸發後提醒可見
func test_no_warning_before_crisis() -> void:
	var screen := _open()
	if screen == null:
		return
	var manager := screen.session.clock.crisisManager
	manager.currentWave = manager.scheduleWave(1)
	manager.currentWave.triggerSecond = 20.0
	var alert := ScreenProbe.label(screen, "CrisisAlert")

	screen.advance(19.9)

	assert_bool(alert.is_visible_in_tree()).is_false()
	assert_str("".join(ScreenProbe.texts(screen))).not_contains("危機")
	assert_array(screen.find_children("*", "AudioStreamPlayer", true, false)).is_empty()

	screen.advance(0.1)

	assert_bool(manager.currentWave.triggered).is_true()
	assert_bool(alert.is_visible_in_tree()).is_true()
	assert_str(alert.text).contains("危機")


# UI-11：提醒的是當前危機；隔天影響結束後不再顯示
func test_crisis_alert_goes_away_next_day() -> void:
	var screen := _open()
	if screen == null:
		return
	var manager := screen.session.clock.crisisManager
	var wave := Wave.new(1, 10.0)
	var strike := MeteorStrike.new()
	strike.severity = 20
	wave.crises.append(strike)
	manager.currentWave = wave
	var alert := ScreenProbe.label(screen, "CrisisAlert")

	screen.advance(10.0)
	assert_str(alert.text).contains("隕石")
	assert_bool(alert.visible).is_true()
	screen.advance(50.0)
	manager.currentWave = null
	screen.advance(0.1)

	assert_int(screen.session.clock.day).is_equal(2)
	assert_bool(alert.visible).is_false()


# TC-CRI-14（FR-CRI-14）：IF-06 沒有係數；主畫面、危機提醒、結算畫面都不顯示係數或調整訊息
func test_coefficient_not_shown() -> void:
	var screen := _open()
	if screen == null:
		return
	var clock := screen.session.clock
	clock.crisisManager.coefficient = 1.1
	clock.crisisManager.currentWave = clock.crisisManager.scheduleWave(1)
	clock.crisisManager.currentWave.triggerSecond = 1.0
	assert_array(screen.coreInfo().keys()).not_contains(["coefficient"])

	screen.advance(1.0)
	assert_bool(ScreenProbe.label(screen, "CrisisAlert").is_visible_in_tree()).is_true()
	var texts := ScreenProbe.texts(screen)
	clock.endGame(GameState.LOST, FailReason.CONTACT_LOST)
	screen.refresh()
	assert_bool((screen.get_node("%SettlementScreen") as Control).is_visible_in_tree()).is_true()
	texts.append_array(ScreenProbe.texts(screen))

	assert_int(texts.size()).is_greater(10)
	for text in texts:
		for word: String in ["1.1", "110%", "難度", "調整", "係數"]:
			assert_str(text).not_contains(word)


# TC-UI-02（UI-03、IF-05）：完整度、受損清單、通訊中斷
func test_integrity_and_damage_list() -> void:
	var screen := _open()
	if screen == null:
		return
	var station := screen.session.clock.station
	var integrity := ScreenProbe.label(screen, "IntegrityLabel")
	var damage := ScreenProbe.label(screen, "DamageList")
	var comm := ScreenProbe.label(screen, "CommAlert")
	assert_str(integrity.text).contains("100%")
	# 沒有設施受損時留白（施家瑋 2026-12-25）
	assert_str(damage.text).is_empty()

	station.damageFacilities({station.getFacilityAt(FARM): 30})
	screen.refresh()

	assert_str(integrity.text).contains("94%")
	assert_str(damage.text).contains("人工農田")
	assert_str(damage.text).contains("30%")
	assert_str(damage.text).not_contains("通訊設施")
	assert_bool(comm.is_visible_in_tree()).is_false()

	station.damageFacilities({station.getFacilityAt(COMM): 100})
	screen.refresh()

	assert_bool(comm.is_visible_in_tree()).is_true()
	assert_str(comm.text).contains("通訊中斷")

	# FR-STN-14：修好後從清單移除
	station.completeRepair(station.getFacilityAt(FARM))
	screen.refresh()
	assert_str(damage.text).not_contains("人工農田")


# TC-UI-03（UI-08、IF-05、AC-B-08）：F=2、R=1 → 吃完後 F=1、R=0。
# 畫面只顯示總量，預留量仍由太空站計算（施家瑋 2026-12-25）
func test_supply_display() -> void:
	var config := GameConfig.new()
	config.startSupply = 2
	var screen := _open(config)
	if screen == null:
		return
	var label := ScreenProbe.label(screen, "SupplyLabel")
	assert_str(label.text).is_equal("物資 2")
	var eater: Colonist = screen.session.colonists[0]
	eater.satiety = TaskDispatcher.EAT_SATIETY_THRESHOLD

	screen.advance(0.1)
	assert_str(label.text).is_equal("物資 2")
	assert_dict(screen.session.clock.station.getSupply()).is_equal({"total": 2, "reserved": 1, "available": 1})
	screen.advance(TaskDispatcher.EAT_DURATION_SECONDS)

	assert_str(label.text).is_equal("物資 1")


# TC-UI-04（UI-09）：低飽食度、心理崩潰、死亡各有不同的提醒
func test_status_alerts() -> void:
	var screen := _open()
	if screen == null:
		return
	var panel := screen.get_node("%ColonistPanel") as ColonistPanel
	for id: String in ["A", "B", "C"]:
		assert_str(panel.alertOf(id)).is_empty()

	screen.session.colonists[0].satiety = 4
	screen.session.colonists[1].stress = 50
	screen.session.colonists[2].hp = 0
	screen.refresh()

	assert_str(panel.alertOf("A")).is_equal("低飽食度")
	assert_str(panel.alertOf("B")).is_equal("心理崩潰")
	assert_str(panel.alertOf("C")).is_equal("死亡")
	var texts := "\n".join(ScreenProbe.texts(panel))
	for alert: String in ["低飽食度", "心理崩潰", "死亡"]:
		assert_str(texts).contains(alert)


# FR-COL-05：飽食度 5 還不算低
func test_satiety_five_has_no_alert() -> void:
	var screen := _open()
	if screen == null:
		return
	screen.session.colonists[0].satiety = 5
	screen.refresh()

	assert_bool((screen.get_node("%ColonistPanel") as ColonistPanel).buttonOf("A") != null).is_true()
	assert_str((screen.get_node("%ColonistPanel") as ColonistPanel).alertOf("A")).is_empty()
