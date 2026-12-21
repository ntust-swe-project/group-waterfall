# Agent-written tests (Claude Code) for dispatching automatic self-care
# tasks: TC-COL-14 (FR-COL-14, FR-CTL-03, FR-CTL-05, FR-CTL-12). Written
# before eating and food reservations are implemented, so they fail on the
# current TaskDispatcher.
#
# Agreed design used here:
# - dispatch() starts eating by calling station.reserveSupply(1): on success
#   the EAT task is RUNNING with task.reservedSupply = 1, on failure it
#   becomes CANCELED (not WAITING).
# - Eating may interrupt normal work, also priority 5 (FR-COL-14); the
#   interrupted work becomes PAUSED.
# - tick(delta) settles a RUNNING EAT task after 8 s: F - 1, R - 1,
#   satiety + 12 (max 30), task COMPLETED.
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


## Asserts every entry of [param tasks] is not null and returns whether
## all of them were present, so the caller can stop before using them.
func _all_present(tasks: Array) -> bool:
	var ok := true
	for task in tasks:
		assert_object(task).is_not_null()
		if task == null:
			ok = false
	return ok


## Asserts the station supply is F = [param total], R = [param reserved].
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


# TC-COL-14 / FR-COL-14
func test_self_care_priority_and_cancel() -> void:
	_eat_interrupts_priority_5_work()
	_unreserved_eat_is_canceled_when_food_runs_out()


# 情境一：執行優先度 5 的一般工作時飽食度降到 8 → 改執行 EAT；
# 一般工作 PAUSED；EAT 的 priority = 5。
func _eat_interrupts_priority_5_work() -> void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	var work := dispatcher.submitPlayerTask(TaskKind.BUILD, "F1", 5)
	if not _all_present([work]):
		return
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	_assert_running(c, work)

	c.satiety = 8
	dispatcher.checkSelfCare("A")
	var eat := _find_task(dispatcher, TaskKind.EAT, "A")
	if not _all_present([eat]):
		return
	assert_int(eat.priority).is_equal(5)

	dispatcher.dispatch()
	_assert_running(c, eat)
	assert_int(eat.reservedSupply).is_equal(1)
	assert_int(work.status).is_equal(TaskStatus.PAUSED)
	assert_int(eat.priority).is_equal(5)
	_assert_supply(station, 10, 1)


# 情境二：F = 1。甲已預留並在進食（R = 1、A = 0）；乙飽食度 8，
# 有一項在甲開始進食前（可用量還是 1）建立、尚未預留的 EAT。
# dispatch() → 乙的 EAT 為 CANCELED（不是 WAITING）；甲繼續進食；
# 甲完成後 F = 0、R = 0。
#
# 為了讓甲先開始進食、乙的 EAT 還留在佇列，甲開始進食那次 dispatch()
# 暫時只把甲交給分派系統（colonists 是公開欄位），之後再把乙放回來。
func _unreserved_eat_is_canceled_when_food_runs_out() -> void:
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

	# 甲開始進食：F = 1、R = 1、A = 0；乙的 EAT 仍未預留
	dispatcher.colonists = [a]
	dispatcher.dispatch()
	dispatcher.colonists = [a, b]
	_assert_running(a, eatA)
	assert_int(eatA.reservedSupply).is_equal(1)
	assert_int(eatB.status).is_equal(TaskStatus.QUEUED)
	assert_int(eatB.reservedSupply).is_equal(0)
	_assert_supply(station, 1, 1)

	# 可用量 0 時重新分派
	dispatcher.dispatch()
	assert_int(eatB.status).is_equal(TaskStatus.CANCELED)
	assert_int(eatB.status).is_not_equal(TaskStatus.WAITING)
	assert_str(eatB.waitingReason).is_equal("")
	assert_int(eatB.reservedSupply).is_equal(0)
	var bEating := b.currentTask == eatB and eatB.status == TaskStatus.RUNNING
	assert_bool(bEating).is_false()
	# 甲繼續進食，不因 A = 0 被取消
	_assert_running(a, eatA)
	_assert_supply(station, 1, 1)

	# 甲完成進食
	dispatcher.tick(8.0)
	assert_int(eatA.status).is_equal(TaskStatus.COMPLETED)
	assert_int(a.satiety).is_equal(20)
	assert_int(b.satiety).is_equal(8)
	_assert_supply(station, 0, 0)
