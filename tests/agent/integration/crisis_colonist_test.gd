# Agent-written tests (Claude Code) for the colonist crisis: TC-CRI-09.
extends GdUnitTestSuite

const SEED := 20261219
const EVENTS := 30


## 3 colonists with tolerance 0 (so D = L); the second one is dead.
func _colonists() -> Array:
	var dead := Colonist.new()
	dead.isAlive = false
	return [Colonist.new(), dead, Colonist.new()]


## EVENTS colonist crises, levels drawn by CrisisManager.scheduleWave() itself.
func _colonist_crises(manager: CrisisManager) -> Array[ColonistDeterioration]:
	var found: Array[ColonistDeterioration] = []
	var day := 1
	while found.size() < EVENTS and day < 10000:
		for crisis in manager.scheduleWave(1 + day % 30).crises:
			if crisis is ColonistDeterioration and found.size() < EVENTS:
				found.append(crisis)
		day += 1
	return found


# TC-CRI-09 / FR-CRI-09, IF-07
func test_colonist_deterioration_event() -> void:
	var manager := CrisisManager.new(SEED)
	var crises := _colonist_crises(manager)
	assert_int(crises.size()).is_equal(EVENTS)

	var last: Colonist = null
	for crisis in crises:
		var colonists := _colonists()
		var ctx := CrisisContext.new(manager.random.rng, [], colonists, null)
		assert_bool(crisis.apply(ctx)).is_true()

		# 步驟 1：等級 1～3；恰好 1 名存活的殖民者受影響，死亡者不會被選中
		assert_int(crisis.level).is_between(1, 3)
		var affected := colonists.filter(func(c: Colonist) -> bool: return c.currentCrisisImpact > 0)
		assert_int(affected.size()).is_equal(1)
		if affected.size() != 1:
			continue
		assert_bool(affected[0].isAlive).is_true()
		assert_object(crisis.target).is_same(affected[0])
		assert_object(crisis.target).is_not_same(colonists[1])

		# 步驟 2：傳給殖民者的資料：殖民者、等級 L、持續 30 秒（IF-07）
		assert_int(crisis.target.currentCrisisImpact).is_equal(crisis.level)
		assert_float(crisis.durationSeconds).is_equal_approx(30.0, 0.001)
		last = crisis.target

	# 步驟 3：注入 29 秒仍受影響，再 1 秒影響結束
	assert_object(last).is_not_null()
	if last == null:
		return
	last.updateVitals(29.0)
	assert_int(last.currentCrisisImpact).is_greater(0)
	last.updateVitals(1.0)
	assert_int(last.currentCrisisImpact).is_equal(0)
