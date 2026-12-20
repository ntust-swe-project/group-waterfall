# Human-written tests for automatic self-care tasks (SRS 3.4, 3.5).
extends GdUnitTestSuite


func _make_colonist(colonistId: String) -> Colonist:
	var colonist := Colonist.new()
	colonist.id = colonistId
	colonist.hp = 100
	colonist.satiety = 30
	colonist.stress = 0
	return colonist


## How many tasks of [param kind] [param dispatcher] has for [param colonistId].
func _count(dispatcher: TaskDispatcher, kind: int, colonistId: String) -> int:
	var n := 0
	for task in dispatcher.getTasks():
		if task.kind == kind and task.assignedColonistId == colonistId:
			n += 1
	return n

#TC-COL-13 / FR-COL-13
func test_auto_eat_task_creation()->void:
	_eat_threshold_and_no_duplicates()
	_eat_after_reservation_released()


# 情境 1：F = 1、R = 0
func _eat_threshold_and_no_duplicates() -> void:
	var station := Station.new(1)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	c.satiety = 9
	dispatcher.checkSelfCare("A")
	assert_int(_count(dispatcher, TaskKind.EAT, "A")).is_equal(0)

	c.satiety = 8
	dispatcher.checkSelfCare("A")
	assert_int(_count(dispatcher, TaskKind.EAT, "A")).is_equal(1)

	dispatcher.checkSelfCare("A")
	dispatcher.checkSelfCare("A")
	assert_int(_count(dispatcher, TaskKind.EAT, "A")).is_equal(1)


# 情境 2：唯一的食物被預留走（可用 0），釋放後才產生
func _eat_after_reservation_released() -> void:
	var station := Station.new(1)
	var c := _make_colonist("B")
	var dispatcher := TaskDispatcher.new(station, [c])

	var reservation := station.reserveSupply(1)
	c.satiety = 8
	dispatcher.checkSelfCare("B")
	assert_int(_count(dispatcher, TaskKind.EAT, "B")).is_equal(0)

	station.releaseSupply(reservation)
	dispatcher.checkSelfCare("B")
	assert_int(_count(dispatcher, TaskKind.EAT, "B")).is_equal(1)
	
	
#TC-COL-26 / FR-COL-28
func test_auto_rest_task_creation()->void:
	var station := Station.new(10)
	var c := _make_colonist("A")
	var dispatcher := TaskDispatcher.new(station, [c])

	c.stress = 37
	dispatcher.checkSelfCare("A")
	assert_int(_count(dispatcher, TaskKind.REST, "A")).is_equal(0)

	c.stress = 38
	dispatcher.checkSelfCare("A")
	assert_int(_count(dispatcher, TaskKind.REST, "A")).is_equal(1)

	dispatcher.checkSelfCare("A")
	dispatcher.checkSelfCare("A")
	assert_int(_count(dispatcher, TaskKind.REST, "A")).is_equal(1)
