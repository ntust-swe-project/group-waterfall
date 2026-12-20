# Agent-written tests (Claude Code) for TaskDispatcher: TC-CTL-02, TC-CTL-03,
# TC-CTL-08 and TC-CTL-10 (FR-CTL-02, FR-CTL-03, FR-CTL-09, FR-CTL-11, IF-01).
# Written before the B4 implementation, so they fail on the skeleton.
#
# Agreed design used here:
# - submitPlayerTask() makes a PENDING_DELAY task that becomes QUEUED after
#   instructionDelaySeconds (1 s) of tick(), so every scenario ticks 1.0 s
#   before dispatch().
# - dispatch() calls colonist.startTask(task), sets assignedColonistId and
#   sets the task to RUNNING.
# - "Finishing" a task is task.complete() (status COMPLETED).
#
# Each scenario builds its own station, colonists and dispatcher. When a
# task is missing (null on the skeleton) the scenario stops after the failed
# assertion instead of crashing on a null access.
extends GdUnitTestSuite


const NORMAL_KINDS: Array[int] = [TaskKind.BUILD, TaskKind.REPAIR, TaskKind.OPERATE]


func _make_colonist(colonistId: String) -> Colonist:
	var colonist := Colonist.new()
	colonist.id = colonistId
	colonist.hp = 100
	colonist.satiety = 30
	colonist.stress = 0
	colonist.currentCrisisImpact = 0
	colonist.buildSkill = 0
	colonist.repairSkill = 0
	colonist.productionSkill = 0
	colonist.tolerance = 0
	return colonist


## The first task of [param kind] owned by [param colonistId], or null.
func _find_task(dispatcher: TaskDispatcher, kind: int, colonistId: String) -> Task:
	for task in dispatcher.getTasks():
		if task.kind == kind and task.assignedColonistId == colonistId:
			return task
	return null


## Asserts every entry of [param tasks] is not null and returns whether
## all of them were present, so the caller can stop before using them.
func _all_present(tasks: Array) -> bool:
	var ok := true
	for task in tasks:
		assert_object(task).is_not_null()
		if task == null:
			ok = false
	return ok


## True when [param colonist] holds a normal (BUILD / REPAIR / OPERATE) task
## that has not ended.
func _has_normal_work(colonist: Colonist) -> bool:
	var task := colonist.currentTask
	if task == null or not (task.kind in NORMAL_KINDS):
		return false
	return task.status not in [TaskStatus.COMPLETED, TaskStatus.CANCELED]


## Asserts [param colonist] is now running [param task], handed out by
## dispatch() (agreed design 3).
func _assert_running(colonist: Colonist, task: Task) -> void:
	assert_object(colonist.currentTask).is_same(task)
	assert_int(task.status).is_equal(TaskStatus.RUNNING)
	assert_str(task.assignedColonistId).is_equal(colonist.id)


# TC-CTL-02 / FR-CTL-02
func test_priority_range() -> void:
	_priority_default_is_3()
	_priority_1_and_5_accepted()
	_priority_0_and_6_rejected()


# 情境 1：不指定優先度 → 3
func _priority_default_is_3() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	var task := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1")
	assert_object(task).is_not_null()
	if task == null:
		return
	assert_int(task.priority).is_equal(3)


# 情境 2：邊界值 1、5 → 建立成功
func _priority_1_and_5_accepted() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	var low := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 1)
	var high := dispatcher.submitPlayerTask(TaskKind.BUILD, "F2", 5)
	if not _all_present([low, high]):
		return
	assert_int(low.priority).is_equal(1)
	assert_int(high.priority).is_equal(5)


# 情境 3：範圍外 0、6 → 建立失敗（null），也不列入任務清單
func _priority_0_and_6_rejected() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	assert_object(dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 0)).is_null()
	assert_object(dispatcher.submitPlayerTask(TaskKind.BUILD, "F2", 6)).is_null()
	assert_int(dispatcher.getTasks().size()).is_equal(0)


# TC-CTL-03 / FR-CTL-03
# 自我照顧 → 優先度高到低 → 建立先後；每完成一項再分派下一項。
func test_dispatch_order() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	var taskA := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 3)
	var taskB := dispatcher.submitPlayerTask(TaskKind.BUILD, "F2", 5)
	var taskC := dispatcher.submitPlayerTask(TaskKind.BUILD, "F3", 5)
	dispatcher.tick(1.0)

	# 自動休息任務：壓力 38 達 FR-COL-28 門檻（崩潰門檻 50 未達，仍可工作）
	c.stress = 38
	dispatcher.checkSelfCare("A")
	var rest := _find_task(dispatcher, TaskKind.REST, "A")
	if not _all_present([taskA, taskB, taskC, rest]):
		return
	assert_bool(rest.isSelfCare()).is_true()

	# 第 1 次：自動休息先於優先度 5 的一般工作
	dispatcher.dispatch()
	_assert_running(c, rest)
	rest.complete()
	# 休息完成時壓力應已降到 20 以下（FR-COL-25）；避免再觸發新的休息任務
	c.stress = 20

	# 第 2 次：優先度 5 中先建立的乙
	dispatcher.dispatch()
	_assert_running(c, taskB)
	taskB.complete()

	# 第 3 次：優先度 5 中後建立的丙
	dispatcher.dispatch()
	_assert_running(c, taskC)
	taskC.complete()

	# 第 4 次：優先度 3 的甲
	dispatcher.dispatch()
	_assert_running(c, taskA)


# TC-CTL-08 / FR-CTL-09
func test_task_kinds_and_cancel() -> void:
	_three_task_kinds()
	_cancel_before_dispatch()
	_cancel_running_task()


# 情境 1：建造、維修、操作三類都可建立
func _three_task_kinds() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	var build := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1")
	var repair := dispatcher.submitPlayerTask(TaskKind.REPAIR, "F2")
	var operate := dispatcher.submitPlayerTask(TaskKind.OPERATE, "F3")
	if not _all_present([build, repair, operate]):
		return
	assert_int(build.kind).is_equal(TaskKind.BUILD)
	assert_int(repair.kind).is_equal(TaskKind.REPAIR)
	assert_int(operate.kind).is_equal(TaskKind.OPERATE)


# 情境 2：取消尚未分派的工作 → dispatch() 不分派它，改分派下一項
func _cancel_before_dispatch() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	var canceled := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 3)
	var other := dispatcher.submitPlayerTask(TaskKind.REPAIR, "F2", 3)
	if not _all_present([canceled, other]):
		return
	dispatcher.tick(1.0)

	dispatcher.cancelTask(canceled.id)
	assert_int(canceled.status).is_equal(TaskStatus.CANCELED)

	dispatcher.dispatch()
	assert_int(canceled.status).is_equal(TaskStatus.CANCELED)
	assert_str(canceled.assignedColonistId).is_equal("")
	# 對照：同優先度、較晚建立的工作照常分派，證明取消的那項是被跳過
	_assert_running(c, other)


# 情境 3：取消執行中的工作 → 殖民者停止；之後不再分派它
func _cancel_running_task() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	var running := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 5)
	var later := dispatcher.submitPlayerTask(TaskKind.REPAIR, "F2", 3)
	if not _all_present([running, later]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(c, running)

	dispatcher.cancelTask(running.id)
	assert_int(running.status).is_equal(TaskStatus.CANCELED)
	var stillRunningIt := c.currentTask == running and running.status == TaskStatus.RUNNING
	assert_bool(stillRunningIt).is_false()

	dispatcher.dispatch()
	assert_int(running.status).is_equal(TaskStatus.CANCELED)
	# 殖民者空出來後拿到下一項，而不是取消的那項
	_assert_running(c, later)


# TC-CTL-10 / FR-CTL-11、IF-01
func test_dispatch_eligibility() -> void:
	var station := Station.new(10)
	var a := _make_colonist("A")
	a.repairSkill = 1
	a.productionSkill = 2
	var b := _make_colonist("B")
	b.stress = 50
	var c := _make_colonist("C")
	c.hp = 0
	var dispatcher := TaskDispatcher.new(station, [a, b, c])

	# 前置條件：乙崩潰、丙死亡（Colonist 既有規則）
	assert_bool(b.isCollapsed).is_true()
	assert_bool(c.isAlive).is_false()

	var task1 := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1")
	var task2 := dispatcher.submitPlayerTask(TaskKind.REPAIR, "F2")
	var task3 := dispatcher.submitPlayerTask(TaskKind.OPERATE, "F3")
	dispatcher.tick(1.0)
	dispatcher.dispatch()

	# 只有甲拿到一般工作（同優先度取最先建立的 task1）。
	# 任務缺失時跳過這段，但下面的 IF-01 讀取照樣檢查。
	if _all_present([task1, task2, task3]):
		_assert_running(a, task1)
		assert_bool(_has_normal_work(b)).is_false()
		assert_bool(_has_normal_work(c)).is_false()
		for task: Task in [task2, task3]:
			assert_int(task.status).is_equal(TaskStatus.QUEUED)
			assert_str(task.assignedColonistId).is_equal("")

	# IF-01：分派系統能讀到甲的狀態欄位
	var seen: Colonist = null
	for colonist: Colonist in dispatcher.colonists:
		if colonist.id == "A":
			seen = colonist
	assert_object(seen).is_same(a)
	if seen == null:
		return
	assert_str(seen.id).is_equal("A")
	assert_bool(seen.isAlive).is_true()
	assert_bool(seen.isCollapsed).is_false()
	assert_int(seen.hp).is_equal(100)
	assert_int(seen.satiety).is_equal(30)
	assert_int(seen.stress).is_equal(0)
	assert_int(seen.buildSkill).is_equal(0)
	assert_int(seen.repairSkill).is_equal(1)
	assert_int(seen.productionSkill).is_equal(2)
	assert_int(seen.tolerance).is_equal(0)
	assert_float(seen.calculateEfficiency(TaskKind.BUILD)).is_equal_approx(1.0, 0.0001)

	# 效率改變時能取得最新值：飽食度 4 → 建造效率 0.8
	seen.satiety = 4
	assert_float(seen.calculateEfficiency(TaskKind.BUILD)).is_equal_approx(0.8, 0.0001)
