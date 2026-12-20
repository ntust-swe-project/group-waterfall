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


#TC-COL-16 / FR-COL-17
func test_starting_colonists()->void:
	var colonists := ColonistFactory.createStartingColonists()
	assert_int(colonists.size()).is_equal(3)

	# 每一列是 [建造, 維修, 生產, 耐受性]，順序 A、B、C
	var expected := [
		[2, 1, 0, 0],
		[0, 2, 1, 1],
		[1, 0, 2, 2],
	]
	if colonists.size() != 3:
		return
	for i in expected.size():
		var c: Colonist = colonists[i]
		assert_int(c.buildSkill)\
		.override_failure_message("colonist %d buildSkill" % i)\
		.is_equal(expected[i][0])
		
		assert_int(c.repairSkill)\
		.override_failure_message("colonist %d repairSkill " % i)\
		.is_equal(expected[i][1])
		
		assert_int(c.productionSkill)\
		.override_failure_message("colonist %d productionSkill " % i)\
		.is_equal(expected[i][2])
		
		assert_int(c.tolerance)\
		.override_failure_message("colonist %d tolerance " % i)\
		.is_equal(expected[i][3])
