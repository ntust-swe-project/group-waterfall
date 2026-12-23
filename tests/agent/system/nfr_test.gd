# Agent-written tests (Claude Code) for NFR-02, NFR-08 and NFR-09: TC-NFR-01,
# TC-NFR-02, TC-NFR-04.
extends GdUnitTestSuite


## Integrity and communication set by the test; the crises still hit the real
## station the run started with.
class StubStation extends Station:
	var fakeIntegrity := 100.0

	func _init() -> void:
		super(10)

	func computeIntegrity() -> float:
		integrity = fakeIntegrity
		return integrity

	func isCommDown() -> bool:
		return false


func _new_run(seed: int, logPath: String = "user://test_debug_log.csv") -> GameClock:
	var clock := GameClock.new()
	clock.startNewGame(seed)
	clock.crisisManager.debugLogPath = logPath
	clock.setColonists([Colonist.new(), Colonist.new(), Colonist.new()])
	clock.station = StubStation.new()
	return clock


## Kind, target and second of every crisis of the first [param days] days.
func _crisis_record(seed: int, days: int) -> Array:
	var clock := _new_run(seed)
	for i in days * 60:
		clock.tick(1.0)
	var record := []
	for wave in clock.crisisManager.history:
		var crises := []
		for crisis in wave.crises:
			var target = crisis.get("target")
			var where = null
			if target is Facility:
				where = target.position
			elif target is Colonist:
				where = clock.colonists.find(target)
			crises.append([crisis.get_script().get_global_name(), crisis.severity, where])
		record.append([wave.day, snappedf(wave.triggerSecond, 0.001), crises])
	return record


## The data lines of the debug log at [param path] (the header line left out).
func _log_lines(path: String) -> PackedStringArray:
	var lines := FileAccess.get_file_as_string(path).strip_edges().split("\n")
	if lines.size() > 0:
		lines.remove_at(0)
	return lines


func _assert_log(path: String, days: int) -> void:
	var lines := _log_lines(path)
	assert_int(lines.size()).is_equal(days)
	for i in lines.size():
		var fields := lines[i].strip_edges().split(",")
		# 天數、基準強度、調整係數、4 項評估指標
		assert_int(fields.size()).is_equal(7)
		if fields.size() != 7:
			continue
		assert_int(fields[0].to_int()).is_equal(i + 1)
		for field in fields:
			assert_bool(field.is_valid_float()).override_failure_message("not a number: " + field).is_true()


# TC-NFR-02 / NFR-08
func test_seed_reproducibility() -> void:
	# 步驟 1：種子 S 跑兩次 10 天，兩份危機紀錄完全相同
	var first := _crisis_record(77, 10)
	var second := _crisis_record(77, 10)
	assert_int(first.size()).is_equal(10)
	assert_array(second).is_equal(first)
	# 防呆（不是 STS 的步驟）：換一個種子，紀錄應該不同，避免「完全沒有亂數」也通過。
	assert_array(_crisis_record(78, 10)).is_not_equal(first)


# TC-NFR-04 / NFR-09
func test_debug_log() -> void:
	# 步驟 1：玩完 30 天
	var won := _new_run(5, "user://test_debug_log_won.csv")
	for i in 30 * 60:
		won.tick(1.0)
	assert_int(won.state).is_equal(GameState.WON)
	_assert_log("user://test_debug_log_won.csv", 30)

	# 步驟 2：在第 12 天失敗
	var lost := _new_run(5, "user://test_debug_log_lost.csv")
	while lost.day < 12 and lost.state == GameState.PLAYING:
		lost.tick(1.0)
	(lost.station as StubStation).fakeIntegrity = 24.0
	lost.tick(0.1)
	assert_int(lost.state).is_equal(GameState.LOST)
	_assert_log("user://test_debug_log_lost.csv", 12)
	# 步驟 3（畫面上看不到這些數值，同 TC-CRI-14）要等 UI，本 PR 不做。


# TC-NFR-01（NFR-02）：從載入主場景、開新局到可以接受操作，3 次都在 10 秒內
func test_new_game_load_time() -> void:
	for i in 3:
		var before := Time.get_ticks_msec()
		var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
		screen.startNewGame(i)
		await await_idle_frame()
		var seconds := (Time.get_ticks_msec() - before) / 1000.0
		print("TC-NFR-01 run %d: %.3f s" % [i + 1, seconds])
		assert_float(seconds).is_less_equal(10.0)
		var cell := (screen.get_node("%StationMap") as StationMap).cellAt(Vector2i(0, 0))
		assert_bool(ScreenProbe.press(cell)).is_true()
