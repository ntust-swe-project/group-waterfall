# Agent-written tests (Claude Code) for station damage: TC-STN-11, 14.
# Neighbors are the four cells up, down, left and right (SDS: Facility.neighbors()).
extends GdUnitTestSuite


func _place(station: Station, position: Vector2i, damage: int) -> Facility:
	var spec := FacilitySpec.new("test_facility", FacilityCategory.AUTO_PRODUCTION, 4, 2)
	var facility := station.placeBuilt(spec, position)
	facility.damage = damage
	return facility


# TC-STN-11 / FR-STN-14
func test_damaged_facility_list() -> void:
	var station := Station.new(10)
	var a := _place(station, Vector2i(0, 0), 0)
	var b := _place(station, Vector2i(2, 0), 0)
	var c := _place(station, Vector2i(4, 0), 0)
	assert_array(station.getDamagedFacilities()).is_empty()
	# Step 1: a at 30%, b at 70%.
	station.damageFacilities({a: 30, b: 70})
	assert_array(station.getDamagedFacilities()).contains_exactly_in_any_order([a, b])
	assert_int(a.damage).is_equal(30)
	assert_int(b.damage).is_equal(70)
	assert_int(c.damage).is_equal(0)
	# Step 2: after repairing a, only b is left.
	station.completeRepair(a)
	assert_array(station.getDamagedFacilities()).contains_exactly([b])


# TC-STN-14 / FR-STN-17
func test_daily_decay_and_chain_damage() -> void:
	# Scenario 1: 10% -> 20%.
	var s1 := Station.new(10)
	var a1 := _place(s1, Vector2i(0, 0), 10)
	s1.dailyDecay()
	assert_int(a1.damage).is_equal(20)

	# Scenario 2: 40% -> 50%, the neighbor is not hit (d0 was 40).
	var s2 := Station.new(10)
	var a2 := _place(s2, Vector2i(0, 0), 40)
	var b2 := _place(s2, Vector2i(1, 0), 0)
	s2.dailyDecay()
	assert_int(a2.damage).is_equal(50)
	assert_int(b2.damage).is_equal(0)

	# Scenario 3: 50% -> 60%, the neighbor +5, a far facility untouched.
	var s3 := Station.new(10)
	var a3 := _place(s3, Vector2i(0, 0), 50)
	var b3 := _place(s3, Vector2i(1, 0), 0)
	var c3 := _place(s3, Vector2i(5, 5), 0)
	s3.dailyDecay()
	assert_int(a3.damage).is_equal(60)
	assert_int(b3.damage).is_equal(5)
	assert_int(c3.damage).is_equal(0)

	# Scenario 4: boundary, d0 = 49 does not spread.
	var s4 := Station.new(10)
	var a4 := _place(s4, Vector2i(0, 0), 49)
	var b4 := _place(s4, Vector2i(1, 0), 0)
	s4.dailyDecay()
	assert_int(a4.damage).is_equal(59)
	assert_int(b4.damage).is_equal(0)

	# Scenario 5: two neighbors with d0 >= 50 stack (+5 +5).
	var s5 := Station.new(10)
	_place(s5, Vector2i(0, 0), 50)
	var b5 := _place(s5, Vector2i(1, 0), 0)
	_place(s5, Vector2i(2, 0), 50)
	s5.dailyDecay()
	assert_int(b5.damage).is_equal(10)

	# Scenario 6: capped at 100, not 105.
	var s6 := Station.new(10)
	var a6 := _place(s6, Vector2i(0, 0), 95)
	s6.dailyDecay()
	assert_int(a6.damage).is_equal(100)

	# Scenario 7: d0 decides, not the order: b goes 45 -> 60, d (next to b only) stays 0.
	var s7 := Station.new(10)
	_place(s7, Vector2i(0, 0), 50)
	var b7 := _place(s7, Vector2i(1, 0), 45)
	var d7 := _place(s7, Vector2i(2, 0), 0)
	s7.dailyDecay()
	assert_int(b7.damage).is_equal(60)
	assert_int(d7.damage).is_equal(0)
