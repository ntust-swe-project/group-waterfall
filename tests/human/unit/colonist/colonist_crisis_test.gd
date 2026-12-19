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
	c.updateVitals(20.0)
	assert_int(c.hp).is_equal(92)
	assert_int(c.stress).is_equal(4)
