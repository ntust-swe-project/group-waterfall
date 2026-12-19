# Agent-written tests (Claude Code) for repair requests: the Station side of
# TC-STN-13 (FR-STN-16, FR-STN-23). Creating the single REPAIR task needs
# TaskDispatcher (B4), so TC-STN-13 itself stays deferred; this only checks
# the repair_needed signal that TaskDispatcher will listen to (SDS: Station
# does not depend on TaskDispatcher).
extends GdUnitTestSuite


func _place(station: Station, position: Vector2i) -> Facility:
	var spec := FacilitySpec.new("test_facility", FacilityCategory.AUTO_PRODUCTION, 4, 1)
	return station.placeBuilt(spec, position)


# TC-STN-13 (Station side) / FR-STN-16, FR-STN-23
func test_repair_needed_signal() -> void:
	var station := Station.new(10)
	var a := _place(station, Vector2i(0, 0))
	var b := _place(station, Vector2i(2, 0))
	var full := _place(station, Vector2i(4, 0))
	full.damage = 100
	var requests: Array[Facility] = []
	station.repair_needed.connect(func(facility: Facility) -> void: requests.append(facility))

	# One crisis event: a +20, b +0, full +30 (already 100, so no change).
	# Only a facility whose damage went up asks for repair, once.
	station.damageFacilities({a: 20, b: 0, full: 30})
	assert_int(requests.size()).is_equal(1)
	assert_object(requests[0]).is_same(a)

	# A day passes: a gets worse (20 -> 30) and asks again; TaskDispatcher
	# keeps a single REPAIR task (FR-STN-23). full stays at 100 and does not ask.
	requests.clear()
	station.dailyDecay()
	assert_int(a.damage).is_equal(30)
	assert_int(requests.size()).is_equal(1)
	assert_object(requests[0]).is_same(a)

	# Repair finishes: damage 0, no new request, no supply spent (FR-STN-23).
	requests.clear()
	station.completeRepair(a)
	assert_int(a.damage).is_equal(0)
	assert_array(requests).is_empty()
	assert_int(station.getSupply()["total"]).is_equal(10)
