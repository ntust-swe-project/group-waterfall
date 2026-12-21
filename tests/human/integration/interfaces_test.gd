# Human-written integration tests for the interfaces between subsystems (SRS 4.2).
extends GdUnitTestSuite


func _make_colonist(colonistId: String) -> Colonist:
	var colonist := Colonist.new()
	colonist.id = colonistId
	return colonist


## The first task of [param kind] owned by [param colonistId], or null.
func _find(dispatcher: TaskDispatcher, kind: int, colonistId: String) -> Task:
	for task in dispatcher.getTasks():
		if task.kind == kind and task.assignedColonistId == colonistId:
			return task
	return null


#TC-IF-01 / IF-02
func test_if02_dispatch_colonist()->void:
	_two_colonists_one_food()


# 兩名飽食度 8 的殖民者搶 1 份食物（F = 1、R = 0）
func _two_colonists_one_food() -> void:
	var station := Station.new(1)
	var a := _make_colonist("A")
	var b := _make_colonist("B")
	a.satiety = 8
	b.satiety = 8
	var dispatcher := TaskDispatcher.new(station, [a, b])

	dispatcher.checkSelfCare("A")
	dispatcher.checkSelfCare("B")
	var eatA := _find(dispatcher, TaskKind.EAT, "A")
	var eatB := _find(dispatcher, TaskKind.EAT, "B")
	assert_object(eatA).is_not_null()
	assert_object(eatB).is_not_null()
	if eatA == null or eatB == null:
		return

	# 步驟 1：兩人同時嘗試進食
	dispatcher.dispatch()
	assert_int(eatA.status).is_equal(TaskStatus.RUNNING)
	assert_int(eatB.status).is_equal(TaskStatus.CANCELED)
	assert_int(station.getSupply()["total"]).is_equal(1)
	assert_int(station.getSupply()["reserved"]).is_equal(1)

	# 步驟 2：A 吃完（8 秒）
	dispatcher.tick(8.0)
	assert_int(eatA.status).is_equal(TaskStatus.COMPLETED)
	assert_int(a.satiety).is_equal(20)
	assert_int(station.getSupply()["total"]).is_equal(0)
	assert_int(station.getSupply()["reserved"]).is_equal(0)
