# Agent-written UI tests (Claude Code) for the names of the colonists and the
# text of the manual farm: TC-UI-07 (UI-13). Written before the implementation.
extends GdUnitTestSuite

const FARM := Vector2i(2, 3)


func _open() -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	var started := ScreenProbe.start_quiet(screen)
	assert_bool(started).override_failure_message("startNewGame() made no session").is_true()
	return screen if started else null


# TC-UI-07（UI-13）：按鈕、執行者選單、工作清單、危機提醒都用名字；
# 地圖上的人不寫字母，靠和按鈕上人像相同的顏色分辨（施家瑋 2026-12-25）
func test_names_are_shown_everywhere() -> void:
	var screen := _open()
	if screen == null:
		return
	var names := screen.session.names
	assert_int(names.size()).is_equal(3)
	if names.size() != 3:
		return
	var picker := screen.get_node("%ColonistPicker") as OptionButton
	var layer := screen.get_node("%ColonistLayer") as ColonistLayer
	var panel := screen.get_node("%ColonistPanel") as ColonistPanel
	var colors := {}
	var index := 1
	for id: String in ["A", "B", "C"]:
		assert_str(panel.buttonOf(id).text).is_equal(names[id])
		assert_str(picker.get_item_text(index)).is_equal(names[id])
		assert_bool("letter" in layer.spriteOf(id)).is_false()
		assert_object(panel.portraitOf(id)).is_not_null()
		if panel.portraitOf(id) != null:
			assert_bool(panel.portraitOf(id).suitColor == layer.spriteOf(id).suitColor).is_true()
		colors[layer.spriteOf(id).suitColor] = true
		index += 1
	assert_int(colors.size()).is_equal(3)

	# 指定 B 操作農田，再讓危機打中一個人
	ScreenProbe.press((screen.get_node("%StationMap") as StationMap).cellAt(FARM))
	ScreenProbe.choose(picker, 2)
	assert_bool(ScreenProbe.press(screen.get_node("%OperateButton") as Button)).is_true()
	var crisis := ColonistDeterioration.new()
	crisis.level = 3
	var wave := Wave.new(1, 3.0)
	wave.crises.append(crisis)
	screen.session.clock.crisisManager.currentWave = wave
	for i in 40:
		screen.advance(0.1)
	var items := screen.get_node("%TaskItems") as ItemList
	assert_int(items.item_count).is_equal(1)
	assert_str(items.get_item_text(0)).contains(names["B"])
	assert_object(crisis.target).is_not_null()
	assert_str(ScreenProbe.label(screen, "CrisisAlert").text).contains(names[crisis.target.id])

	for text in ScreenProbe.texts(screen):
		for old: String in ["殖民者 A", "殖民者 B", "殖民者 C"]:
			assert_str(text).not_contains(old)


# 施家瑋 2026-12-25：人工農田底下不寫操作者；沒有人操作時仍然提醒
func test_manual_farm_does_not_name_its_operator() -> void:
	var screen := _open()
	if screen == null:
		return
	var cell := (screen.get_node("%StationMap") as StationMap).cellAt(FARM)
	assert_str(cell.text).is_equal("人工農田\n無人操作")
	var farm := screen.session.clock.station.getFacilityAt(FARM)
	assert_bool(screen.session.clock.station.assignOperator(farm, screen.session.colonists[1])).is_true()
	screen.refresh()
	assert_str(cell.text).is_equal("人工農田")
