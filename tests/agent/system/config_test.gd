# Agent-written tests (Claude Code) for the config file: TC-NFR-03.
# Steps 3, 4 and 11 (satiety, instruction delay, work stress) belong to
# Colonist and TaskDispatcher; they are added in PR B4.
extends GdUnitTestSuite

const TEST_CONFIG := "user://test_game_config.json"


## A station whose integrity the test sets by hand.
class StubStation extends Station:
	var fakeIntegrity := 100.0

	func _init() -> void:
		super(10)

	func computeIntegrity() -> float:
		integrity = fakeIntegrity
		return integrity

	func isCommDown() -> bool:
		return false


class QuietCrisisManager extends CrisisManager:
	func onNewDay(_day: int) -> void:
		pass

	func tick(_secondsInDay: float) -> void:
		pass

	func onDayEnd(_day: int) -> void:
		pass


## Writes [param values] to a test config file and loads it, so the values
## really come from a file and no code changes (NFR-07).
func _config(values: Dictionary) -> GameConfig:
	var file := FileAccess.open(TEST_CONFIG, FileAccess.WRITE)
	file.store_string(JSON.stringify(values))
	file.close()
	return GameConfig.fromFile(TEST_CONFIG)


func _run(config: GameConfig) -> GameClock:
	var clock := GameClock.new()
	clock.startNewGame(1, config)
	return clock


func after() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CONFIG))


# TC-NFR-03 / NFR-07
func test_config_values_take_effect() -> void:
	# 步驟 1：一天長度改為 30
	var day := _run(_config({"dayLengthSeconds": 30.0}))
	day.station = StubStation.new()
	day.crisisManager = QuietCrisisManager.new()
	day.setColonists([Colonist.new()])
	day.tick(29.0)
	assert_int(day.day).is_equal(1)
	day.tick(1.0)
	assert_int(day.day).is_equal(2)

	# 步驟 2：開局物資改為 20
	var supply := _run(_config({"startSupply": 20}))
	assert_int(supply.station.getSupply()["total"]).is_equal(20)

	# 步驟 5：失敗門檻改為 30%，完整度 29% 判輸
	var fail := _run(_config({"failIntegrity": 30.0}))
	var stub := StubStation.new()
	fail.station = stub
	fail.crisisManager = QuietCrisisManager.new()
	fail.setColonists([Colonist.new()])
	stub.fakeIntegrity = 31.0
	fail.tick(0.1)
	assert_int(fail.state).is_equal(GameState.PLAYING)
	stub.fakeIntegrity = 29.0
	fail.tick(0.1)
	assert_int(fail.state).is_equal(GameState.LOST)
	assert_int(fail.failReason).is_equal(FailReason.STATION_DESTROYED)

	# 步驟 6：回本天數改為 5，自動化農田每日產出 = ceil(8 ÷ 5) = 2
	var payback := _config({"paybackDays": 5})
	assert_int(FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM, payback).outputPerDay).is_equal(2)

	# 步驟 7：強度倍率改為 3
	var ratio := _run(_config({"intensityRatio": 3.0}))
	var manager := ratio.crisisManager
	assert_float(manager.baseIntensity(30) / manager.baseIntensity(1)).is_equal_approx(3.0, 0.001)

	# 步驟 8：係數上下限改為 0.5～1.5，連續給最好的指標可升到 1.5
	var bounds := _run(_config({"minCoefficient": 0.5, "maxCoefficient": 1.5}))
	for i in 10:
		bounds.crisisManager.evaluateDevelopment(DevelopmentMetrics.new(20, 100.0, 3, 3))
	assert_float(bounds.crisisManager.coefficient).is_equal_approx(1.5, 0.001)

	# 步驟 9：總分天數權重改為 20，撐過 11 天時天數部分 220 分
	var weight := _config({"scoreDayWeight": 20})
	assert_int(Settlement.new(12, false, 0, 0, 0.0, 0, weight).computeScore()).is_equal(220)

	# 步驟 10：連鎖損壞速度改為每天 +20，損壞 10% 換日後為 30%
	var decay := _run(_config({"dailyDecay": 20, "randomStart": false}))
	var farm := decay.station.getFacilityAt(GameClock.START_FARM_POSITION)
	farm.damage = 10
	decay.station.dailyDecay()
	assert_int(farm.damage).is_equal(30)


# 不是 STS 的步驟：設定檔不存在時全部用預設值，開局仍和 TC-STN-02 一樣。
func test_missing_config_uses_defaults() -> void:
	var config := GameConfig.fromFile("user://no_such_config.json")
	assert_float(config.dayLengthSeconds).is_equal_approx(60.0, 0.001)
	assert_int(config.startSupply).is_equal(10)
	assert_float(config.failIntegrity).is_equal_approx(25.0, 0.001)


# 不是 STS 的步驟：遊戲實際使用的設定檔，廢棄物與回收站的數值和 SRS 一致
# （FR-STN-25～27）。其他測試用程式的預設值，檔案改錯時不會發現（PR #47 審查）。
func test_waste_values_of_the_game_file() -> void:
	var config := GameConfig.fromFile()
	assert_int(config.recyclerCost).is_equal(6)
	assert_int(config.wastePerFacility).is_equal(1)
	assert_int(config.recyclePerDay).is_equal(5)
	assert_int(config.wastePerHit).is_equal(10)
	assert_int(config.wasteDamage).is_equal(10)
	assert_bool(config.randomStart).is_true()


# 不是 STS 的步驟：廢棄物的數值改了設定檔就生效（NFR-07）
func test_waste_values_take_effect() -> void:
	var config := _config({"recyclePerDay": 3, "wastePerFacility": 2, "wastePerHit": 4,
		"wasteDamage": 20, "recyclerCost": 1})
	assert_int(FacilityCatalog.get_spec(FacilityCatalog.RECYCLER, config).buildCost).is_equal(1)
	var station := _run(config).station
	assert_int(station.config.recyclePerDay).is_equal(3)
	assert_int(station.config.wastePerFacility).is_equal(2)
	assert_int(station.config.wastePerHit).is_equal(4)
	assert_int(station.config.wasteDamage).is_equal(20)
