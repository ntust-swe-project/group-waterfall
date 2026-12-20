# Human-written tests (施家瑋) for GameClock: TC-CORE-02, 05, 07, 08.
extends GdUnitTestSuite

class StubStation extends Station:
	var fakeIntegrity := 100.0
	var fakeCommDown := false
	func _init() -> void:
		super(10)
	func computeIntegrity() -> float:
		integrity = fakeIntegrity
		return integrity
	func isCommDown() -> bool:
		return fakeCommDown

class StubCrisisManager extends CrisisManager:
	func onNewDay(_day: int) -> void:
		pass
	func tick(_secondsInDay: float) -> void:
		pass
	func onDayEnd(_day: int) -> void:
		pass

func start_a_stub_game() -> GameClock:
	var clock := GameClock.new()
	clock.startNewGame(1)
	clock.station = StubStation.new()
	clock.crisisManager = StubCrisisManager.new()
	clock.setColonists([Colonist.new(), Colonist.new(), Colonist.new()])
	return clock

# TC-CORE-02 / FR-CORE-02
func test_day_length_is_60_seconds() -> void:
	var clock := GameClock.new()
	clock.startNewGame(1)
	var day := 0
	var sec := 0.0
	var list: Array[float] = []

	# 59 sec -> Day 1
	clock.tick(59.0)
	sec += 59.0
	assert_int(clock.day).is_equal(1)

	# 60 sec -> Day 2
	day = clock.day
	clock.tick(1.0)
	sec += 1.0
	if day != clock.day:
		list.append(sec)
	assert_int(clock.day).is_equal(2)
	
	# 300 sec -> Day 6
	for i in 240:
		day = clock.day
		clock.tick(1.0)
		sec += 1.0
		if day != clock.day:
			list.append(sec)
	assert_int(list.size()).is_equal(5)
	assert_int(clock.day).is_equal(6)
	sec = 0.0
	for s in list:
		sec += 60.0
		assert_float(s).is_equal_approx(sec, 0.001)
	

# TC-CORE-05 / FR-CORE-05
func test_win_after_day_30() -> void:
	var clock := start_a_stub_game()

	# 第30天第59秒 -> state = PLAYING
	clock.tick(1799.0) # 經過29天59秒
	assert_int(clock.state).is_equal(GameState.PLAYING)
	assert_int(clock.day).is_equal(30)

	# 再加1秒 -> state = WON
	clock.tick(1.0)
	assert_int(clock.state).is_equal(GameState.WON)
	clock.tick(60.0)
	assert_int(clock.day).is_equal(30) # 天數不變


# TC-CORE-07 / FR-CORE-08
func test_integrity_below_25_fails() -> void:
	var clock := start_a_stub_game()
	var station := clock.station as StubStation

	# 完整度設26.0，再設25.0 -> state = PLAYING
	station.fakeIntegrity = 26.0
	clock.tick(0.1)
	assert_int(clock.state).is_equal(GameState.PLAYING)
	station.fakeIntegrity = 25.0
	clock.tick(0.1)
	assert_int(clock.state).is_equal(GameState.PLAYING)

	# 完整度設24.9 -> state = LOST ; failReason = STATION_DESTROYED
	station.fakeIntegrity = 24.9
	clock.tick(0.1)
	assert_int(clock.state).is_equal(GameState.LOST)
	assert_int(clock.failReason).is_equal(FailReason.STATION_DESTROYED)

	# 重新開局，完整度設24.0 -> state = LOST
	clock = start_a_stub_game()
	station = clock.station as StubStation
	station.fakeIntegrity = 24.0
	clock.tick(0.1)
	assert_int(clock.state).is_equal(GameState.LOST)
	assert_int(clock.failReason).is_equal(FailReason.STATION_DESTROYED)


# TC-CORE-08 / FR-CORE-09
func test_comm_down_120_seconds_fails() -> void:
	var clock := start_a_stub_game()
	var station := clock.station as StubStation

	# 通訊中斷119秒 -> state = PLAYING
	station.fakeCommDown = true
	clock.tick(119.0)
	assert_int(clock.state).is_equal(GameState.PLAYING)
	assert_int(clock.day).is_equal(2)

	# 再過1秒 -> state = LOST ; failReason = CONTACT_LOST
	clock.tick(1.0)
	assert_int(clock.state).is_equal(GameState.LOST)
	assert_int(clock.failReason).is_equal(FailReason.CONTACT_LOST)

	# 重新開局，中斷、恢復、再中斷 -> 確認不連續的中斷不會判輸
	clock = start_a_stub_game()
	station = clock.station as StubStation
	station.fakeCommDown = true
	clock.tick(100.0)
	station.fakeCommDown = false
	clock.tick(0.1)
	assert_float(clock.commDownSeconds).is_equal_approx(0.0, 0.001)
	station.fakeCommDown = true
	clock.tick(119.0)
	assert_int(clock.state).is_equal(GameState.PLAYING)
	assert_float(clock.commDownSeconds).is_equal_approx(119.0, 0.001)
