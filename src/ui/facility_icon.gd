## The picture of one map cell, drawn in code behind the text of its button
## (OOS-08: no art assets).
class_name FacilityIcon
extends Control

## [member kind] of the crew quarters, which are no facility (FR-STN-28).
const QUARTERS := "quarters"

## What the bar in the cell stands for.
enum Bar { NONE, BUILD, DAMAGE }

## From this damage on the facility smokes: it now harms its neighbors
## (FR-STN-17).
const _SMOKE_DAMAGE := 50
## Height of the pictures below at scale 1.
const _ART_HEIGHT := 58.0
## Seconds between two frames of a moving picture. A full map has 64 of them,
## and drawing them all in every frame is too slow (NFR-01).
const _FRAME_SECONDS := 1.0 / 12.0
## Space between the wall of the facility and the border of its cell.
const _WALL := 6.0

## FacilitySpec.name of the facility drawn, or "" for an empty cell.
var kind: String = ""
var bar: int = Bar.NONE
## The filled part of the bar, 0～1.
var barRatio: float = 0.0
## True while the facility does its job; only then does the picture move.
var isWorking: bool = false
## Where the text of the button starts and how high one line of it is, set by
## StationMap. The picture stands on top of the text, and the bar lies behind
## the second line, which says the same in numbers.
var textTop: float = 0.0
var lineHeight: float = 0.0

# False for a picture on a button: no box around it, and it stands still.
var _onMap := true
var _built := true
var _damage := 0
var _time := 0.0
# Starts at random, so that the pictures do not all redraw in the same frame.
var _sinceDrawn := randf() * _FRAME_SECONDS


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(false)


## A still picture of the facility kind [param spec], for a "PictureButton".
static func pictureOf(spec: FacilitySpec) -> FacilityIcon:
	var facility := Facility.new(spec, Vector2i.ZERO)
	facility.built = true
	var icon := FacilityIcon.new()
	icon._onMap = false
	icon.show_behind_parent = false
	icon.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	icon.offset_right = GameTheme.PICTURE_WIDTH
	icon.textTop = 54.0
	icon.showFacility(facility, 0.0)
	icon.set_process(false)
	return icon


## Draws the crew quarters from now on (FR-STN-28).
func showQuarters() -> void:
	if kind != QUARTERS:
		kind = QUARTERS
		queue_redraw()


## Draws [param facility] from now on; null draws an empty cell.
## [param buildProgress] is 0～1 and only matters before it is built.
func showFacility(facility: Facility, buildProgress: float) -> void:
	var before := [kind, bar, barRatio, isWorking, _built, _damage]
	kind = "" if facility == null else facility.spec.name
	_built = facility == null or facility.built
	_damage = 0 if facility == null else facility.damage
	isWorking = facility != null and _worksNow(facility)
	bar = Bar.NONE
	barRatio = 0.0
	if not _built:
		bar = Bar.BUILD
		barRatio = clampf(buildProgress, 0.0, 1.0)
	elif _damage > 0:
		bar = Bar.DAMAGE
		barRatio = _damage / float(Facility.MAX_DAMAGE)
	set_process(isWorking or _damage >= _SMOKE_DAMAGE)
	if before != [kind, bar, barRatio, isWorking, _built, _damage]:
		queue_redraw()


# A production facility works while it would produce (FR-STN-06, FR-STN-07);
# communication works while it is in operation.
static func _worksNow(facility: Facility) -> bool:
	return facility.isOperating() if facility is FunctionFacility else facility.produce() > 0


## How far below the top of the cell the picture stands.
func groundY() -> float:
	return textTop + 4.0


func _process(delta: float) -> void:
	_time += RealTime.seconds(delta)
	_sinceDrawn += RealTime.seconds(delta)
	if _sinceDrawn >= _FRAME_SECONDS:
		_sinceDrawn = fmod(_sinceDrawn, _FRAME_SECONDS)
		queue_redraw()


func _draw() -> void:
	if kind == "":
		# A small mark: something can be built here.
		for arm: Vector2 in [Vector2(5, 0), Vector2(0, 5)]:
			draw_line(size / 2.0 - arm, size / 2.0 + arm, Color(Palette.TEXT_DIM, 0.45), 1.5)
		return
	if _onMap:
		draw_style_box(_builtTile(_stateColor()), Rect2(Vector2.ZERO, size).grow(-_WALL))
	var ground := groundY()
	var artScale := clampf((ground - _WALL - 5.0) / _ART_HEIGHT, 0.3, 1.0 if _onMap else 0.68)
	draw_set_transform(Vector2(size.x * (0.42 if _onMap else 0.5), ground), 0.0, Vector2(artScale, artScale))
	match kind:
		FacilityCatalog.MANUAL_FARM:
			_drawManualFarm()
		FacilityCatalog.AUTO_FARM:
			_drawAutoFarm()
		FacilityCatalog.COMM:
			_drawComm()
		FacilityCatalog.RECYCLER:
			_drawRecycler()
		QUARTERS:
			_drawQuarters()
	if not _built:
		_drawScaffold()
	if _damage > 0:
		_drawDamage()
	draw_set_transform(Vector2.ZERO)
	if bar != Bar.NONE:
		StatBar.drawBar(self, Rect2(11, textTop + 1.0, size.x - 22.0, lineHeight - 2.0),
			barRatio, Color(_stateColor(), 0.55))


func _stateColor() -> Color:
	if kind == QUARTERS:
		return Palette.STRESS
	if not _built:
		return Palette.ACCENT
	if _damage >= Facility.MAX_DAMAGE:
		return Palette.DANGER
	if _damage > 0:
		return Palette.WARNING
	return Palette.GOOD if isWorking else Palette.TEXT_DIM


# The colors of a picture: see-through while it is being built, gray once it
# has stopped.
func _tint(color: Color) -> Color:
	if not _built:
		return Color(color.lerp(Palette.ACCENT, 0.5), color.a * 0.45)
	if _damage >= Facility.MAX_DAMAGE:
		var gray := color.get_luminance() * 0.55
		return Color(gray, gray, gray, color.a)
	return color


# In the pictures (0, 0) is the middle of the ground and up is negative.

func _drawPlants(ground: float, count: int, spacing: float, height: float) -> void:
	for i in count:
		var sway := 2.5 * sin(_time * 2.2 + i) if isWorking else 0.0
		var foot := Vector2((i - (count - 1) / 2.0) * spacing, ground)
		var top := foot + Vector2(sway, -height)
		draw_line(foot, top, _tint(Palette.LEAF.darkened(0.3)), 2.0)
		draw_circle(top, 4.5, _tint(Palette.LEAF))
		draw_circle(foot.lerp(top, 0.5) + Vector2(3.5, 0), 3.0, _tint(Palette.LEAF.darkened(0.15)))


func _drawManualFarm() -> void:
	var dome := PackedVector2Array()
	for i in 25:
		dome.append(Vector2(0, -8) + Vector2.from_angle(PI + PI * i / 24.0) * 38.0)
	draw_colored_polygon(dome, _tint(Palette.GLASS))
	draw_arc(Vector2(0, -8), 38.0, PI, TAU, 24, _tint(Color(Palette.GLASS, 0.8)), 2.0, true)
	draw_line(Vector2(0, -46), Vector2(0, -36), _tint(Color(Palette.GLASS, 0.6)), 1.5)
	draw_rect(Rect2(-36, -10, 72, 10), _tint(Palette.SOIL))
	_drawPlants(-10.0, 5, 13.0, 17.0)


func _drawAutoFarm() -> void:
	for x: float in [-37.0, 33.0]:
		draw_rect(Rect2(x, -54, 4, 54), _tint(Palette.METAL_DARK))
	draw_rect(Rect2(-37, -56, 74, 5), _tint(Palette.METAL))
	for shelf: float in [0.0, -26.0]:
		draw_rect(Rect2(-33, shelf - 6, 66, 6), _tint(Palette.SOIL))
		_drawPlants(shelf - 6.0, 4, 15.0, 10.0)
	# The machine that does the work of an operator runs along the top rail.
	var x := 24.0 * sin(_time * 1.3)
	draw_line(Vector2(x, -52), Vector2(x, -40), _tint(Palette.METAL), 3.0)
	draw_rect(Rect2(x - 7, -42, 14, 6), _tint(Palette.METAL))
	draw_circle(Vector2(x, -39), 2.5, _tint(Palette.ACCENT if fmod(_time, 1.0) < 0.6 else Palette.METAL_DARK))


func _drawComm() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-16, 0), Vector2(16, 0), Vector2(4, -24), Vector2(-4, -24)]),
		_tint(Palette.METAL_DARK))
	draw_line(Vector2(0, 0), Vector2(0, -26), _tint(Palette.METAL), 3.0)
	# The dish looks up and to the right.
	var center := Vector2(2, -32)
	var dish := PackedVector2Array()
	for i in 13:
		dish.append(center + Vector2.from_angle(PI * 0.25 + PI * i / 12.0) * 20.0)
	draw_colored_polygon(dish, _tint(Palette.METAL))
	draw_line(dish[0], dish[12], _tint(Color.WHITE), 2.0)
	var tip := center + Vector2(11, -11)
	draw_line(center, tip, _tint(Palette.METAL_DARK), 2.0)
	draw_circle(tip, 3.0, _tint(Palette.ACCENT))
	if isWorking:
		for i in 3:
			var phase := fmod(_time * 0.6 + i / 3.0, 1.0)
			draw_arc(tip, 5.0 + 18.0 * phase, -PI * 0.5, 0.0, 10,
				Color(Palette.ACCENT, 1.0 - phase), 2.0, true)


# A press with a hopper; the ring of arrows turns while it works.
func _drawRecycler() -> void:
	draw_rect(Rect2(-34, -36, 68, 36), _tint(Palette.METAL_DARK))
	draw_rect(Rect2(-34, -36, 68, 5), _tint(Palette.METAL))
	draw_colored_polygon(PackedVector2Array([Vector2(-30, -54), Vector2(4, -54), Vector2(-5, -36), Vector2(-21, -36)]),
		_tint(Palette.METAL))
	if isWorking:
		for i in 3:
			var fall := fmod(_time * 0.7 + i / 3.0, 1.0)
			draw_rect(Rect2(-17.0 + 5.0 * i, -62.0 + 12.0 * fall, 5, 5), _tint(Color(Palette.SOIL.lightened(0.25), 1.0 - fall)))
	var center := Vector2(0, -16)
	draw_circle(center, 14.0, _tint(Color(0.05, 0.09, 0.15)))
	var turn := _time * 1.5
	for i in 3:
		var from := turn + TAU * i / 3.0
		var tip := from + 1.45
		draw_arc(center, 9.0, from, tip, 10, _tint(Palette.GOOD), 3.0, true)
		draw_colored_polygon(PackedVector2Array([
			center + Vector2.from_angle(tip) * 5.0, center + Vector2.from_angle(tip) * 13.0,
			center + Vector2.from_angle(tip + 0.5) * 9.0]), _tint(Palette.GOOD))
	for x: float in [22.0, 28.0]:
		draw_circle(Vector2(x, -26), 2.0, _tint(Palette.ACCENT if x < 25.0 else Palette.WARNING))


# A bunk bed in a warm room.
func _drawQuarters() -> void:
	draw_rect(Rect2(-38, -56, 76, 56), Color(0.24, 0.19, 0.27))
	draw_rect(Rect2(-38, -56, 76, 4), Palette.METAL)
	draw_circle(Vector2(22, -42), 7.0, Palette.METAL_DARK)
	draw_circle(Vector2(22, -42), 5.0, Color(1.0, 0.86, 0.55))
	for x: float in [-35.0, 10.0]:
		draw_rect(Rect2(x, -50, 3, 50), Palette.METAL)
	for bunk: float in [-28.0, -6.0]:
		draw_rect(Rect2(-35, bunk, 48, 3), Palette.METAL_DARK)
		draw_rect(Rect2(-32, bunk - 6, 42, 6), Color(0.86, 0.88, 0.95))
		draw_rect(Rect2(-20, bunk - 7, 30, 7), Palette.STRESS.darkened(0.15))
		draw_rect(Rect2(-31, bunk - 10, 10, 5), Color.WHITE)


func _drawScaffold() -> void:
	var color := Color(Palette.WARNING, 0.8)
	for x: float in [-40.0, 40.0]:
		draw_line(Vector2(x, 0), Vector2(x, -54), color, 2.0)
	for y: float in [-18.0, -36.0, -54.0]:
		draw_line(Vector2(-40, y), Vector2(40, y), color, 1.5)
	draw_line(Vector2(-40, 0), Vector2(40, -54), Color(color, 0.35), 1.5)


func _drawDamage() -> void:
	var crack := PackedVector2Array([Vector2(-20, -50), Vector2(-10, -38), Vector2(-17, -28), Vector2(-4, -16), Vector2(-9, -4)])
	draw_polyline(crack, Color(0.03, 0.03, 0.05), 3.0)
	draw_polyline(crack, Color(_stateColor(), 0.9), 1.2)
	if _damage < _SMOKE_DAMAGE:
		return
	for i in 4:
		var phase := fmod(_time * 0.35 + i / 4.0, 1.0)
		draw_circle(Vector2(12.0 + 7.0 * sin(phase * 5.0 + i), -26.0 - 28.0 * phase), 4.0 + 6.0 * phase,
			Color(0.35, 0.35, 0.40, 0.65 * (1.0 - phase)))


static func _builtTile(border: Color) -> StyleBoxFlat:
	return _tile(Palette.TILE_BUILT.lerp(border, 0.10), Color(border, 0.9), 2)


# Keeps the boxes by border color, so that none is made while drawing.
static func _tile(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	if not _tiles.has(border):
		_tiles[border] = GameTheme.box(fill, border, width, 6, Vector2.ZERO)
	return _tiles[border]


static var _tiles: Dictionary = {}
