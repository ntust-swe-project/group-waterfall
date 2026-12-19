# Agent-written tests (Claude Code) for where a facility can be built: the
# Station side of TC-STN-03 (FR-STN-01, FR-STN-02). The BUILD task itself
# needs TaskDispatcher (B4), so TC-STN-03 stays deferred.
extends GdUnitTestSuite


func _spec() -> FacilitySpec:
	return FacilitySpec.new("test_farm", FacilityCategory.MANUAL_PRODUCTION, 4, 1)


# TC-STN-03 (Station side) / FR-STN-01, FR-STN-02
func test_build_position_rules() -> void:
	var station := Station.new(20)
	var spec := _spec()
	# Off the 8×8 map: refused, nothing reserved.
	for position: Vector2i in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(8, 0), Vector2i(0, 8)]:
		assert_object(station.requestBuild(spec, position)).override_failure_message("%s" % position).is_null()
	assert_int(station.getSupply()["reserved"]).is_equal(0)
	# The far corner is still on the map.
	var unbuilt := station.requestBuild(spec, Vector2i(7, 7))
	assert_object(unbuilt).is_not_null()
	assert_int(station.getSupply()["reserved"]).is_equal(4)
	# A cell taken by an unbuilt or a built facility is refused, reserving nothing more.
	assert_object(station.requestBuild(spec, Vector2i(7, 7))).is_null()
	assert_object(station.placeBuilt(spec, Vector2i(0, 0))).is_not_null()
	assert_object(station.requestBuild(spec, Vector2i(0, 0))).is_null()
	assert_object(station.placeBuilt(spec, Vector2i(0, 0))).is_null()
	assert_int(station.getSupply()["reserved"]).is_equal(4)


# TC-STN-03 (Station side) / FR-STN-02
func test_cancel_build_frees_the_cell() -> void:
	var station := Station.new(10)
	var spec := _spec()
	var canceled := station.requestBuild(spec, Vector2i(3, 3))
	assert_object(canceled).is_not_null()
	station.cancelBuild(canceled)
	# The facility is gone from the map and the cell can be used again.
	assert_object(station.getFacilityAt(Vector2i(3, 3))).is_null()
	var again := station.requestBuild(spec, Vector2i(3, 3))
	assert_object(again).is_not_null()
	# Completing the canceled facility later does nothing: no supply spent twice.
	station.completeBuild(canceled)
	assert_bool(canceled.built).is_false()
	var supply := station.getSupply()
	assert_int(supply["total"]).is_equal(10)
	assert_int(supply["reserved"]).is_equal(4)
