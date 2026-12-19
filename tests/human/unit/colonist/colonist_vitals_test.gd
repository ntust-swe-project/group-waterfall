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
	
	
## Gives [param colonist] a task of [param kind] that is already running.
func _start_running_task(colonist: Colonist, kind: int) -> Task:
	var task := Task.new(kind)
	colonist.startTask(task)
	task.status = TaskStatus.RUNNING
	return task
	
	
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
	

#TC-COL-07 / FR-COL-07
func test_work_increases_stress()->void:
	# 情境 1：建造中，每 20 秒壓力 +1
	var c := _make_colonist()
	_start_running_task(c, TaskKind.BUILD)
	c.updateVitals(19.0)
	assert_int(c.stress).is_equal(0)
	c.updateVitals(1.0)
	assert_int(c.stress).is_equal(1)
	c.updateVitals(20.0)
	assert_int(c.stress).is_equal(2)

	# 情境 2：休息 40 秒，壓力不變
	var c2 := _make_colonist()
	_start_running_task(c2, TaskKind.REST)
	c2.updateVitals(40.0)
	assert_int(c2.stress).is_equal(0)

	# 情境 3：沒有任務 40 秒，壓力不變
	var c3 := _make_colonist()
	c3.updateVitals(40.0)
	assert_int(c3.stress).is_equal(0)

	# 情境 4：正在移動 40 秒，壓力不變
	var c4 := _make_colonist()
	var task4 := _start_running_task(c4, TaskKind.BUILD)
	task4.status = TaskStatus.MOVING
	c4.updateVitals(40.0)
	assert_int(c4.stress).is_equal(0)

	# 情境 5：工作 10 秒 → 休息 10 秒 → 工作 10 秒，累積滿 20 秒
	var c5 := _make_colonist()
	_start_running_task(c5, TaskKind.BUILD)
	c5.updateVitals(10.0)
	_start_running_task(c5, TaskKind.REST)
	c5.updateVitals(10.0)
	_start_running_task(c5, TaskKind.BUILD)
	c5.updateVitals(10.0)
	assert_int(c5.stress).is_equal(1)


#TC-COL-11 / FR-COL-11
func test_rest_reduces_stress()->void:
	var c := _make_colonist()
	c.stress = 40
	_start_running_task(c, TaskKind.REST)
	c.updateVitals(4.9)
	assert_int(c.stress).is_equal(40)
	c.updateVitals(0.1)
	assert_int(c.stress).is_equal(39)
	c.updateVitals(5.0)
	assert_int(c.stress).is_equal(38)
	
	
#TC-COL-12 / FR-COL-12
func test_rest_recovers_hp()->void:
	# 情境 1：飽食度 > 0、沒有危機 → 會回血
	var c1 := _make_colonist()
	c1.hp = 90
	_start_running_task(c1, TaskKind.REST)
	c1.updateVitals(20.0)
	assert_int(c1.hp).is_equal(92)

	# 情境 2：飽食度 0 → 不回血，但飢餓會扣血
	var c2 := _make_colonist()
	c2.hp = 90
	c2.satiety = 0
	_start_running_task(c2, TaskKind.REST)
	c2.updateVitals(20.0)
	assert_int(c2.hp).is_equal(84)

	# 情境 3：受危機影響 → 不回血，但危機會扣血
	var c3 := _make_colonist()
	c3.hp = 90
	c3.receiveCrisis(1, 30.0)
	_start_running_task(c3, TaskKind.REST)
	c3.updateVitals(20.0)
	assert_int(c3.hp).is_equal(86)

	# 情境 4：HP 99 → 回到上限 100 就停
	var c4 := _make_colonist()
	c4.hp = 99
	_start_running_task(c4, TaskKind.REST)
	c4.updateVitals(20.0)
	assert_int(c4.hp).is_equal(100)
