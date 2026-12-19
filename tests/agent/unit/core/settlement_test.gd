# Agent-written tests (Claude Code) for Settlement: TC-CORE-11.
extends GdUnitTestSuite


# TC-CORE-11 / FR-CORE-13
func test_settlement_metrics() -> void:
	# 已知的結束狀態：已建成 5 座（自動化 2）、完整度 40%、存活 2 人
	var clock := GameClock.new()
	clock.startNewGame(1)
	var station := clock.station
	var catalog_auto := FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM)
	var catalog_manual := FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM)
	var auto1 := station.placeBuilt(catalog_auto, Vector2i(0, 0))
	var auto2 := station.placeBuilt(catalog_auto, Vector2i(7, 7))
	var manual := station.placeBuilt(catalog_manual, Vector2i(0, 7))
	assert_int(station.getBuiltFacilities().size()).is_equal(5)
	# 損壞總和 300 → 完整度 100 − 0.2 × 300 = 40
	auto1.damage = 100
	auto2.damage = 100
	manual.damage = 100
	station.computeIntegrity()
	var dead := Colonist.new()
	dead.isAlive = false
	clock.setColonists([Colonist.new(), dead, Colonist.new()])

	# 步驟 1：由這個狀態建立 Settlement
	var settlement := Settlement.fromGame(clock)
	assert_int(settlement.builtCount).is_equal(5)
	assert_int(settlement.autoCount).is_equal(2)
	assert_float(settlement.integrity).is_equal_approx(40.0, 0.001)
	assert_int(settlement.aliveColonists).is_equal(2)
	# 步驟 2（比對結算畫面上的數值）要等結算畫面（UI），本 PR 不做。
