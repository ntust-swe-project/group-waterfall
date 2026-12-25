# Agent-written UI tests (Claude Code) for the text beside the mouse: TC-UI-12
# (UI-17, SRS v1.1 draft, 施家瑋 2026-12-25). Written before the implementation,
# so they fail at first.
extends GdUnitTestSuite

const SCREEN := Rect2(0, 0, 1920, 1080)


func _open() -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	assert_bool(ScreenProbe.start_quiet(screen)).is_true()
	await await_idle_frame()
	await await_idle_frame()
	screen.refresh()
	return screen


# The text shown while the mouse is on [param control]; "" when there is none.
func _textAt(screen: MainScreen, control: Control) -> String:
	control.mouse_entered.emit()
	await await_idle_frame()
	await await_idle_frame()
	var text := _shown(screen)
	if text != "":
		var rect := (screen.get_node("%HoverTip") as Control).get_global_rect()
		assert_bool(SCREEN.encloses(rect)).override_failure_message("%s: %s" % [text, rect]).is_true()
		assert_bool(rect.intersects(control.get_global_rect())).is_false()
	control.mouse_exited.emit()
	await await_idle_frame()
	assert_str(_shown(screen)).is_empty()
	return text


func _shown(screen: MainScreen) -> String:
	var tip := screen.get_node_or_null("%HoverTip") as Control
	if tip == null or not tip.is_visible_in_tree():
		return ""
	return "\n".join(ScreenProbe.texts(tip))


func _nameOf(screen: MainScreen, id: String) -> Button:
	return (screen.get_node("%ColonistPanel") as ColonistPanel).buttonOf(id)


# 地圖：設施與居住艙顯示名稱和座標，空的格子不顯示；四個角落都不超出畫面
func test_a_facility_shows_its_name_and_cell() -> void:
	var screen := await _open()
	var map := screen.get_node("%StationMap") as StationMap
	var station := screen.session.clock.station
	for y in Station.MAP_SIZE.y:
		for x in Station.MAP_SIZE.x:
			var cell := Vector2i(x, y)
			var expected := ""
			if cell == station.quarters or station.getFacilityAt(cell) != null:
				expected = UiText.place(station, cell)
			if expected != "" or x == y:
				assert_str(await _textAt(screen, map.cellAt(cell))).is_equal(expected)
	assert_str(await _textAt(screen, map.cellAt(station.quarters))).contains("居住艙")


# 殖民者的名字：顯示正在做的事，不寫優先度；狀態改變時跟著改變
func test_a_name_shows_what_the_colonist_does() -> void:
	var screen := await _open()
	var a: Colonist = screen.session.colonists[0]
	var button := _nameOf(screen, "A")
	assert_str(await _textAt(screen, button)).is_equal("閒晃")

	var farm: Facility = screen.session.clock.station.getBuiltFacilities()[0]
	var place := UiText.place(screen.session.clock.station, farm.position)
	button.mouse_entered.emit()
	for step: Array in [[TaskKind.BUILD, "建造 " + place], [TaskKind.REPAIR, "維修 " + place],
			[TaskKind.OPERATE, "操作 " + place], [TaskKind.EAT, "進食"], [TaskKind.REST, "休息"]]:
		var task := Task.new(step[0], TaskStatus.RUNNING)
		if not task.isSelfCare():
			task.targetId = CommandPanel.targetIdOf(farm.position)
		a.currentTask = task
		await await_idle_frame()
		assert_str(_shown(screen)).is_equal(step[1])
	# 還沒開始的工作不算正在做
	a.currentTask = Task.new(TaskKind.BUILD, TaskStatus.PAUSED)
	await await_idle_frame()
	assert_str(_shown(screen)).is_equal("閒晃")
	a.isCollapsed = true
	await await_idle_frame()
	assert_str(_shown(screen)).is_equal("心理崩潰")
	a.hp = 0
	await await_idle_frame()
	assert_str(_shown(screen)).is_equal("死亡")


# 暫停時不顯示（訪談 F-5）；重來一局後，舊的提示不留在畫面上，新的名字照樣有提示
func test_no_text_in_the_pause_or_from_the_last_run() -> void:
	var screen := await _open()
	_nameOf(screen, "B").mouse_entered.emit()
	await await_idle_frame()
	assert_str(_shown(screen)).is_equal("閒晃")
	ScreenProbe.press(screen.get_node("%PauseButton") as Button)
	assert_str(_shown(screen)).is_empty()
	screen.startNewGame(2, GameConfig.new())
	await await_idle_frame()
	await await_idle_frame()
	assert_str(_shown(screen)).is_empty()
	assert_str(await _textAt(screen, _nameOf(screen, "B"))).is_not_empty()
