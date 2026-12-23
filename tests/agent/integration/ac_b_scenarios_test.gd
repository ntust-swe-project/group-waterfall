# Agent-written acceptance tests (Claude Code) for the B chapter scenarios of
# SRS §3.5: AC-B-01～07 and AC-B-09 (TC-ACB-01～07, 09). AC-B-08 (UI) and
# AC-B-10 (UI while waiting) are not covered here. Written before eating and
# food reservations are implemented, so most of them fail on the current
# TaskDispatcher; AC-B-07 only uses collapse and interruption, which exist
# already.
#
# Agreed design used here:
# - dispatch() starts eating by calling station.reserveSupply(1): on success
#   the EAT task is RUNNING with task.reservedSupply = 1, on failure it
#   becomes CANCELED (not WAITING).
# - tick(delta) settles a RUNNING EAT task after 8 s: F - 1, R - 1,
#   satiety + 12 (max 30), task COMPLETED. tick() does not call
#   updateVitals().
# - Death while eating (found by the next dispatch()) or cancelTask() gives
#   the reservation back: R - 1, F unchanged, satiety unchanged.
# - settleReservation(taskId, outcome) returns false and changes nothing
#   when there is no reservation left to settle.
# - Station has no public way to add supply, so "F = 0 refilled to F = 1"
#   (AC-B-05) is played as: reserveSupply(1) holds the only unit (A = 0),
#   releaseSupply() later frees it (A = 1).
extends GdUnitTestSuite


func _make_colonist(colonistId: String) -> Colonist:
	var colonist := Colonist.new()
	colonist.id = colonistId
	colonist.hp = 100
	colonist.satiety = 30
	colonist.stress = 0
	return colonist


## The first task of [param kind] owned by [param colonistId], or null.
func _find_task(dispatcher: TaskDispatcher, kind: int, colonistId: String) -> Task:
	for task in dispatcher.getTasks():
		if task.kind == kind and task.assignedColonistId == colonistId:
			return task
	return null


## Tasks of [param kind] owned by [param colonistId].
func _tasks_of(dispatcher: TaskDispatcher, kind: int, colonistId: String) -> Array[Task]:
	var found: Array[Task] = []
	for task in dispatcher.getTasks():
		if task.kind == kind and task.assignedColonistId == colonistId:
			found.append(task)
	return found


## Unfinished (not COMPLETED, not CANCELED) tasks of [param kind] owned by
## [param colonistId].
func _unfinished_count(dispatcher: TaskDispatcher, kind: int, colonistId: String) -> int:
	var n := 0
	for task in _tasks_of(dispatcher, kind, colonistId):
		if task.status not in [TaskStatus.COMPLETED, TaskStatus.CANCELED]:
			n += 1
	return n


## Asserts every entry of [param tasks] is not null and returns whether
## all of them were present, so the caller can stop before using them.
func _all_present(tasks: Array) -> bool:
	var ok := true
	for task in tasks:
		assert_object(task).is_not_null()
		if task == null:
			ok = false
	return ok


## Asserts the station supply is F = [param total], R = [param reserved],
## A = F - R.
func _assert_supply(station: Station, total: int, reserved: int) -> void:
	var supply := station.getSupply()
	assert_int(supply["total"]).is_equal(total)
	assert_int(supply["reserved"]).is_equal(reserved)
	assert_int(supply["available"]).is_equal(total - reserved)


## Asserts [param colonist] is now running [param task].
func _assert_running(colonist: Colonist, task: Task) -> void:
	assert_object(colonist.currentTask).is_same(task)
	assert_int(task.status).is_equal(TaskStatus.RUNNING)
	assert_str(task.assignedColonistId).is_equal(colonist.id)


## Creates the EAT task of [param colonist] (satiety must be ≤ 8) and starts
## it with dispatch(). Returns the task, or null when none was created.
func _start_eating(dispatcher: TaskDispatcher, colonist: Colonist) -> Task:
	dispatcher.checkSelfCare(colonist.id)
	var eat := _find_task(dispatcher, TaskKind.EAT, colonist.id)
	if not _all_present([eat]):
		return null
	dispatcher.dispatch()
	_assert_running(colonist, eat)
	assert_int(eat.reservedSupply).is_equal(1)
	return eat


# TC-ACB-01 / AC-B-01（FR-COL-10、FR-COL-26、FR-COL-27）
# F = 2、R = 0、飽食度 8：開始後 F = 2、R = 1、A = 1；第 7 秒飽食度未增加；
# 第 8 秒 F = 1、R = 0、A = 1，飽食度 20。
func test_ac_b_01() -> void:
	var station := Station.new(2)
	var c := _make_colonist("A")
	c.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [c])
	_assert_supply(station, 2, 0)

	var eat := _start_eating(dispatcher, c)
	if eat == null:
		return
	_assert_supply(station, 2, 1)

	dispatcher.tick(7.0)
	assert_int(c.satiety).is_equal(8)
	assert_int(eat.status).is_equal(TaskStatus.RUNNING)
	_assert_supply(station, 2, 1)

	dispatcher.tick(1.0)
	assert_int(eat.status).is_equal(TaskStatus.COMPLETED)
	assert_int(c.satiety).is_equal(20)
	_assert_supply(station, 1, 0)


# TC-ACB-02 / AC-B-02（FR-COL-13、FR-COL-14、FR-COL-26）
# F = 1、R = 0、兩人飽食度 8，同一次 dispatch() 嘗試開始進食：
# 恰好一人預留並進食；F = 1、R = 1、A = 0；另一人的任務取消而非等待。
func test_ac_b_02() -> void:
	var station := Station.new(1)
	var a := _make_colonist("A")
	var b := _make_colonist("B")
	a.satiety = 8
	b.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [a, b])

	dispatcher.checkSelfCare("A")
	dispatcher.checkSelfCare("B")
	var eatA := _find_task(dispatcher, TaskKind.EAT, "A")
	var eatB := _find_task(dispatcher, TaskKind.EAT, "B")
	if not _all_present([eatA, eatB]):
		return

	dispatcher.dispatch()

	var running := 0
	var canceled := 0
	var eaters := {eatA: a, eatB: b}
	for eat: Task in eaters:
		var holder: Colonist = eaters[eat]
		assert_int(eat.status).is_not_equal(TaskStatus.WAITING)
		if eat.status == TaskStatus.RUNNING:
			running += 1
			assert_object(holder.currentTask).is_same(eat)
			assert_int(eat.reservedSupply).is_equal(1)
		elif eat.status == TaskStatus.CANCELED:
			canceled += 1
			assert_int(eat.reservedSupply).is_equal(0)
			assert_str(eat.waitingReason).is_equal("")
			var stillEating := holder.currentTask == eat and eat.status == TaskStatus.RUNNING
			assert_bool(stillEating).is_false()
	assert_int(running).is_equal(1)
	assert_int(canceled).is_equal(1)
	_assert_supply(station, 1, 1)


# TC-ACB-03 / AC-B-03（FR-COL-10、FR-COL-14、FR-COL-27）
# F = 1、R = 1：甲正在進食，乙有尚未預留的 EAT（在甲開始前建立）。
# A = 0 時重新分派 → 甲不被取消；乙的任務取消；甲完成後 F = 0、R = 0，
# 甲飽食度增加 12。
#
# 甲開始進食那次 dispatch() 暫時只把甲交給分派系統（colonists 是公開
# 欄位），讓乙的 EAT 保持未預留，之後再把乙放回來。
func test_ac_b_03() -> void:
	var station := Station.new(1)
	var a := _make_colonist("A")
	var b := _make_colonist("B")
	a.satiety = 8
	b.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [a, b])

	dispatcher.checkSelfCare("A")
	dispatcher.checkSelfCare("B")
	var eatA := _find_task(dispatcher, TaskKind.EAT, "A")
	var eatB := _find_task(dispatcher, TaskKind.EAT, "B")
	if not _all_present([eatA, eatB]):
		return

	dispatcher.colonists = [a]
	dispatcher.dispatch()
	dispatcher.colonists = [a, b]
	_assert_running(a, eatA)
	assert_int(eatB.reservedSupply).is_equal(0)
	_assert_supply(station, 1, 1)
	var satietyBefore := a.satiety

	dispatcher.dispatch()
	_assert_running(a, eatA)
	assert_int(eatB.status).is_equal(TaskStatus.CANCELED)
	assert_str(eatB.waitingReason).is_equal("")
	_assert_supply(station, 1, 1)

	dispatcher.tick(8.0)
	assert_int(eatA.status).is_equal(TaskStatus.COMPLETED)
	assert_int(a.satiety).is_equal(satietyBefore + 12)
	_assert_supply(station, 0, 0)


# TC-ACB-04 / AC-B-04（FR-COL-24、FR-COL-27）
# F = 2、R = 1、甲進食 4 秒未完成時死亡 → F 仍 2、R = 0、A = 2；
# 飽食度不增加；同份食物不會再被消耗。
func test_ac_b_04() -> void:
	var station := Station.new(2)
	var c := _make_colonist("A")
	c.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [c])

	var eat := _start_eating(dispatcher, c)
	if eat == null:
		return
	_assert_supply(station, 2, 1)
	dispatcher.tick(4.0)

	c.hp = 0
	assert_bool(c.isAlive).is_false()
	dispatcher.dispatch()
	_assert_supply(station, 2, 0)
	assert_int(c.satiety).is_equal(8)

	# 不會再次消耗：時間繼續走、或再結算一次，F、R 都不變
	dispatcher.tick(8.0)
	assert_int(c.satiety).is_equal(8)
	_assert_supply(station, 2, 0)
	var settled := dispatcher.settleReservation(eat.id, TaskDispatcher.ReservationOutcome.CONSUME)
	assert_bool(settled).is_false()
	_assert_supply(station, 2, 0)


# TC-ACB-05 / AC-B-05（FR-COL-13、FR-COL-14、FR-CTL-12）
# 可用量 0、飽食度 8 → 缺食期間沒有等待中的自動進食任務；
# 可用量變成 1 後重檢 → 可建立任務並成功預留；同一人不重複建立有效進食任務。
# 「F = 0 補充為 F = 1」以 reserveSupply 占住唯一一份、releaseSupply 釋放模擬。
func test_ac_b_05() -> void:
	var station := Station.new(1)
	var held := station.reserveSupply(1)
	assert_object(held).is_not_null()
	_assert_supply(station, 1, 1)

	var c := _make_colonist("A")
	c.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [c])

	# 缺食期間：沒有進食任務，更沒有等待中的
	dispatcher.checkSelfCare("A")
	dispatcher.dispatch()
	for pending in _tasks_of(dispatcher, TaskKind.EAT, "A"):
		assert_int(pending.status).is_not_equal(TaskStatus.WAITING)
	assert_int(_unfinished_count(dispatcher, TaskKind.EAT, "A")).is_equal(0)

	# 可用量變成 1，重檢任務
	assert_bool(station.releaseSupply(held)).is_true()
	_assert_supply(station, 1, 0)
	dispatcher.checkSelfCare("A")
	dispatcher.checkSelfCare("A")
	assert_int(_unfinished_count(dispatcher, TaskKind.EAT, "A")).is_equal(1)
	var eat := _find_task(dispatcher, TaskKind.EAT, "A")
	if not _all_present([eat]):
		return

	dispatcher.dispatch()
	_assert_running(c, eat)
	assert_int(eat.reservedSupply).is_equal(1)
	_assert_supply(station, 1, 1)

	# 正在進食時再檢查，也不會多一項有效的進食任務
	dispatcher.checkSelfCare("A")
	assert_int(_unfinished_count(dispatcher, TaskKind.EAT, "A")).is_equal(1)


# TC-ACB-06 / AC-B-06（FR-COL-03、FR-COL-10、FR-COL-27）
# 已有合法預留、飽食度 25 → 完成 8 秒進食後食物只消耗一次，飽食度 30（不是 37）；
# 完成前飽食度不因進食增加。進食任務只在飽食度 ≤ 8 時建立，
# 所以先以 8 開始進食，再把飽食度設為 25。
func test_ac_b_06() -> void:
	var station := Station.new(2)
	var c := _make_colonist("A")
	c.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [c])

	var eat := _start_eating(dispatcher, c)
	if eat == null:
		return
	_assert_supply(station, 2, 1)
	c.satiety = 25

	dispatcher.tick(7.0)
	assert_int(c.satiety).is_equal(25)
	_assert_supply(station, 2, 1)

	dispatcher.tick(1.0)
	assert_int(eat.status).is_equal(TaskStatus.COMPLETED)
	assert_int(c.satiety).is_equal(30)
	_assert_supply(station, 1, 0)

	# 只消耗一次：之後時間繼續走，物資不再減少
	dispatcher.tick(8.0)
	_assert_supply(station, 1, 0)


# TC-ACB-07 / AC-B-07（FR-COL-23、FR-COL-25、FR-CTL-05、FR-CTL-07）
# 一般優先度 5 工作、進度 60%；壓力瞬間升到 50 → 崩潰，自動休息中斷工作；
# 壓力 50→30→29→20：原工作保留 60%；29 時解除崩潰但仍在休息；
# 休息到 20 後恢復原工作，進度仍 60%。
# 壓力下降用 updateVitals() 推進休息時間（每 5 秒 −1）。
func test_ac_b_07() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	var work := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 5)
	if not _all_present([work]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(c, work)
	work.progress = 0.6

	c.stress = 50
	assert_bool(c.isCollapsed).is_true()
	dispatcher.checkSelfCare("A")
	var rest := _find_task(dispatcher, TaskKind.REST, "A")
	if not _all_present([rest]):
		return
	dispatcher.dispatch()
	_assert_running(c, rest)
	assert_int(work.status).is_equal(TaskStatus.PAUSED)
	assert_float(work.progress).is_equal_approx(0.6, 0.0001)

	# 50 → 30：休息 100 秒，仍崩潰（解除門檻是 < 30）
	c.updateVitals(100.0)
	assert_int(c.stress).is_equal(30)
	assert_bool(c.isCollapsed).is_true()
	assert_int(rest.status).is_equal(TaskStatus.RUNNING)

	# 30 → 29：解除崩潰，但休息還沒完成，不回去工作
	c.updateVitals(5.0)
	assert_int(c.stress).is_equal(29)
	assert_bool(c.isCollapsed).is_false()
	assert_int(rest.status).is_equal(TaskStatus.RUNNING)
	dispatcher.dispatch()
	_assert_running(c, rest)
	assert_int(work.status).is_equal(TaskStatus.PAUSED)

	# 29 → 20：休息完成，恢復原工作，進度仍 60%
	c.updateVitals(45.0)
	assert_int(c.stress).is_equal(20)
	assert_int(rest.status).is_equal(TaskStatus.COMPLETED)
	dispatcher.dispatch()
	_assert_running(c, work)
	assert_float(work.progress).is_equal_approx(0.6, 0.0001)


# TC-ACB-09 / AC-B-09（FR-COL-10、FR-COL-27）
# F = 2、R = 1、已預留並進食 4 秒未完成 → 玩家取消：F 維持 2、R = 0、A = 2；
# 飽食度不增加；不會重複釋放或消耗食物。
func test_ac_b_09() -> void:
	var station := Station.new(2)
	var c := _make_colonist("A")
	c.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [c])

	var eat := _start_eating(dispatcher, c)
	if eat == null:
		return
	_assert_supply(station, 2, 1)

	dispatcher.tick(4.0)
	assert_int(c.satiety).is_equal(8)
	dispatcher.cancelTask(eat.id)
	assert_int(eat.status).is_equal(TaskStatus.CANCELED)
	_assert_supply(station, 2, 0)
	assert_int(c.satiety).is_equal(8)

	dispatcher.tick(8.0)
	assert_int(c.satiety).is_equal(8)
	_assert_supply(station, 2, 0)

	var released := dispatcher.settleReservation(eat.id, TaskDispatcher.ReservationOutcome.RELEASE)
	assert_bool(released).is_false()
	_assert_supply(station, 2, 0)
	var consumed := dispatcher.settleReservation(eat.id, TaskDispatcher.ReservationOutcome.CONSUME)
	assert_bool(consumed).is_false()
	_assert_supply(station, 2, 0)


# 審查人施家瑋提供（PR #31）
# 主迴圈是 updateVitals() → tick() → dispatch()：死亡後、dispatch() 之前的 tick() 也不能把飯吃完（FR-COL-24、FR-COL-27）。
func test_dead_eater_does_not_finish_before_dispatch() -> void:
	var station := Station.new(2)
	var c := _make_colonist("A")
	c.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [c])
	var eat := _start_eating(dispatcher, c)
	if eat == null:
		return
	dispatcher.tick(4.0)

	c.hp = 0
	dispatcher.tick(4.0)
	assert_int(eat.status).is_not_equal(TaskStatus.COMPLETED)
	assert_int(c.satiety).is_equal(8)
	_assert_supply(station, 2, 1)

	dispatcher.dispatch()
	assert_int(eat.status).is_equal(TaskStatus.CANCELED)
	_assert_supply(station, 2, 0)


# 審查人施家瑋提供（PR #31）
# 已預留的 EAT 被暫停後，可用量 0 時仍接著吃完，不再預留一次、也不取消（FR-COL-14）。
func test_paused_eat_keeps_its_reservation() -> void:
	var station := Station.new(1)
	var c := _make_colonist("A")
	c.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [c])
	var eat := _start_eating(dispatcher, c)
	if eat == null:
		return
	dispatcher.tick(4.0)
	dispatcher.interruptAndSaveProgress(eat.id)
	assert_int(eat.status).is_equal(TaskStatus.PAUSED)

	dispatcher.dispatch()
	_assert_running(c, eat)
	_assert_supply(station, 1, 1)
	dispatcher.tick(4.0)
	assert_int(eat.status).is_equal(TaskStatus.COMPLETED)
	assert_int(c.satiety).is_equal(20)
	_assert_supply(station, 0, 0)
