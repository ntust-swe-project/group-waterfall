# TC-COL-08 / FR-COL-08: stress above 40 reduces efficiency by 30 percentage points.
extends GdUnitTestSuite


func test_high_stress_penalty() -> void:
	var colonist := Colonist.new()# Arrange: 建立殖民者，把其他會影響效率的數值固定好
	colonist.stress = 0
	colonist.satiety = 30
	colonist.currentCrisisImpact = 0
	colonist.buildSkill = 0
	var e := colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(1.0, 0.001)

	colonist.stress = 40# 邊界：壓力 40（剛好不扣）
	e = colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(1.0, 0.001)

	colonist.stress = 41
	e = colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(0.7, 0.001)
	# 邊界：壓力 41（剛好開始扣）
	
	colonist.stress = 0
	e = colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(1.0, 0.001)
	# 範圍兩端：壓力 0、50
	
	colonist.stress = 50
	e = colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(0.7, 0.001)


func test_low_satiety_penalty() -> void:
	var colonist := Colonist.new()
	colonist.stress = 0
	colonist.satiety = 30
	colonist.currentCrisisImpact = 0
	colonist.buildSkill = 0
	var e := colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(1.0, 0.001)
	
	colonist.satiety = 0
	e = colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(0.8, 0.001)
	
	colonist.satiety = 4#剛好開始扣
	e = colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(0.8, 0.001)
	
	colonist.satiety = 5
	e = colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(1.0, 0.001)
	

# 4 and 41 trigger both penalties: 100% - 20% - 30% = 50%, not 0.8 x 0.7 = 56%
func test_penalties_are_additive() -> void:
	var colonist := Colonist.new()
	colonist.currentCrisisImpact = 0
	colonist.buildSkill = 0
	colonist.satiety = 4
	colonist.stress = 41
	var e := colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(0.5, 0.001)
	
