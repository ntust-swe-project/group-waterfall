# Human-written tests for Colonist vitals and crisis effects (SRS 3.4).
extends GdUnitTestSuite

func _make_colonist() -> Colonist:
	var colonist := Colonist.new()
	colonist.hp = 100
	colonist.satiety = 30
	colonist.stress = 0
	colonist.currentCrisisImpact = 0
	colonist.buildSkill = 0
	colonist.repairSkill = 0
	colonist.productionSkill = 0
	colonist.tolerance = 0
	return colonist
	
	

# TC-COL-17 / FR-COL-18
func test_crisis_impact_d() -> void:
	var expected := [
	[1, 2, 3],   # tolerance 0
	[0, 1, 2],   # tolerance 1
	[0, 0, 1],   # tolerance 2
	]
	for tolerance in [0, 1, 2]:
		for level in [1, 2, 3]:
			var colonist := _make_colonist()
			colonist.tolerance = tolerance
			colonist.receiveCrisis(level, 30.0)
			assert_int(colonist.currentCrisisImpact)\
			.override_failure_message("tolerance %d, level %d" % [tolerance, level]) \
			.is_equal(expected[tolerance][level-1])
	
	
# TC-COL-18 / FR-COL-19
func test_crisis_damage_over_time() -> void:
	var c := _make_colonist()
	c.receiveCrisis(2,30.0)
	c.updateVitals(9.9)
	assert_int(c.hp).is_equal(100)
	assert_int(c.stress).is_equal(0)
	c.updateVitals(0.1)
	assert_int(c.hp).is_equal(96)
	assert_int(c.stress).is_equal(2)
	c.updateVitals(10.0)
	assert_int(c.hp).is_equal(92)
	assert_int(c.stress).is_equal(4)
	c.endCrisisEffect()
	assert_int(c.currentCrisisImpact).is_equal(0)
	c.updateVitals(20.0)
	assert_int(c.hp).is_equal(92)
	assert_int(c.stress).is_equal(4)


#TC-COL-18 / FR-COL-19, FR-CRI-09, IF-07：危機時間到自動結束
func test_crisis_expires_after_duration()->void:
	# 情境 1：29 秒 + 1 秒
	var c1 := _make_colonist()
	c1.receiveCrisis(2, 30.0)
	c1.updateVitals(29.0)
	assert_int(c1.currentCrisisImpact).is_equal(2)
	c1.updateVitals(1.0)
	assert_int(c1.currentCrisisImpact).is_equal(0)
	assert_int(c1.hp).is_equal(88)
	assert_int(c1.stress).is_equal(6)

	# 情境 2：一次跑 40 秒，第 30 秒之後不再扣血
	var c2 := _make_colonist()
	c2.receiveCrisis(2, 30.0)
	c2.updateVitals(40.0)
	assert_int(c1.currentCrisisImpact).is_equal(0)
	assert_int(c1.hp).is_equal(88)
	assert_int(c1.stress).is_equal(6)
