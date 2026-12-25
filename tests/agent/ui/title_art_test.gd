# Agent-written UI tests (Claude Code) for the picture of the title screen: the
# rocks fly to the lower left until they are gone and new ones keep coming, and
# the mouse can pull the colonists away from the station. The SRS has no
# requirement for this picture.
extends GdUnitTestSuite

const SCENE := "res://src/ui/title_screen.tscn"
const FRAME := 0.05
## Four minutes, many times what one rock needs to cross the screen.
const FRAMES := 4800
## Heights of the labels above the buttons with a tall font.
const TALL_LABELS := {"EnglishLabel": 50.0, "TitleLabel": 240.0, "GoalLabel": 60.0}


func _open() -> TitleArt:
	var art := scene_runner(SCENE).scene().get_node("Art") as TitleArt
	art.set_process(false)
	return art


## The end of the tail, the last part of [param rock] to leave the screen.
func _tail(rock: Vector4) -> Vector2:
	return Vector2(rock.x, rock.y) - TitleArt.ROCK_WAY * rock.z * TitleArt.ROCK_TAIL


# 施家瑋 2026-12-25：隕石一路往左下角飛，不倒回；整條尾巴離開畫面後才消失，
# 新的從右上角的畫面外進來，數量有上限
func test_rocks_fly_to_the_lower_left_and_new_ones_come() -> void:
	var art := _open()
	for run in 5:
		art.random.seed = run
		var wrong: Array[String] = []
		var gone := 0
		var added := 0
		for frame in FRAMES:
			var before := art.rocks.duplicate()
			art._process(FRAME)
			# A rock keeps its size and speed, so they tell which one it is.
			var now := {}
			for rock in art.rocks:
				now[Vector2(rock.z, rock.w)] = rock
			for rock: Vector4 in before:
				var id := Vector2(rock.z, rock.w)
				if now.has(id):
					var moved: Vector4 = now[id]
					if moved.x >= rock.x or moved.y <= rock.y or rock.x - moved.x > rock.w * FRAME:
						wrong.append("%s went to %s" % [rock, moved])
					now.erase(id)
					continue
				gone += 1
				var next := _tail(rock) + TitleArt.ROCK_WAY * rock.w * FRAME
				if next.x >= 0.0 and next.y <= art.size.y:
					wrong.append("%s vanished on the screen" % rock)
			for rock: Vector4 in now.values():
				added += 1
				if rock.x - rock.z < art.size.x or rock.y > art.size.y / 2.0:
					wrong.append("%s appeared on the screen" % rock)
			if art.rocks.is_empty() or art.rocks.size() > TitleArt.MOST_ROCKS:
				wrong.append("%d rocks" % art.rocks.size())
		assert_array(wrong).is_empty()
		assert_int(gone).is_greater(10)
		assert_int(added).is_greater(10)


# 一打開就有隕石在畫面裡，不用等第一顆飛進來
func test_rocks_are_there_from_the_start() -> void:
	var art := _open()
	assert_vector(art.size).is_equal(Vector2(1920, 1080))
	assert_bool(art.rocks.any(func(rock: Vector4) -> bool:
		return Rect2(Vector2.ZERO, art.size).has_point(Vector2(rock.x, rock.y)))).is_true()


# 離開的位置和起點依目前的畫面大小，不是固定的 1920×1080
func test_rocks_follow_the_size_of_the_screen() -> void:
	var art := _open()
	art.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for screen: Vector2 in [Vector2(2560, 1600), Vector2(1280, 720)]:
		art.size = screen
		art.rocks.clear()
		var starts: Array[float] = []
		var ends: Array[Vector2] = []
		for frame in FRAMES:
			var before := art.rocks.duplicate()
			art._process(FRAME)
			for rock: Vector4 in before:
				if not art.rocks.any(func(other: Vector4) -> bool: return other.w == rock.w):
					ends.append(_tail(rock))
			if art.rocks.size() > 0 and (before.is_empty() or art.rocks[-1].w != before[-1].w):
				starts.append(art.rocks[-1].x)
		assert_int(ends.size()).is_greater(10)
		assert_bool(starts.all(func(x: float) -> bool: return x > screen.x and x < screen.x + 200.0)).is_true()
		assert_bool(ends.all(func(tail: Vector2) -> bool:
			return tail.x < 20.0 or tail.y > screen.y - 20.0)).is_true()


# 隕石從按鈕下方飛過，不會跑到標題和按鈕後面；字型較高、選單較長時也一樣
func test_rocks_pass_below_the_menu() -> void:
	var art := _open()
	var menu := (art.get_parent().get_node("%Menu") as Control)
	# Taller than with Noto Sans CJK (Linux), so that the result does not depend
	# on the fonts of the computer.
	for label: String in TALL_LABELS:
		(menu.get_node(label) as Control).custom_minimum_size.y = TALL_LABELS[label]
	await await_idle_frame()
	await await_idle_frame()
	var rects: Array[Rect2] = []
	for node: Node in menu.find_children("*", "Control", false, false):
		if (node as Control).visible:
			rects.append((node as Control).get_global_rect().grow_side(SIDE_BOTTOM, 30.0))
	assert_int(rects.size()).is_greater(5)
	var behind: Array[String] = []
	# Fixed seeds: one run may have no large rock on the highest way.
	for run in 20:
		art.random.seed = run
		art.rocks.clear()
		for frame in FRAMES:
			art._process(FRAME)
			for rock in art.rocks:
				for rect in rects:
					if rect.grow(rock.z).has_point(Vector2(rock.x, rock.y)):
						behind.append("%s behind %s" % [rock, rect])
	assert_array(behind).is_empty()


# 隕石畫在選單後面，也不攔截滑鼠：在按鈕上按下滑鼠仍然會開始遊戲
func test_rocks_do_not_block_the_mouse() -> void:
	var art := _open()
	var screen := art.get_parent() as TitleScreen
	var opened := [0]
	screen.openGame = func() -> void: opened[0] += 1
	await await_idle_frame()
	assert_int(art.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_int(art.get_index()).is_less(screen.get_node("%Menu").get_index())
	var button := screen.get_node("%StartButton") as Button
	var place := button.get_global_rect().get_center()
	art.rocks.assign([Vector4(place.x, place.y, 34.0, 55.0)])
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = place
		event.global_position = place
		event.pressed = down
		screen.get_viewport().push_input(event, true)
	assert_int(opened[0]).is_equal(1)


## A mouse event at [param place]; [param down] is null while it only moves.
func _mouse(art: TitleArt, place: Vector2, down: Variant = null) -> void:
	var event: InputEventMouse
	if down == null:
		event = InputEventMouseMotion.new()
	else:
		event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down != false else 0
	event.position = place
	event.global_position = place
	art.get_viewport().push_input(event, true)


## The middle of a colonist on the title screen.
func _middle(art: TitleArt, index: int) -> Vector2:
	var sprite := art.get_child(index) as ColonistSprite
	return sprite.get_transform() * (ColonistSprite.SIZE / 2.0)


# 施家瑋 2026-12-25：綁在太空站上的小人可以拖拉，放開後線慢慢收回去
func test_colonists_can_be_pulled_and_come_back_slowly() -> void:
	var art := _open()
	await await_idle_frame()
	assert_int(art.get_child_count()).is_equal(3)
	for i in 3:
		var home := _middle(art, i)
		var target := Vector2(900, 200 + i * 300)
		# Not grabbed in the middle: it must not jump to the mouse.
		var grip := Vector2(6, -8)
		_mouse(art, home + grip, true)
		art._process(FRAME)
		assert_float(_middle(art, i).distance_to(home)).is_less(3.0)
		_mouse(art, target + grip)
		for frame in 40:
			art._process(FRAME)
			assert_float(_middle(art, i).distance_to(target)).is_less(0.1)
		_mouse(art, target + grip, false)
		var far := target.distance_to(home)
		var frames := 0
		while _middle(art, i).distance_to(home) > 30.0 and frames < 400:
			var before := _middle(art, i)
			art._process(FRAME)
			frames += 1
			# Slowly: no jump, and always toward the station.
			assert_float(_middle(art, i).distance_to(before)).is_less(20.0)
		assert_float(frames * FRAME).is_between(far / 400.0, 15.0)
		# The mouse does not hold it any more.
		_mouse(art, target)
		for frame in 100:
			art._process(FRAME)
		assert_float(_middle(art, i).distance_to(home)).is_less(30.0)


# 收線途中可以再抓住；其他小人不受影響
func test_a_colonist_can_be_caught_on_the_way_back() -> void:
	var art := _open()
	await await_idle_frame()
	var home := _middle(art, 0)
	var other := _middle(art, 1)
	_mouse(art, home, true)
	_mouse(art, Vector2(900, 100))
	art._process(FRAME)
	_mouse(art, Vector2(900, 100), false)
	for frame in 20:
		art._process(FRAME)
	var caught := _middle(art, 0)
	assert_float(caught.distance_to(home)).is_greater(100.0)
	_mouse(art, caught, true)
	for frame in 40:
		art._process(FRAME)
	assert_float(_middle(art, 0).distance_to(caught)).is_less(0.1)
	assert_float(_middle(art, 1).distance_to(other)).is_less(30.0)
	_mouse(art, caught, false)


# 拖到畫面外也留在畫面裡，看得到也抓得到
func test_a_pulled_colonist_stays_on_the_screen() -> void:
	var art := _open()
	await await_idle_frame()
	_mouse(art, _middle(art, 2), true)
	for place: Vector2 in [Vector2(-500, -500), Vector2(4000, 3000)]:
		_mouse(art, place)
		art._process(FRAME)
		assert_bool(Rect2(Vector2.ZERO, art.size).has_point(_middle(art, 2))).is_true()
	_mouse(art, Vector2(4000, 3000), false)


# 把小人拖到按鈕上放開不算按下按鈕，右鍵也抓不起小人
func test_pulling_a_colonist_presses_no_button() -> void:
	var art := _open()
	var screen := art.get_parent() as TitleScreen
	var opened := [0]
	screen.openGame = func() -> void: opened[0] += 1
	await await_idle_frame()
	var button := screen.get_node("%StartButton") as Button
	var home := _middle(art, 0)
	_mouse(art, home, true)
	_mouse(art, button.get_global_rect().get_center())
	art._process(FRAME)
	_mouse(art, button.get_global_rect().get_center(), false)
	assert_int(opened[0]).is_equal(0)
	assert_object(screen.get_viewport().gui_get_focus_owner()).is_same(button)
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	right.position = _middle(art, 1)
	right.global_position = right.position
	var rest := right.position
	art.get_viewport().push_input(right, true)
	_mouse(art, Vector2(900, 100))
	art._process(FRAME)
	assert_float(_middle(art, 1).distance_to(rest)).is_less(3.0)
