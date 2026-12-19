# Agent-written tests (Claude Code) for dynamic pressure: TC-CRI-11, 13.
extends GdUnitTestSuite

const SEED := 12345
## Stub metrics far beyond anything a run reaches, so they are the best and
## the worst the evaluation can see. Integrity 25 is the lowest value that
## does not end the game (FR-CORE-08).
const BEST := [100, 100.0, 10, 3]
const WORST := [0, 25.0, 0, 1]


func _metrics(values: Array) -> DevelopmentMetrics:
	return DevelopmentMetrics.new(values[0], values[1], values[2], values[3])


## Coefficient for day 2, evaluated at the end of day 1 (coefficient 1.0).
func _nextCoefficient(metrics: DevelopmentMetrics) -> float:
	var manager := CrisisManager.new(SEED)
	assert_float(manager.coefficient).is_equal_approx(1.0, 0.001)
	manager.evaluateDevelopment(metrics)
	return manager.coefficient


# TC-CRI-11 / FR-CRI-11, IF-08
func test_metrics_direction() -> void:
	# Base state: supply 10, integrity 70, 1 automated facility, 2 colonists alive.
	# Each step changes one metric only: [name, better, worse].
	var steps := [
		["supply", [20, 70.0, 1, 2], [2, 70.0, 1, 2]],
		["integrity", [10, 90.0, 1, 2], [10, 40.0, 1, 2]],
		["autoCount", [10, 70.0, 3, 2], [10, 70.0, 0, 2]],
		["aliveColonists", [10, 70.0, 1, 3], [10, 70.0, 1, 1]],
	]
	var anyDifferent := false
	for step in steps:
		var better := _nextCoefficient(_metrics(step[1]))
		var worse := _nextCoefficient(_metrics(step[2]))
		assert_float(better).override_failure_message("%s: better %f < worse %f" % [step[0], better, worse]) \
			.is_greater_equal(worse)
		if not is_equal_approx(better, worse):
			anyDifferent = true
	# Guard, not a step of the STS: if no metric moves the coefficient at all,
	# every >= above passes without testing anything (for example on the skeleton).
	assert_bool(anyDifferent).override_failure_message("no metric changed the coefficient").is_true()


# TC-CRI-13 / FR-CRI-13
func test_coefficient_daily_change() -> void:
	var manager := CrisisManager.new(SEED)
	var history: Array[float] = [manager.coefficient]
	# Days 1～5 end with the best metrics, days 6～10 suddenly with the worst.
	for day in range(1, 11):
		manager.evaluateDevelopment(_metrics(BEST if day <= 5 else WORST))
		history.append(manager.coefficient)
	# Step 1: every two adjacent days differ by at most 0.1, day 6 included.
	for i in range(1, history.size()):
		assert_float(absf(history[i] - history[i - 1])) \
			.override_failure_message("day %d -> %d: %f -> %f" % [i, i + 1, history[i - 1], history[i]]) \
			.is_less_equal(CrisisManager.MAX_DAILY_CHANGE + 0.001)
	# Guard, not a step of the STS: the coefficient must move at all, or the
	# check above passes without testing anything (for example on the skeleton).
	assert_float(history.max() - history.min()).override_failure_message("coefficient never changed: %s" % [history]) \
		.is_greater(0.001)
