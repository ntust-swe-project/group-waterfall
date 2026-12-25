## A button with a picture instead of text, drawn in code (OOS-08): the pause
## button and the buttons of the pause menu (UI-15).
class_name IconButton
extends Button

enum Kind { PAUSE, RESUME, HOME, AGAIN, QUIT, YES, NO, SETTINGS, BACK }

## The pictures are drawn for a square of this size and scaled to the button.
const _DRAWN_SIZE := 100.0

@export var kind: Kind = Kind.PAUSE


func _draw() -> void:
	var side := minf(size.x, size.y)
	draw_set_transform((size - Vector2(side, side)) / 2.0, 0.0, Vector2.ONE * side / _DRAWN_SIZE)
	match kind:
		Kind.PAUSE:
			for x: float in [31.0, 55.0]:
				draw_rect(Rect2(x, 26, 14, 48), Palette.TEXT)
		Kind.RESUME:
			_drawShape([Vector2(34, 24), Vector2(78, 50), Vector2(34, 76)], Palette.GOOD)
		Kind.HOME:
			_drawHome(Palette.ACCENT)
		Kind.AGAIN:
			# An arrow that runs in a circle.
			draw_arc(Vector2(50, 52), 24.0, -0.15 * PI, 1.5 * PI, 40, Palette.WARNING, 8.0, true)
			_drawShape([Vector2(50, 13), Vector2(69, 28), Vector2(50, 43)], Palette.WARNING)
		Kind.QUIT:
			_drawExit(Palette.DANGER)
		Kind.YES:
			draw_polyline(PackedVector2Array([Vector2(24, 52), Vector2(43, 70), Vector2(77, 30)]),
				Palette.GOOD, 10.0, true)
		Kind.NO:
			draw_line(Vector2(29, 29), Vector2(71, 71), Palette.DANGER, 10.0, true)
			draw_line(Vector2(71, 29), Vector2(29, 71), Palette.DANGER, 10.0, true)
		Kind.SETTINGS:
			_drawGear(Palette.METAL)
		Kind.BACK:
			draw_rect(Rect2(42, 45, 36, 10), Palette.TEXT)
			_drawShape([Vector2(48, 26), Vector2(20, 50), Vector2(48, 74)], Palette.TEXT)


func _drawShape(points: Array[Vector2], color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


# A house: roof, chimney and walls with a door left open.
func _drawHome(color: Color) -> void:
	_drawShape([Vector2(50, 22), Vector2(82, 52), Vector2(18, 52)], color)
	draw_rect(Rect2(66, 25, 8, 16), color)
	draw_rect(Rect2(28, 52, 15, 26), color)
	draw_rect(Rect2(57, 52, 15, 26), color)
	draw_rect(Rect2(43, 52, 14, 8), color)


# A gear with eight teeth.
func _drawGear(color: Color) -> void:
	var center := Vector2(50, 50)
	for i in 8:
		var way := Vector2.from_angle(TAU * i / 8.0)
		draw_line(center + way * 18.0, center + way * 32.0, color, 11.0, true)
	draw_arc(center, 17.0, 0.0, TAU, 48, color, 13.0, true)


# A doorway and an arrow that leaves through it.
func _drawExit(color: Color) -> void:
	draw_polyline(PackedVector2Array(
		[Vector2(52, 30), Vector2(52, 22), Vector2(22, 22), Vector2(22, 78), Vector2(52, 78), Vector2(52, 70)]),
		color, 7.0)
	draw_rect(Rect2(38, 46, 27, 8), color)
	_drawShape([Vector2(63, 34), Vector2(83, 50), Vector2(63, 66)], color)
