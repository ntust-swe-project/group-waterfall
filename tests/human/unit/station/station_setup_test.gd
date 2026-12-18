# Human-written tests (施家瑋) for the opening state: TC-STN-02.
extends GdUnitTestSuite


# TC-STN-02 / FR-STN-21, FR-STN-19
func test_initial_state() -> void:
	# 步驟 1：開局物資
	var clock := GameClock.new()
	clock.startNewGame()
	var station := clock.station
	assert_object(station).is_not_null()
	var supply := station.getSupply()
	assert_int(supply["total"]).is_equal(10)
	assert_int(supply["reserved"]).is_equal(0)
	assert_int(supply["available"]).is_equal(10)

	# 步驟 2：開局設施
	var manualFarmCount := 0
	var commCount := 0
	for facility in station.getBuiltFacilities(): 
		assert_int(facility.damage).is_equal(0)
		assert_bool(facility.isOperating()).is_true()
		if facility.spec.name == FacilityCatalog.MANUAL_FARM:
			manualFarmCount += 1
		if facility.spec.name == FacilityCatalog.COMM:
			commCount += 1

	assert_int(manualFarmCount).is_equal(1)
	assert_int(commCount).is_greater_equal(1)
