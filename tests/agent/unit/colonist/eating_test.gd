# Agent-written tests (Claude Code) for eating: TC-COL-10 (FR-COL-10,
# FR-COL-26). Written before eating and food reservations are implemented,
# so they fail on the current TaskDispatcher.
#
# Agreed design used here:
# - "Start eating": dispatch() hands the EAT task to its colonist and first
#   calls station.reserveSupply(1). On success the task is RUNNING and
#   task.reservedSupply = 1; on failure the EAT task becomes CANCELED (not
#   WAITING).
# - TaskDispatcher.tick(delta) moves eating on. Once a RUNNING EAT task has
#   run 8 s it is settled: the reservation is consumed (F - 1, R - 1), the
#   colonist gets +12 satiety (max 30) and the task is COMPLETED. Before 8 s
#   satiety does not change. tick() does not call updateVitals().
# - F, R and A are read from station.getSupply()["total"], ["reserved"] and
#   ["available"].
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


# TC-COL-10 / FR-COL-10
func test_eating_takes_8_seconds() -> void:
	_eating_completes_after_8_seconds()
	_satiety_is_capped_at_30()
	_cannot_start_without_available_food()


# 情境一：F = 2、R = 0、飽食度 8。開始進食 → F = 2、R = 1；
# tick 7 秒 → 飽食度仍 8、F = 2；再 tick 1 秒 → F = 1、R = 0、飽食度 20。
func _eating_completes_after_8_seconds() -> void:
	var station := Station.new(2)
	var c := _make_colonist("A")
	c.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [c])

	dispatcher.checkSelfCare("A")
	var eat := _find_task(dispatcher, TaskKind.EAT, "A")
	assert_object(eat).is_not_null()
	if eat == null:
		return

	# 開始進食：先預留 1 單位，不扣總量
	dispatcher.dispatch()
	assert_object(c.currentTask).is_same(eat)
	assert_int(eat.status).is_equal(TaskStatus.RUNNING)
	assert_int(eat.reservedSupply).is_equal(1)
	_assert_supply(station, 2, 1)
	assert_int(c.satiety).is_equal(8)

	# 第 7 秒：還沒吃完，飽食度與物資都不變
	dispatcher.tick(7.0)
	assert_int(eat.status).is_equal(TaskStatus.RUNNING)
	assert_int(c.satiety).is_equal(8)
	_assert_supply(station, 2, 1)

	# 第 8 秒：吃完，消耗預留並增加 12 點飽食度
	dispatcher.tick(1.0)
	assert_int(eat.status).is_equal(TaskStatus.COMPLETED)
	assert_int(c.satiety).is_equal(20)
	_assert_supply(station, 1, 0)


# 情境二：飽食度 25 的殖民者完成進食 → 30（上限），不是 37。
# 進食任務只在飽食度 ≤ 8 時建立，所以先以 8 開始進食，再把飽食度設為 25。
func _satiety_is_capped_at_30() -> void:
	var station := Station.new(2)
	var c := _make_colonist("A")
	c.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [c])

	dispatcher.checkSelfCare("A")
	var eat := _find_task(dispatcher, TaskKind.EAT, "A")
	assert_object(eat).is_not_null()
	if eat == null:
		return
	dispatcher.dispatch()
	assert_int(eat.status).is_equal(TaskStatus.RUNNING)
	_assert_supply(station, 2, 1)

	c.satiety = 25
	dispatcher.tick(8.0)
	assert_int(eat.status).is_equal(TaskStatus.COMPLETED)
	assert_int(c.satiety).is_equal(30)
	_assert_supply(station, 1, 0)


# 情境三：可用物資 0 時嘗試開始進食 → 無法開始；飽食度、F、R 不變。
# 進食任務在可用量還是 1 時建立，之後唯一的一份被別人預留（A = 0），
# 再 dispatch()：預留失敗，這項 EAT 取消（不是 WAITING）。
func _cannot_start_without_available_food() -> void:
	var station := Station.new(1)
	var c := _make_colonist("A")
	c.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [c])

	dispatcher.checkSelfCare("A")
	var eat := _find_task(dispatcher, TaskKind.EAT, "A")
	assert_object(eat).is_not_null()
	if eat == null:
		return

	var other := station.reserveSupply(1)
	assert_object(other).is_not_null()
	_assert_supply(station, 1, 1)

	dispatcher.dispatch()
	assert_int(eat.status).is_equal(TaskStatus.CANCELED)
	assert_int(eat.reservedSupply).is_equal(0)
	var eating := c.currentTask == eat and eat.status == TaskStatus.RUNNING
	assert_bool(eating).is_false()
	assert_int(c.satiety).is_equal(8)
	_assert_supply(station, 1, 1)

	# 時間經過也不會因這項 EAT 增加飽食度或動到物資
	dispatcher.tick(8.0)
	assert_int(c.satiety).is_equal(8)
	_assert_supply(station, 1, 1)
