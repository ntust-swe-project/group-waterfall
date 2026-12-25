## The small picture in front of the title of a card, drawn in code (OOS-08).
class_name SectionIcon
extends Control

enum Kind { COMMAND, CREW, DAMAGE, TASKS }

@export var kind: Kind = Kind.COMMAND


func _init() -> void:
	custom_minimum_size = Vector2(30, 30)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The color of the card that has this picture.
static func colorOf(section: Kind) -> Color:
	return [Palette.ACCENT, Palette.GOOD, Palette.DANGER, Palette.STRESS][section]


func _draw() -> void:
	var color := colorOf(kind)
	match kind:
		Kind.COMMAND:
			# A target.
			draw_arc(Vector2(15, 15), 9.5, 0.0, TAU, 28, color, 2.5, true)
			draw_circle(Vector2(15, 15), 3.0, color)
			for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(Vector2(15, 15) + way * 7.0, Vector2(15, 15) + way * 14.0, color, 2.5)
		Kind.CREW:
			# Two people.
			for person: Array in [[Vector2(20, 9), 0.55], [Vector2(11, 11), 1.0]]:
				var head: Vector2 = person[0]
				var shade := color.darkened(1.0 - person[1])
				draw_circle(head, 5.0, shade)
				var body := PackedVector2Array()
				for i in 13:
					body.append(head + Vector2(0, 16) + Vector2.from_angle(PI + PI * i / 12.0) * Vector2(8.0, 9.5))
				draw_colored_polygon(body, shade)
		Kind.DAMAGE:
			# A warning triangle.
			var corners := PackedVector2Array([Vector2(15, 3), Vector2(28, 26), Vector2(2, 26), Vector2(15, 3)])
			draw_colored_polygon(corners.slice(0, 3), Color(color, 0.25))
			draw_polyline(corners, color, 2.5, true)
			draw_line(Vector2(15, 11), Vector2(15, 18.5), color, 3.0)
			draw_circle(Vector2(15, 22.5), 1.8, color)
		Kind.TASKS:
			# A list with two of three things done.
			draw_rect(Rect2(4, 3, 22, 25), Color(color, 0.20))
			draw_rect(Rect2(4, 3, 22, 25), color, false, 2.0)
			for i in 3:
				var y := 9.5 + i * 6.5
				draw_line(Vector2(14, y), Vector2(22.5, y), color, 2.0)
				if i < 2:
					draw_polyline(PackedVector2Array([Vector2(7, y), Vector2(9, y + 2.0), Vector2(12, y - 2.5)]), color, 1.8)
				else:
					draw_circle(Vector2(9.5, y), 1.6, color)
