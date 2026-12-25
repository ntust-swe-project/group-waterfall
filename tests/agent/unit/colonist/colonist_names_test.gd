# Agent-written tests (Claude Code) for the names of the colonists: TC-UI-07
# (UI-13, SRS v1.1 draft). Written before the names exist, so they fail at first.
extends GdUnitTestSuite


# TC-UI-07 / UI-13：三個名字開頭字母都不同，200 場都成立
func test_names_never_share_a_first_letter() -> void:
	for run in 200:
		var names := ColonistNames.pick(3, run)
		assert_int(names.size()).is_equal(3)
		var letters := {}
		for colonistName in names:
			assert_str(colonistName).is_not_empty()
			letters[colonistName.left(1).to_upper()] = true
		assert_int(letters.size()).override_failure_message("run %d: %s" % [run, names]).is_equal(3)


# UI-13：每場隨機；NFR-08：種子相同時名字也相同
func test_names_are_random_but_follow_the_seed() -> void:
	var seen := {}
	for run in 50:
		var names := ColonistNames.pick(3, run)
		assert_array(names).is_equal(ColonistNames.pick(3, run))
		seen["、".join(names)] = true
	assert_int(seen.size()).is_greater(40)


# UI-13：每位殖民者都有名字；NFR-08：抽名字不影響危機的亂數
func test_a_run_has_names_and_the_same_crises() -> void:
	var session := GameSession.new()
	session.startNewGame(7, GameConfig.new())
	assert_array(session.names.keys()).contains_exactly_in_any_order(["A", "B", "C"])
	assert_array(session.names.values()).is_equal(ColonistNames.pick(3, 7))

	var clock := GameClock.new()
	clock.startNewGame(7, GameConfig.new())
	assert_float(session.clock.crisisManager.currentWave.triggerSecond).is_equal(
		clock.crisisManager.currentWave.triggerSecond)
