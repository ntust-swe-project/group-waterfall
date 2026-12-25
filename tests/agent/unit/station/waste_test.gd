# Agent-written tests (Claude Code) for waste and the recycler: TC-STN-17, 18,
# 19 (SRS v1.1 draft). Written before the rules are implemented (only empty
# methods exist), so they fail at first.
extends GdUnitTestSuite


## A station with [param farms] automated farms that do not touch each other.
func _station(farms: int, config: GameConfig = null) -> Station:
	var station := Station.new(10, config)
	for i in farms:
		assert_object(station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM),
			Vector2i(i % 4 * 2, i / 4 * 2))).is_not_null()
	return station


## Lets [param days] days of production leave their waste, without decay.
func _produce(station: Station, days: int) -> void:
	for i in days:
		station.collectProduction()


func _damages(station: Station) -> Array:
	return station.getBuiltFacilities().map(func(f: Facility) -> int: return f.damage)


# TC-STN-17 / FR-STN-25
func test_production_leaves_waste() -> void:
	# 步驟 1：開局為 0，3 座自動化農田過 1 天後為 3
	var station := _station(3)
	assert_int(station.getWaste()).is_equal(0)
	_produce(station, 1)
	assert_int(station.getWaste()).is_equal(3)

	# 步驟 2：沒有人操作、停止運作、還沒建成的設施和功能設施都不增加
	station.getFacilityAt(Vector2i(0, 0)).damage = 100
	var manual := station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), Vector2i(0, 4)) as ManualFacility
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.COMM), Vector2i(2, 4))
	assert_object(station.requestBuild(FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), Vector2i(4, 4))).is_not_null()
	_produce(station, 1)
	assert_int(station.getWaste()).is_equal(5)

	# 步驟 3：有人操作的人工農田會增加
	manual.operator = Colonist.new()
	_produce(station, 1)
	assert_int(station.getWaste()).is_equal(8)


# TC-STN-18 / FR-STN-26
func test_recycler_clears_waste() -> void:
	var spec := FacilityCatalog.get_spec(FacilityCatalog.RECYCLER)
	assert_object(spec).is_not_null()
	if spec == null:
		return
	assert_int(spec.category).is_equal(FacilityCategory.FUNCTION)
	assert_int(spec.buildCost).is_greater(0)

	# 步驟 1：廢棄物 12、當天沒有產出：12 → 7 → 2 → 0
	var station := _station(4)
	_produce(station, 3)
	assert_int(station.getWaste()).is_equal(12)
	for farm in station.getBuiltFacilities():
		farm.damage = 100
	var recycler := station.placeBuilt(spec, Vector2i(0, 6))
	for expected: int in [7, 2, 0]:
		_produce(station, 1)
		assert_int(station.getWaste()).is_equal(expected)

	# 步驟 2：損壞 100% 的回收站不清除
	for farm in station.getBuiltFacilities():
		farm.damage = 0
	recycler.damage = 100
	_produce(station, 1)
	assert_int(station.getWaste()).is_equal(4)

	# 步驟 3：1 座回收站應付 5 座農田；回收站不產出物資，也不算自動化設施
	var balanced := _station(5)
	var autoCount := balanced.getAutoCount()
	balanced.placeBuilt(spec, Vector2i(0, 6))
	assert_int(balanced.getAutoCount()).is_equal(autoCount)
	assert_int(balanced.collectProduction()).is_equal(5)
	_produce(balanced, 5)
	assert_int(balanced.getWaste()).is_equal(0)


# TC-STN-19 / FR-STN-27
func test_waste_damages_facilities() -> void:
	var config := GameConfig.new()
	config.wastePerFacility = 9
	var station := _station(1, config)
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.COMM), Vector2i(0, 4))
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM), Vector2i(2, 4))
	var repairs: Array[Facility] = []
	station.repair_needed.connect(func(f: Facility) -> void: repairs.append(f))

	# 步驟 1：廢棄物 9 時沒有設施受損
	_produce(station, 1)
	assert_int(station.getWaste()).is_equal(9)
	assert_int(station.wasteHits()).is_equal(0)
	station.applyWasteDamage()
	assert_array(_damages(station)).contains_exactly([0, 0, 0])

	# 步驟 2：10 以上時 1 座受損 10%，並產生維修需求；廢棄物不變
	config.wastePerFacility = 1
	_produce(station, 1)
	assert_int(station.getWaste()).is_equal(10)
	assert_int(station.wasteHits()).is_equal(1)
	station.applyWasteDamage()
	assert_array(_damages(station)).contains_exactly([10, 0, 0])
	assert_array(repairs).contains_exactly([station.getFacilityAt(Vector2i(0, 0))])
	assert_int(station.getWaste()).is_equal(10)

	# 步驟 3：25 時 2 座，從損壞最低的開始
	config.wastePerFacility = 15
	_produce(station, 1)
	assert_int(station.wasteHits()).is_equal(2)
	station.applyWasteDamage()
	assert_array(_damages(station)).contains_exactly([10, 10, 10])


# TC-STN-19 / FR-STN-27：完整度一天最多下降 20 個百分點
func test_waste_damage_is_capped() -> void:
	var station := _station(16)
	_produce(station, 20)
	assert_int(station.wasteHits()).is_equal(16)
	station.applyWasteDamage()
	assert_float(station.integrity).is_equal_approx(80.0, 0.001)


# FR-STN-27：沒有設施時不會出錯
func test_waste_without_facilities() -> void:
	var station := Station.new(10)
	station.applyWasteDamage()
	assert_int(station.wasteHits()).is_equal(0)
	assert_float(station.computeIntegrity()).is_equal_approx(100.0, 0.001)
