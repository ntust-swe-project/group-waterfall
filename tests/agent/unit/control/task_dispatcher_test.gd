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


# ---------------------------------------------------------------------------
# TC-CTL-04, 05, 06, 09, 11 and TC-COL-23 (dispatch part).
# FR-CTL-04～07, FR-CTL-10, FR-CTL-12, FR-CTL-13, FR-COL-24.
#
# Agreed design used here, on top of the one at the top of this file:
# - targetId of a facility task is its position as "x,y"; the dispatcher
#   finds it with station.getFacilityAt().
# - tick() never dispatches; every scenario calls dispatch() after tick().
# - An interrupted task becomes PAUSED and keeps its progress, then queues
#   with the QUEUED tasks by priority and creationOrder. Normal work only
#   interrupts normal work of strictly lower priority; a colonist's own REST
#   interrupts any normal work.
# - submitPlayerTask() with a colonistId returns null when the colonist is
#   unknown or dead, or the facility is missing or not isOperating(). On
#   success it calls station.assignOperator() and the task only goes to that
#   colonist.
# - An OPERATE task whose facility is not operating is marked WAITING with a
#   waitingReason by dispatch() and is not handed out; once the facility
#   works again the next dispatch() treats it as queued.
# - When the colonist running a task dies, the next dispatch() puts the task
#   back to QUEUED with no assignedColonistId and the same progress.
# ---------------------------------------------------------------------------


## "x,y" target id of [param position] (agreed design: targetId).
func _target_of(position: Vector2i) -> String:
	return "%d,%d" % [position.x, position.y]


## Places a built manual farm at [param position]; with [param broken] it is
## damaged to 100% so it is not operating (FR-STN-15).
func _place_farm(station: Station, position: Vector2i, broken: bool = false) -> Facility:
	var spec := FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM)
	var farm := station.placeBuilt(spec, position)
	if broken:
		station.damageFacilities({farm: 100})
	return farm


## Number of EAT and REST tasks the dispatcher holds.
func _self_care_count(dispatcher: TaskDispatcher) -> int:
	var count := 0
	for task in dispatcher.getTasks():
		if task.kind == TaskKind.EAT or task.kind == TaskKind.REST:
			count += 1
	return count


# TC-CTL-04 / FR-CTL-04
# 指令送出後未滿 1 秒不分派；滿 1 秒後（tick 0.9 + 0.1）才分派。
func test_instruction_delay() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	var task := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1")
	if not _all_present([task]):
		return

	dispatcher.tick(0.9)
	dispatcher.dispatch()
	assert_int(task.status).is_equal(TaskStatus.PENDING_DELAY)
	assert_str(task.assignedColonistId).is_equal("")
	assert_object(c.currentTask).is_null()

	dispatcher.tick(0.1)
	dispatcher.dispatch()
	_assert_running(c, task)


# TC-CTL-05 / FR-CTL-05、FR-CTL-06
func test_interrupt_rules() -> void:
	_higher_priority_interrupts()
	_same_priority_does_not_interrupt()
	_self_care_rest_interrupts_priority_5()
	_rest_does_not_interrupt_eating()
	_eat_without_food_does_not_interrupt()


# 情境一：執行優先度 2 時，優先度 5 生效 → 改做 5；原工作 PAUSED
func _higher_priority_interrupts() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	var low := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 2)
	if not _all_present([low]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(c, low)

	var high := dispatcher.submitPlayerTask(TaskKind.BUILD, "F2", 5)
	if not _all_present([high]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(c, high)
	assert_int(low.status).is_equal(TaskStatus.PAUSED)


# 情境二：執行優先度 5 時，另一項優先度 5 生效 → 繼續原工作；新工作排隊
func _same_priority_does_not_interrupt() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	var first := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 5)
	if not _all_present([first]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(c, first)

	var second := dispatcher.submitPlayerTask(TaskKind.BUILD, "F2", 5)
	if not _all_present([second]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(c, first)
	assert_int(second.status).is_equal(TaskStatus.QUEUED)
	assert_str(second.assignedColonistId).is_equal("")


# 情境三：執行優先度 5 時壓力達 38 → 自動休息中斷工作；原工作 PAUSED
func _self_care_rest_interrupts_priority_5() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	var work := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 5)
	if not _all_present([work]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(c, work)

	c.stress = 38
	dispatcher.checkSelfCare("A")
	var rest := _find_task(dispatcher, TaskKind.REST, "A")
	if not _all_present([rest]):
		return
	dispatcher.dispatch()
	_assert_running(c, rest)
	assert_int(work.status).is_equal(TaskStatus.PAUSED)


# ---------------------------------------------------------------------------
# TC-CTL-05 情境四、五 and TC-CTL-11 缺食情境 (FR-CTL-05, FR-CTL-06,
# FR-CTL-12, FR-COL-14). Written before eating and food reservations are
# implemented, so they fail on the current TaskDispatcher.
#
# Agreed design used here, on top of the ones above:
# - dispatch() starts eating by calling station.reserveSupply(1): on success
#   the EAT task is RUNNING with task.reservedSupply = 1, on failure it
#   becomes CANCELED (not WAITING).
# - tick(delta) settles a RUNNING EAT task after 8 s: F - 1, R - 1,
#   satiety + 12 (max 30), task COMPLETED.
# - Eating is not interrupted by REST or collapse (FR-CTL-06).
# ---------------------------------------------------------------------------


# 情境四：正在進食時壓力達 38 → 繼續進食，REST 不中斷進食（仍 QUEUED）；
# 進食完成後 dispatch() → 改做 REST。
func _rest_does_not_interrupt_eating() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	c.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [c])

	dispatcher.checkSelfCare("A")
	var eat := _find_task(dispatcher, TaskKind.EAT, "A")
	if not _all_present([eat]):
		return
	dispatcher.dispatch()
	_assert_running(c, eat)

	c.stress = 38
	dispatcher.checkSelfCare("A")
	var rest := _find_task(dispatcher, TaskKind.REST, "A")
	if not _all_present([rest]):
		return
	dispatcher.dispatch()
	_assert_running(c, eat)
	assert_int(rest.status).is_equal(TaskStatus.QUEUED)

	dispatcher.tick(8.0)
	assert_int(eat.status).is_equal(TaskStatus.COMPLETED)
	dispatcher.dispatch()
	_assert_running(c, rest)


# 情境五：正在執行優先度 5；他有一項 EAT，但可用物資已變成 0（被別人的
# 預留占用）→ dispatch() 後繼續原工作，沒有開始進食；該 EAT 被取消。
func _eat_without_food_does_not_interrupt() -> void:
	var station := Station.new(1)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	var work := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 5)
	if not _all_present([work]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(c, work)

	# 可用量還是 1 時建立 EAT，之後唯一的一份被別人預留
	c.satiety = 8
	dispatcher.checkSelfCare("A")
	var eat := _find_task(dispatcher, TaskKind.EAT, "A")
	if not _all_present([eat]):
		return
	var other := station.reserveSupply(1)
	assert_object(other).is_not_null()

	dispatcher.dispatch()
	_assert_running(c, work)
	assert_int(eat.status).is_equal(TaskStatus.CANCELED)
	assert_int(eat.reservedSupply).is_equal(0)
	assert_int(station.getSupply()["total"]).is_equal(1)
	assert_int(station.getSupply()["reserved"]).is_equal(1)


# TC-CTL-06 / FR-CTL-07、FR-CTL-13
# 休息中斷一般工作時保留 60% 進度；休息完成後原工作再分派，進度仍是 60%。
func test_progress_is_kept() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	var work := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 3)
	if not _all_present([work]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(c, work)
	work.progress = 0.6

	c.stress = 38
	dispatcher.checkSelfCare("A")
	var rest := _find_task(dispatcher, TaskKind.REST, "A")
	if not _all_present([rest]):
		return
	dispatcher.dispatch()
	_assert_running(c, rest)
	assert_int(work.status).is_equal(TaskStatus.PAUSED)
	assert_float(work.progress).is_equal_approx(0.6, 0.0001)

	rest.complete()
	c.stress = 20
	dispatcher.dispatch()
	_assert_running(c, work)
	assert_float(work.progress).is_equal_approx(0.6, 0.0001)


# TC-CTL-09 / FR-CTL-10
func test_assign_specific_colonist() -> void:
	_assign_living_colonist_to_usable_farm()
	_assign_dead_colonist_is_rejected()
	_assign_to_broken_farm_is_rejected()
	_assigned_task_goes_to_that_colonist()


# 情境一：指定存活的甲操作可用農田 → 回傳 Task；農田的 operator 是甲
func _assign_living_colonist_to_usable_farm() -> void:
	var station := Station.new(10)
	var farm := _place_farm(station, Vector2i(0, 0))
	var a := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [a])
	assert_bool((farm as ManualFacility).isAssignable()).is_true()

	var task := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target_of(Vector2i(0, 0)), 3, "A")
	assert_object(task).is_not_null()
	assert_object((farm as ManualFacility).operator).is_same(a)


# 情境二：指定已死亡的乙 → null；不建立工作，也不記錄使用關係
func _assign_dead_colonist_is_rejected() -> void:
	var station := Station.new(10)
	var farm := _place_farm(station, Vector2i(0, 0))
	var a := _make_colonist("A")
	var b := _make_colonist("B")
	b.hp = 0
	var dispatcher := TaskDispatcher.new(station, [a, b])
	assert_bool(b.isAlive).is_false()

	var task := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target_of(Vector2i(0, 0)), 3, "B")
	assert_object(task).is_null()
	assert_int(dispatcher.getTasks().size()).is_equal(0)
	assert_object((farm as ManualFacility).operator).is_null()


# 情境三：指定甲操作損壞 100% 的農田 → null；不建立工作，也不記錄使用關係
func _assign_to_broken_farm_is_rejected() -> void:
	var station := Station.new(10)
	_place_farm(station, Vector2i(0, 0))
	var broken := _place_farm(station, Vector2i(2, 0), true)
	var a := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [a])
	assert_int(broken.damage).is_equal(100)
	assert_bool(broken.isOperating()).is_false()

	var task := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target_of(Vector2i(2, 0)), 3, "A")
	assert_object(task).is_null()
	assert_int(dispatcher.getTasks().size()).is_equal(0)
	assert_object((broken as ManualFacility).operator).is_null()


# 情境四：指定給甲的工作，甲和另一名閒置的丙都可工作 → 由甲執行。
# 丙排在甲前面，所以「誰先輪到就給誰」的分派會把工作給丙。
func _assigned_task_goes_to_that_colonist() -> void:
	var station := Station.new(10)
	_place_farm(station, Vector2i(0, 0))
	var other := _make_colonist("C")
	var a := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [other, a])

	var task := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target_of(Vector2i(0, 0)), 3, "A")
	if not _all_present([task]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(a, task)
	assert_object(other.currentTask).is_null()


# TC-CTL-11 / FR-CTL-12
func test_waiting_does_not_block() -> void:
	_waiting_task_does_not_block()
	_eat_without_food_is_canceled_not_waiting()


# 目標設施無法運作的工作甲標記 WAITING 並有原因，不阻塞工作乙；
# 設施修好後下一次 dispatch() 分派甲。
func _waiting_task_does_not_block() -> void:
	var station := Station.new(10)
	_place_farm(station, Vector2i(0, 0))
	var broken := _place_farm(station, Vector2i(2, 0), true)
	var a := _make_colonist("A")
	var b := _make_colonist("B")
	var dispatcher := TaskDispatcher.new(station, [a, b])
	assert_bool(broken.isOperating()).is_false()

	# 甲先建立、優先度相同
	var blocked := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target_of(Vector2i(2, 0)), 3)
	var runnable := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target_of(Vector2i(0, 0)), 3)
	if not _all_present([blocked, runnable]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()

	assert_int(blocked.status).is_equal(TaskStatus.WAITING)
	assert_str(blocked.waitingReason).is_not_empty()
	assert_str(blocked.assignedColonistId).is_equal("")
	assert_int(runnable.status).is_equal(TaskStatus.RUNNING)
	assert_str(runnable.assignedColonistId).is_not_empty()

	station.completeRepair(broken)
	assert_bool(broken.isOperating()).is_true()
	dispatcher.dispatch()
	assert_int(blocked.status).is_equal(TaskStatus.RUNNING)
	assert_str(blocked.assignedColonistId).is_not_empty()
	assert_str(blocked.assignedColonistId).is_not_equal(runnable.assignedColonistId)


# 缺食情境：F = 1、R = 1（另一人預留中），有一項未預留的 EAT；
# dispatch() → 該 EAT 為 CANCELED，不是 WAITING，waitingReason 為空。
# EAT 在可用量還是 1 時建立，之後唯一的一份被另一人預留。
func _eat_without_food_is_canceled_not_waiting() -> void:
	var station := Station.new(1)
	var c := _make_colonist("A")
	c.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [c])

	dispatcher.checkSelfCare("A")
	var eat := _find_task(dispatcher, TaskKind.EAT, "A")
	if not _all_present([eat]):
		return
	var other := station.reserveSupply(1)
	assert_object(other).is_not_null()
	assert_int(station.getSupply()["total"]).is_equal(1)
	assert_int(station.getSupply()["reserved"]).is_equal(1)

	dispatcher.dispatch()
	assert_int(eat.status).is_equal(TaskStatus.CANCELED)
	assert_int(eat.status).is_not_equal(TaskStatus.WAITING)
	assert_str(eat.waitingReason).is_equal("")
	assert_int(eat.reservedSupply).is_equal(0)
	assert_int(station.getSupply()["total"]).is_equal(1)
	assert_int(station.getSupply()["reserved"]).is_equal(1)


# TC-COL-23 / FR-COL-24（分派部分）
func test_dead_colonist_is_not_dispatched() -> void:
	_dead_colonist_gets_no_task()
	_running_task_of_dead_colonist_is_requeued()


# 情境一：HP 1、飽食度 0 的殖民者餓死後，不分派工作，也不建立進食、休息任務
func _dead_colonist_gets_no_task() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	c.hp = 1
	c.satiety = 0
	var dispatcher := TaskDispatcher.new(station, [c])

	var task := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1")
	if not _all_present([task]):
		return
	dispatcher.tick(1.0)

	c.updateVitals(3.0)
	assert_int(c.hp).is_equal(0)
	assert_bool(c.isAlive).is_false()

	dispatcher.dispatch()
	assert_int(task.status).is_equal(TaskStatus.QUEUED)
	assert_str(task.assignedColonistId).is_equal("")
	assert_object(c.currentTask).is_null()

	# 存活時，飽食度 0（物資 10）與壓力 38 會分別建立進食、休息任務
	c.stress = 38
	dispatcher.checkSelfCare("A")
	assert_int(_self_care_count(dispatcher)).is_equal(0)


# 情境二：執行中的殖民者死亡 → dispatch() 後工作退回 QUEUED、保留進度，
# 之後分派給另一名存活的殖民者。
# 乙一開始心理崩潰（不能接一般工作），所以退回的那次 dispatch() 不會馬上
# 交給乙，退回排隊的狀態可以單獨檢查。
func _running_task_of_dead_colonist_is_requeued() -> void:
	var station := Station.new(10)
	var a := _make_colonist("A")
	var b := _make_colonist("B")
	b.stress = 50
	var dispatcher := TaskDispatcher.new(station, [a, b])
	assert_bool(b.isCollapsed).is_true()

	var task := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 3)
	if not _all_present([task]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(a, task)
	task.progress = 0.4

	a.hp = 0
	assert_bool(a.isAlive).is_false()
	dispatcher.dispatch()
	assert_int(task.status).is_equal(TaskStatus.QUEUED)
	assert_str(task.assignedColonistId).is_equal("")
	assert_float(task.progress).is_equal_approx(0.4, 0.0001)

	# 乙壓力降到 20：崩潰解除（< 30），可以接一般工作
	b.stress = 20
	assert_bool(b.isCollapsed).is_false()
	dispatcher.dispatch()
	_assert_running(b, task)
	assert_float(task.progress).is_equal_approx(0.4, 0.0001)


# 審查人施家瑋提供（PR #30）
# FR-CTL-05 邊界：執行 3 時 4 生效 → 中斷
func test_priority_one_higher_interrupts() -> void:
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(Station.new(10), [c])
	var low := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 3)
	dispatcher.tick(1.0); dispatcher.dispatch()
	var high := dispatcher.submitPlayerTask(TaskKind.BUILD, "F2", 4)
	dispatcher.tick(1.0); dispatcher.dispatch()
	_assert_running(c, high)
	assert_int(low.status).is_equal(TaskStatus.PAUSED)


# 審查人施家瑋提供（PR #30）
# FR-COL-22：崩潰中的殖民者不會因中斷拿到新的一般工作
func test_collapsed_colonist_not_given_higher_work() -> void:
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(Station.new(10), [c])
	dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 2)
	dispatcher.tick(1.0); dispatcher.dispatch()
	c.stress = 50
	var high := dispatcher.submitPlayerTask(TaskKind.BUILD, "F2", 5)
	dispatcher.tick(1.0); dispatcher.dispatch()
	assert_int(high.status).is_equal(TaskStatus.QUEUED)
	assert_object(c.currentTask).is_not_same(high)


# 審查人施家瑋提供（PR #30）
# FR-CTL-05：同一次 dispatch() 可以中斷兩個人
func test_two_interruptions_in_one_dispatch() -> void:
	var a := _make_colonist("A"); var b := _make_colonist("B")
	var dispatcher := TaskDispatcher.new(Station.new(10), [a, b])
	var l1 := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 2)
	var l2 := dispatcher.submitPlayerTask(TaskKind.BUILD, "F2", 2)
	dispatcher.tick(1.0); dispatcher.dispatch()
	var h1 := dispatcher.submitPlayerTask(TaskKind.BUILD, "F3", 5)
	var h2 := dispatcher.submitPlayerTask(TaskKind.BUILD, "F4", 5)
	dispatcher.tick(1.0); dispatcher.dispatch()
	_assert_running(a, h1)
	_assert_running(b, h2)
	assert_int(l1.status).is_equal(TaskStatus.PAUSED)
	assert_int(l2.status).is_equal(TaskStatus.PAUSED)


# ---------------------------------------------------------------------------
# Follow-ups of the PR #30 and #31 reviews: paused REST, choosing the
# colonist, self-care order across colonists, and requested colonists.
# FR-CTL-06, FR-CTL-07, FR-CTL-10, FR-CTL-11, FR-COL-24, FR-COL-25,
# FR-STN-06, SDS 4.1.2. Written before the new dispatch rules are
# implemented, so the tests of new rules fail on the current TaskDispatcher.
#
# Agreed design used here, on top of the ones above:
# - dispatch() goes through the tasks in order and picks a colonist for each:
#   EAT and REST by creationOrder, to their idle owner; normal work by
#   priority, then creationOrder, to the idle colonist who can work with the
#   highest calculateEfficiency(task.kind), the first in colonists on a tie.
# - Work requested for a colonist who died, also before the work started,
#   becomes WAITING with
#   TaskDispatcher.WAITING_REASON_REQUESTED_COLONIST_DEAD, goes to nobody
#   else, and its farm has no operator any more.
# - cancelTask() on OPERATE work with a requested colonist releases the
#   operator of the farm.
# ---------------------------------------------------------------------------


## Expected waiting reason of work whose requested colonist died.
const REASON_REQUESTED_COLONIST_DEAD: String = "指定的殖民者已死亡"


## Number of tasks of [param kind] the dispatcher holds.
func _count_of_kind(dispatcher: TaskDispatcher, kind: int) -> int:
	var count := 0
	for task in dispatcher.getTasks():
		if task.kind == kind:
			count += 1
	return count


# FR-CTL-07、FR-COL-25
# 休息被 interruptAndSaveProgress() 暫停後，下一次 dispatch() 接著休息；
# 重複檢查也不會多一項 REST。
func test_paused_rest_is_resumed() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	c.stress = 38
	var dispatcher := TaskDispatcher.new(station, [c])

	dispatcher.checkSelfCare("A")
	var rest := _find_task(dispatcher, TaskKind.REST, "A")
	if not _all_present([rest]):
		return
	dispatcher.dispatch()
	_assert_running(c, rest)

	dispatcher.interruptAndSaveProgress(rest.id)
	assert_int(rest.status).is_equal(TaskStatus.PAUSED)
	assert_object(c.currentTask).is_null()

	dispatcher.dispatch()
	_assert_running(c, rest)
	assert_int(_count_of_kind(dispatcher, TaskKind.REST)).is_equal(1)
	dispatcher.checkSelfCare("A")
	assert_int(_count_of_kind(dispatcher, TaskKind.REST)).is_equal(1)


# SDS 4.1.2 步驟 4 / FR-CTL-11
func test_most_efficient_idle_colonist_is_chosen() -> void:
	_higher_skill_is_chosen()
	_same_efficiency_takes_first_in_array()
	_efficiency_counts_not_only_skill()


# 情境一：甲建造專長 0、乙建造專長 2 → 由乙執行。甲排在前面，
# 所以「照 colonists 順序拿工作」的分派會把工作給甲。
func _higher_skill_is_chosen() -> void:
	var station := Station.new(10)
	var a := _make_colonist("A")
	var b := _make_colonist("B")
	b.buildSkill = 2
	var dispatcher := TaskDispatcher.new(station, [a, b])

	var task := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1")
	if not _all_present([task]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(b, task)
	assert_object(a.currentTask).is_null()


# 情境二：專長相同 → 由 colonists 陣列中較前面的人執行。
# 陣列是 [B, A]，所以比的是陣列位置，不是 id。
func _same_efficiency_takes_first_in_array() -> void:
	var station := Station.new(10)
	var a := _make_colonist("A")
	var b := _make_colonist("B")
	a.buildSkill = 1
	b.buildSkill = 1
	var dispatcher := TaskDispatcher.new(station, [b, a])

	var task := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1")
	if not _all_present([task]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(b, task)
	assert_object(a.currentTask).is_null()


# 情境三：乙專長 2 但飽食度 4（0.8 × 1.2 = 0.96）、甲專長 0（1.0）→ 由甲執行。
# 乙排在前面，所以只看順序或只看專長的分派都會把工作給乙。
func _efficiency_counts_not_only_skill() -> void:
	var station := Station.new(10)
	var a := _make_colonist("A")
	var b := _make_colonist("B")
	b.buildSkill = 2
	b.satiety = 4
	var dispatcher := TaskDispatcher.new(station, [b, a])
	assert_float(a.calculateEfficiency(TaskKind.BUILD)).is_equal_approx(1.0, 0.0001)
	assert_float(b.calculateEfficiency(TaskKind.BUILD)).is_equal_approx(0.96, 0.0001)

	var task := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1")
	if not _all_present([task]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(a, task)
	assert_object(b.currentTask).is_null()


# FR-CTL-06
# 只有 1 份食物，colonists 是 [A, B]，B 的 EAT 先建立 → B 在吃，A 的 EAT 取消。
func test_self_care_across_colonists_by_creation_order() -> void:
	var station := Station.new(1)
	var a := _make_colonist("A")
	var b := _make_colonist("B")
	a.satiety = 8
	b.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [a, b])

	dispatcher.checkSelfCare("B")
	dispatcher.checkSelfCare("A")
	var eatA := _find_task(dispatcher, TaskKind.EAT, "A")
	var eatB := _find_task(dispatcher, TaskKind.EAT, "B")
	if not _all_present([eatA, eatB]):
		return
	assert_int(eatB.creationOrder).is_less(eatA.creationOrder)

	dispatcher.dispatch()
	_assert_running(b, eatB)
	assert_int(eatB.reservedSupply).is_equal(1)
	assert_int(eatA.status).is_equal(TaskStatus.CANCELED)
	assert_int(eatA.reservedSupply).is_equal(0)
	assert_object(a.currentTask).is_null()


# SDS 4.1.2 第 8 點 / FR-CTL-10、FR-COL-24
# 指定的殖民者死亡 → 工作 WAITING 並有原因，不交給別人，農田沒有操作者。
func test_requested_colonist_dead_task_waits() -> void:
	# 常數還不存在時，直接寫 TaskDispatcher.<常數> 會讓整個檔案無法解析，
	# 所以從常數表讀取。
	var constants := (TaskDispatcher as GDScript).get_script_constant_map()
	assert_str(str(constants.get("WAITING_REASON_REQUESTED_COLONIST_DEAD", ""))) \
			.is_equal(REASON_REQUESTED_COLONIST_DEAD)

	_requested_colonist_dies_while_working()
	_requested_colonist_dies_during_delay()


# 情境一：甲執行中死亡 → WAITING，閒置的乙不接手。
# 再 dispatch() 一次結果相同（農田可用也不會退回排隊）。
func _requested_colonist_dies_while_working() -> void:
	var station := Station.new(10)
	var farm := _place_farm(station, Vector2i(0, 0)) as ManualFacility
	var a := _make_colonist("A")
	var b := _make_colonist("B")
	var dispatcher := TaskDispatcher.new(station, [a, b])

	var task := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target_of(Vector2i(0, 0)), 3, "A")
	if not _all_present([task]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(a, task)
	assert_object(farm.operator).is_same(a)

	a.hp = 0
	assert_bool(a.isAlive).is_false()
	assert_bool(b.canAcceptNormalWork()).is_true()
	for i in 2:
		dispatcher.dispatch()
		assert_int(task.status).is_equal(TaskStatus.WAITING)
		assert_str(task.waitingReason).is_equal(REASON_REQUESTED_COLONIST_DEAD)
		assert_object(b.currentTask).is_null()
		assert_object(farm.operator).is_null()


# 情境二：指令延遲還沒過（0.5 秒）甲就死亡 → 下一次 dispatch() 就變 WAITING，
# 閒置的乙不接手；延遲時間過後再 dispatch() 結果相同。
func _requested_colonist_dies_during_delay() -> void:
	var station := Station.new(10)
	var farm := _place_farm(station, Vector2i(0, 0)) as ManualFacility
	var a := _make_colonist("A")
	var b := _make_colonist("B")
	var dispatcher := TaskDispatcher.new(station, [a, b])

	var task := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target_of(Vector2i(0, 0)), 3, "A")
	if not _all_present([task]):
		return
	dispatcher.tick(0.5)
	assert_int(task.status).is_equal(TaskStatus.PENDING_DELAY)
	assert_object(farm.operator).is_same(a)

	a.hp = 0
	assert_bool(a.isAlive).is_false()
	assert_bool(b.canAcceptNormalWork()).is_true()
	for i in 2:
		dispatcher.dispatch()
		assert_int(task.status).is_equal(TaskStatus.WAITING)
		assert_str(task.waitingReason).is_equal(REASON_REQUESTED_COLONIST_DEAD)
		assert_object(b.currentTask).is_null()
		assert_object(farm.operator).is_null()
		dispatcher.tick(1.0)


# FR-STN-06、FR-CTL-10
func test_operator_released_on_cancel() -> void:
	_cancel_before_dispatch_releases_operator()
	_cancel_while_operating_releases_operator()


# 情境一：指定甲操作農田後、分派前取消 → 農田沒有操作者
func _cancel_before_dispatch_releases_operator() -> void:
	var station := Station.new(10)
	var farm := _place_farm(station, Vector2i(0, 0)) as ManualFacility
	var a := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [a])

	var task := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target_of(Vector2i(0, 0)), 3, "A")
	if not _all_present([task]):
		return
	assert_object(farm.operator).is_same(a)

	dispatcher.cancelTask(task.id)
	assert_int(task.status).is_equal(TaskStatus.CANCELED)
	assert_object(farm.operator).is_null()


# 情境二：甲操作中取消 → 農田沒有操作者
func _cancel_while_operating_releases_operator() -> void:
	var station := Station.new(10)
	var farm := _place_farm(station, Vector2i(0, 0)) as ManualFacility
	var a := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [a])

	var task := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target_of(Vector2i(0, 0)), 3, "A")
	if not _all_present([task]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(a, task)
	assert_object(farm.operator).is_same(a)

	dispatcher.cancelTask(task.id)
	assert_int(task.status).is_equal(TaskStatus.CANCELED)
	assert_object(farm.operator).is_null()


# 審查人施家瑋提供（PR #35，AI 起草、施家瑋確認）
# FR-CTL-06：只有 1 份食物，忙碌的甲先產生 EAT、閒置的乙後產生 → 甲吃，乙的 EAT 取消
func test_busy_colonist_eats_first_when_its_task_is_earlier() -> void:
	var a := _make_colonist("A")
	var b := _make_colonist("B")
	var dispatcher := TaskDispatcher.new(Station.new(1), [a, b])
	var work := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1")
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(a, work)
	a.satiety = 8
	b.satiety = 8
	dispatcher.checkSelfCare("A")
	dispatcher.checkSelfCare("B")
	var eatA := _find_task(dispatcher, TaskKind.EAT, "A")
	var eatB := _find_task(dispatcher, TaskKind.EAT, "B")

	dispatcher.dispatch()
	_assert_running(a, eatA)
	_assert_running(b, work)
	assert_int(eatB.status).is_equal(TaskStatus.CANCELED)


# 審查人施家瑋提供（PR #35，AI 起草、施家瑋確認）
# FR-STN-06：甲死後農田改派給乙，甲留下的 WAITING 工作不能在下一次 dispatch() 把乙踢掉
func test_waiting_task_of_dead_keeps_new_operator() -> void:
	var station := Station.new(10)
	var farm := _place_farm(station, Vector2i(0, 0)) as ManualFacility
	var a := _make_colonist("A")
	var b := _make_colonist("B")
	var dispatcher := TaskDispatcher.new(station, [a, b])
	var old := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target_of(Vector2i(0, 0)), 3, "A")
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	old.progress = 0.4
	a.hp = 0
	dispatcher.dispatch()
	assert_int(old.status).is_equal(TaskStatus.WAITING)
	assert_float(old.progress).is_equal_approx(0.4, 0.0001)

	var next := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target_of(Vector2i(0, 0)), 3, "B")
	assert_object(next).is_not_null()
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(b, next)
	assert_object(farm.operator).is_same(b)
