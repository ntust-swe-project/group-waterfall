# Agent-written tests (Claude Code): a run lost part way through a wave ends at
# once (FR-CORE-06; SDS seq-crisis "當場結束，不再處理本波後續事件").
# Not an STS step: decided in the PR A3 diff review (2026-12-19).
extends GdUnitTestSuite


## Two equipment failures of 30 damage each in one wave. Failing below 95%
## integrity, the first one (100 − 0.2 × 30 = 94) already loses the run.
func test_lost_run_skips_rest_of_wave() -> void:
	var config := GameConfig.new()
	config.failIntegrity = 95.0
	var clock := GameClock.new()
	clock.startNewGame(1, config)
	clock.setColonists([Colonist.new(), Colonist.new(), Colonist.new()])
	var wave := Wave.new(1, 0.0)
	for i in 2:
		var crisis := EquipmentFailure.new()
		crisis.severity = 30
		wave.crises.append(crisis)
	clock.crisisManager.currentWave = wave

	clock.tick(0.1)

	assert_int(clock.state).is_equal(GameState.LOST)
	assert_int(clock.failReason).is_equal(FailReason.STATION_DESTROYED)
	assert_int(wave.appliedCount).is_equal(1)
	assert_float(clock.station.computeIntegrity()).is_equal_approx(94.0, 0.001)
	assert_object(clock.settlement).is_not_null()
	if clock.settlement != null:
		assert_float(clock.settlement.integrity).is_equal_approx(94.0, 0.001)


## Without a stop check (HW5 callers, tests) the whole wave still fires.
func test_wave_without_stop_check_applies_all() -> void:
	var station := Station.new(10)
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.COMM), Vector2i(5, 4))
	var wave := Wave.new(1, 0.0)
	for i in 2:
		var crisis := MeteorStrike.new()
		crisis.severity = 10
		wave.crises.append(crisis)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	assert_int(wave.trigger(CrisisContext.new(rng, [], [], station))).is_equal(2)
	assert_int(wave.appliedCount).is_equal(2)
