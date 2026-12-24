# Agent-written UI tests (Claude Code) for the crisis effects: nothing before a
# crisis (FR-CRI-03), an effect at the right place after it (UI-11).
# Written before the effects are implemented (only empty methods exist), so
# they fail at first.
extends GdUnitTestSuite

const FARM := Vector2i(2, 3)
const COMM := Vector2i(5, 4)
## Longer than any effect lasts.
const LONG_ENOUGH := 5.0


func _open(config: GameConfig = null) -> MainScreen:
	var screen := scene_runner(ScreenProbe.SCENE).scene() as MainScreen
	var started := ScreenProbe.start_quiet(screen, config)
	assert_bool(started).override_failure_message("startNewGame() made no session").is_true()
	return screen if started else null


func _effects(screen: MainScreen) -> CrisisEffects:
	return screen.get_node("%CrisisEffects") as CrisisEffects


## A wave of [param crises] at second 20 of day 1.
func _schedule(screen: MainScreen, crises: Array[Crisis]) -> Wave:
	var wave := Wave.new(1, 20.0)
	wave.crises = crises
	screen.session.clock.crisisManager.currentWave = wave
	return wave


func _crisis(crisis: Crisis, severity: int) -> Crisis:
	crisis.severity = severity
	return crisis


## Everything that changes how [param root] and its children look.
func _look(root: Node) -> Dictionary:
	var result := {}
	var nodes := root.find_children("*", "CanvasItem", true, false)
	nodes.append(root)
	for node: CanvasItem in nodes:
		var look := [node.visible, node.modulate, node.self_modulate]
		if node is Control:
			var control := node as Control
			look.append_array([control.position, control.size, control.scale, control.rotation])
		if node is Label:
			look.append((node as Label).text)
		result[root.get_path_to(node)] = look
	return result


# FR-CRI-03：觸發前 0.1 秒，畫面和「今天沒有危機」時完全一樣，也沒有任何特效
func test_nothing_changes_before_a_crisis() -> void:
	var screen := _open()
	if screen == null:
		return
	await await_idle_frame()
	await await_idle_frame()
	ScreenProbe.start_quiet(screen)
	screen.advance(19.9)
	_effects(screen).advance(0.1)
	var without := _look(screen)

	ScreenProbe.start_quiet(screen)
	var wave := _schedule(screen, [_crisis(MeteorStrike.new(), 20), _crisis(CommInterference.new(), 20)])
	screen.advance(19.9)
	_effects(screen).advance(0.1)

	assert_bool(wave.triggered).is_false()
	assert_bool(_effects(screen).isActive()).is_false()
	assert_array(_effects(screen).hitCells()).is_empty()
	assert_array(_effects(screen).hitColonists()).is_empty()
	var with_wave := _look(screen)
	assert_int(with_wave.size()).is_equal(without.size())
	for path: NodePath in without:
		assert_array(with_wave.get(path, [])).override_failure_message(
			"%s looks different before the crisis" % path).is_equal(without[path])

	# 對照：觸發後才有
	screen.advance(0.1)
	assert_bool(wave.triggered).is_true()
	assert_bool(_effects(screen).isActive()).is_true()


# UI-11、FR-CRI-06～08：特效在被擊中的設施那一格，播完就停，不會重播
func test_effect_is_at_the_hit_facility() -> void:
	for crisis: Crisis in [MeteorStrike.new(), CommInterference.new(), EquipmentFailure.new()]:
		var screen := _open()
		if screen == null:
			return
		_schedule(screen, [_crisis(crisis, 20)])
		screen.advance(20.0)
		var target: Facility = crisis.get("target")
		assert_object(target).is_not_null()
		assert_bool(_effects(screen).isActive()).is_true()
		assert_array(_effects(screen).hitCells()).contains_exactly([target.position])
		assert_array(_effects(screen).hitColonists()).is_empty()

		_effects(screen).advance(LONG_ENOUGH)
		assert_bool(_effects(screen).isActive()).is_false()
		screen.advance(1.0)
		assert_bool(_effects(screen).isActive()).is_false()
		assert_array(_effects(screen).hitCells()).is_empty()


# FR-CRI-09：殖民者狀態惡化的特效在那位殖民者身上
func test_effect_is_on_the_hit_colonist() -> void:
	var screen := _open()
	if screen == null:
		return
	var crisis := ColonistDeterioration.new()
	_schedule(screen, [crisis])
	screen.advance(20.0)

	assert_object(crisis.target).is_not_null()
	assert_array(_effects(screen).hitColonists()).contains_exactly([crisis.target.id])
	assert_array(_effects(screen).hitCells()).is_empty()


# 一波多個危機：每一個都有特效；沒有真的發生的（沒有目標）沒有特效
func test_every_crisis_of_a_wave_has_an_effect() -> void:
	var screen := _open()
	if screen == null:
		return
	var station := screen.session.clock.station
	var wave := Wave.new(1, 20.0)
	var strike := MeteorStrike.new()
	strike.target = station.getFacilityAt(FARM)
	var noise := CommInterference.new()
	noise.target = station.getFacilityAt(COMM)
	wave.crises = [strike, noise, EquipmentFailure.new(), ColonistDeterioration.new()]

	_effects(screen).play(wave)

	assert_array(_effects(screen).hitCells()).contains_exactly_in_any_order([FARM, COMM])
	assert_array(_effects(screen).hitColonists()).is_empty()


# FR-CORE-15：特效播到一半就開新局，新的一場沒有殘留；新局的第一波照常有特效
func test_new_game_stops_the_effects() -> void:
	var screen := _open()
	if screen == null:
		return
	for i in 2:
		_schedule(screen, [_crisis(MeteorStrike.new(), 20)])
		screen.advance(20.0)
		assert_bool(_effects(screen).isActive()).is_true()

		ScreenProbe.start_quiet(screen)

		assert_bool(_effects(screen).isActive()).is_false()
		assert_vector((screen.get_node("%Game") as Control).position).is_equal(Vector2.ZERO)


# NFR-06：特效的震動結束後，畫面回到原位
func test_shake_ends_at_the_original_place() -> void:
	var screen := _open()
	if screen == null:
		return
	_schedule(screen, [_crisis(MeteorStrike.new(), 20)])
	screen.advance(20.0)
	assert_bool(_effects(screen).isActive()).is_true()
	var game := screen.get_node("%Game") as Control
	for i in 60:
		_effects(screen).advance(0.05)
		assert_float(game.position.length()).is_less_equal(12.0)
	assert_bool(_effects(screen).isActive()).is_false()
	assert_vector(game.position).is_equal(Vector2.ZERO)
