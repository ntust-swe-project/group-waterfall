## The picture of the title screen, drawn in code (OOS-08: no art assets): a
## ringed planet and slow rocks.
class_name TitleArt
extends Control

const _PLANET := Vector2(1405, 540)
const _PLANET_RADIUS := 290.0
const _PLANET_LIGHT := Color(0.96, 0.66, 0.46)
const _PLANET_DARK := Color(0.13, 0.06, 0.20)
const _RING := Color(0.98, 0.82, 0.62)
const _RING_TILT := -0.32
const _RING_FLATNESS := 0.26

# Each rock: start x and y, size, speed.
const _ROCKS: Array[Vector4] = [
	Vector4(980, 230, 26, 5.0), Vector4(1130, 830, 15, 8.0), Vector4(1790, 780, 20, 6.0)]

var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += RealTime.seconds(delta)
	queue_redraw()


func _draw() -> void:
	_drawPlanet()
	for rock in _ROCKS:
		_drawRock(rock)


func _drawPlanet() -> void:
	SpaceBackground.drawGlow(self, _PLANET, _PLANET_RADIUS * 1.7, Color(_PLANET_LIGHT, 0.35))
	_drawRing(PI)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 128:
		var direction := Vector2.from_angle(TAU * i / 128.0)
		points.append(_PLANET + direction * _PLANET_RADIUS)
		# Light from the upper left.
		colors.append(_PLANET_DARK.lerp(_PLANET_LIGHT, 0.5 + 0.5 * direction.dot(Vector2(-0.8, -0.6))))
	draw_polygon(points, colors)
	points.append(points[0])
	colors.append(colors[0])
	draw_polyline_colors(points, colors, 3.0, true)
	_drawRing(0.0)


# Half of the ring: from PI on it is behind the planet, from 0 on in front.
func _drawRing(from: float) -> void:
	draw_set_transform(_PLANET, _RING_TILT, Vector2(1.0, _RING_FLATNESS))
	for band: Array in [[1.40, 34.0, 0.55], [1.58, 20.0, 0.35], [1.72, 10.0, 0.22]]:
		draw_arc(Vector2.ZERO, _PLANET_RADIUS * band[0], from, from + PI, 96, Color(_RING, band[2]), band[1], true)
	draw_set_transform(Vector2.ZERO)


func _drawRock(rock: Vector4) -> void:
	var place := Vector2(rock.x + 40.0 * sin(_time * rock.w * 0.02), rock.y + 12.0 * sin(_time * rock.w * 0.05))
	draw_set_transform(place, _time * rock.w * 0.02)
	var points := PackedVector2Array()
	for i in 9:
		points.append(Vector2.from_angle(TAU * i / 9.0) * rock.z * (0.78 + 0.28 * fmod(i * 0.618 + rock.x, 1.0)))
	draw_colored_polygon(points, Color(0.36, 0.33, 0.38))
	draw_circle(Vector2(-0.25, -0.2) * rock.z, rock.z * 0.24, Color(0.24, 0.22, 0.27))
	draw_circle(Vector2(0.3, 0.25) * rock.z, rock.z * 0.16, Color(0.24, 0.22, 0.27))
	draw_set_transform(Vector2.ZERO)
