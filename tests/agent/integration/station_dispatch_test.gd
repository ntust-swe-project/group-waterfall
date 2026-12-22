# Agent-written integration test (Claude Code) for TC-IF-02 (IF-03): the data
# exchanged between the station and the task dispatcher.
#
# Written before the wiring exists, so steps 2 and 3 fail on main
# (2026-12-22). What is missing is on the TaskDispatcher side (B6):
# - step 2: OPERATE tasks are only checked for "facility exists and is
#   operating", not for "the facility can take an operator" (IF-03: only a
#   manual production facility has an assignable state, and only while
#   nobody operates it);
# - step 3: nothing listens to Station.repair_needed (SDS 附錄 A 第 2 條:
#   the station emits it instead of depending on TaskDispatcher), so a
#   damaged facility never gets a REPAIR task.
# Step 1 (station data) and step 4 (build reservation) pass already.
extends GdUnitTestSuite

const FARM_POS := Vector2i(2, 3)
const AUTO_POS := Vector2i(0, 0)
const COMM_POS := Vector2i(5, 4)


func _colonist(colonistId: String) -> Colonist:
	var colonist := Colonist.new()
	colonist.id = colonistId
	return colonist


func _target(position: Vector2i) -> String:
	return "%d,%d" % [position.x, position.y]


## A station with supply 10, one manual farm operated by [param operator],
## one automated farm and one communication facility (TC-IF-02 前提).
func _station_with_three_facilities(operator: Colonist) -> Station:
	var station := Station.new(10)
	var farm := station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), FARM_POS)
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM), AUTO_POS)
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.COMM), COMM_POS)
	assert_bool(station.assignOperator(farm, operator)).is_true()
	return station


# TC-IF-02 / IF-03 步驟 1：讀取設施資訊
# 類別與運作狀態正確；只有人工農田有可指派狀態（有人操作時為否）。
func test_if03_station_data() -> void:
	var station := _station_with_three_facilities(_colonist("A"))
	var farm := station.getFacilityAt(FARM_POS)
	var auto := station.getFacilityAt(AUTO_POS)
	var comm := station.getFacilityAt(COMM_POS)

	assert_int(farm.spec.category).is_equal(FacilityCategory.MANUAL_PRODUCTION)
	assert_int(auto.spec.category).is_equal(FacilityCategory.AUTO_PRODUCTION)
	assert_int(comm.spec.category).is_equal(FacilityCategory.FUNCTION)
	for facility in [farm, auto, comm]:
		assert_bool(facility.isOperating()).is_true()
	assert_bool(farm.has_method("isAssignable")).is_true()
	assert_bool(farm.isAssignable()).is_false()
	assert_bool(auto.has_method("isAssignable")).is_false()
	assert_bool(comm.has_method("isAssignable")).is_false()


# TC-IF-02 / IF-03 步驟 2：dispatch() OPERATE 工作
# 不派到已有人的人工農田，也不派到自動化或功能設施（它們沒有可指派狀態）。
# 目前 main 會失敗：分派器只檢查設施存在且運作中。
func test_if03_operate_only_assignable() -> void:
	var operator := _colonist("A")
	var idle := _colonist("B")
	var station := _station_with_three_facilities(operator)
	var dispatcher := TaskDispatcher.new(station, [idle])

	for position in [FARM_POS, AUTO_POS, COMM_POS]:
		var task := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target(position))
		assert_object(task).is_not_null()
	dispatcher.tick(dispatcher.instructionDelaySeconds)
	dispatcher.dispatch()

	assert_object(idle.currentTask).is_null()
	for task in dispatcher.getTasks():
		assert_int(task.status).is_not_equal(TaskStatus.RUNNING)
	assert_object((station.getFacilityAt(FARM_POS) as ManualFacility).operator).is_same(operator)


# TC-IF-02 / IF-03 步驟 3：設施受損 → 出現 1 項 REPAIR
# 目前 main 會失敗：沒有人接 Station.repair_needed。
func test_if03_damage_creates_repair() -> void:
	var station := _station_with_three_facilities(_colonist("A"))
	var dispatcher := TaskDispatcher.new(station, [_colonist("B")])
	var auto := station.getFacilityAt(AUTO_POS)

	station.damageFacilities({auto: 10})

	var repairs := dispatcher.getTasks().filter(
		func(t: Task) -> bool: return t.kind == TaskKind.REPAIR)
	assert_int(repairs.size()).is_equal(1)
	if repairs.size() == 1:
		assert_str(repairs[0].targetId).is_equal(_target(AUTO_POS))


# TC-IF-02 / IF-03 步驟 4：下達成本 4 的建造指令 → 已預留量 + 4
func test_if03_build_reserves_cost() -> void:
	var station := _station_with_three_facilities(_colonist("A"))
	var before: int = station.getSupply()["reserved"]

	var site := station.requestBuild(FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), Vector2i(7, 7))

	assert_object(site).is_not_null()
	assert_int(station.getSupply()["reserved"]).is_equal(before + 4)
	assert_int(station.getSupply()["total"]).is_equal(10)
