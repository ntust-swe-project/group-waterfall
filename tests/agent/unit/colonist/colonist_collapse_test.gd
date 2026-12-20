# Agent-written tests (Claude Code) for mental collapse, rest completion and
# death: the Colonist side of TC-COL-21, TC-COL-22 and TC-COL-23
# (FR-COL-11, FR-COL-22～25). Pausing normal work, checkSelfCare() and
# creating the automatic REST task belong to TaskDispatcher (B4), so these
# tests start the REST task by hand and only check Colonist state.
extends GdUnitTestSuite


func _make_colonist() -> Colonist:
	var colonist := Colonist.new()
	colonist.hp = 100
	colonist.satiety = 30
	colonist.stress = 0
	colonist.currentCrisisImpact = 0
	colonist.buildSkill = 0
	colonist.repairSkill = 0
	colonist.productionSkill = 0
	colonist.tolerance = 0
	return colonist


## Gives [param colonist] a task of [param kind] that is already running.
func _start_running_task(colonist: Colonist, kind: int) -> Task:
	var task := Task.new(kind)
	colonist.startTask(task)
	task.status = TaskStatus.RUNNING
	return task


# TC-COL-21 / FR-COL-22
func test_collapse_at_50() -> void:
	var c := _make_colonist()
	_start_running_task(c, TaskKind.BUILD)
	c.stress = 49
	assert_bool(c.isCollapsed).is_false()

	# 壓力達 50 的當下就進入崩潰（stress setter 判定）
	c.stress = 50
	assert_bool(c.isCollapsed).is_true()
	assert_bool(c.canAcceptNormalWork()).is_false()

	# 暫停一般工作並轉為休息由 TaskDispatcher 負責，這裡手動開始休息
	_start_running_task(c, TaskKind.REST)
	c.updateVitals(5.0)
	assert_int(c.stress).is_equal(49)


# TC-COL-22 / FR-COL-23, FR-COL-25
func test_collapse_recovery() -> void:
	# 情境 1：崩潰中正在休息，壓力 30 仍崩潰，29 解除但休息持續到 20 才完成
	var c := _make_colonist()
	c.stress = 50
	var rest := _start_running_task(c, TaskKind.REST)
	c.updateVitals(100.0)  # 休息每 5 秒壓力 -1：50 → 30
	assert_int(c.stress).is_equal(30)
	assert_bool(c.isCollapsed).is_true()

	c.updateVitals(5.0)  # 30 → 29
	assert_int(c.stress).is_equal(29)
	assert_bool(c.isCollapsed).is_false()
	assert_int(rest.status).is_equal(TaskStatus.RUNNING)
	assert_bool(c.canAcceptNormalWork()).is_false()

	c.updateVitals(40.0)  # 29 → 21
	assert_int(c.stress).is_equal(21)
	assert_int(rest.status).is_not_equal(TaskStatus.COMPLETED)

	c.updateVitals(5.0)  # 21 → 20
	assert_int(c.stress).is_equal(20)
	assert_int(rest.status).is_equal(TaskStatus.COMPLETED)
	assert_bool(c.canAcceptNormalWork()).is_true()

	# 情境 2：未崩潰、壓力 38 開始休息，同樣要降到 20 才完成
	var c2 := _make_colonist()
	c2.stress = 38
	var rest2 := _start_running_task(c2, TaskKind.REST)
	c2.updateVitals(5.0)  # 38 → 37
	assert_int(c2.stress).is_equal(37)
	assert_int(rest2.status).is_equal(TaskStatus.RUNNING)

	c2.updateVitals(40.0)  # 37 → 29
	assert_int(c2.stress).is_equal(29)
	assert_int(rest2.status).is_equal(TaskStatus.RUNNING)

	c2.updateVitals(45.0)  # 29 → 20
	assert_int(c2.stress).is_equal(20)
	assert_int(rest2.status).is_equal(TaskStatus.COMPLETED)


# TC-COL-23 / FR-COL-24 (Colonist side)
func test_death() -> void:
	var c := _make_colonist()
	c.hp = 1
	c.satiety = 0
	# 給一個進行中的建造工作與非零壓力，讓「死亡後壓力不再變化」測得出來：
	# 若仍活著，60 秒工作會讓壓力 +3。
	c.stress = 10
	_start_running_task(c, TaskKind.BUILD)

	c.updateVitals(3.0)  # 飽食度 0，每 3 秒 HP -1：1 → 0
	assert_int(c.hp).is_equal(0)
	assert_bool(c.isAlive).is_false()
	assert_bool(c.canAcceptNormalWork()).is_false()

	c.updateVitals(60.0)
	assert_int(c.hp).is_equal(0)
	assert_int(c.satiety).is_equal(0)
	assert_int(c.stress).is_equal(10)

	# 情境 2：死亡發生在一次長呼叫中間（第 3 秒），剩下的 60 秒不應再改變數值
	var c2 := _make_colonist()
	c2.hp = 1
	c2.satiety = 0
	c2.stress = 10
	_start_running_task(c2, TaskKind.BUILD)

	c2.updateVitals(63.0)
	assert_int(c2.hp).is_equal(0)
	assert_bool(c2.isAlive).is_false()
	assert_int(c2.stress).is_equal(10)
