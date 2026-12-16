# TC-COL-08 / FR-COL-08: stress above 40 reduces efficiency by 30 percentage points.
extends GdUnitTestSuite

func _make_colonist() -> Colonist:
	var colonist := Colonist.new()
	colonist.satiety = 30
	colonist.stress = 0
	colonist.currentCrisisImpact = 0
	colonist.buildSkill = 0
	colonist.repairSkill = 0
	colonist.productionSkill = 0
	return colonist

# TC-COL-08 / FR-COL-08
func test_high_stress_penalty() -> void:
	var colonist := _make_colonist()
	var e := colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(1.0, 0.001)

	colonist.stress = 40  
	e = colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(1.0, 0.001)
	# 邊界：壓力 40（剛好不扣)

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

# TC-COL-05 / FR-COL-05
func test_low_satiety_penalty() -> void:
	var colonist := _make_colonist()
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
	

# TC-COL-09 / FR-COL-09
func test_penalties_are_additive() -> void:
	var colonist := _make_colonist()
	colonist.satiety = 4
	colonist.stress = 41
	var e := colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(0.5, 0.001)
	
# TC-COL-15 / FR-COL-15, FR-COL-16
func test_skill_levels() -> void:
	var colonist := _make_colonist()
	var e := colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(1.0, 0.001)
	
	colonist.buildSkill = 1
	e = colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(1.1, 0.001)
	
	colonist.buildSkill = 2
	e = colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(1.2, 0.001)
	
	colonist.buildSkill = 2
	e = colonist.calculateEfficiency(TaskKind.REPAIR)
	assert_float(e).is_equal_approx(1.0, 0.001)
	
	colonist.repairSkill = 2
	e = colonist.calculateEfficiency(TaskKind.REPAIR)
	assert_float(e).is_equal_approx(1.2, 0.001)
	
	colonist.repairSkill = 0
	colonist.buildSkill = 0
	colonist.productionSkill = 2
	e = colonist.calculateEfficiency(TaskKind.OPERATE)
	assert_float(e).is_equal_approx(1.2, 0.001)
	
	colonist.repairSkill = 2
	colonist.buildSkill = 2
	e = colonist.calculateEfficiency(TaskKind.EAT)
	assert_float(e).is_equal_approx(1.0, 0.001)

# TC-COL-19 / FR-COL-20
func test_crisis_penalty() -> void:
	var colonist := _make_colonist()
	var e := colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(1.0, 0.001)
	
	colonist.currentCrisisImpact = 1
	e = colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(0.9, 0.001)
	
	colonist.currentCrisisImpact = 2
	e = colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(0.8, 0.001)

	colonist.currentCrisisImpact = 3
	e = colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(0.7, 0.001)

# TC-COL-20 / FR-COL-21
func test_efficiency_formula() -> void:
	var colonist := _make_colonist()
	var e := colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(1.0, 0.001)
	
	colonist.satiety = 4
	colonist.stress = 41
	colonist.currentCrisisImpact = 1
	colonist.buildSkill = 2
	e = colonist.calculateEfficiency(TaskKind.BUILD)
	assert_float(e).is_equal_approx(0.48, 0.001)
