# Agent-written UI tests (Claude Code) for giving work: TC-CTL-01, TC-ACB-10,
# UI-10 (waiting reason) and FR-CTL-09 (cancel).
# Written before the screen is implemented, so they fail at first.
#
# TC-ACB-10 step 2 says "while the colonist moves". The game has no movement
# yet (TaskStatus.MOVING is never set), so the test uses "while the colonist
# works" instead.
extends GdUnitTestSuite

const EMPTY := Vector2i(0, 0)
const FARM := Vector2i(2, 3)
const COMM := Vector2i(5, 4)


func _open(config: GameConfig = null) -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	var started := ScreenProbe.start_quiet(screen, config)
	assert_bool(started).override_failure_message("startNewGame() made no session").is_true()
	return screen if started else null


func _pick(screen: MainScreen, cell: Vector2i) -> void:
	ScreenProbe.press((screen.get_node("%StationMap") as StationMap).cellAt(cell))


func _button(screen: MainScreen, node_name: String) -> Button:
	return screen.get_node("%" + node_name) as Button


# TC-CTL-01（FR-CTL-01、UI-06）
func test_target_then_priority() -> void:
	var screen := _open()
	if screen == null:
		return
	var dispatcher := screen.session.dispatcher
	var picker := screen.get_node("%PriorityPicker") as OptionButton
	# takeDamage() alone, so no automatic repair task gets in the way.
	screen.session.clock.station.getFacilityAt(COMM).takeDamage(30)
	screen.refresh()

	# 步驟 1：沒有目標，送出無效
	for node_name: String in ["RepairButton", "OperateButton"]:
		assert_bool(_button(screen, node_name).disabled).is_true()
		_button(screen, node_name).pressed.emit()
	assert_array(dispatcher.getTasks()).is_empty()

	# 步驟 2：選目標，優先度預設 3
	_pick(screen, COMM)
	assert_int(picker.item_count).is_equal(5)
	assert_str(picker.text).is_equal("3")
	assert_bool(ScreenProbe.press(_button(screen, "RepairButton"))).is_true()
	assert_int(dispatcher.getTasks().size()).is_equal(1)
	if dispatcher.getTasks().size() != 1:
		return
	assert_int(dispatcher.getTasks()[0].kind).is_equal(TaskKind.REPAIR)
	assert_str(dispatcher.getTasks()[0].targetId).is_equal("5,4")
	assert_int(dispatcher.getTasks()[0].priority).is_equal(3)

	# 步驟 3：改成 4 送出；再選別的目標會回到 3
	_pick(screen, FARM)
	# 農田沒有損壞，不能維修（張晏碩審查 PR #40 的建議）
	assert_bool(_button(screen, "RepairButton").disabled).is_true()
	ScreenProbe.choose(picker, 3)
	assert_bool(ScreenProbe.press(_button(screen, "OperateButton"))).is_true()
	assert_int(dispatcher.getTasks()[1].kind).is_equal(TaskKind.OPERATE)
	assert_int(dispatcher.getTasks()[1].priority).is_equal(4)
	_pick(screen, EMPTY)
	assert_str(picker.text).is_equal("3")


# FR-CTL-10：指定執行者 C 操作農田
func test_named_colonist_gets_the_work() -> void:
	var screen := _open()
	if screen == null:
		return
	_pick(screen, FARM)
	ScreenProbe.choose(screen.get_node("%ColonistPicker") as OptionButton, 3)
	assert_bool(ScreenProbe.press(_button(screen, "OperateButton"))).is_true()
	for i in 15:
		screen.advance(0.1)

	var farm := screen.session.clock.station.getFacilityAt(FARM) as ManualFacility
	assert_object(farm.operator).is_same(screen.session.colonists[2])
	# 農田底下不寫操作者（施家瑋 2026-12-25），看站在那裡的人
	assert_vector((screen.get_node("%ColonistLayer") as ColonistLayer).cellOf("C")).is_equal(FARM)
	assert_str((screen.get_node("%StationMap") as StationMap).cellAt(FARM).text).not_contains("無人操作")


# TC-ACB-10（AC-B-10、FR-CTL-04、FR-CTL-14）
func test_ac_b_10_ui_not_blocked() -> void:
	var screen := _open()
	if screen == null:
		return
	var station := screen.session.clock.station
	var dispatcher := screen.session.dispatcher
	station.getFacilityAt(COMM).takeDamage(30)
	_pick(screen, FARM)
	ScreenProbe.press(_button(screen, "OperateButton"))
	assert_int(dispatcher.getTasks().size()).is_equal(1)
	if dispatcher.getTasks().size() != 1:
		return
	var first := dispatcher.getTasks()[0]

	# 步驟 1：0.5 秒時還沒生效，仍可下新指令、看受損清單
	screen.advance(0.5)
	assert_int(first.status).is_equal(TaskStatus.PENDING_DELAY)
	assert_str(ScreenProbe.label(screen, "DamageList").text).contains("30%")
	assert_bool(ScreenProbe.label(screen, "DamageList").is_visible_in_tree()).is_true()
	_pick(screen, COMM)
	assert_bool(ScreenProbe.press(_button(screen, "RepairButton"))).is_true()

	# 步驟 3：原指令在 1 秒時生效
	screen.advance(0.5)
	assert_int(first.status).is_equal(TaskStatus.RUNNING)

	# 步驟 2：殖民者工作中，再下一筆指令
	_pick(screen, EMPTY)
	var build := (screen.get_node("%CommandPanel") as CommandPanel).buildButton(FacilityCatalog.MANUAL_FARM)
	assert_bool(ScreenProbe.press(build)).is_true()
	assert_int(dispatcher.getTasks().size()).is_equal(3)
	assert_str(ScreenProbe.label(screen, "DamageList").text).contains("30%")
	screen.advance(0.1)
	assert_int(first.status).is_equal(TaskStatus.RUNNING)


# UI-10：等待中的工作顯示原因
func test_waiting_reason_is_shown() -> void:
	var screen := _open()
	if screen == null:
		return
	_pick(screen, FARM)
	ScreenProbe.press(_button(screen, "OperateButton"))
	screen.session.clock.station.getFacilityAt(FARM).takeDamage(100)
	for i in 12:
		screen.advance(0.1)

	var texts := "\n".join(ScreenProbe.texts(screen.get_node("%TaskList")))
	assert_str(texts).contains("等待")
	assert_str(texts).contains(TaskDispatcher.WAITING_REASON_FACILITY_NOT_OPERATING)


# FR-CTL-09、FR-STN-22：取消建造會釋放物資、移除未完成的設施，清單也不再顯示
func test_cancel_selected_task() -> void:
	var screen := _open()
	if screen == null:
		return
	var station := screen.session.clock.station
	var items := screen.get_node("%TaskItems") as ItemList
	var cancel := _button(screen, "CancelButton")
	assert_bool(cancel.disabled).is_true()
	_stopAutomaticFarm(screen)
	_pick(screen, EMPTY)
	ScreenProbe.press((screen.get_node("%CommandPanel") as CommandPanel).buildButton(FacilityCatalog.MANUAL_FARM))
	assert_int(items.item_count).is_equal(1)
	if items.item_count != 1:
		return
	items.select(0)
	items.item_selected.emit(0)

	# 選取在畫面更新後還在
	screen.advance(1.5)
	assert_array(items.get_selected_items()).contains_exactly([0])
	assert_bool(ScreenProbe.press(cancel)).is_true()

	assert_int(items.item_count).is_equal(0)
	assert_object(station.getFacilityAt(EMPTY)).is_null()
	assert_int(station.getSupply()["reserved"]).is_equal(0)
	assert_bool(cancel.disabled).is_true()


# 同一個目標已有未完成的同種工作時，按鈕停用，不會重複下令
func test_no_duplicate_command_on_one_target() -> void:
	var screen := _open()
	if screen == null:
		return
	_pick(screen, FARM)
	assert_bool(ScreenProbe.press(_button(screen, "OperateButton"))).is_true()
	assert_bool(_button(screen, "OperateButton").disabled).is_true()
	_button(screen, "OperateButton").pressed.emit()

	assert_int(screen.session.dispatcher.getTasks().size()).is_equal(1)


# 清單增加新工作時，已選取的工作維持選取
func test_picked_task_stays_picked_when_list_changes() -> void:
	var screen := _open()
	if screen == null:
		return
	var items := screen.get_node("%TaskItems") as ItemList
	for cell: Vector2i in [EMPTY, Vector2i(1, 0)]:
		_pick(screen, cell)
		ScreenProbe.press((screen.get_node("%CommandPanel") as CommandPanel).buildButton(FacilityCatalog.MANUAL_FARM))
	assert_int(items.item_count).is_equal(2)
	items.select(1)

	# The first task leaves the list, so the picked one moves up to row 0.
	screen.session.dispatcher.cancelTask(screen.session.dispatcher.getTasks()[0].id)
	screen.refresh()

	assert_int(items.item_count).is_equal(1)
	assert_array(items.get_selected_items()).contains_exactly([0])


# FR-COL-14：進食由殖民者自己決定，玩家不能從清單取消
func test_self_care_cannot_be_canceled() -> void:
	var screen := _open()
	if screen == null:
		return
	_stopAutomaticFarm(screen)
	screen.session.colonists[0].satiety = TaskDispatcher.EAT_SATIETY_THRESHOLD
	screen.advance(0.1)
	var items := screen.get_node("%TaskItems") as ItemList
	assert_int(items.item_count).is_equal(1)
	assert_str(items.get_item_text(0)).contains("進食")
	items.select(0)
	items.item_selected.emit(0)
	assert_bool(_button(screen, "CancelButton").disabled).is_true()
	_button(screen, "CancelButton").pressed.emit()
	assert_int(items.item_count).is_equal(1)


# FR-CTL-15：取消人工農田的自動操作，清單就只剩測試要看的工作
func _stopAutomaticFarm(screen: MainScreen) -> void:
	var dispatcher := screen.session.dispatcher
	dispatcher.requestOperators()
	for task in dispatcher.getTasks():
		dispatcher.cancelTask(task.id)
	screen.refresh()
