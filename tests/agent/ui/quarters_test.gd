# Agent-written tests (Claude Code) for the crew quarters on the map and idle
# colonists: TC-STN-20 and TC-UI-08 (FR-STN-28, UI-14, SRS v1.1 draft, 施家瑋
# 2026-12-25). Written before the implementation, so they fail at first.
extends GdUnitTestSuite

const FARM := Vector2i(2, 3)
const COMM := Vector2i(5, 4)
const IDS: Array[String] = ["A", "B", "C"]


func _open() -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	assert_bool(ScreenProbe.start_quiet(screen)).is_true()
	await await_idle_frame()
	await await_idle_frame()
	screen.refresh()
	return screen


func _layer(screen: MainScreen) -> ColonistLayer:
	return screen.get_node("%ColonistLayer") as ColonistLayer


func _map(screen: MainScreen) -> StationMap:
	return screen.get_node("%StationMap") as StationMap


func _feet(screen: MainScreen, id: String) -> Vector2:
	var sprite := _layer(screen).spriteOf(id)
	return sprite.global_position + sprite.offset + ColonistSprite.FEET


func _cellAt(screen: MainScreen, id: String) -> Vector2i:
	for y in Station.MAP_SIZE.y:
		for x in Station.MAP_SIZE.x:
			if _map(screen).cellAt(Vector2i(x, y)).get_global_rect().has_point(_feet(screen, id)):
				return Vector2i(x, y)
	return CommandPanel.NO_TARGET


# TC-STN-20（FR-STN-28）：居住艙佔一格、免費、不能在上面蓋東西，也不算設施
func test_quarters_take_a_cell_but_are_no_facility() -> void:
	var session := GameSession.new()
	session.startNewGame(1, GameConfig.new())
	var station := session.clock.station
	station.quarters = Station.DEFAULT_QUARTERS
	var spec := FacilityCatalog.get_spec(FacilityCatalog.MANUAL_FARM)
	assert_object(station.requestBuild(spec, Station.DEFAULT_QUARTERS)).is_null()
	assert_dict(station.getSupply()).is_equal({"total": 10, "reserved": 0, "available": 10})
	assert_object(station.getFacilityAt(Station.DEFAULT_QUARTERS)).is_null()
	assert_int(station.getBuiltFacilities().size()).is_equal(2)
	# 旁邊的格子照常可以蓋
	assert_object(station.requestBuild(spec, Station.DEFAULT_QUARTERS + Vector2i.LEFT)).is_not_null()


# TC-UI-08（UI-14）：看得到居住艙的圖案，選到時寫出名稱，不能在上面建造
func test_quarters_are_shown_on_the_map() -> void:
	var screen := await _open()
	assert_str(_map(screen).iconAt(Station.DEFAULT_QUARTERS).kind).is_equal(FacilityIcon.QUARTERS)
	assert_str(_map(screen).cellAt(Station.DEFAULT_QUARTERS).text).is_empty()
	assert_object(screen.get_node_or_null("%CrewQuarters")).is_null()
	ScreenProbe.press(_map(screen).cellAt(Station.DEFAULT_QUARTERS))
	assert_str(ScreenProbe.label(screen, "TargetLabel").text).contains("居住艙")
	for spec in FacilityCatalog.all():
		assert_bool((screen.get_node("%CommandPanel") as CommandPanel).buildButton(spec.name).disabled).is_true()


# UI-14：沒有工作的人慢慢閒晃；停下來時不站在設施或居住艙的格子
func test_idle_colonists_stroll() -> void:
	var screen := await _open()
	var before := {}
	var moved := {"A": 0.0, "B": 0.0, "C": 0.0}
	var area := _map(screen).get_global_rect().grow(8.0)
	for id in IDS:
		before[id] = _feet(screen, id)
	for i in 600:
		_layer(screen).advance(0.05)
		screen.refresh()
		for id in IDS:
			var now := _feet(screen, id)
			var step := now.distance_to(before[id])
			assert_float(step).is_less(8.0)
			moved[id] += step
			before[id] = now
			assert_bool(area.has_point(now)).is_true()
			if _layer(screen).spriteOf(id).offset == Vector2.ZERO:
				assert_bool(_cellAt(screen, id) in [FARM, COMM, Station.DEFAULT_QUARTERS]).is_false()
	for id in IDS:
		assert_float(moved[id]).is_greater(200.0)


# UI-14：休息的人走進居住艙，三個人不重疊；休息完就離開
func test_resting_colonists_are_in_the_quarters() -> void:
	var screen := await _open()
	for colonist: Colonist in screen.session.colonists:
		colonist.stress = TaskDispatcher.REST_STRESS_THRESHOLD
	screen.advance(0.1)
	_layer(screen).advance(15.0)
	var places := {}
	for id in IDS:
		assert_int(_layer(screen).spriteOf(id).pose).is_equal(ColonistSprite.Pose.REST)
		assert_bool(_layer(screen).cellOf(id) == Station.DEFAULT_QUARTERS).is_true()
		assert_bool(_cellAt(screen, id) == Station.DEFAULT_QUARTERS).is_true()
		places[_feet(screen, id)] = true
	assert_int(places.size()).is_equal(3)

	screen.session.colonists[0].stress = 20
	for i in 3:
		screen.advance(0.1)
	assert_bool(_layer(screen).cellOf("A") == CommandPanel.NO_TARGET).is_true()
	for i in 400:
		_layer(screen).advance(0.05)
		screen.refresh()
	assert_bool(_cellAt(screen, "A") == Station.DEFAULT_QUARTERS).is_false()


# UI-14：心理崩潰的人也在居住艙；死亡的人留在原地
func test_collapsed_and_dead_colonists() -> void:
	var screen := await _open()
	var place := _feet(screen, "B")
	screen.session.colonists[0].stress = Colonist.MAX_STRESS
	screen.session.colonists[1].hp = 0
	screen.advance(0.1)
	_layer(screen).advance(15.0)
	assert_bool(_layer(screen).cellOf("A") == Station.DEFAULT_QUARTERS).is_true()
	assert_vector(_feet(screen, "B")).is_equal_approx(place, Vector2.ONE)
	for i in 100:
		_layer(screen).advance(0.05)
		screen.refresh()
	assert_vector(_feet(screen, "B")).is_equal_approx(place, Vector2.ONE)


# UI-14：站著的格子被拿來蓋設施時，閒著的人會讓開
func test_idle_colonist_leaves_a_new_facility() -> void:
	var screen := await _open()
	var cell := _cellAt(screen, "A")
	screen.session.clock.station.placeBuilt(FacilityCatalog.get_spec(FacilityCatalog.COMM), cell)
	screen.refresh()
	for i in 400:
		_layer(screen).advance(0.05)
		screen.refresh()
		if _layer(screen).spriteOf("A").offset == Vector2.ZERO:
			assert_bool(_cellAt(screen, "A") == cell).is_false()


# FR-STN-29：再玩一場換了位置時，地圖只留一個居住艙，休息的人走到新的位置
func test_the_map_follows_a_random_start() -> void:
	var screen := await _open()
	var places := {}
	for run in 6:
		screen.startNewGame(run, GameConfig.new())
		var quarters := screen.session.clock.station.quarters
		places[quarters] = true
		var found: Array[Vector2i] = []
		for y in Station.MAP_SIZE.y:
			for x in Station.MAP_SIZE.x:
				if _map(screen).iconAt(Vector2i(x, y)).kind == FacilityIcon.QUARTERS:
					found.append(Vector2i(x, y))
		assert_array(found).is_equal([quarters])
		screen.session.colonists[0].stress = TaskDispatcher.REST_STRESS_THRESHOLD
		screen.advance(0.1)
		assert_bool(_layer(screen).cellOf("A") == quarters).is_true()
	assert_int(places.size()).is_greater(1)


# 再玩一場時，居住艙落在上一場農田的格子，也不留下「無人操作」
func test_quarters_keep_no_text_of_the_last_run() -> void:
	var screen := await _open()
	var station := screen.session.clock.station
	assert_str(_map(screen).cellAt(FARM).text).contains("無人操作")
	station._facilities.clear()
	station.quarters = FARM
	screen.refresh()
	assert_str(_map(screen).iconAt(FARM).kind).is_equal(FacilityIcon.QUARTERS)
	assert_str(_map(screen).cellAt(FARM).text).is_empty()
