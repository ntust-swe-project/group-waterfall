# Agent-written UI tests (Claude Code) for the colonist details: TC-UI-01.
# Written before the screen is implemented, so they fail at first.
extends GdUnitTestSuite


# TC-UI-01（UI-02、UI-04、UI-05、IF-04）
func test_colonist_panel() -> void:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	assert_bool(ScreenProbe.start_quiet(screen)).is_true()
	if screen.session == null:
		return
	var panel := screen.get_node("%ColonistPanel") as ColonistPanel
	var detail := screen.get_node("%ColonistDetail") as Control
	assert_bool(detail.is_visible_in_tree()).is_false()

	# 步驟 1：選擇 A
	assert_bool(ScreenProbe.press(panel.buttonOf("A"))).is_true()
	assert_bool(detail.is_visible_in_tree()).is_true()
	assert_bool(panel.buttonOf("A").button_pressed).is_true()
	assert_bool(panel.buttonOf("B").button_pressed).is_false()

	# 步驟 2：數值；生理、心理分開
	assert_str(ScreenProbe.label(screen, "BodyLabel").text).is_equal("生理：HP 100、飽食度 30")
	assert_str(ScreenProbe.label(screen, "MindLabel").text).is_equal("心理：壓力 0")
	assert_str(ScreenProbe.label(screen, "SkillLabel").text).is_equal(
		"專長：建造 2、維修 1、生產 0　環境耐受性 0")

	# 步驟 3：沒有目前工作與優先度
	for text in ScreenProbe.texts(detail):
		assert_str(text).not_contains("工作")
		assert_str(text).not_contains("優先度")

	# 步驟 4：數值改變後更新
	screen.session.colonists[0].hp -= 10
	screen.session.colonists[0].stress += 5
	screen.refresh()
	assert_str(ScreenProbe.label(screen, "BodyLabel").text).contains("HP 90")
	assert_str(ScreenProbe.label(screen, "MindLabel").text).contains("壓力 5")

	# 換選 C，再按一次 C 會關閉
	ScreenProbe.press(panel.buttonOf("C"))
	assert_str(ScreenProbe.label(screen, "SkillLabel").text).contains("生產 2")
	ScreenProbe.press(panel.buttonOf("C"))
	assert_bool(detail.is_visible_in_tree()).is_false()
