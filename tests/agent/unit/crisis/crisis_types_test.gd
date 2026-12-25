# Agent-written tests (Claude Code) for the crisis kinds: TC-CRI-05, 06, 07, 15.
extends GdUnitTestSuite

const FakeRandom := preload("res://tests/agent/unit/crisis/fake_crisis_random.gd")

const SEED := 12345


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	return rng


func _spec(specName: String, category: int, cost: int = 4, output: int = 1) -> FacilitySpec:
	return FacilitySpec.new(specName, category, cost, output)


func _commSpec() -> FacilitySpec:
	return FacilitySpec.new(FacilityCatalog.COMM, FacilityCategory.FUNCTION, 4, 0)


func _kind(crisis: Crisis) -> String:
	if crisis is MeteorStrike:
		return "meteor"
	if crisis is CommInterference:
		return "comm"
	if crisis is SolarStorm:
		return "solar"
	if crisis is EquipmentFailure:
		return "equipment"
	if crisis is ColonistDeterioration:
		return "colonist"
	return "unknown"


# TC-CRI-05 / FR-CRI-05
func test_five_crisis_types() -> void:
	# Step 1: exactly 5 kinds, 3 external, 1 internal, 1 human.
	assert_int(MeteorStrike.new().category).is_equal(CrisisCategory.EXTERNAL)
	assert_int(CommInterference.new().category).is_equal(CrisisCategory.EXTERNAL)
	assert_int(SolarStorm.new().category).is_equal(CrisisCategory.EXTERNAL)
	assert_int(EquipmentFailure.new().category).is_equal(CrisisCategory.INTERNAL)
	assert_int(ColonistDeterioration.new().category).is_equal(CrisisCategory.HUMAN)
	var kinds: Array = CrisisManager.allCrisisTypes().map(_kind)
	assert_array(kinds).contains_exactly_in_any_order(["meteor", "comm", "equipment", "colonist", "solar"])

	# Step 2: a fake random source makes the picker draw 5 times, one per kind;
	# each picked crisis applies to a world that has a target for it.
	var manager := CrisisManager.new(SEED)
	manager.random = FakeRandom.new(FakeRandom.Mode.QUEUE, [0, 1, 2, 3, 4] as Array[int])
	var picked: Array = []
	for i in 5:
		var crisis := manager.pickCrisis()
		assert_object(crisis).override_failure_message("draw %d: no crisis" % i).is_not_null()
		if crisis == null:
			return
		picked.append(_kind(crisis))
		var station := Station.new(10)
		station.placeBuilt(_spec("test_farm", FacilityCategory.AUTO_PRODUCTION), Vector2i(0, 0))
		station.placeBuilt(_commSpec(), Vector2i(2, 0))
		var ctx := CrisisContext.new(_rng(), [], [Colonist.new()], station)
		assert_bool(crisis.apply(ctx)).override_failure_message("%s.apply() failed" % _kind(crisis)).is_true()
	assert_array(picked).contains_exactly_in_any_order(["meteor", "comm", "equipment", "colonist", "solar"])


# TC-CRI-06 / FR-CRI-06
func test_meteor_strike() -> void:
	var station := Station.new(10)
	var a := station.placeBuilt(_spec("test_a", FacilityCategory.AUTO_PRODUCTION), Vector2i(0, 0))
	var b := station.placeBuilt(_spec("test_b", FacilityCategory.AUTO_PRODUCTION), Vector2i(1, 0))
	var c := station.requestBuild(_spec("test_c", FacilityCategory.AUTO_PRODUCTION), Vector2i(5, 5))
	assert_object(a).is_not_null()
	assert_object(b).is_not_null()
	assert_object(c).is_not_null()
	if a == null or b == null or c == null:
		return
	assert_bool(c.built).is_false()
	var rng := _rng()
	for i in 20:
		# Reset the damage before each strike.
		station.completeRepair(a)
		station.completeRepair(b)
		var meteor := MeteorStrike.new()
		meteor.severity = 20
		assert_bool(meteor.apply(CrisisContext.new(rng, [], [], station))).is_true()
		var target := meteor.target
		# Step 2: the unbuilt facility c is never picked.
		assert_bool(target == a or target == b).override_failure_message("strike %d hit %s" % [i, target]).is_true()
		if target == null:
			return
		# Step 1: the target and its neighbors are damaged.
		assert_int(target.damage).override_failure_message("strike %d: target" % i).is_greater(0)
		var neighbors := target.neighbors()
		assert_int(neighbors.size()).override_failure_message("strike %d: a and b are neighbors" % i).is_equal(1)
		for neighbor in neighbors:
			assert_int(neighbor.damage).override_failure_message("strike %d: neighbor" % i).is_greater(0)
		assert_int(c.damage).is_equal(0)


# TC-CRI-07 / FR-CRI-07
func test_comm_interference() -> void:
	var station := Station.new(10)
	var comm1 := station.placeBuilt(_commSpec(), Vector2i(0, 0))
	var comm2 := station.placeBuilt(_commSpec(), Vector2i(2, 0))
	var farm := station.placeBuilt(_spec("test_farm", FacilityCategory.MANUAL_PRODUCTION), Vector2i(4, 0))
	assert_object(comm1).is_not_null()
	assert_object(comm2).is_not_null()
	assert_object(farm).is_not_null()
	if comm1 == null or comm2 == null or farm == null:
		return
	var crisis := CommInterference.new()
	crisis.severity = 20
	# Step 1: exactly one communication facility is damaged; the farm is not.
	assert_bool(crisis.apply(CrisisContext.new(_rng(), [], [], station))).is_true()
	var hit := [comm1, comm2].filter(func(f: Facility) -> bool: return f.damage > 0)
	assert_array(hit).has_size(1)
	if hit.size() == 1:
		assert_object(crisis.target).is_same(hit[0])
	assert_int(farm.damage).is_equal(0)


# TC-CRI-15 / FR-CRI-15, FR-STN-18
func test_solar_storm() -> void:
	var station := Station.new(10)
	var autoFarm := _spec("test_auto", FacilityCategory.AUTO_PRODUCTION)
	var farm1 := station.placeBuilt(autoFarm, Vector2i(0, 0))
	var farm2 := station.placeBuilt(autoFarm, Vector2i(2, 0))
	var comm := station.placeBuilt(_commSpec(), Vector2i(4, 0))
	var manual := station.placeBuilt(_spec("test_manual", FacilityCategory.MANUAL_PRODUCTION), Vector2i(6, 0))
	var stopped := station.placeBuilt(autoFarm, Vector2i(0, 2))
	stopped.damage = 100
	var site := station.requestBuild(autoFarm, Vector2i(2, 2))

	# Step 1: 30 damage is shared by the three operating facilities without an operator.
	var storm := SolarStorm.new()
	storm.severity = 30
	assert_bool(storm.apply(CrisisContext.new(_rng(), [], [], station))).is_true()
	assert_array(storm.targets).contains_exactly_in_any_order([farm1, farm2, comm])
	for hit: Facility in [farm1, farm2, comm]:
		assert_int(hit.damage).is_equal(10)
	assert_int(manual.damage).is_equal(0)
	assert_int(stopped.damage).is_equal(100)
	assert_int(site.damage).is_equal(0)

	# Step 2: what cannot be shared evenly is not lost.
	var uneven := SolarStorm.new()
	uneven.severity = 20
	assert_bool(uneven.apply(CrisisContext.new(_rng(), [], [], station))).is_true()
	assert_int(farm1.damage + farm2.damage + comm.damage).is_equal(50)
	for hit: Facility in [farm1, farm2, comm]:
		assert_int(hit.damage).is_between(16, 17)

	# Step 3: more facilities than damage: only those that were damaged count as hit.
	var small := SolarStorm.new()
	small.severity = 2
	assert_bool(small.apply(CrisisContext.new(_rng(), [], [], station))).is_true()
	assert_int(small.targets.size()).is_equal(2)

	# Step 4: only a manual farm: no target, nothing changes.
	var manualOnly := Station.new(10)
	var alone := manualOnly.placeBuilt(_spec("test_manual", FacilityCategory.MANUAL_PRODUCTION), Vector2i(0, 0))
	var none := SolarStorm.new()
	none.severity = 30
	assert_bool(none.apply(CrisisContext.new(_rng(), [], [], manualOnly))).is_false()
	assert_array(none.targets).is_empty()
	assert_int(alone.damage).is_equal(0)
