## One colonist on the map, drawn in code (OOS-08: no art assets).
class_name ColonistSprite
extends Control

enum Pose { IDLE, BUILD, REPAIR, OPERATE, EAT, REST, COLLAPSED, DEAD }

const SIZE := Vector2(40, 46)
## Where the feet are in the picture.
const FEET := Vector2(20, 46)

const _WORK_POSES := {
	TaskKind.BUILD: Pose.BUILD,
	TaskKind.REPAIR: Pose.REPAIR,
	TaskKind.OPERATE: Pose.OPERATE,
	TaskKind.EAT: Pose.EAT,
	TaskKind.REST: Pose.REST,
}

var colonistId: String = ""
var pose: int = Pose.IDLE
## Where it is drawn, seen from its position: not zero while it walks there.
var offset := Vector2.ZERO
## True while it has no hurry: it takes slower steps.
var isStrolling := false

## The color tells the player who it is (UI-13).
var suitColor := Color.WHITE
var _time := 0.0


func _init(p_colonistId: String = "", color: Color = Color.WHITE) -> void:
	colonistId = p_colonistId
	suitColor = color
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## What [param colonist] is seen doing right now. An order that has not
## arrived yet or work on hold is not seen.
static func poseOf(colonist: Colonist) -> int:
	if not colonist.isAlive:
		return Pose.DEAD
	if colonist.isCollapsed:
		return Pose.COLLAPSED
	var task := colonist.currentTask
	if task == null or task.status != TaskStatus.RUNNING:
		return Pose.IDLE
	return _WORK_POSES.get(task.kind, Pose.IDLE)


## Where the picture is on the screen, also while it walks.
func drawnRect() -> Rect2:
	return Rect2(global_position + offset, size)


func _process(delta: float) -> void:
	_time += RealTime.seconds(delta)
	queue_redraw()


# (0, 0) is the middle of the ground and up is negative.
func _draw() -> void:
	var feet := FEET + offset
	draw_set_transform(feet)
	if offset != Vector2.ZERO:
		_drawWalking()
		draw_set_transform(Vector2.ZERO)
		return
	match pose:
		Pose.DEAD:
			draw_set_transform(feet + Vector2(-16, -8), PI / 2.0)
			_drawBody(Color(0.45, 0.47, 0.52), 0.0)
		Pose.COLLAPSED:
			_drawBody(suitColor.darkened(0.25), 5.0)
			_drawArms(Vector2(-7, -25), Vector2(7, -25))
			for i in 3:
				var angle := _time * 3.0 + TAU * i / 3.0
				draw_circle(Vector2(cos(angle) * 12.0, -42.0 + sin(angle) * 3.0), 1.8, Palette.DANGER)
		Pose.REST:
			_drawBody(suitColor, 5.0)
			_drawArms(Vector2(-9, -8), Vector2(9, -8))
			for i in 2:
				var phase := fmod(_time * 0.5 + i * 0.5, 1.0)
				draw_string(get_theme_default_font(), Vector2(9.0 + 5.0 * phase, -30.0 - 12.0 * phase), "z",
					HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Palette.TEXT, 1.0 - phase))
		Pose.EAT:
			_drawBody(suitColor, 0.0)
			var lift := 0.5 + 0.5 * sin(_time * 5.0)
			var hand := Vector2(11, -13).lerp(Vector2(6, -25), lift)
			_drawArms(Vector2(-10, -9), hand)
			draw_circle(hand + Vector2(1, -2), 3.5, Palette.SATIETY)
		Pose.BUILD, Pose.REPAIR:
			_drawBody(suitColor, 0.0)
			_drawToolArm()
		Pose.OPERATE:
			# Both hands move at the crops to the left.
			_drawBody(suitColor, 0.0)
			var reach := 3.0 * sin(_time * 5.0)
			_drawArms(Vector2(-14, -11 + reach), Vector2(-11, -15 - reach))
		_:
			_drawBody(suitColor, 0.6 + 0.6 * sin(_time * 1.8))
			_drawArms(Vector2(-10, -9), Vector2(10, -9))
	draw_set_transform(Vector2.ZERO)


func _drawWalking() -> void:
	var stride := 5.0 * sin(_time * 7.0) if isStrolling else 7.0 * sin(_time * 16.0)
	_drawBody(suitColor, 0.0, stride)
	_drawArms(Vector2(-9.0 + stride, -11), Vector2(9.0 - stride, -11))


# [param bend] lowers the body: breathing, or sitting down. [param stride]
# moves the feet apart.
func _drawBody(color: Color, bend: float, stride: float = 0.0) -> void:
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(side * 4.0, -10.0 + bend), Vector2(side * (4.0 + bend * 0.8 + stride), -1.0), color.darkened(0.35), 5.0)
	draw_rect(Rect2(-10, -23 + bend, 20, 11), Palette.METAL_DARK)
	draw_rect(Rect2(-7, -24 + bend, 14, 15), color)
	var head := Vector2(0, -31 + bend)
	draw_circle(head, 9.0, Color(0.93, 0.96, 1.0))
	draw_circle(head + Vector2(0, 0.5), 6.5, Color(0.08, 0.16, 0.28))
	draw_circle(head + Vector2(-2.5, -2.0), 1.8, Color(0.75, 0.90, 1.0))
	# The control box on the chest.
	draw_rect(Rect2(-4.5, -20 + bend, 9, 6), color.darkened(0.45))
	draw_rect(Rect2(-3, -18.5 + bend, 3, 3), Palette.ACCENT.lightened(0.4))
	draw_rect(Rect2(1.5, -18.5 + bend, 1.5, 3), Palette.WARNING)


func _drawArms(left: Vector2, right: Vector2) -> void:
	draw_line(Vector2(-7, -20), left, suitColor.darkened(0.2), 4.0)
	draw_line(Vector2(7, -20), right, suitColor.darkened(0.2), 4.0)


# A hammer to build, a wrench to repair; both hit the facility to the left.
func _drawToolArm() -> void:
	var swing := absf(sin(_time * (6.0 if pose == Pose.BUILD else 4.0)))
	var direction := Vector2.from_angle(lerpf(PI * 1.35, PI * 0.95, swing))
	var hand := Vector2(-7, -20) + direction * 8.0
	var tip := hand + direction * 9.0
	_drawArms(hand, Vector2(10, -10))
	draw_line(hand, tip, Palette.METAL, 2.5)
	if pose == Pose.BUILD:
		draw_line(tip - direction.orthogonal() * 4.0, tip + direction.orthogonal() * 4.0, Palette.WARNING, 5.0)
	else:
		draw_arc(tip, 3.5, direction.angle() + 0.7, direction.angle() + TAU - 0.7, 8, Palette.METAL, 2.5)
	if swing > 0.85:
		for i in 4:
			var spark := Vector2.from_angle(PI * (0.7 + 0.25 * i)) * 6.0
			draw_line(tip + spark * 0.5, tip + spark, Palette.WARNING, 1.5)
