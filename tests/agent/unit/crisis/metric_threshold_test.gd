# Agent-written tests (Claude Code) for the score thresholds of the
# development evaluation. TC-CRI-11 says: "若評估有門檻，門檻上與差一點的值都要測，
# 避免 ≥ 判定讓邊界 mutation 存活". Added after the review of PR A2.
#
# The coefficient moves at most 0.1 a day, so one evaluation cannot show a small
# score difference. Each case evaluates the same metrics for 10 days, after which
# the coefficient sits on its target 0.7 + 0.6 × score (it starts at 1.0, so at
# most 6 days are needed). The other metrics stay at the TC-CRI-11 base state
# (supply 10, integrity 70, 1 automated facility, 2 colonists alive), so the
# target stays inside 0.7～1.3 and is not clipped.
extends GdUnitTestSuite

const SEED := 12345
const DAYS := 10
## Smaller than any one-step score difference here (the smallest, integrity
## 25 → 26, moves the target by 0.6 / 4 / 75 = 0.002).
const SAME := 0.000001


## Target coefficient for supply, integrity, autoCount, aliveColonists.
func _settled(supply: int, integrity: float, autoCount: int, alive: int) -> float:
	var manager := CrisisManager.new(SEED)
	var metrics := DevelopmentMetrics.new(supply, integrity, autoCount, alive)
	for day in DAYS:
		manager.evaluateDevelopment(metrics)
	return manager.coefficient


func _assertSame(a: float, b: float, label: String) -> void:
	assert_float(a).override_failure_message("%s: %f != %f" % [label, a, b]).is_equal_approx(b, SAME)


func _assertHigher(a: float, b: float, label: String) -> void:
	assert_float(a).override_failure_message("%s: %f is not above %f" % [label, a, b]).is_greater(b + SAME)


func test_supply_threshold() -> void:
	# Full score from 20 supply.
	_assertHigher(_settled(20, 70.0, 1, 2), _settled(19, 70.0, 1, 2), "supply 20 vs 19")
	_assertSame(_settled(21, 70.0, 1, 2), _settled(20, 70.0, 1, 2), "supply 21 vs 20")
	# Zero score at 0 supply.
	_assertHigher(_settled(1, 70.0, 1, 2), _settled(0, 70.0, 1, 2), "supply 1 vs 0")


func test_integrity_threshold() -> void:
	# Zero score at or below 25 % (FR-CORE-08 loses below 25).
	_assertSame(_settled(10, 24.0, 1, 2), _settled(10, 25.0, 1, 2), "integrity 24 vs 25")
	_assertHigher(_settled(10, 26.0, 1, 2), _settled(10, 25.0, 1, 2), "integrity 26 vs 25")
	# Full score only at 100 %.
	_assertHigher(_settled(10, 100.0, 1, 2), _settled(10, 99.0, 1, 2), "integrity 100 vs 99")


func test_auto_count_threshold() -> void:
	# Full score from 3 automated facilities.
	_assertHigher(_settled(10, 70.0, 3, 2), _settled(10, 70.0, 2, 2), "autoCount 3 vs 2")
	_assertSame(_settled(10, 70.0, 4, 2), _settled(10, 70.0, 3, 2), "autoCount 4 vs 3")
	_assertHigher(_settled(10, 70.0, 1, 2), _settled(10, 70.0, 0, 2), "autoCount 1 vs 0")


func test_alive_colonists_threshold() -> void:
	# Zero score at 1 colonist or fewer; full score at 3 (FR-COL-17 starts with 3).
	_assertSame(_settled(10, 70.0, 1, 0), _settled(10, 70.0, 1, 1), "alive 0 vs 1")
	_assertHigher(_settled(10, 70.0, 1, 2), _settled(10, 70.0, 1, 1), "alive 2 vs 1")
	_assertHigher(_settled(10, 70.0, 1, 3), _settled(10, 70.0, 1, 2), "alive 3 vs 2")
	_assertSame(_settled(10, 70.0, 1, 4), _settled(10, 70.0, 1, 3), "alive 4 vs 3")
