## The picture of the title screen, drawn in code (OOS-08: no art assets): a
## ring station with the farms and the dish of the game, its three colonists at
## work outside, and the sun rising behind the planet.
class_name TitleArt
extends Control

const _PLANET := Vector2(1250, 2090)
const _PLANET_RADIUS := 1250.0
## Where the sun stands on the edge of the planet.
const _SUN_ANGLE := deg_to_rad(-71.0)
const _SUN := Color(1.0, 0.72, 0.40)
const _SKY := Color(0.36, 0.70, 1.0)

const _STATION := Vector2(1370, 420)
const _TILT := -0.20
## Height of a circle on the station divided by its width.
const _FLATNESS := 0.36
const _RING_OUTER := 372.0
const _RING_INNER := 300.0
const _RING_WALL := 54.0
const _TURN_SPEED := 0.05
const _SEGMENTS := 72
const _WINDOWS := 60
const _DOMES := 7

## Where the colonists float, their size and how they lean.
const _CREW: Array[Array] = [
	[Vector2(985, 690), 2.0, -0.30, ColonistSprite.Pose.IDLE],
	[Vector2(1392, 705), 1.8, 0.16, ColonistSprite.Pose.REPAIR],
	[Vector2(1770, 560), 2.1, 0.34, ColonistSprite.Pose.IDLE]]
## Where on the ring each safety line is fixed, as an angle.
const _LINES: Array[float] = [2.55, 1.35, 0.35]

# Each rock: where it is at the start, size, speed.
const _ROCKS: Array[Vector4] = [
	Vector4(1770, 96, 34, 5.0), Vector4(1560, 60, 13, 9.0), Vector4(1010, 140, 17, 7.0)]
const _ROCK_WAY := Vector2(-0.86, 0.51)

var _time := 0.0
var _crew: Array[ColonistSprite] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var names := ColonistNames.pick(_CREW.size(), randi())
	for i in _CREW.size():
		var sprite := ColonistSprite.new("", Palette.colonist(i), names[i].left(1))
		sprite.pose = _CREW[i][3]
		sprite.pivot_offset = ColonistSprite.SIZE / 2.0
		sprite.scale = Vector2.ONE * float(_CREW[i][1])
		add_child(sprite)
		_crew.append(sprite)
	_floatCrew()


func _process(delta: float) -> void:
	_time += RealTime.seconds(delta)
	_floatCrew()
	queue_redraw()


func _draw() -> void:
	_drawSunAndPlanet()
	for rock in _ROCKS:
		_drawRock(rock)
	_drawStation()
	_drawLines()


func _floatCrew() -> void:
	for i in _crew.size():
		_crew[i].position = _crewPlace(i) - ColonistSprite.SIZE / 2.0
		_crew[i].rotation = float(_CREW[i][2]) + 0.07 * sin(_time * 0.6 + i * 2.0)


func _crewPlace(index: int) -> Vector2:
	return _CREW[index][0] + Vector2(7.0 * sin(_time * 0.5 + index), 10.0 * sin(_time * 0.7 + index * 2.1))


func _drawSunAndPlanet() -> void:
	var sun := _PLANET + Vector2.from_angle(_SUN_ANGLE) * (_PLANET_RADIUS + 10.0)
	var breath := 1.0 + 0.02 * sin(_time * 0.8)
	SpaceBackground.drawGlow(self, sun, 900.0 * breath, Color(1.0, 0.45, 0.22, 0.42))
	SpaceBackground.drawGlow(self, sun, 420.0 * breath, Color(_SUN, 0.65))
	draw_circle(sun, 74.0, Color(1.0, 0.95, 0.82), true, -1.0, true)
	_drawAir(80.0)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 121:
		var angle := PI * (1.0 + i / 120.0)
		points.append(_PLANET + Vector2.from_angle(angle) * _PLANET_RADIUS)
		colors.append(Color(0.05, 0.12, 0.24).lerp(Color(0.40, 0.27, 0.27), _sunlight(angle)))
	draw_polygon(points, colors)
	# Bands of cloud that follow the edge.
	for band: Array in [[26.0, 9.0, 0.10], [58.0, 16.0, 0.07], [104.0, 24.0, 0.05], [164.0, 30.0, 0.04]]:
		_drawEdge(-band[0], band[1], band[2])
	_drawEdge(0.0, 4.0, 0.95)


# Air above the edge of the planet, fading out over [param height].
func _drawAir(height: float) -> void:
	for i in 96:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			var angle := PI * (1.08 + 0.84 * (i + corner.x) / 96.0)
			points.append(_PLANET + Vector2.from_angle(angle) * (_PLANET_RADIUS + height * corner.y))
			colors.append(Color(_edgeColor(angle), 0.62 * (1.0 - corner.y) * (0.4 + 0.6 * _sunlight(angle))))
		draw_polygon(points, colors)


# An arc along the edge of the planet, [param height] above it.
func _drawEdge(height: float, width: float, alpha: float) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 97:
		var angle := PI * (1.08 + 0.84 * i / 96.0)
		var light := _sunlight(angle)
		points.append(_PLANET + Vector2.from_angle(angle) * (_PLANET_RADIUS + height))
		colors.append(Color(_edgeColor(angle), alpha * (0.35 + 0.65 * light)))
	draw_polyline_colors(points, colors, width, true)


static func _edgeColor(angle: float) -> Color:
	return _SKY.lerp(Color(1.0, 0.86, 0.66), _sunlight(angle))


# 1 where the sun stands on the edge, falling to 0 away from it.
static func _sunlight(angle: float) -> float:
	return exp(-pow(angle_difference(angle, _SUN_ANGLE) / 0.34, 2.0))


# A burning rock that crosses the sky and starts again.
func _drawRock(rock: Vector4) -> void:
	var place := Vector2(rock.x, rock.y) + _ROCK_WAY * fmod(_time * rock.w, 260.0)
	var side := _ROCK_WAY.orthogonal() * rock.z
	var tail := place - _ROCK_WAY * rock.z * 9.0
	SpaceBackground.drawGlow(self, place, rock.z * 3.4, Color(1.0, 0.45, 0.18, 0.5))
	for flame: Array in [[1.05, Color(1.0, 0.42, 0.16)], [0.62, Color(1.0, 0.80, 0.42)]]:
		var hot: Color = flame[1]
		draw_polygon(PackedVector2Array([place + side * flame[0], place - side * flame[0], tail]),
			PackedColorArray([Color(hot, 0.75), Color(hot, 0.75), Color(hot, 0.0)]))
	draw_circle(place, rock.z * 1.05, Color(1.0, 0.55, 0.24), true, -1.0, true)
	draw_set_transform(place, _time * 0.12)
	var points := PackedVector2Array()
	for i in 11:
		points.append(Vector2.from_angle(TAU * i / 11.0) * rock.z * (0.80 + 0.16 * fmod(i * 0.618 + rock.x, 1.0)))
	draw_colored_polygon(points, Color(0.30, 0.25, 0.28))
	draw_circle(Vector2(-0.25, -0.2) * rock.z, rock.z * 0.22, Color(0.20, 0.16, 0.20))
	draw_circle(Vector2(0.3, 0.25) * rock.z, rock.z * 0.15, Color(0.20, 0.16, 0.20))
	draw_set_transform(Vector2.ZERO)


# A point of the station: [param radius] and [param angle] around its axis,
# [param down] along it. Angles from 0 to PI are the side near the viewer.
func _at(radius: float, angle: float, down: float = 0.0) -> Vector2:
	return _center() + Vector2(radius * cos(angle), radius * sin(angle) * _FLATNESS + down).rotated(_TILT)


func _center() -> Vector2:
	return _STATION + Vector2(0, 6.0 * sin(_time * 0.4))


# Far side first, then the middle, then the near side.
func _drawStation() -> void:
	_drawWings()
	_drawWall(_RING_INNER, PI, TAU, 0.55)
	_drawDeck(PI, TAU)
	_drawDomes(false)
	_drawMiddle()
	_drawDeck(0.0, PI)
	_drawWall(_RING_OUTER, 0.0, PI, 1.0)
	_drawDomes(true)


# Metal lit by the sun from the lower right.
static func _metal(angle: float, bright: float) -> Color:
	var light := 0.5 + 0.5 * cos(angle - 0.65)
	return Color(0.20, 0.27, 0.40).lerp(Color(0.86, 0.80, 0.80), light * light).darkened(1.0 - bright)


func _drawDeck(from: float, to: float) -> void:
	for i in _SEGMENTS:
		var a := lerpf(from, to, i / float(_SEGMENTS))
		var b := lerpf(from, to, (i + 1.0) / _SEGMENTS)
		draw_colored_polygon(PackedVector2Array([
			_at(_RING_OUTER, a), _at(_RING_OUTER, b), _at(_RING_INNER, b), _at(_RING_INNER, a)]),
			_metal(a, 0.80))
	for radius: float in [_RING_OUTER, _RING_INNER]:
		_drawCurve(radius, 0.0, from, to, Color(0.88, 0.94, 1.0, 0.75), 2.0)
	_drawCurve((_RING_OUTER + _RING_INNER) / 2.0, 0.0, from, to, Color(Palette.ACCENT, 0.35), 3.0)


# The upright side of the ring with its lit windows, which turn with it.
func _drawWall(radius: float, from: float, to: float, bright: float) -> void:
	for i in _SEGMENTS:
		var a := lerpf(from, to, i / float(_SEGMENTS))
		var b := lerpf(from, to, (i + 1.0) / _SEGMENTS)
		draw_colored_polygon(PackedVector2Array([
			_at(radius, a), _at(radius, b), _at(radius, b, _RING_WALL), _at(radius, a, _RING_WALL)]),
			_metal(a, 0.62 * bright))
	for i in _WINDOWS:
		var angle := fposmod(TAU * i / _WINDOWS + _time * _TURN_SPEED, TAU)
		var half := 0.028
		if angle < from + half or angle > to - half:
			continue
		if i % 5 == 0:
			draw_line(_at(radius, angle), _at(radius, angle, _RING_WALL), Color(0.05, 0.08, 0.15, 0.7), 2.0, true)
			continue
		var glow := Color(1.0, 0.85, 0.52) if i % 7 != 0 else Color(0.16, 0.22, 0.33)
		draw_colored_polygon(PackedVector2Array([
			_at(radius, angle - half, 17.0), _at(radius, angle + half, 17.0),
			_at(radius, angle + half, 33.0), _at(radius, angle - half, 33.0)]), glow.darkened(1.0 - bright))
	_drawCurve(radius, _RING_WALL, from, to, Color(0.04, 0.07, 0.14, 0.9), 3.0)
	_drawCurve(radius, _RING_WALL - 9.0, from, to, Color(Palette.ACCENT, 0.55 * bright), 2.0)


func _drawCurve(radius: float, down: float, from: float, to: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for i in _SEGMENTS + 1:
		points.append(_at(radius, lerpf(from, to, i / float(_SEGMENTS)), down))
	draw_polyline(points, color, width, true)


# The farms of the game, standing on the ring.
func _drawDomes(near: bool) -> void:
	for i in _DOMES:
		var angle := fposmod(TAU * i / _DOMES + _time * _TURN_SPEED, TAU)
		if (angle < PI) != near:
			continue
		var scale_by := 0.86 + 0.20 * sin(angle)
		draw_set_transform(_at((_RING_OUTER + _RING_INNER) / 2.0, angle), _TILT, Vector2.ONE * scale_by)
		draw_rect(Rect2(-37, -7, 74, 12), Palette.SOIL)
		for plant in 5:
			var foot := Vector2((plant - 2) * 13.0, -7)
			var top := foot + Vector2(1.5 * sin(_time * 1.6 + plant), -17)
			draw_line(foot, top, Palette.LEAF.darkened(0.3), 2.5)
			draw_circle(top, 5.0, Palette.LEAF)
		var dome := PackedVector2Array()
		for j in 25:
			dome.append(Vector2(0, -4) + Vector2.from_angle(PI + PI * j / 24.0) * 38.0)
		draw_colored_polygon(dome, Palette.GLASS)
		draw_polyline(dome, Color(0.75, 0.93, 1.0, 0.9), 2.0, true)
		draw_arc(Vector2(0, -4), 30.0, PI * 1.15, PI * 1.38, 8, Color(1, 1, 1, 0.7), 3.0, true)
	draw_set_transform(Vector2.ZERO)


# The middle: spokes, the main body and the dish on top of it.
func _drawMiddle() -> void:
	for i in 6:
		var angle := TAU * i / 6.0 + _time * _TURN_SPEED
		draw_line(_at(50.0, angle, 20.0), _at(_RING_INNER, angle, 20.0), Color(0.16, 0.21, 0.32), 17.0, true)
		draw_line(_at(50.0, angle, 16.0), _at(_RING_INNER, angle, 16.0), _metal(angle, 0.75), 8.0, true)
	draw_set_transform(_center(), _TILT)
	_drawTube(Rect2(-34, -84, 68, 190))
	_drawTube(Rect2(-62, -26, 124, 78))
	for x in 5:
		draw_rect(Rect2(-49 + x * 21, 2, 13, 17), Color(1.0, 0.85, 0.52))
	draw_line(Vector2(0, -84), Vector2(0, -122), Palette.METAL, 7.0)
	var dish := PackedVector2Array()
	for i in 17:
		dish.append(Vector2(0, -140) + Vector2.from_angle(PI * 0.25 + PI * i / 16.0) * 46.0)
	draw_colored_polygon(dish, Color(0.76, 0.83, 0.92))
	draw_line(dish[0], dish[16], Color.WHITE, 4.0, true)
	var tip := Vector2(27, -167)
	draw_line(Vector2(0, -140), tip, Palette.METAL_DARK, 4.0, true)
	draw_circle(tip, 6.0, Palette.ACCENT)
	for i in 3:
		var phase := fmod(_time * 0.35 + i / 3.0, 1.0)
		draw_arc(tip, 12.0 + 62.0 * phase, -PI * 0.5, 0.0, 20, Color(Palette.ACCENT, 1.0 - phase), 4.0, true)
	draw_set_transform(Vector2.ZERO)


# An upright tube: dark on the left, lit on the right.
func _drawTube(rect: Rect2) -> void:
	var strips := 34
	for i in strips:
		var light := i / float(strips - 1)
		draw_rect(Rect2(rect.position + Vector2(rect.size.x * i / strips, 0), Vector2(rect.size.x / strips + 0.5, rect.size.y)),
			Color(0.17, 0.23, 0.35).lerp(Color(0.80, 0.78, 0.82), sin(light * PI * 0.72)))


# Solar panels on a beam below the ring.
func _drawWings() -> void:
	draw_set_transform(_center(), _TILT)
	draw_line(Vector2(0, 60), Vector2(0, 178), Palette.METAL_DARK, 22.0)
	draw_line(Vector2(-330, 170), Vector2(330, 170), Palette.METAL, 8.0)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var panel := Rect2(side * (118.0 + i * 88.0) - 38.0, 128.0, 76.0, 84.0)
			draw_rect(panel, Color(0.10, 0.23, 0.50))
			draw_rect(Rect2(panel.position, Vector2(panel.size.x, 28)), Color(0.18, 0.36, 0.68))
			for x in [1, 2]:
				draw_line(panel.position + Vector2(x * 25.3, 0), panel.position + Vector2(x * 25.3, 84), Color(0.45, 0.72, 0.95, 0.6), 1.5)
			for y in [1, 2]:
				draw_line(panel.position + Vector2(0, y * 28), panel.position + Vector2(76, y * 28), Color(0.45, 0.72, 0.95, 0.6), 1.5)
			draw_rect(panel, Color(0.70, 0.80, 0.92), false, 3.0)
	draw_set_transform(Vector2.ZERO)


# Safety lines from the ring to the colonists.
func _drawLines() -> void:
	for i in _crew.size():
		var from := _at(_RING_OUTER, _LINES[i], _RING_WALL * 0.5)
		var to := _crewPlace(i)
		var bend := (from + to) / 2.0 + Vector2(26.0 * sin(_time * 0.5 + i), 46.0)
		var points := PackedVector2Array()
		for j in 25:
			points.append(from.bezier_interpolate(bend, bend, to, j / 24.0))
		draw_polyline(points, Color(0.90, 0.94, 1.0, 0.75), 2.5, true)
