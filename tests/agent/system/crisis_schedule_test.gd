# Agent-written tests (Claude Code) for the daily crisis: TC-CRI-01.
extends GdUnitTestSuite

const SEEDS := [1, 42, 2026]


## Integrity and communication that never lose the run; the crises still hit
## the real station the run started with.
class SafeStation extends Station:
	func _init() -> void:
		super(10)

	func computeIntegrity() -> float:
		integrity = 100.0
		return integrity

	func isCommDown() -> bool:
		return false


## Plays a whole run with [param seed] and returns its crisis manager.
func _play_30_days(seed: int) -> CrisisManager:
	var clock := GameClock.new()
	clock.startNewGame(seed)
	clock.setColonists([Colonist.new(), Colonist.new(), Colonist.new()])
	clock.station = SafeStation.new()
	for i in 30 * 60:
		clock.tick(1.0)
	assert_int(clock.state).is_equal(GameState.WON)
	return clock.crisisManager


# TC-CRI-01 / FR-CRI-01
func test_every_day_has_crisis() -> void:
	for seed in SEEDS:
		var manager := _play_30_days(seed)

		# 步驟 1：30 筆紀錄，每天（含第 1 天）至少 1 個危機事件
		assert_int(manager.history.size()) \
			.override_failure_message("seed %d: %d waves" % [seed, manager.history.size()]) \
			.is_equal(30)
		for i in manager.history.size():
			var wave: Wave = manager.history[i]
			assert_int(wave.day).is_equal(i + 1)
			assert_bool(wave.triggered).is_true()
			assert_int(wave.crises.size()).is_greater_equal(1)
