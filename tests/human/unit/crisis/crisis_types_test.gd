# Human-written tests (施家瑋) for the crisis kinds: TC-CRI-08.
extends GdUnitTestSuite


# TC-CRI-08 / FR-CRI-08
func test_equipment_failure() -> void:
	# 步驟 1：有運作中的設施
	var station := Station.new(10)
	var spec := FacilitySpec.new("test_facility", FacilityCategory.AUTO_PRODUCTION, 4, 1)
	var list: Array[Facility] = []
	for i in 4:
		var facility := station.placeBuilt(spec, Vector2i(i * 2, 0))
		assert_object(facility).is_not_null()
		assert_bool(facility.isOperating()).is_true()
		list.append(facility)

	# 讓第4座停止運作
	var facility4 := list[3]
	facility4.damage = 100
	assert_bool(facility4.isOperating()).is_false()

	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var ctx := CrisisContext.new(rng, [], [], station)

	# 觸發設備故障
	var crisis := EquipmentFailure.new()
	crisis.severity = 20
	assert_bool(crisis.apply(ctx)).is_true()
	assert_object(crisis.target).is_not_null()
	if crisis.target == null: return

	# 檢查結果
	var damaged_facilities := 0
	for f in list:
		if f != crisis.target:
			if f == facility4:
				assert_int(f.damage).is_equal(100)
			else:
				assert_int(f.damage).is_equal(0)
		if f.isOperating() and f.damage > 0:
			damaged_facilities += 1
	assert_int(damaged_facilities).is_equal(1)
	assert_object(crisis.target).is_not_same(facility4)
	assert_int(crisis.target.damage).is_equal(20)

	# 步驟 2：沒有運作中的設施
	var station2 := Station.new(10)
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 12345
	var ctx2 := CrisisContext.new(rng2, [], [], station2)
	var crisis2 := EquipmentFailure.new()
	assert_bool(crisis2.apply(ctx2)).is_false()
	