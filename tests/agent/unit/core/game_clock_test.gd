# Agent-written tests (Claude Code) for GameClock: TC-CORE-01, 06, 09.
extends GdUnitTestSuite


## A station whose integrity and communication the test sets by hand.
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


## A crisis manager that never fires anything, so only the test changes the state.
class QuietCrisisManager extends CrisisManager:
	func onNewDay(_day: int) -> void:
		pass

	func tick(_secondsInDay: float) -> void:
		pass

	func onDayEnd(_day: int) -> void:
		pass


## A run on day 1 with a stub station, no crises and 3 living colonists.
func _quiet_clock() -> GameClock:
	var clock := GameClock.new()
	clock.startNewGame(1)
	clock.station = StubStation.new()
	clock.crisisManager = QuietCrisisManager.new()
	clock.setColonists([Colonist.new(), Colonist.new(), Colonist.new()])
	return clock


# TC-CORE-01 / FR-CORE-01
func test_new_game_starts_at_day_1_and_advances() -> void:
	var clock := GameClock.new()

	# 步驟 1：開局
	clock.startNewGame(1)
	assert_int(clock.day).is_equal(1)
	assert_int(clock.state).is_equal(GameState.PLAYING)

	# 步驟 2：只注入時間，不呼叫任何玩家操作，累計 60 秒
	for i in 60:
		clock.tick(1.0)
	assert_int(clock.day).is_equal(2)
	assert_int(clock.state).is_equal(GameState.PLAYING)


# TC-CORE-06 / FR-CORE-06, FR-CORE-07
func test_failure_ends_game_immediately() -> void:
	var clock := _quiet_clock()
	var station := clock.station as StubStation
	clock.tick(4 * 60.0 + 20.0)
	assert_int(clock.day).is_equal(5)
	assert_float(clock.secondsInDay).is_equal_approx(20.0, 0.001)

	# 步驟 1：完整度 24% 後 tick(0.1)，同一次 tick 內判輸
	station.fakeIntegrity = 24.0
	clock.tick(0.1)
	assert_int(clock.state).is_equal(GameState.LOST)
	assert_int(clock.failReason).is_equal(FailReason.STATION_DESTROYED)
	assert_int(clock.day).is_equal(5)

	# 步驟 2：再注入 60 秒，天數與狀態都不變
	var secondsAtEnd := clock.secondsInDay
	clock.tick(60.0)
	assert_int(clock.day).is_equal(5)
	assert_int(clock.state).is_equal(GameState.LOST)
	assert_float(clock.secondsInDay).is_equal_approx(secondsAtEnd, 0.001)

	# 步驟 3：FailReason 恰好 3 個值
	var reasons := (FailReason as Script).get_script_constant_map()
	assert_int(reasons.size()).is_equal(3)
	assert_bool(reasons.has("STATION_DESTROYED")).is_true()
	assert_bool(reasons.has("CONTACT_LOST")).is_true()
	assert_bool(reasons.has("ALL_COLONISTS_DEAD")).is_true()


# TC-CORE-09 / FR-CORE-10
func test_all_colonists_dead_fails() -> void:
	var clock := _quiet_clock()
	var colonists := clock.colonists
	assert_int(colonists.size()).is_equal(3)
	if colonists.size() != 3:
		return

	# 步驟 1：2 名死亡
	colonists[0].isAlive = false
	colonists[1].isAlive = false
	clock.tick(0.1)
	assert_int(clock.state).is_equal(GameState.PLAYING)
	assert_int(clock.aliveCount()).is_equal(1)

	# 步驟 2：最後一名崩潰，仍算存活
	colonists[2].isCollapsed = true
	clock.tick(0.1)
	assert_int(clock.state).is_equal(GameState.PLAYING)

	# 步驟 3：最後一名死亡
	colonists[2].isAlive = false
	clock.tick(0.1)
	assert_int(clock.state).is_equal(GameState.LOST)
	assert_int(clock.failReason).is_equal(FailReason.ALL_COLONISTS_DEAD)
