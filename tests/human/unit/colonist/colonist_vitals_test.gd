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
	
	
# TC-COL-01 / FR-COL-01
func test_colonists_are_independent() -> void:
	var c1 := _make_colonist()
	var c2 := _make_colonist()
	c1.hp -= 10
	c1.satiety -= 5
	c1.stress += 5
	assert_int(c1.satiety).is_equal(25)
	assert_int(c1.hp).is_equal(90)
	assert_int(c1.stress).is_equal(5)
	assert_int(c2.satiety).is_equal(30)
	assert_int(c2.hp).is_equal(100)
	assert_int(c2.stress).is_equal(0)


# TC-COL-02 / FR-COL-02
func test_initial_values() -> void:
	var c := Colonist.new()
	assert_int(c.satiety).is_equal(30)
	assert_int(c.hp).is_equal(100)
	assert_int(c.stress).is_equal(0)
	
	
# TC-COL-03 / FR-COL-03
func test_value_clamps() -> void:
	var c := _make_colonist()
	c.hp += 10
	assert_int(c.hp).is_equal(100)
	c.hp -= 150
	assert_int(c.hp).is_equal(0)
	c.satiety += 5
	assert_int(c.satiety).is_equal(30)
	c.satiety -= 40
	assert_int(c.satiety).is_equal(0)
	c.stress -= 5
	assert_int(c.stress).is_equal(0)
	c.stress += 60
	assert_int(c.stress).is_equal(50)
	
	
# TC-COL-04 / FR-COL-04
func test_satiety_decay() -> void:
	var c := _make_colonist()
	c.updateVitals(19.0)
	assert_int(c.satiety).is_equal(30)
	c.updateVitals(1.0)
	assert_int(c.satiety).is_equal(29)
	c.updateVitals(20.0)
	assert_int(c.satiety).is_equal(28)
	var c2 := _make_colonist()
	c2.satiety = 0
	c2.updateVitals(40.0)
	assert_int(c2.satiety).is_equal(0)
	
	
# TC-COL-06 / FR-COL-06
func test_starvation_damage() -> void:
	var c := _make_colonist()
	c.satiety = 0
	c.updateVitals(2.9)
	assert_int(c.hp).is_equal(100)
	c.updateVitals(0.1)
	assert_int(c.hp).is_equal(99)
	c.updateVitals(6.0)
	assert_int(c.hp).is_equal(97)
	var c1 := _make_colonist()
	c1.satiety = 1
	c1.updateVitals(9.0)
	assert_int(c1.hp).is_equal(100)
	
	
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
