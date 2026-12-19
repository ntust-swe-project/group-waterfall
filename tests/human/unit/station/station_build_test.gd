# Human-written tests (施家瑋) for building: TC-STN-04, 05.
extends GdUnitTestSuite


# TC-STN-04 / FR-STN-03, FR-STN-24
func test_cannot_build_without_available_supply() -> void:
	var spec := FacilitySpec.new("test_BayerischeMotorenWerke", FacilityCategory.MANUAL_PRODUCTION, 5, 1)
	
	# 步驟 1：可用 4（總量 4、沒有預留）
	var station1 := Station.new(4)
	var facility1 := station1.requestBuild(spec, Vector2i(0, 0))
	assert_object(facility1).is_null()
	var supply1 := station1.getSupply()
	assert_int(supply1["total"]).is_equal(4)
	assert_int(supply1["reserved"]).is_equal(0)
	assert_bool(station1.canBuild(spec)).is_false() # 步驟 4：物資可用 4 應為 false

	# 步驟 2：可用 5（總量 5、沒有預留）
	var station2 := Station.new(5)
	assert_bool(station2.canBuild(spec)).is_true() # 步驟 4：物資可用 5 應為 true
	var facility2 := station2.requestBuild(spec, Vector2i(0, 0))
	assert_object(facility2).is_not_null()
	station2.completeBuild(facility2)
	var supply2 := station2.getSupply()
	assert_int(supply2["total"]).is_equal(0)
	assert_int(supply2["reserved"]).is_equal(0)

	# 步驟 3：總量 5，但先預留 1 給進食（可用 4）
	var station3 := Station.new(5)
	station3.reserveSupply(1)
	var facility3 := station3.requestBuild(spec, Vector2i(0, 0))
	assert_object(facility3).is_null()
	var supply3 := station3.getSupply()
	assert_int(supply3["total"]).is_equal(5)
	assert_int(supply3["reserved"]).is_equal(1)
	assert_int(supply3["available"]).is_equal(4)
	assert_bool(station3.canBuild(spec)).is_false() # 步驟 4：物資可用 4 應為 false

# TC-STN-05 / FR-STN-22
func test_build_reservation_lifecycle() -> void:
	var spec := FacilitySpec.new("test_Factory", FacilityCategory.MANUAL_PRODUCTION, 4, 1)
	
	# 步驟 1：下指令
	var station1 := Station.new(10)
	var facility1 := station1.requestBuild(spec, Vector2i(0, 0))
	assert_object(facility1).is_not_null()
	var supply1 := station1.getSupply()
	assert_int(supply1["total"]).is_equal(10)
	assert_int(supply1["reserved"]).is_equal(4)
	assert_int(supply1["available"]).is_equal(6)

	# 步驟 2：完成
	assert_bool(facility1.isOperating()).is_false()
	station1.completeBuild(facility1)
	assert_bool(facility1.isOperating()).is_true()
	var supply2 := station1.getSupply()
	assert_int(supply2["total"]).is_equal(6)
	assert_int(supply2["reserved"]).is_equal(0)
	assert_int(supply2["available"]).is_equal(6)

	# 步驟 3：取消
	var station3 := Station.new(10)
	var facility3 := station3.requestBuild(spec, Vector2i(0, 0))
	assert_object(facility3).is_not_null()
	station3.cancelBuild(facility3)
	var supply3 := station3.getSupply()
	assert_int(supply3["total"]).is_equal(10)
	assert_int(supply3["reserved"]).is_equal(0)
	assert_int(supply3["available"]).is_equal(10)
