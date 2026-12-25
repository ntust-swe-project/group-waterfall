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
