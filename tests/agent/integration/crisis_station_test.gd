# Agent-written tests (Claude Code) for the per-event damage cap: TC-STN-15.
extends GdUnitTestSuite

const SEED := 20261219


## A station with a manual farm on every cell of the 8×8 map except (5, 4),
## where the communication facility stands. Every facility touches others.
func _full_station(config: GameConfig = null) -> Station:
	var station := Station.new(10, config)
	var farm := FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM)
	for x in Station.MAP_SIZE.x:
		for y in Station.MAP_SIZE.y:
			if Vector2i(x, y) != Vector2i(5, 4):
				station.placeBuilt(farm, Vector2i(x, y))
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.COMM), Vector2i(5, 4))
	return station


## Asks for [param amounts] on the first facilities of [param station] in one event.
func _request(station: Station, amounts: Array) -> int:
	var damages := {}
	var built := station.getBuiltFacilities()
	for i in amounts.size():
		damages[built[i]] = amounts[i]
	return station.damageFacilities(damages)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	return rng


# TC-STN-15 / FR-STN-18
func test_single_event_damage_cap() -> void:
	# 步驟 1：直接呼叫 damageFacilities()
	var s100 := _full_station()
	assert_int(_request(s100, [50, 50])).is_equal(100)
	assert_float(s100.integrity).is_equal_approx(80.0, 0.001)

	var s150 := _full_station()
	assert_int(_request(s150, [50, 50, 50])).is_equal(100)
	assert_float(s150.integrity).is_equal_approx(80.0, 0.001)

	var config := GameConfig.new()
	config.integrityLossPerDamage = 0.25
	var sK := _full_station(config)
	_request(sK, [50, 50])
	assert_float(100.0 - sK.integrity).is_less_equal(20.0 + 0.001)
	assert_float(100.0 - sK.integrity).is_greater(0.0)

	# 步驟 2～5：4 種危機各觸發一次，每次前重設狀態。
	# 嚴重度給 150（超過危機自己的上限 100），確認上限由 Station 統一處理。
	var colonists := [Colonist.new(), Colonist.new(), Colonist.new()]
	for crisis in CrisisManager.allCrisisTypes():
		var station := _full_station()
		var before := station.computeIntegrity()
		crisis.severity = 150
		if crisis is ColonistDeterioration:
			(crisis as ColonistDeterioration).level = 3
		var ctx := CrisisContext.new(_rng(), [], colonists, station)
		assert_bool(crisis.apply(ctx)) \
			.override_failure_message("%s did not apply" % crisis.get_script().get_global_name()) \
			.is_true()
		var drop := before - station.computeIntegrity()
		if crisis is ColonistDeterioration:
			assert_float(drop).is_equal_approx(0.0, 0.001)
		else:
			assert_float(drop) \
				.override_failure_message("%s dropped %f" % [crisis.get_script().get_global_name(), drop]) \
				.is_less_equal(20.0 + 0.001)
