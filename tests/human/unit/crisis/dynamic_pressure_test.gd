# Human-written tests (施家瑋) for dynamic pressure: TC-CRI-04, 10, 12.
extends GdUnitTestSuite


# TC-CRI-04 / FR-CRI-04
func test_base_intensity_curve() -> void:
	var manager := CrisisManager.new(12345)

	# 步驟 1：後一天不低於前一天
	for d in range(1, 30):
		assert_float(manager.baseIntensity(d + 1)).is_greater_equal(manager.baseIntensity(d))

	# 步驟 2：第 30 天是第 1 天的 5 倍
	assert_float(manager.baseIntensity(30) / manager.baseIntensity(1)).is_equal_approx(5.0, 0.001)


# TC-CRI-10 / FR-CRI-10
func test_coefficient_applies_next_day() -> void:
	# 步驟 1：開局讀係數
	var manager := CrisisManager.new(12345)
	assert_float(manager.coefficient).is_equal_approx(1.0, 0.001)

	# 步驟 2：第 1 天結束，算出新係數 c
	var stub := DevelopmentMetrics.new(0, 25.0, 0, 1)
	manager.evaluateDevelopment(stub)
	var c := manager.coefficient
	assert_float(c).is_less(0.99)

	# 步驟 3：讀第 2 天的實際強度
	manager.onNewDay(2)
	assert_float(manager.intensity).is_equal_approx(manager.baseIntensity(2) * c, 0.001)


# TC-CRI-12 / FR-CRI-12
func test_coefficient_bounds() -> void:
	# 情境 1：連續 30 天都給最好的指標
	var manager1 := CrisisManager.new(12345)
	var stub1 := DevelopmentMetrics.new(20, 100.0, 3, 3)
	var history1: Array[float] = [manager1.coefficient]
	for i in 30:
		manager1.evaluateDevelopment(stub1)
		history1.append(manager1.coefficient)
	for i in 3:
		assert_float(history1[i]).is_less_equal(1.3)
	for i in range(3, history1.size()):
		assert_float(history1[i]).is_less_equal(1.3)
		assert_float(history1[i]).is_equal_approx(1.3, 0.001)

	# 情境 2：連續 30 天都給最差的指標
	var manager2 := CrisisManager.new(12345)
	var stub2 := DevelopmentMetrics.new(0, 25.0, 0, 1)
	var history2: Array[float] = [manager2.coefficient]
	for i in 30:
		manager2.evaluateDevelopment(stub2)
		history2.append(manager2.coefficient)
	for i in 3:
		assert_float(history2[i]).is_greater_equal(0.7)
	for i in range(3, history2.size()):
		assert_float(history2[i]).is_greater_equal(0.7)
		assert_float(history2[i]).is_equal_approx(0.7, 0.001)
		