# Agent-written tests (Claude Code) for firing a wave. Not an STS test case:
# they cover SDS class-station-crisis ("Wave 由 CrisisManager 擁有",
# "沒有目標時改抽其他危機"), which TC-CRI-01 (system test, PR A3) only reaches
# end to end. Added after the review of PR A2.
extends GdUnitTestSuite

const SEED := 12345


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	return rng


func _farmSpec() -> FacilitySpec:
	return FacilitySpec.new("test_farm", FacilityCategory.AUTO_PRODUCTION, 4, 1)


func test_wave_fires_only_once() -> void:
	var station := Station.new(10)
	var farm := station.placeBuilt(_farmSpec(), Vector2i(0, 0))
	var crisis := EquipmentFailure.new()
	crisis.severity = 20
	var wave := Wave.new(1, 10.0)
	wave.crises.append(crisis)
	var ctx := CrisisContext.new(_rng(), [], [], station)

	assert_int(wave.trigger(ctx)).is_equal(1)
	assert_bool(wave.triggered).is_true()
	assert_int(farm.damage).is_equal(20)
	# A second call does nothing.
	assert_int(wave.trigger(ctx)).is_equal(0)
	assert_int(farm.damage).is_equal(20)


func test_crisis_without_target_is_swapped() -> void:
	# No communication facility: CommInterference has no target, so it is
	# swapped for the first other kind that takes effect, in allCrisisTypes()
	# order. That is MeteorStrike, which keeps the severity.
	var station := Station.new(10)
	var farm := station.placeBuilt(_farmSpec(), Vector2i(0, 0))
	var crisis := CommInterference.new()
	crisis.severity = 20
	var wave := Wave.new(1, 10.0)
	wave.crises.append(crisis)

	assert_int(wave.trigger(CrisisContext.new(_rng(), [], [], station))).is_equal(1)
	assert_bool(wave.crises[0] is MeteorStrike).is_true()
	assert_int(wave.crises[0].severity).is_equal(20)
	assert_int(farm.damage).is_equal(20)


func test_nothing_to_swap_to() -> void:
	# No facility and no colonist: no kind takes effect.
	var crisis := MeteorStrike.new()
	crisis.severity = 20
	var wave := Wave.new(1, 10.0)
	wave.crises.append(crisis)

	assert_int(wave.trigger(CrisisContext.new(_rng(), [], [], Station.new(10)))).is_equal(0)
	assert_bool(wave.triggered).is_true()
	assert_bool(wave.crises[0] is MeteorStrike).is_true()


func test_tick_fires_at_trigger_second() -> void:
	var station := Station.new(10)
	station.placeBuilt(_farmSpec(), Vector2i(0, 0))
	var manager := CrisisManager.new(SEED)
	manager.station = station
	manager.onNewDay(1)
	var wave := manager.currentWave
	assert_object(wave).is_not_null()
	if wave == null:
		return
	assert_int(wave.crises.size()).is_greater_equal(1)

	manager.tick(wave.triggerSecond - 0.01)
	assert_bool(wave.triggered).is_false()
	manager.tick(wave.triggerSecond)
	assert_bool(wave.triggered).is_true()
	assert_float(station.computeIntegrity()).is_less(100.0)
