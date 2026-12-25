# Agent-written tests (Claude Code) for where a run starts: TC-STN-21
# (FR-STN-29, SRS v1.1 draft, 施家瑋 2026-12-25). Written before the
# implementation, so they fail at first.
extends GdUnitTestSuite


func _start(seed: int, random: bool = true) -> GameClock:
	var config := GameConfig.new()
	config.randomStart = random
	var clock := GameClock.new()
	clock.startNewGame(seed, config)
	return clock


# The cells of the manual farm, the communication facility and the quarters.
func _cells(clock: GameClock) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for kind: String in [FacilityCatalog.MANUAL_FARM, FacilityCatalog.COMM]:
		for facility in clock.station.getBuiltFacilities():
			if facility.spec.name == kind:
				result.append(facility.position)
	result.append(clock.station.quarters)
	return result


# 200 場：都有 1 座農田、1 座通訊設施和居住艙，在地圖內且互不相鄰
func test_start_cells_are_apart() -> void:
	for run in 200:
		var clock := _start(run)
		var cells := _cells(clock)
		assert_int(clock.station.getBuiltFacilities().size()).is_equal(2)
		assert_int(cells.size()).is_equal(3)
		for i in cells.size():
			assert_bool(Rect2i(Vector2i.ZERO, Station.MAP_SIZE).has_point(cells[i])).is_true()
			for j in i:
				var away := (cells[i] - cells[j]).abs()
				assert_int(maxi(away.x, away.y)).override_failure_message(
					"run %d: %s" % [run, cells]).is_greater(1)


# 每場不同；NFR-08：種子相同時位置也相同，而且不影響危機的亂數
func test_start_cells_follow_the_seed() -> void:
	var seen := {}
	for run in 50:
		var clock := _start(run)
		assert_array(_cells(clock)).is_equal(_cells(_start(run)))
		seen[str(_cells(clock))] = true
		assert_float(clock.crisisManager.currentWave.triggerSecond).is_equal(
			_start(run, false).crisisManager.currentWave.triggerSecond)
	assert_int(seen.size()).is_greater(40)


# 設定檔可以關掉隨機分布
func test_fixed_start() -> void:
	for run in 5:
		assert_array(_cells(_start(run, false))).is_equal(
			[GameClock.START_FARM_POSITION, GameClock.START_COMM_POSITION, Station.DEFAULT_QUARTERS])
