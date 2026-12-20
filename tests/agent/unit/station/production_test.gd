# Agent-written tests (Claude Code) for collecting daily production into the
# supply stock (FR-STN-06, 07, 09, 15; SDS 附錄 A 第 5 條: "每日產出由誰收要補寫").
# Not a single STS test case: TC-STN-08 and 09 check produce() itself, these
# check that the output reaches the supply.
extends GdUnitTestSuite


func _spec(category: int, output: int) -> FacilitySpec:
	return FacilitySpec.new("test_facility", category, 4, output)


func test_collect_production_adds_operating_output() -> void:
	var station := Station.new(10)
	# Counts: a staffed manual farm (2) and an operating automated farm (3).
	var staffed := station.placeBuilt(_spec(FacilityCategory.MANUAL_PRODUCTION, 2), Vector2i(0, 0))
	assert_bool(station.assignOperator(staffed, Colonist.new())).is_true()
	station.placeBuilt(_spec(FacilityCategory.AUTO_PRODUCTION, 3), Vector2i(4, 0))
	# Do not count: a manual farm with no operator, an automated farm at 100 %
	# damage, a function facility and an unbuilt automated farm.
	station.placeBuilt(_spec(FacilityCategory.MANUAL_PRODUCTION, 2), Vector2i(2, 0))
	var broken := station.placeBuilt(_spec(FacilityCategory.AUTO_PRODUCTION, 3), Vector2i(6, 0))
	station.damageFacilities({broken: 100})
	station.placeBuilt(_spec(FacilityCategory.FUNCTION, 0), Vector2i(0, 2))
	assert_object(station.requestBuild(_spec(FacilityCategory.AUTO_PRODUCTION, 3), Vector2i(2, 2))).is_not_null()

	assert_int(station.collectProduction()).is_equal(5)

	# F grows by the output; the build reservation is untouched.
	var supply := station.getSupply()
	assert_int(supply["total"]).is_equal(15)
	assert_int(supply["reserved"]).is_equal(4)
	assert_int(supply["available"]).is_equal(11)


func test_collect_production_with_nothing_operating() -> void:
	var station := Station.new(10)
	station.placeBuilt(_spec(FacilityCategory.MANUAL_PRODUCTION, 2), Vector2i(0, 0))

	assert_int(station.collectProduction()).is_equal(0)
	assert_int(station.getSupply()["total"]).is_equal(10)
