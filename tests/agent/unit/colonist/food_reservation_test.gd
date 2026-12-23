# Agent-written tests (Claude Code) for settling a food reservation:
# TC-COL-25 (FR-COL-27, FR-COL-24). Written before eating and food
# reservations are implemented, so they fail on the current TaskDispatcher.
#
# Agreed design used here:
# - dispatch() starts eating by calling station.reserveSupply(1); the EAT
#   task is then RUNNING with task.reservedSupply = 1.
# - tick(delta) settles a RUNNING EAT task after 8 s: F - 1, R - 1,
#   satiety + 12 (max 30), task COMPLETED.
# - A colonist who dies while eating (found by the next dispatch()) or whose
#   EAT task is canceled with cancelTask() gives the reservation back
#   (R - 1, F unchanged); satiety does not change.
# - settleReservation(taskId, outcome) returns a bool; outcome is
#   TaskDispatcher.ReservationOutcome.CONSUME or RELEASE. When there is no
#   reservation left to settle (already settled, or never made) it returns
#   false and F, R do not change.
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


## Asserts the station supply is F = [param total], R = [param reserved].
func _assert_supply(station: Station, total: int, reserved: int) -> void:
	var supply := station.getSupply()
	assert_int(supply["total"]).is_equal(total)
	assert_int(supply["reserved"]).is_equal(reserved)
	assert_int(supply["available"]).is_equal(total - reserved)


## Builds the common start: F = 2, colonist "A" with satiety 8 has reserved
## 1 unit and is eating (F = 2, R = 1). Returns [station, colonist,
## dispatcher, eat task]; the task is null when no EAT task was created.
func _start_eating() -> Array:
	var station := Station.new(2)
	var c := _make_colonist("A")
	c.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [c])

	dispatcher.checkSelfCare("A")
	var eat := _find_task(dispatcher, TaskKind.EAT, "A")
	assert_object(eat).is_not_null()
	if eat != null:
		dispatcher.dispatch()
		assert_object(c.currentTask).is_same(eat)
		assert_int(eat.status).is_equal(TaskStatus.RUNNING)
		assert_int(eat.reservedSupply).is_equal(1)
		_assert_supply(station, 2, 1)
		assert_int(c.satiety).is_equal(8)
	return [station, c, dispatcher, eat]


# TC-COL-25 / FR-COL-27
func test_reservation_settlement() -> void:
	_completed_eating_consumes()
	_death_while_eating_releases()
	_cancel_while_eating_releases()
	_invalid_outcome_keeps_reservation()


# 情境一：完成 → F = 1、R = 0、A = 1；飽食度 20。
# 再結算一次（CONSUME）→ false，F、R 不變（不會重複消耗）。
func _completed_eating_consumes() -> void:
	var setup := _start_eating()
	var station: Station = setup[0]
	var c: Colonist = setup[1]
	var dispatcher: TaskDispatcher = setup[2]
	var eat: Task = setup[3]
	if eat == null:
		return

	dispatcher.tick(8.0)
	assert_int(eat.status).is_equal(TaskStatus.COMPLETED)
	assert_int(c.satiety).is_equal(20)
	_assert_supply(station, 1, 0)
	assert_int(eat.reservedSupply).is_equal(0)

	var settled := dispatcher.settleReservation(eat.id, TaskDispatcher.ReservationOutcome.CONSUME)
	assert_bool(settled).is_false()
	_assert_supply(station, 1, 0)


# 情境二：進食 4 秒後死亡（hp = 0 後 dispatch()）→ F = 2、R = 0、A = 2；
# 飽食度不增加。再結算一次（CONSUME）→ false，F、R 不變（不會再消耗同份食物）。
func _death_while_eating_releases() -> void:
	var setup := _start_eating()
	var station: Station = setup[0]
	var c: Colonist = setup[1]
	var dispatcher: TaskDispatcher = setup[2]
	var eat: Task = setup[3]
	if eat == null:
		return

	dispatcher.tick(4.0)
	c.hp = 0
	assert_bool(c.isAlive).is_false()
	dispatcher.dispatch()
	_assert_supply(station, 2, 0)
	assert_int(eat.reservedSupply).is_equal(0)
	assert_int(c.satiety).is_equal(8)
	# 死者未完成的 EAT 會被取消（既有 FR-COL-24 分派規則）
	assert_int(eat.status).is_equal(TaskStatus.CANCELED)

	# 剩下的 4 秒過去也不會完成這次進食
	dispatcher.tick(8.0)
	assert_int(c.satiety).is_equal(8)
	_assert_supply(station, 2, 0)

	var settled := dispatcher.settleReservation(eat.id, TaskDispatcher.ReservationOutcome.CONSUME)
	assert_bool(settled).is_false()
	_assert_supply(station, 2, 0)


# 情境三：進食 4 秒後被取消（cancelTask）→ F = 2、R = 0、A = 2；飽食度不增加。
# 再結算一次（RELEASE）→ false，F、R 不變（不會重複釋放）。
func _cancel_while_eating_releases() -> void:
	var setup := _start_eating()
	var station: Station = setup[0]
	var c: Colonist = setup[1]
	var dispatcher: TaskDispatcher = setup[2]
	var eat: Task = setup[3]
	if eat == null:
		return

	dispatcher.tick(4.0)
	dispatcher.cancelTask(eat.id)
	assert_int(eat.status).is_equal(TaskStatus.CANCELED)
	_assert_supply(station, 2, 0)
	assert_int(eat.reservedSupply).is_equal(0)
	assert_int(c.satiety).is_equal(8)

	dispatcher.tick(8.0)
	assert_int(c.satiety).is_equal(8)
	_assert_supply(station, 2, 0)

	var settled := dispatcher.settleReservation(eat.id, TaskDispatcher.ReservationOutcome.RELEASE)
	assert_bool(settled).is_false()
	_assert_supply(station, 2, 0)


# 情境四：不合法的 outcome（99）→ false，F、R 不變，預留還在；
# 之後正常完成進食仍會消耗：F = 1、R = 0，飽食度 20。
func _invalid_outcome_keeps_reservation() -> void:
	var setup := _start_eating()
	var station: Station = setup[0]
	var c: Colonist = setup[1]
	var dispatcher: TaskDispatcher = setup[2]
	var eat: Task = setup[3]
	if eat == null:
		return

	var settled := dispatcher.settleReservation(eat.id, 99)
	assert_bool(settled).is_false()
	_assert_supply(station, 2, 1)
	assert_int(eat.reservedSupply).is_equal(1)

	dispatcher.tick(8.0)
	assert_int(eat.status).is_equal(TaskStatus.COMPLETED)
	assert_int(c.satiety).is_equal(20)
	_assert_supply(station, 1, 0)
	assert_int(eat.reservedSupply).is_equal(0)
