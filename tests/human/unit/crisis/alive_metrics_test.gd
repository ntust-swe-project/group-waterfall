# Human-written test (施家瑋): CrisisManager counts only living colonists in
# its development metrics (FR-CRI-11, IF-08). Added before the ColonistRoster
# refactor, because no test covered this count yet.
extends GdUnitTestSuite

# FR-CRI-11 / IF-08：發展指標只算存活的殖民者
func test_metrics_count_only_living_colonists() -> void:
	var manager := CrisisManager.new(12345)
	var colonist_alive := Colonist.new()
	var colonist_dead := Colonist.new()
	colonist_dead.hp = 0
	manager.colonists = [colonist_alive, colonist_dead]
	assert_bool(colonist_dead.isAlive).is_false()
	assert_int(manager.currentMetrics().aliveColonists).is_equal(1)


# 追加測試：崩潰的殖民者也算存活
func test_metrics_count_collapsed_colonists() -> void:
	var manager := CrisisManager.new(12345)
	var colonist_alive := Colonist.new()
	var colonist_dead := Colonist.new()
	colonist_dead.hp = 0
	var colonist_collapsed := Colonist.new()
	colonist_collapsed.stress = 50
	assert_bool(colonist_collapsed.isCollapsed).is_true()
	assert_bool(colonist_collapsed.isAlive).is_true()
	manager.colonists = [colonist_alive, colonist_dead, colonist_collapsed]
	assert_int(manager.currentMetrics().aliveColonists).is_equal(2)