## Stars, a nebula and a planet behind everything, drawn in code (OOS-08: no
## art assets).
##
## It knows nothing about the run and always looks the same, so it can never
## hint at a crisis (FR-CRI-03) or at the time of day (FR-CORE-04). For the
## same reason it has no shooting stars.
class_name SpaceBackground
extends Control

const _STARS := 240
## Seconds between two frames of the twinkling; it is slow, so this is enough.
const _FRAME_SECONDS := 0.1

# Each star: x and y (0～1 of the size), radius, twinkle phase.
var _stars: Array[Vector4] = []
var _time := 0.0
var _sinceDrawn := 0.0


func _ready() -> void:
	# Its own generator: the crises must not share random numbers with it (NFR-08).
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for i in _STARS:
		_stars.append(Vector4(random.randf(), random.randf(),
			0.6 + 1.6 * pow(random.randf(), 3.0), random.randf() * TAU))


func _process(delta: float) -> void:
	_time += delta
	_sinceDrawn += delta
	if _sinceDrawn >= _FRAME_SECONDS:
		_sinceDrawn = 0.0
		queue_redraw()


func _draw() -> void:
	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([Palette.SPACE_TOP, Palette.SPACE_TOP, Palette.SPACE_BOTTOM, Palette.SPACE_BOTTOM]))
	_drawGlow(Vector2(0.78, 0.25) * size, 620.0, Color(0.30, 0.22, 0.62, 0.030))
	_drawGlow(Vector2(0.25, 0.75) * size, 560.0, Color(0.10, 0.42, 0.62, 0.028))
	for star in _stars:
		var alpha := 0.55 + 0.35 * sin(_time * 0.9 + star.w)
		draw_circle(Vector2(star.x, star.y) * size, star.z, Color(0.86, 0.92, 1.0, alpha))
	_drawPlanet(Vector2(0.5 * size.x, size.y + 1180.0), 1330.0)


# A soft round light: many faint circles on top of each other.
func _drawGlow(center: Vector2, radius: float, color: Color) -> void:
	for i in 12:
		draw_circle(center, radius * (1.0 - i / 12.0), color)


func _drawPlanet(center: Vector2, radius: float) -> void:
	for i in 8:
		_drawCap(center, radius + 6.0 * (8 - i), Color(0.32, 0.66, 1.0, 0.035))
	_drawCap(center, radius, Color(0.05, 0.13, 0.25))
	_drawCap(center + Vector2(0, 14), radius - 4.0, Color(0.04, 0.09, 0.19))


# The top of a very big circle; draw_circle() shows corners at this size.
func _drawCap(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 97:
		points.append(center + Vector2.from_angle(PI * (1.2 + 0.6 * i / 96.0)) * radius)
	draw_colored_polygon(points, color)
