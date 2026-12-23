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


# FR-STN-23：同一座設施連續受損兩次 → 只有 1 項未完成的 REPAIR
# 分派器收到 repair_needed 就建立：直接 QUEUED（沒有指令延遲）、優先度 4（12/23 由 3 改為 4，見 AI_LOG_B #102）。
func test_repair_task_not_duplicated() -> void:
	var station := _station_with_three_facilities(_colonist("A"))
	var dispatcher := TaskDispatcher.new(station, [_colonist("B")])
	var auto := station.getFacilityAt(AUTO_POS)

	station.damageFacilities({auto: 10})
	station.damageFacilities({auto: 10})
	assert_int(auto.damage).is_equal(20)

	var unfinished := dispatcher.getTasks().filter(
		func(t: Task) -> bool:
			return (t.kind == TaskKind.REPAIR
					and t.status not in [TaskStatus.COMPLETED, TaskStatus.CANCELED]))
	assert_int(unfinished.size()).is_equal(1)
	if unfinished.size() == 1:
		assert_str(unfinished[0].targetId).is_equal(_target(AUTO_POS))
		assert_int(unfinished[0].status).is_equal(TaskStatus.QUEUED)
		assert_int(unfinished[0].priority).is_equal(4)


# IF-03、FR-STN-05：沒有指定殖民者的 OPERATE，目標是沒人操作的人工農田
# → 交給閒置的殖民者，並記錄他是農田的 operator
func test_operate_records_operator() -> void:
	var station := Station.new(10)
	var farm := station.placeBuilt(
		FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), FARM_POS) as ManualFacility
	var idle := _colonist("B")
	var dispatcher := TaskDispatcher.new(station, [idle])
	assert_bool(farm.isAssignable()).is_true()

	var task := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target(FARM_POS))
	assert_object(task).is_not_null()
	if task == null:
		return
	dispatcher.tick(dispatcher.instructionDelaySeconds)
	dispatcher.dispatch()

	assert_int(task.status).is_equal(TaskStatus.RUNNING)
	assert_str(task.assignedColonistId).is_equal("B")
	assert_object(idle.currentTask).is_same(task)
	assert_object(farm.operator).is_same(idle)


# FR-STN-16、FR-STN-23：基本工作量 10 秒，效率 1.0 → 9.9 秒未完成，10 秒完成；
# 完成後損壞歸零，不消耗物資
func test_repair_completes() -> void:
	var station := _station_with_three_facilities(_colonist("A"))
	var worker := _colonist("B")
	var dispatcher := TaskDispatcher.new(station, [worker])
	var auto := station.getFacilityAt(AUTO_POS)
	var supplyBefore: int = station.getSupply()["total"]
	assert_float(worker.calculateEfficiency(TaskKind.REPAIR)).is_equal_approx(1.0, 0.0001)

	station.damageFacilities({auto: 10})
	dispatcher.dispatch()
	var repair := worker.currentTask
	assert_object(repair).is_not_null()
	if repair == null:
		return
	assert_int(repair.kind).is_equal(TaskKind.REPAIR)
	assert_int(repair.status).is_equal(TaskStatus.RUNNING)

	dispatcher.tick(9.9)
	assert_int(repair.status).is_equal(TaskStatus.RUNNING)
	assert_float(repair.progress).is_equal_approx(0.99, 0.0001)
	assert_int(auto.damage).is_equal(10)

	dispatcher.tick(0.1)
	assert_int(repair.status).is_equal(TaskStatus.COMPLETED)
	assert_int(auto.damage).is_equal(0)
	assert_int(station.getSupply()["total"]).is_equal(supplyBefore)


# FR-STN-02、FR-STN-22：建造工地的 BUILD 工作做完 → 設施開始運作，預留的物資扣除
func test_build_completes() -> void:
	var station := Station.new(10)
	var builder := _colonist("B")
	var dispatcher := TaskDispatcher.new(station, [builder])
	var site := station.requestBuild(FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), FARM_POS)
	assert_object(site).is_not_null()
	var build := dispatcher.submitPlayerTask(TaskKind.BUILD, _target(FARM_POS))
	assert_object(build).is_not_null()
	if site == null or build == null:
		return
	dispatcher.tick(dispatcher.instructionDelaySeconds)
	dispatcher.dispatch()
	assert_int(build.status).is_equal(TaskStatus.RUNNING)

	dispatcher.tick(9.9)
	assert_int(build.status).is_equal(TaskStatus.RUNNING)
	assert_bool(site.isOperating()).is_false()

	dispatcher.tick(0.1)
	assert_int(build.status).is_equal(TaskStatus.COMPLETED)
	assert_bool(site.isOperating()).is_true()
	assert_int(station.getSupply()["total"]).is_equal(6)
	assert_int(station.getSupply()["reserved"]).is_equal(0)


# FR-STN-05、FR-CTL-13：甲操作農田時被自己的休息中斷，操作者仍是甲；
# 乙閒置且效率較高也不能接手；甲休息完成後工作回到甲，不是 WAITING。
# 工作沒有指定殖民者，所以不是靠玩家指定（FR-CTL-10）才回到甲。
func test_interrupted_operate_returns_to_operator() -> void:
	var station := Station.new(10)
	var farm := station.placeBuilt(
		FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), FARM_POS) as ManualFacility
	var first := _colonist("A")
	var second := _colonist("B")
	second.productionSkill = 2
	var dispatcher := TaskDispatcher.new(station, [first, second])

	# 乙先忙別的事，所以農田交給甲
	var errand := Task.new(TaskKind.BUILD)
	errand.status = TaskStatus.RUNNING
	second.startTask(errand)
	var operate := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target(FARM_POS))
	assert_object(operate).is_not_null()
	if operate == null:
		return
	dispatcher.tick(dispatcher.instructionDelaySeconds)
	dispatcher.dispatch()
	assert_object(first.currentTask).is_same(operate)
	assert_object(farm.operator).is_same(first)

	# 甲去休息，乙變成閒置
	errand.complete()
	first.stress = 38
	dispatcher.checkSelfCare("A")
	dispatcher.dispatch()
	var rest := first.currentTask
	assert_object(rest).is_not_null()
	if rest == null:
		return
	assert_int(rest.kind).is_equal(TaskKind.REST)
	assert_object(second.currentTask).is_not_same(operate)
	assert_object(farm.operator).is_same(first)

	# 壓力降到 20，休息完成（FR-COL-25）
	first.stress = 20
	assert_int(rest.status).is_equal(TaskStatus.COMPLETED)
	assert_float(second.calculateEfficiency(TaskKind.OPERATE)).is_greater(
		first.calculateEfficiency(TaskKind.OPERATE))
	dispatcher.dispatch()

	assert_int(operate.status).is_equal(TaskStatus.RUNNING)
	assert_str(operate.assignedColonistId).is_equal("A")
	assert_object(first.currentTask).is_same(operate)
	assert_object(second.currentTask).is_not_same(operate)
	assert_object(farm.operator).is_same(first)


# FR-STN-06：甲操作農田（優先度 2）時被優先度 5 的一般工作中斷 → 農田沒有操作者。
# 對照：甲被自己的休息中斷時，操作者仍是甲（FR-STN-05、FR-CTL-13）。
func test_operator_released_when_interrupted_by_normal_work() -> void:
	# 情境一：被一般工作中斷
	var workStation := Station.new(10)
	var workFarm := workStation.placeBuilt(
		FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), FARM_POS) as ManualFacility
	var workColonist := _colonist("A")
	var workDispatcher := TaskDispatcher.new(workStation, [workColonist])
	var workOperate := workDispatcher.submitPlayerTask(TaskKind.OPERATE, _target(FARM_POS), 2)
	assert_object(workOperate).is_not_null()
	if workOperate == null:
		return
	workDispatcher.tick(workDispatcher.instructionDelaySeconds)
	workDispatcher.dispatch()
	assert_object(workColonist.currentTask).is_same(workOperate)
	assert_object(workFarm.operator).is_same(workColonist)

	var workSite := workStation.requestBuild(
		FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), Vector2i(7, 7))
	assert_object(workSite).is_not_null()
	var workUrgent := workDispatcher.submitPlayerTask(TaskKind.BUILD, _target(Vector2i(7, 7)), 5)
	assert_object(workUrgent).is_not_null()
	if workUrgent == null:
		return
	workDispatcher.tick(workDispatcher.instructionDelaySeconds)
	workDispatcher.dispatch()
	assert_object(workColonist.currentTask).is_same(workUrgent)
	assert_int(workOperate.status).is_equal(TaskStatus.PAUSED)
	assert_object(workFarm.operator).is_null()

	# 情境二（對照）：被自己的休息中斷
	var restStation := Station.new(10)
	var restFarm := restStation.placeBuilt(
		FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), FARM_POS) as ManualFacility
	var restColonist := _colonist("A")
	var restDispatcher := TaskDispatcher.new(restStation, [restColonist])
	var restOperate := restDispatcher.submitPlayerTask(TaskKind.OPERATE, _target(FARM_POS), 2)
	assert_object(restOperate).is_not_null()
	if restOperate == null:
		return
	restDispatcher.tick(restDispatcher.instructionDelaySeconds)
	restDispatcher.dispatch()
	assert_object(restFarm.operator).is_same(restColonist)

	restColonist.stress = 38
	restDispatcher.checkSelfCare("A")
	restDispatcher.dispatch()
	assert_object(restColonist.currentTask).is_not_null()
	if restColonist.currentTask == null:
		return
	assert_int(restColonist.currentTask.kind).is_equal(TaskKind.REST)
	assert_int(restOperate.status).is_equal(TaskStatus.PAUSED)
	assert_object(restFarm.operator).is_same(restColonist)


# FR-STN-05、FR-CTL-10：指定甲維修受損的人工農田 → 甲是去維修，不是操作者；
# 維修完成後也不是。先取消自動建立的 REPAIR，玩家的指令才不會和它重複（FR-STN-23）。
func test_requested_repair_does_not_set_operator() -> void:
	var station := Station.new(10)
	var farm := station.placeBuilt(
		FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), FARM_POS) as ManualFacility
	var worker := _colonist("A")
	var dispatcher := TaskDispatcher.new(station, [worker])
	station.damageFacilities({farm: 10})
	for task in dispatcher.getTasks():
		dispatcher.cancelTask(task.id)

	var repair := dispatcher.submitPlayerTask(
		TaskKind.REPAIR, _target(FARM_POS), Task.DEFAULT_PRIORITY, "A")
	assert_object(repair).is_not_null()
	if repair == null:
		return
	assert_object(farm.operator).is_not_same(worker)

	dispatcher.tick(dispatcher.instructionDelaySeconds)
	dispatcher.dispatch()
	assert_object(worker.currentTask).is_same(repair)
	assert_int(repair.status).is_equal(TaskStatus.RUNNING)
	assert_object(farm.operator).is_not_same(worker)

	dispatcher.tick(10.0)
	assert_int(repair.status).is_equal(TaskStatus.COMPLETED)
	assert_int(farm.damage).is_equal(0)
	assert_object(farm.operator).is_not_same(worker)


# FR-STN-22：取消未完成的 BUILD → 釋放預留、總量不變、工地移除，同一位置可以再建造
func test_cancel_build_releases_reservation() -> void:
	var station := Station.new(10)
	var dispatcher := TaskDispatcher.new(station, [_colonist("A")])
	var spec := FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM)
	assert_object(station.requestBuild(spec, FARM_POS)).is_not_null()
	assert_int(station.getSupply()["reserved"]).is_equal(4)
	var build := dispatcher.submitPlayerTask(TaskKind.BUILD, _target(FARM_POS))
	assert_object(build).is_not_null()
	if build == null:
		return

	dispatcher.cancelTask(build.id)

	assert_int(build.status).is_equal(TaskStatus.CANCELED)
	assert_int(station.getSupply()["reserved"]).is_equal(0)
	assert_int(station.getSupply()["total"]).is_equal(10)
	assert_object(station.getFacilityAt(FARM_POS)).is_null()
	assert_object(station.requestBuild(spec, FARM_POS)).is_not_null()


# FR-STN-23：受損設施已有自動建立的 REPAIR，玩家再下 REPAIR → 回傳 null，仍只有 1 項
func test_no_second_repair_on_same_facility() -> void:
	var station := Station.new(10)
	var auto := station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM), AUTO_POS)
	var dispatcher := TaskDispatcher.new(station, [_colonist("A")])
	var isUnfinishedRepair := func(t: Task) -> bool:
		return (t.kind == TaskKind.REPAIR
				and t.status not in [TaskStatus.COMPLETED, TaskStatus.CANCELED])
	station.damageFacilities({auto: 10})
	assert_int(dispatcher.getTasks().filter(isUnfinishedRepair).size()).is_equal(1)

	var second := dispatcher.submitPlayerTask(TaskKind.REPAIR, _target(AUTO_POS))

	assert_object(second).is_null()
	assert_int(dispatcher.getTasks().filter(isUnfinishedRepair).size()).is_equal(1)


# 審查人施家瑋提供（PR #36，AI 起草、施家瑋確認）
# FR-STN-06：一人被指定兩座農田時，只有他正在操作的那一座產出
func test_one_colonist_operates_one_farm() -> void:
	var station := Station.new(10)
	var spec := FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM)
	station.placeBuilt(spec, FARM_POS)
	station.placeBuilt(spec, AUTO_POS)
	var dispatcher := TaskDispatcher.new(station, [_colonist("A")])
	dispatcher.submitPlayerTask(TaskKind.OPERATE, _target(FARM_POS), 3, "A")
	dispatcher.submitPlayerTask(TaskKind.OPERATE, _target(AUTO_POS), 3, "A")
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	assert_int(station.collectProduction()).is_equal(1)


# 審查人施家瑋提供（PR #36，AI 起草、施家瑋確認）
# FR-STN-06：指定的人還在做同優先度的建造 → 農田先不產出，建造完成後才開始
func test_requested_operator_still_building_produces_nothing() -> void:
	var station := Station.new(10)
	var farm := station.placeBuilt(
		FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), FARM_POS) as ManualFacility
	station.requestBuild(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM), AUTO_POS)
	var a := _colonist("A")
	var dispatcher := TaskDispatcher.new(station, [a])
	var build := dispatcher.submitPlayerTask(TaskKind.BUILD, _target(AUTO_POS), 3)
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	var operate := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target(FARM_POS), 3, "A")
	dispatcher.tick(1.0)
	dispatcher.dispatch()
	assert_object(a.currentTask).is_same(build)
	assert_int(farm.produce()).is_equal(0)

	dispatcher.tick(9.0)
	dispatcher.dispatch()
	assert_object(a.currentTask).is_same(operate)
	assert_int(farm.produce()).is_equal(1)


# 審查人施家瑋提供（PR #36，AI 起草、施家瑋確認）
# FR-CTL-12、FR-STN-15、16：操作中的農田壞到 100% → 操作變 WAITING，甲改去維修，修好後回來操作
func test_operator_repairs_broken_farm() -> void:
	var station := Station.new(10)
	var farm := station.placeBuilt(
		FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), FARM_POS) as ManualFacility
	var a := _colonist("A")
	var dispatcher := TaskDispatcher.new(station, [a])
	var operate := dispatcher.submitPlayerTask(TaskKind.OPERATE, _target(FARM_POS))
	dispatcher.tick(1.0)
	dispatcher.dispatch()

	station.damageFacilities({farm: 100})
	dispatcher.dispatch()
	assert_int(operate.status).is_equal(TaskStatus.WAITING)
	assert_int(a.currentTask.kind).is_equal(TaskKind.REPAIR)

	dispatcher.tick(10.0)
	dispatcher.dispatch()
	assert_int(farm.damage).is_equal(0)
	assert_object(a.currentTask).is_same(operate)
	assert_object(farm.operator).is_same(a)


# 審查人施家瑋提供（PR #36，AI 起草、施家瑋確認）
# FR-COL-16、FR-COL-22：維修專長 2（效率 1.2）→ 約 8.33 秒完成；崩潰期間進度不增加
func test_repair_uses_efficiency_and_stops_on_collapse() -> void:
	var station := Station.new(10)
	var auto := station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM), AUTO_POS)
	var worker := _colonist("A")
	worker.repairSkill = 2
	var dispatcher := TaskDispatcher.new(station, [worker])
	station.damageFacilities({auto: 10})
	dispatcher.dispatch()
	var repair := worker.currentTask
	dispatcher.tick(5.0)
	assert_float(repair.progress).is_equal_approx(0.6, 0.0001)

	worker.stress = 50
	dispatcher.tick(5.0)
	assert_float(repair.progress).is_equal_approx(0.6, 0.0001)
	assert_int(auto.damage).is_equal(10)
