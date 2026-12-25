# Agent-written integration tests (Claude Code) for GameSession, the main loop
# that moves GameClock, the colonists and TaskDispatcher on together.
#
# Written before GameSession is implemented (only an empty skeleton exists),
# so every test here fails at first.
#
# Agreed design used here:
# - startNewGame() wires one clock, one list of colonists and one dispatcher.
# - step(delta) does nothing once the run has ended. Otherwise it calls, in
#   this order: clock.tick(), updateVitals() of every colonist,
#   dispatcher.tick(), checkSelfCare() of every colonist, dispatch(). A task
#   handed out at the end of a step therefore starts to progress in the next.
# - When clock.tick() itself ends the run, step() returns right after it.
# - A damaged facility gets a REPAIR task that is QUEUED at once, without the
#   player delay, so the next step() already hands it out.
#
# All tests use GameConfig.new(), never the config file, and switch off the
# crisis of day 1. Only test_step_stops_when_game_ends_mid_tick reaches the
# end of day 1, and the run is lost there, so no crisis of day 2 is drawn.
extends GdUnitTestSuite

const SEED := 1


## A started session with no crisis on day 1, or null (and a failed
## assertion) when startNewGame() did not wire it.
func _start_quiet_session() -> GameSession:
	var session := GameSession.new()
	var config := GameConfig.new()
	config.randomStart = false
	session.startNewGame(SEED, config)
	assert_object(session.clock).is_not_null()
	assert_object(session.dispatcher).is_not_null()
	assert_int(session.colonists.size()).is_equal(3)
	if session.clock == null or session.dispatcher == null or session.colonists.size() != 3:
		return null
	session.clock.crisisManager.currentWave = null
	return session


func _tasks_of_kind(session: GameSession, kind: int) -> Array[Task]:
	return session.dispatcher.getTasks().filter(
		func(t: Task) -> bool: return t.kind == kind)


# 開局：3 名殖民者 A、B、C（FR-COL-17）；時鐘、殖民者、分派器用的是同一份資料
func test_new_game_wiring() -> void:
	var session := _start_quiet_session()
	if session == null:
		return

	var ids := session.colonists.map(func(c: Colonist) -> String: return c.id)
	assert_array(ids).contains_exactly(["A", "B", "C"])
	# is_same() compares references: equal copies are not enough.
	assert_bool(is_same(session.clock.colonists, session.colonists)).is_true()
	assert_bool(is_same(session.dispatcher.colonists, session.colonists)).is_true()
	assert_object(session.clock.station).is_not_null()
	assert_object(session.dispatcher.station).is_same(session.clock.station)


# FR-COL-04：主迴圈推進 20 秒 → 每名殖民者飽食度 30 → 29
func test_step_moves_vitals() -> void:
	var session := _start_quiet_session()
	if session == null:
		return
	for colonist: Colonist in session.colonists:
		assert_int(colonist.satiety).is_equal(30)

	session.step(20.0)

	for colonist: Colonist in session.colonists:
		assert_int(colonist.satiety).is_equal(29)


# FR-COL-10、FR-COL-13、FR-COL-26、FR-COL-27：
# 飽食度 8 → 下一次 step() 就開始進食並預留 1 份；再 8 秒後吃完
func test_step_feeds_hungry_colonist() -> void:
	var session := _start_quiet_session()
	if session == null:
		return
	var a: Colonist = session.colonists[0]
	var station := session.clock.station
	a.satiety = 8

	# 步驟 1：開始進食
	session.step(0.1)
	var eats := _tasks_of_kind(session, TaskKind.EAT)
	assert_int(eats.size()).is_equal(1)
	if eats.size() != 1:
		return
	assert_str(eats[0].assignedColonistId).is_equal("A")
	assert_int(eats[0].status).is_equal(TaskStatus.RUNNING)
	assert_object(a.currentTask).is_same(eats[0])
	assert_int(station.getSupply()["reserved"]).is_equal(1)
	var satietyAtStart := a.satiety
	var totalAtStart: int = station.getSupply()["total"]

	# 步驟 2：分 16 次推進 8 秒。全程 8.1 秒，不到 20 秒，飽食度不會自然下降
	for i in 16:
		session.step(0.5)
	assert_int(eats[0].status).is_equal(TaskStatus.COMPLETED)
	assert_int(a.satiety).is_equal(satietyAtStart + 12)
	assert_int(station.getSupply()["reserved"]).is_equal(0)
	assert_int(station.getSupply()["total"]).is_equal(totalAtStart - 1)


# FR-STN-16、IF-03：開局的農田受損 → 下一次 step() 就有 1 名殖民者在維修
func test_step_repairs_damaged_facility() -> void:
	var session := _start_quiet_session()
	if session == null:
		return
	var station := session.clock.station
	var position := GameClock.START_FARM_POSITION
	var farm := station.getFacilityAt(position)
	assert_int(station.damageFacilities({farm: 10})).is_equal(10)

	session.step(0.1)

	var repairs := _tasks_of_kind(session, TaskKind.REPAIR)
	assert_int(repairs.size()).is_equal(1)
	if repairs.size() != 1:
		return
	var repair := repairs[0]
	assert_str(repair.targetId).is_equal("%d,%d" % [position.x, position.y])
	assert_int(repair.status).is_equal(TaskStatus.RUNNING)
	var workers := session.colonists.filter(
		func(c: Colonist) -> bool: return c.currentTask == repair)
	assert_int(workers.size()).is_equal(1)
	if workers.size() == 1:
		assert_str(repair.assignedColonistId).is_equal(workers[0].id)


# FR-CORE-06：遊戲結束後 step() 什麼都不做。
# A 的飽食度是 8，所以只要 step() 還有作用，就會多出進食工作、數值也會改變。
func test_ended_game_does_nothing() -> void:
	var session := _start_quiet_session()
	if session == null:
		return
	session.colonists[0].satiety = 8
	var vitals := func(c: Colonist) -> Array: return [c.hp, c.satiety, c.stress]
	var before := session.colonists.map(vitals)
	session.clock.endGame(GameState.LOST)

	session.step(60.0)

	assert_array(session.colonists.map(vitals)).is_equal(before)
	assert_array(session.dispatcher.getTasks()).is_empty()


# FR-CORE-06、FR-CORE-08：clock.tick() 途中失敗 → 同一次 step() 直接返回。
# 4 座設施各損壞 90，完整度 100 - 0.2 × 360 = 28，還沒失敗；第 1 天結束時
# 每日惡化讓每座到 100，完整度 20，低於 25。
func test_step_stops_when_game_ends_mid_tick() -> void:
	var session := _start_quiet_session()
	if session == null:
		return
	var station := session.clock.station
	var autoFarm := FacilityCatalog.get_spec(FacilityCatalog.AUTO_FARM)
	station.placeBuilt(autoFarm, Vector2i(0, 0))
	station.placeBuilt(autoFarm, Vector2i(7, 7))
	assert_int(station.getBuiltFacilities().size()).is_equal(4)
	for facility in station.getBuiltFacilities():
		facility.takeDamage(90)
	assert_bool(session.clock.checkFailure()).is_false()
	# 只要 step() 還往下做，A 就會多出進食工作
	session.colonists[0].satiety = 8
	var vitals := func(c: Colonist) -> Array: return [c.hp, c.satiety, c.stress]
	var before := session.colonists.map(vitals)

	session.step(60.0)

	assert_int(session.clock.state).is_equal(GameState.LOST)
	assert_int(session.clock.failReason).is_equal(FailReason.STATION_DESTROYED)
	assert_array(session.colonists.map(vitals)).is_equal(before)
	assert_array(_tasks_of_kind(session, TaskKind.EAT)).is_empty()
	for colonist: Colonist in session.colonists:
		assert_object(colonist.currentTask).is_null()
