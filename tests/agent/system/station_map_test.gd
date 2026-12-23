# Agent-written system test (Claude Code) for TC-STN-01.
# Written before the screen is implemented, so it fails at first.
extends GdUnitTestSuite


# TC-STN-01（FR-STN-01）：只有一張 2D 地圖，再開一局仍是同一張
func test_single_map() -> void:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	assert_bool(ScreenProbe.start_quiet(screen)).is_true()
	var maps := screen.find_children("*", "StationMap", true, false)
	assert_int(maps.size()).is_equal(1)
	assert_int(maps[0].get_child_count()).is_equal(Station.MAP_SIZE.x * Station.MAP_SIZE.y)

	ScreenProbe.start_quiet(screen)

	var again := screen.find_children("*", "StationMap", true, false)
	assert_int(again.size()).is_equal(1)
	assert_object(again[0]).is_same(maps[0])
	assert_int(again[0].get_child_count()).is_equal(Station.MAP_SIZE.x * Station.MAP_SIZE.y)
