# Agent-written integration tests (Claude Code) for the interfaces of the core
# flow (SRS 4.2): TC-IF-03 (IF-06) and TC-IF-04 (IF-08).
#
# Every run uses GameConfig.new() (not the config file) and drops the day's
# crisis wave, so random crises cannot change the numbers being checked.
extends GdUnitTestSuite

const LOG_PATH := "user://test_interfaces_debug_log.csv"


func _colonist(colonistId: String) -> Colonist:
	var colonist := Colonist.new()
	colonist.id = colonistId
	return colonist


## A new run on day 1 with 3 colonists and no crisis wave today.
func _new_run(config: GameConfig = null) -> GameClock:
	var clock := GameClock.new()
	clock.setColonists([_colonist("A"), _colonist("B"), _colonist("C")])
	var used := config if config != null else GameConfig.new()
	# The tests know where the first facilities stand.
	used.randomStart = false
	clock.startNewGame(1, used)
	clock.crisisManager.debugLogPath = LOG_PATH
	clock.crisisManager.currentWave = null
	return clock


## Two more automated farms, then every built facility at 95 damage:
## 100 − 0.2 × (4 × 95) = 24% integrity, below the 25% limit (FR-CORE-07).
func _destroy_station(clock: GameClock) -> void:
	var autoFarm := FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM, clock.config)
	clock.station.placeBuilt(autoFarm, Vector2i(0, 0))
	clock.station.placeBuilt(autoFarm, Vector2i(7, 7))
	for facility in clock.station.getBuiltFacilities():
		facility.takeDamage(95)


## The last line of the debug log, split into its 7 fields
## (day, base_intensity, coefficient, supply, integrity, auto_count, alive_colonists).
func _last_log_fields() -> PackedStringArray:
	var lines := FileAccess.get_file_as_string(LOG_PATH).strip_edges().split("\n")
	return lines[lines.size() - 1].strip_edges().split(",")


# TC-IF-03 / IF-06：核心流程提供給介面的資料
# 步驟 1 換日 → 天數 2；步驟 2 第 12 天以完整度失敗 → 勝敗、失敗條件、4 項指標與總分；
# 步驟 3 結算資料沒有剩餘時間、也沒有調整係數。
# 第 12 天直接設定 clock.day，不實際跑 11 天（隨機危機會讓結果不固定）。
func test_if06_core_to_ui() -> void:
	var clock := _new_run()

	# 步驟 1：換日
	clock.tick(clock.config.dayLengthSeconds)
	assert_int(clock.state).is_equal(GameState.PLAYING)
	assert_int(clock.day).is_equal(2)

	# 步驟 2：第 12 天，完整度 24% → 失敗
	clock.day = 12
	clock.crisisManager.currentWave = null
	_destroy_station(clock)
	clock.tick(0.1)
	assert_int(clock.state).is_equal(GameState.LOST)
	assert_int(clock.failReason).is_equal(FailReason.STATION_DESTROYED)
	var settlement := clock.settlement
	assert_object(settlement).is_not_null()
	if settlement == null:
		return
	assert_int(settlement.dayReached).is_equal(12)
	assert_int(settlement.daysSurvived).is_equal(11)
	assert_int(settlement.builtCount).is_equal(4)
	assert_int(settlement.autoCount).is_equal(2)
	assert_float(settlement.integrity).is_equal_approx(24.0, 0.001)
	assert_int(settlement.aliveColonists).is_equal(3)
	# 11 × 10 + 4 × 2 + 2 × 5 + 24 + 3 × 10（FR-CORE-14）
	assert_int(settlement.computeScore()).is_equal(182)

	# 步驟 3：結算資料沒有剩餘時間、也沒有調整係數
	for property in settlement.get_property_list():
		if not (property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var propertyName: String = String(property["name"]).to_lower()
		for forbidden in ["remain", "second", "time", "coefficient", "intensity"]:
			assert_bool(propertyName.contains(forbidden)) \
				.override_failure_message("Settlement exposes %s" % property["name"]).is_false()


# TC-IF-04 / IF-08：太空站與殖民者提供給危機、核心流程的指標
# 步驟 1：當天改變物資、完整度、自動化設施數與存活人數後換日，
# 危機系統（除錯紀錄那一行）讀到的是換日當下的值。
func test_if08_metrics() -> void:
	var clock := _new_run()
	var station := clock.station

	# 物資 10 → 7：預留 3 再消耗
	assert_bool(station.consumeSupply(station.reserveSupply(3))).is_true()
	# 完整度：人工農田受損 20
	station.getFacilityAt(GameClock.START_FARM_POSITION).takeDamage(20)
	# 自動化設施 0 → 1
	station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM, clock.config), Vector2i(0, 0))
	# 存活 3 → 2
	clock.colonists[0].hp = 0

	clock.tick(clock.config.dayLengthSeconds)
	assert_int(clock.state).is_equal(GameState.PLAYING)
	assert_int(clock.day).is_equal(2)

	# 換日當下：自動化農田產出 1（7 → 8）；只有受損的人工農田再衰退 10（20 → 30），
	# 完整度 100 − 0.2 × 30 = 94；人工農田沒有操作者，不產出。
	var fields := _last_log_fields()
	assert_int(fields.size()).is_equal(7)
	if fields.size() != 7:
		return
	assert_int(fields[0].to_int()).is_equal(1)
	assert_int(fields[3].to_int()).is_equal(8)
	assert_float(fields[4].to_float()).is_equal_approx(94.0, 0.001)
	assert_int(fields[5].to_int()).is_equal(1)
	assert_int(fields[6].to_int()).is_equal(2)
	# 和太空站、殖民者現在提供的值一致
	assert_int(fields[3].to_int()).is_equal(station.getSupply()["total"])
	assert_float(fields[4].to_float()).is_equal_approx(station.computeIntegrity(), 0.001)
	assert_int(fields[5].to_int()).is_equal(station.getAutoCount())
	assert_int(fields[6].to_int()).is_equal(clock.aliveCount())


# TC-IF-04 / IF-08 步驟 2：三種失敗情境，核心流程都判定失敗且原因正確。
# 一天拉長到 200 秒，通訊中斷 120 秒的過程不會跨日（換日會排新的危機）。
func test_if08_failures() -> void:
	var config := GameConfig.new()
	config.dayLengthSeconds = 200.0

	# 完整度 24%
	var destroyed := _new_run(config)
	_destroy_station(destroyed)
	destroyed.tick(0.1)
	assert_int(destroyed.state).is_equal(GameState.LOST)
	assert_int(destroyed.failReason).is_equal(FailReason.STATION_DESTROYED)

	# 通訊設施損壞 100 → 通訊中斷；119 秒還沒失敗，120 秒失去聯繫
	var silent := _new_run(config)
	silent.station.getFacilityAt(GameClock.START_COMM_POSITION).takeDamage(100)
	assert_bool(silent.station.isCommDown()).is_true()
	silent.tick(119.0)
	assert_int(silent.state).is_equal(GameState.PLAYING)
	silent.tick(1.0)
	assert_int(silent.state).is_equal(GameState.LOST)
	assert_int(silent.failReason).is_equal(FailReason.CONTACT_LOST)

	# 全員死亡
	var empty := _new_run(config)
	for colonist: Colonist in empty.colonists:
		colonist.hp = 0
	empty.tick(0.1)
	assert_int(empty.state).is_equal(GameState.LOST)
	assert_int(empty.failReason).is_equal(FailReason.ALL_COLONISTS_DEAD)
