# Agent-written tests (Claude Code) for facilities: TC-STN-06, 07, 08, 09, 12.
extends GdUnitTestSuite


func _spec(category: int, cost: int = 4, output: int = 2) -> FacilitySpec:
	return FacilitySpec.new("test_facility", category, cost, output)


func _built(facility: Facility) -> Facility:
	facility.built = true
	return facility


# TC-STN-06 / FR-STN-04, FR-STN-08
func test_facility_categories() -> void:
	var specs := FacilityCatalog.all()
	var names: Array = specs.map(func(s: FacilitySpec) -> String: return s.name)
	# Step 1: the three required kinds exist (FR-STN-08).
	assert_array(names).contains([FacilityCatalog.MANUAL_FARM, FacilityCatalog.AUTO_FARM, FacilityCatalog.COMM])
	# Step 2: every production facility is manual or automated, never both (FR-STN-04).
	for spec in specs:
		if spec.outputPerDay > 0:
			assert_int(spec.category).override_failure_message(spec.name) \
				.is_in([FacilityCategory.MANUAL_PRODUCTION, FacilityCategory.AUTO_PRODUCTION])
	# Step 3: communication is a function facility (FR-STN-04).
	var comm := FacilityCatalog.get_spec(FacilityCatalog.COMM)
	assert_int(comm.category).is_equal(FacilityCategory.FUNCTION)
	assert_int(FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM).category).is_equal(FacilityCategory.MANUAL_PRODUCTION)
	assert_int(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM).category).is_equal(FacilityCategory.AUTO_PRODUCTION)
	# Each category is placed as its own Facility subclass.
	var station := Station.new(10)
	assert_object(station.placeBuilt(_spec(FacilityCategory.MANUAL_PRODUCTION), Vector2i(0, 0))).is_instanceof(ManualFacility)
	assert_object(station.placeBuilt(_spec(FacilityCategory.AUTO_PRODUCTION), Vector2i(2, 0))).is_instanceof(AutoFacility)
	assert_object(station.placeBuilt(_spec(FacilityCategory.FUNCTION, 4, 0), Vector2i(4, 0))).is_instanceof(FunctionFacility)


# TC-STN-07 / FR-STN-05
func test_manual_facility_single_operator() -> void:
	var station := Station.new(10)
	var farm := station.placeBuilt(_spec(FacilityCategory.MANUAL_PRODUCTION), Vector2i(0, 0)) as ManualFacility
	var first := Colonist.new()
	var second := Colonist.new()
	assert_bool(farm.isAssignable()).is_true()
	# Step 1: assign the first colonist.
	assert_bool(station.assignOperator(farm, first)).is_true()
	assert_bool(farm.isAssignable()).is_false()
	# Step 2: a second colonist is refused, the first stays.
	assert_bool(station.assignOperator(farm, second)).is_false()
	assert_object(farm.operator).is_same(first)
	# Step 3: after release the second colonist can be assigned.
	station.releaseOperator(farm)
	assert_bool(station.assignOperator(farm, second)).is_true()
	assert_object(farm.operator).is_same(second)


# TC-STN-08 / FR-STN-06, FR-STN-07, FR-STN-09
func test_production_rules() -> void:
	var manual := _built(ManualFacility.new(_spec(FacilityCategory.MANUAL_PRODUCTION), Vector2i(0, 0))) as ManualFacility
	var auto := _built(AutoFacility.new(_spec(FacilityCategory.AUTO_PRODUCTION), Vector2i(2, 0)))
	# Step 1: a manual farm with an operator produces (FR-STN-09).
	manual.operator = Colonist.new()
	assert_int(manual.produce()).is_greater(0)
	# Step 2: without an operator it produces nothing (FR-STN-06).
	manual.operator = null
	assert_int(manual.produce()).is_equal(0)
	# Step 3: an automated farm produces with nobody assigned (FR-STN-07, FR-STN-09).
	assert_int(auto.produce()).is_greater(0)


# TC-STN-09 / FR-STN-10, FR-STN-11
func test_payback_and_cost() -> void:
	var station := Station.new(10)
	var x := 0
	# Step 1: every production facility earns back its cost within 10 days (FR-STN-10).
	for spec in FacilityCatalog.all():
		if spec.category == FacilityCategory.FUNCTION:
			continue
		var facility := station.placeBuilt(spec, Vector2i(x, 0))
		x += 2
		if facility is ManualFacility:
			(facility as ManualFacility).operator = Colonist.new()
		var total := 0
		for day in 10:
			total += facility.produce()
		assert_int(total).override_failure_message("%s: %d after 10 days, cost %d" % [spec.name, total, spec.buildCost]) \
			.is_greater(spec.buildCost)
	# Step 2: the automated farm costs more than the manual farm (FR-STN-11).
	var manualCost := FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM).buildCost
	var autoCost := FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM).buildCost
	assert_int(autoCost).is_greater(manualCost)


# TC-STN-12 / FR-STN-15
func test_fully_damaged_facility_stops() -> void:
	var farm := _built(AutoFacility.new(_spec(FacilityCategory.AUTO_PRODUCTION, 4, 2), Vector2i(0, 0)))
	var undamaged := farm.produce()
	assert_int(undamaged).is_equal(2)
	# Step 1: 99% damage changes nothing.
	farm.takeDamage(99)
	assert_bool(farm.isOperating()).is_true()
	assert_int(farm.produce()).is_equal(undamaged)
	# Step 2: 100% damage stops it.
	farm.takeDamage(1)
	assert_int(farm.damage).is_equal(100)
	assert_bool(farm.isOperating()).is_false()
	assert_int(farm.produce()).is_equal(0)
	# Step 3: repair restores it.
	farm.repair()
	assert_int(farm.damage).is_equal(0)
	assert_bool(farm.isOperating()).is_true()
	assert_int(farm.produce()).is_equal(undamaged)
