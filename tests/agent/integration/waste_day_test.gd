# Agent-written tests (Claude Code): what GameClock does with waste at the end
# of a day (FR-STN-25～27, FR-CORE-15), and that colonists repair the damage
# (FR-STN-16). Not a single STS test case. Written before the implementation.
extends GdUnitTestSuite


## A crisis manager that never fires anything, so only waste damages facilities.
class QuietCrisisManager extends CrisisManager:
	func onNewDay(_day: int) -> void:
		pass

	func tick(_secondsInDay: float) -> void:
		pass

	func onDayEnd(_day: int) -> void:
		pass


func _config(waste: int) -> GameConfig:
	var config := GameConfig.new()
	config.wastePerFacility = waste
	return config


func test_waste_counts_at_day_end() -> void:
	var clock := GameClock.new()
	clock.startNewGame(1, _config(10))
	clock.crisisManager = QuietCrisisManager.new()
	var farm := clock.station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM), Vector2i(0, 0))

	clock.tick(59.0)
	assert_int(clock.station.getWaste()).is_equal(0)
	clock.tick(1.0)

	# The new damage does not decay in the same night: 10, not 20.
	assert_int(clock.station.getWaste()).is_equal(10)
	var damages := clock.station.getBuiltFacilities().map(func(f: Facility) -> int: return f.damage)
	assert_array(damages).contains_exactly_in_any_order([10, 0, 0])
	assert_bool(farm.isOperating()).is_true()

	# FR-CORE-15: a new run starts clean.
	clock.startNewGame(2, _config(10))
	assert_int(clock.station.getWaste()).is_equal(0)


func test_waste_can_lose_the_run() -> void:
	var clock := GameClock.new()
	var config := _config(10)
	# Only waste adds damage in this run.
	config.dailyDecay = 0
	config.chainDamage = 0
	clock.startNewGame(1, config)
	clock.crisisManager = QuietCrisisManager.new()
	var farm := clock.station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM), Vector2i(0, 0))
	farm.damage = 90
	for x in 4:
		clock.station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.COMM), Vector2i(x * 2, 7)).damage = 70
	# 370 damage: integrity 26 before the day end; waste adds 10 damage: 24.
	assert_float(clock.station.computeIntegrity()).is_equal_approx(26.0, 0.001)

	clock.tick(60.0)

	assert_int(clock.state).is_equal(GameState.LOST)
	assert_int(clock.failReason).is_equal(FailReason.STATION_DESTROYED)


func test_colonists_repair_waste_damage() -> void:
	var session := GameSession.new()
	session.startNewGame(1, _config(10))
	session.clock.crisisManager.currentWave = null
	var station := session.clock.station
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM), Vector2i(0, 0))
	for i in 601:
		session.step(0.1)
	assert_int(session.clock.day).is_equal(2)
	# 自動化農田和有人自動操作的人工農田（FR-CTL-15）各產生 10
	assert_int(station.getDamagedFacilities().size()).is_equal(2)
	assert_bool(session.dispatcher.getTasks().any(
		func(t: Task) -> bool: return t.kind == TaskKind.REPAIR)).is_true()
