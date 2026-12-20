# Agent-written tests (Claude Code): GameClock collects the day's production at
# the end of each day, before the daily decay (FR-STN-09, FR-CORE-02; SDS
# 附錄 A 第 5 條). Not a single STS test case.
extends GdUnitTestSuite


## A crisis manager that never fires anything, so only the test damages facilities.
class QuietCrisisManager extends CrisisManager:
	func onNewDay(_day: int) -> void:
		pass

	func tick(_secondsInDay: float) -> void:
		pass

	func onDayEnd(_day: int) -> void:
		pass


func _quiet_clock() -> GameClock:
	var clock := GameClock.new()
	clock.startNewGame(1, GameConfig.new())
	clock.crisisManager = QuietCrisisManager.new()
	return clock


func test_day_end_adds_production_to_supply() -> void:
	var clock := _quiet_clock()
	var autoFarm := FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM)
	clock.station.placeBuilt(autoFarm, Vector2i(0, 0))
	var start: int = clock.station.getSupply()["total"]

	# During the day nothing is added.
	clock.tick(59.0)
	assert_int(clock.station.getSupply()["total"]).is_equal(start)

	# At the day end the automated farm adds its output once. The opening
	# manual farm has no operator, so it adds nothing (FR-STN-06).
	clock.tick(1.0)
	assert_int(clock.day).is_equal(2)
	assert_int(clock.station.getSupply()["total"]).is_equal(start + autoFarm.outputPerDay)

	# One more day, one more output.
	clock.tick(60.0)
	assert_int(clock.station.getSupply()["total"]).is_equal(start + 2 * autoFarm.outputPerDay)


func test_production_is_collected_before_daily_decay() -> void:
	var clock := _quiet_clock()
	var autoFarm := FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM)
	var farm := clock.station.placeBuilt(autoFarm, Vector2i(0, 0))
	# 95 % damaged: still operating today; the decay at the day end takes it to 100 %.
	clock.station.damageFacilities({farm: 95})
	var start: int = clock.station.getSupply()["total"]

	clock.tick(60.0)

	assert_int(farm.damage).is_equal(100)
	assert_int(clock.station.getSupply()["total"]).is_equal(start + autoFarm.outputPerDay)

	# The next day it is stopped and adds nothing (FR-STN-15).
	clock.tick(60.0)
	assert_int(clock.station.getSupply()["total"]).is_equal(start + autoFarm.outputPerDay)
