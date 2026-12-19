# Human-written tests (施家瑋) for Settlement: TC-CORE-12.
extends GdUnitTestSuite


# TC-CORE-12 / FR-CORE-14
func test_compute_score() -> void:
	# Settlement.new(結束天數, 是否勝利, 已建成設施數, 自動化設施數, 完整度, 存活人數)
	var settlement := Settlement.new(12, false, 5, 2, 40.0, 2)
	assert_int(settlement.daysSurvived).is_equal(11)
	assert_int(settlement.computeScore()).is_equal(190)

	settlement = Settlement.new(30, true, 3, 1, 100.0, 3)
	assert_int(settlement.daysSurvived).is_equal(30)
	assert_int(settlement.computeScore()).is_equal(441)
	