# Agent-written tests (Claude Code) for farms that get an operator by
# themselves: TC-CTL-15 (FR-CTL-15, SRS v1.1 draft, 施家瑋 2026-12-25).
# Written before the implementation, so they fail at first.
extends GdUnitTestSuite

const FARM := Vector2i(2, 3)
const FARM_ID := "2,3"

var _session: GameSession
var _dispatcher: TaskDispatcher
var _farm: ManualFacility


func before_test() -> void:
	_session = GameSession.new()
	_session.startNewGame(1, GameConfig.new())
	_session.clock.crisisManager.currentWave = null
	_dispatcher = _session.dispatcher
	_farm = _session.clock.station.getFacilityAt(FARM) as ManualFacility


func _run(seconds: float) -> void:
	for i in int(seconds * 10.0):
		_session.step(0.1)


func _operateTasks() -> Array:
	return _dispatcher.getTasks().filter(
		func(t: Task) -> bool: return t.kind == TaskKind.OPERATE and t.status != TaskStatus.CANCELED)


# Only the first colonist can work.
func _leaveOne() -> Colonist:
	_session.colonists[1].hp = 0
	_session.colonists[2].hp = 0
	return _session.colonists[0]


# 不下任何指令：最會生產的人去操作，只有一項最低優先度的工作，當天有產出
func test_idle_colonist_operates_the_farm() -> void:
	_run(5.0)
	assert_object(_farm.operator).is_same(_session.colonists[2])
	assert_int(_operateTasks().size()).is_equal(1)
	if _operateTasks().size() == 1:
		assert_int(_operateTasks()[0].priority).is_equal(TaskDispatcher.MIN_PRIORITY)
		assert_int(_operateTasks()[0].status).is_equal(TaskStatus.RUNNING)
	assert_int(_farm.produce()).is_greater(0)
	assert_bool(_dispatcher.isAutoOperated(FARM_ID)).is_true()


# 玩家的工作優先：唯一能工作的人先去建造，完成後自己回到農田
func test_player_work_comes_first() -> void:
	var worker := _leaveOne()
	_run(1.0)
	assert_object(_farm.operator).is_same(worker)
	var station := _session.clock.station
	station.requestBuild(FacilityCatalog.get_spec(FacilityCatalog.COMM), Vector2i.ZERO)
	var build := _dispatcher.submitPlayerTask(TaskKind.BUILD, "0,0")
	_run(2.0)
	assert_object(worker.currentTask).is_same(build)
	assert_object(_farm.operator).is_null()
	_run(40.0)
	assert_int(build.status).is_equal(TaskStatus.COMPLETED)
	assert_object(_farm.operator).is_same(worker)
	assert_int(_operateTasks().size()).is_equal(1)


# FR-CTL-09：玩家取消後不再自動派人，直到玩家再次下令
func test_canceled_farm_stays_empty() -> void:
	_run(1.0)
	assert_int(_operateTasks().size()).is_equal(1)
	if _operateTasks().is_empty():
		return
	_dispatcher.cancelTask(_operateTasks()[0].id)
	_run(5.0)
	assert_object(_farm.operator).is_null()
	assert_array(_operateTasks()).is_empty()

	var order := _dispatcher.submitPlayerTask(TaskKind.OPERATE, FARM_ID)
	_run(2.0)
	assert_int(order.status).is_equal(TaskStatus.RUNNING)
	assert_object(_farm.operator).is_not_null()
	assert_bool(_dispatcher.isAutoOperated(FARM_ID)).is_false()


# FR-CTL-10：玩家指定的人取代自動操作的人
func test_player_choice_replaces_the_automatic_one() -> void:
	_run(1.0)
	assert_object(_farm.operator).is_same(_session.colonists[2])
	var order := _dispatcher.submitPlayerTask(TaskKind.OPERATE, FARM_ID, 3, "A")
	assert_object(order).is_not_null()
	_run(2.0)
	assert_object(_farm.operator).is_same(_session.colonists[0])
	assert_array(_operateTasks()).is_equal([order])


# 被拒絕的指令不影響自動操作
func test_refused_order_keeps_the_automatic_operator() -> void:
	_run(1.0)
	_session.colonists[0].hp = 0
	assert_object(_dispatcher.submitPlayerTask(TaskKind.OPERATE, FARM_ID, 3, "A")).is_null()
	_run(1.0)
	assert_object(_farm.operator).is_same(_session.colonists[2])


# FR-CTL-12：玩家指定的人死亡後，農田由別人自動接手
func test_someone_takes_over_from_the_dead() -> void:
	_dispatcher.submitPlayerTask(TaskKind.OPERATE, FARM_ID, 3, "A")
	_run(2.0)
	assert_object(_farm.operator).is_same(_session.colonists[0])
	_session.colonists[0].hp = 0
	_run(2.0)
	assert_object(_farm.operator).is_same(_session.colonists[2])


# 停止運作的農田、自動化設施和功能設施都不會自動派人
func test_only_working_manual_farms() -> void:
	_farm.takeDamage(100)
	_dispatcher.requestOperators()
	assert_array(_operateTasks()).is_empty()
	_farm.repair()
	_dispatcher.requestOperators()
	_dispatcher.requestOperators()
	assert_int(_operateTasks().size()).is_equal(1)
	if _operateTasks().size() == 1:
		assert_str(_operateTasks()[0].targetId).is_equal(FARM_ID)
