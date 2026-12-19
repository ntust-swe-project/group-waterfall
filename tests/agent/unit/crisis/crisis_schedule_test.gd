# Agent-written tests (Claude Code) for wave scheduling: TC-CRI-02.
extends GdUnitTestSuite

const FakeRandom := preload("res://tests/agent/unit/crisis/fake_crisis_random.gd")

const SEEDS: Array[int] = [11, 23, 37, 41, 59, 67, 73, 89, 97, 101]
const DAYS := 30


# TC-CRI-02 / FR-CRI-02
func test_trigger_time_is_random() -> void:
	# Step 1: 10 seeds, 30 days each; record every trigger second.
	var secondsByDay := {}
	for s in SEEDS:
		var manager := CrisisManager.new(s)
		for day in range(1, DAYS + 1):
			var wave := manager.scheduleWave(day)
			assert_object(wave).override_failure_message("seed %d, day %d: no wave" % [s, day]).is_not_null()
			if wave == null:
				return
			(secondsByDay.get_or_add(day, []) as Array).append(wave.triggerSecond)
	for day in range(1, DAYS + 1):
		var seconds: Array = secondsByDay[day]
		var distinct := {}
		for second in seconds:
			distinct[second] = true
		assert_int(distinct.size()).override_failure_message("day %d: all 10 seeds fire at %s" % [day, seconds]) \
			.is_greater(1)
		# Step 2: 0 <= trigger second < 60.
		for second in seconds:
			assert_float(second).override_failure_message("day %d: %f" % [day, second]).is_greater_equal(0.0)
			assert_float(second).override_failure_message("day %d: %f" % [day, second]).is_less(CrisisManager.DAY_SECONDS)

	# Step 3: a fake random source at its smallest and largest value.
	var low := CrisisManager.new(1)
	low.random = FakeRandom.new(FakeRandom.Mode.MIN)
	var lowWave := low.scheduleWave(1)
	assert_object(lowWave).is_not_null()
	if lowWave != null:
		assert_float(lowWave.triggerSecond).is_equal_approx(0.0, 0.001)
	var high := CrisisManager.new(1)
	high.random = FakeRandom.new(FakeRandom.Mode.MAX)
	var highWave := high.scheduleWave(1)
	assert_object(highWave).is_not_null()
	if highWave != null:
		assert_float(highWave.triggerSecond).is_less(CrisisManager.DAY_SECONDS)
