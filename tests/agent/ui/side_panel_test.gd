# Agent-written UI tests (Claude Code) for the side panel: one card with its own
# picture for each kind of information (施家瑋, 2026-12-25). Not an STS test
# case. Written before the cards exist, so they fail at first.
extends GdUnitTestSuite

const CARDS: Array[String] = ["CommandCard", "CrewCard", "DamageCard", "TaskCard"]
const EMPTY := Vector2i(0, 0)


func _open() -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	var started := ScreenProbe.start_quiet(screen)
	assert_bool(started).override_failure_message("startNewGame() made no session").is_true()
	return screen if started else null


# 四張卡片都看得到、由上到下不重疊，各有不同的圖示，裡面是對應的內容
func test_each_kind_has_its_own_card() -> void:
	var screen := _open()
	if screen == null:
		return
	await await_idle_frame()
	await await_idle_frame()
	var contents := ["CommandPanel", "ColonistPanel", "DamageList", "TaskList"]
	var kinds := {}
	var bottom := 0.0
	for i in CARDS.size():
		var card := screen.get_node_or_null("%" + CARDS[i]) as PanelContainer
		assert_object(card).override_failure_message("no " + CARDS[i]).is_not_null()
		if card == null:
			return
		assert_bool(card.is_visible_in_tree()).is_true()
		var rect := card.get_global_rect()
		assert_float(rect.position.y).is_greater(bottom)
		bottom = rect.end.y
		assert_bool(card.is_ancestor_of(screen.get_node("%" + contents[i]))).is_true()
		var icons := card.find_children("*", "SectionIcon", true, false)
		assert_int(icons.size()).is_equal(1)
		if icons.size() == 1:
			kinds[icons[0].get("kind")] = true
	assert_int(kinds.size()).is_equal(4)
	assert_float(bottom).is_less_equal(1080.0)


# 每個建造按鈕都有那種設施的圖案；不能蓋的時候圖案變淡
func test_build_buttons_show_the_facility() -> void:
	var screen := _open()
	if screen == null:
		return
	var commands := screen.get_node("%CommandPanel") as CommandPanel
	for spec in FacilityCatalog.all():
		var icons := commands.buildButton(spec.name).find_children("*", "FacilityIcon", true, false)
		assert_int(icons.size()).override_failure_message(spec.name).is_equal(1)
		if icons.size() != 1:
			return
		var icon := icons[0] as FacilityIcon
		assert_str(icon.kind).is_equal(spec.name)
		assert_float(icon.modulate.a).is_less(1.0)
	ScreenProbe.press((screen.get_node("%StationMap") as StationMap).cellAt(EMPTY))
	var ready := commands.buildButton(FacilityCatalog.COMM)
	assert_bool(ready.disabled).is_false()
	assert_float((ready.find_children("*", "FacilityIcon", true, false)[0] as FacilityIcon).modulate.a).is_equal(1.0)


# 按鈕上的人像和地圖上的人一起變：死亡時看得出來
func test_portrait_follows_the_colonist() -> void:
	var screen := _open()
	if screen == null:
		return
	var portrait := (screen.get_node("%ColonistPanel") as ColonistPanel).portraitOf("B")
	assert_object(portrait).is_not_null()
	if portrait == null:
		return
	assert_int(portrait.pose).is_equal(ColonistSprite.Pose.IDLE)
	screen.session.colonists[1].hp = 0
	screen.refresh()
	assert_int(portrait.pose).is_equal(ColonistSprite.Pose.DEAD)


# 施家瑋 2026-12-25：地圖上不寫設施名字；只有損壞和無人操作才寫字
func test_map_only_writes_problems() -> void:
	var screen := _open()
	if screen == null:
		return
	var station := screen.session.clock.station
	var map := screen.get_node("%StationMap") as StationMap
	var comm := Vector2i(5, 4)
	assert_str(map.cellAt(comm).text).is_empty()
	station.getFacilityAt(comm).takeDamage(30)
	station.getFacilityAt(Vector2i(2, 3)).takeDamage(40)
	ScreenProbe.press(map.cellAt(EMPTY))
	ScreenProbe.press((screen.get_node("%CommandPanel") as CommandPanel).buildButton(FacilityCatalog.COMM))
	assert_str(map.cellAt(comm).text).is_equal("損壞 30%")
	assert_str(map.cellAt(Vector2i(2, 3)).text).is_equal("損壞 40%\n無人操作")
	assert_str(map.cellAt(EMPTY).text).is_empty()


# 施家瑋 2026-12-25：下令成功不寫「已下令」；下令失敗仍要說明
func test_a_command_leaves_no_message() -> void:
	var screen := _open()
	if screen == null:
		return
	ScreenProbe.press((screen.get_node("%StationMap") as StationMap).cellAt(EMPTY))
	var commands := screen.get_node("%CommandPanel") as CommandPanel
	assert_bool(ScreenProbe.press(commands.buildButton(FacilityCatalog.COMM))).is_true()
	assert_int(screen.session.dispatcher.getTasks().size()).is_equal(1)
	assert_str(ScreenProbe.label(screen, "CommandMessage").text).is_empty()


# 施家瑋 2026-12-25：殖民者標題旁不寫操作提示
func test_crew_title_has_no_hint() -> void:
	var screen := _open()
	if screen == null:
		return
	for text in ScreenProbe.texts(screen):
		assert_str(text).not_contains("點選看")


# 施家瑋 2026-12-25：最低和最高寫在優先度清單裡，標題只寫「優先度」；預設仍是 3
func test_priority_list_names_its_ends() -> void:
	var screen := _open()
	if screen == null:
		return
	var picker := screen.get_node("%PriorityPicker") as OptionButton
	var items: Array[String] = []
	for i in picker.item_count:
		items.append(picker.get_item_text(i))
		assert_int(picker.get_item_id(i)).is_equal(i + 1)
	assert_array(items).is_equal(["1(最低)", "2", "3", "4", "5(最高)"])
	assert_int(picker.get_selected_id()).is_equal(Task.DEFAULT_PRIORITY)
	var caption := picker.get_parent().get_node("PriorityCaption") as Label
	assert_str(caption.text).is_equal("優先度")
