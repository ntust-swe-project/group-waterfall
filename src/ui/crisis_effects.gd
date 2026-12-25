## Short effects for crises that have already happened (UI-11): a meteor and
## its impact, sparks, radio noise, a solar storm and a flash. MainScreen calls play() only
## for waves in CrisisManager.history, so nothing shows before a crisis
## (FR-CRI-03).
class_name CrisisEffects
extends Control

enum Kind { METEOR, NOISE, SPARKS, COLONIST, SOLAR }

const _SECONDS := 1.6
## The part of _SECONDS the meteor needs to come down.
const _METEOR_FALL := 0.25
const _METEOR_FROM := Vector2(420, -620)
const _SHAKE_PIXELS := 7.0
const _FLASH_SECONDS := 1.0
const _FLASH_WIDTH := 46.0
## Two flashes a second, slow enough not to bother light-sensitive players.
const _BLINKS_PER_SECOND := 2.0
## The part of _SECONDS the front of a solar storm needs to cross the map.
const _STORM_CROSSING := 0.6
const _STORM_COLOR := Color(1.0, 0.70, 0.28)


# One effect on a cell or, for COLONIST, on a colonist.
class Effect:
	var kind: int
	var cell := CommandPanel.NO_TARGET
	var colonistId := ""
	var age := 0.0


var _map: StationMap = null
var _layer: ColonistLayer = null
var _screen: Control = null
var _effects: Array[Effect] = []


## Effects land on the cells of [param map] and the pictures of [param layer];
## a meteor shakes [param screen]. Stops whatever still plays.
func open(map: StationMap, layer: ColonistLayer, screen: Control) -> void:
	_map = map
	_layer = layer
	_screen = screen
	_effects.clear()
	_moveScreen()
	queue_redraw()


## Plays the effects of every crisis of [param wave] that took effect. A
## crisis without a target did not: it found none, or the run was lost first.
func play(wave: Wave) -> void:
	for crisis in wave.crises:
		if crisis is SolarStorm:
			for facility in (crisis as SolarStorm).targets:
				var burn := Effect.new()
				burn.kind = Kind.SOLAR
				burn.cell = facility.position
				_effects.append(burn)
			continue
		var effect := Effect.new()
		if crisis is ColonistDeterioration:
			var victim := (crisis as ColonistDeterioration).target
			if victim == null:
				continue
			effect.kind = Kind.COLONIST
			effect.colonistId = victim.id
		else:
			var hit := crisis.get("target") as Facility
			if hit == null:
				continue
			effect.cell = hit.position
			effect.kind = Kind.SPARKS
			if crisis is MeteorStrike:
				effect.kind = Kind.METEOR
			elif crisis is CommInterference:
				effect.kind = Kind.NOISE
		_effects.append(effect)


## Moves the effects on by [param delta] seconds.
func advance(delta: float) -> void:
	if _effects.is_empty():
		return
	for effect in _effects:
		effect.age += delta
	_effects = _effects.filter(func(effect: Effect) -> bool: return effect.age < _SECONDS)
	_moveScreen()
	queue_redraw()


## True while any effect is on screen.
func isActive() -> bool:
	return not _effects.is_empty()


## The cells with an effect on them.
func hitCells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for effect in _effects:
		if effect.kind != Kind.COLONIST:
			result.append(effect.cell)
	return result


## The ids of the colonists with an effect on them.
func hitColonists() -> Array[String]:
	var result: Array[String] = []
	for effect in _effects:
		if effect.kind == Kind.COLONIST:
			result.append(effect.colonistId)
	return result


func _process(delta: float) -> void:
	advance(RealTime.seconds(delta))


# Shakes the screen after an impact; without one it is at its own place.
func _moveScreen() -> void:
	var offset := Vector2.ZERO
	for effect in _effects:
		var since := effect.age - _SECONDS * _METEOR_FALL
		if effect.kind == Kind.METEOR and since >= 0.0 and since < 0.4:
			offset = Vector2(sin(since * 70.0), cos(since * 57.0)) * _SHAKE_PIXELS * (1.0 - since / 0.4)
	_screen.position = offset


func _draw() -> void:
	if _effects.is_empty():
		return
	_drawFlash(_effects.back().age)
	for effect in _effects:
		if effect.kind == Kind.SOLAR:
			_drawStormFront(effect.age / _SECONDS)
			break
	for effect in _effects:
		var part := effect.age / _SECONDS
		if effect.kind == Kind.COLONIST:
			_drawColonistHit(_layer.spriteOf(effect.colonistId).drawnRect(), part)
			continue
		var rect := _map.cellAt(effect.cell).get_global_rect()
		rect.position -= global_position
		match effect.kind:
			Kind.METEOR:
				_drawMeteor(rect, part)
			Kind.NOISE:
				_drawBlink(rect, effect.age, part)
				_drawNoise(rect, part)
			Kind.SOLAR:
				_drawBlink(rect, effect.age, part)
				_drawArcs(rect, part)
			Kind.SPARKS:
				_drawBlink(rect, effect.age, part)
				_drawSparks(rect.get_center() + Vector2(0, -16), part, Palette.WARNING)


# A red glow along the four edges of the whole screen.
func _drawFlash(age: float) -> void:
	if age >= _FLASH_SECONDS:
		return
	var light := absf(sin(age * PI * _BLINKS_PER_SECOND)) * (1.0 - age / _FLASH_SECONDS)
	var edge := Color(Palette.DANGER, 0.6 * light)
	var none := Color(Palette.DANGER, 0.0)
	var outer := get_viewport_rect()
	outer.position -= global_position
	var inner := outer.grow(-_FLASH_WIDTH)
	var o := [outer.position, Vector2(outer.end.x, outer.position.y), outer.end, Vector2(outer.position.x, outer.end.y)]
	var n := [inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)]
	for i in 4:
		var j := (i + 1) % 4
		draw_polygon(PackedVector2Array([o[i], o[j], n[j], n[i]]), PackedColorArray([edge, edge, none, none]))


func _drawBlink(rect: Rect2, age: float, part: float) -> void:
	var light := absf(sin(age * PI * _BLINKS_PER_SECOND)) * (1.0 - part)
	draw_rect(rect, Color(Palette.DANGER, 0.45 * light))
	draw_rect(rect, Color(Palette.DANGER, light), false, 4.0)


func _drawMeteor(rect: Rect2, part: float) -> void:
	var center := rect.get_center() + Vector2(0, -14)
	if part < _METEOR_FALL:
		var way := part / _METEOR_FALL
		var head := center + _METEOR_FROM * (1.0 - way)
		var back := _METEOR_FROM.normalized()
		for i in 12:
			draw_circle(head + back * i * 13.0, 13.0 - i, Color(1.0, 0.72 - i * 0.04, 0.25, 0.75 - i * 0.06))
		draw_circle(head, 12.0, Color(0.42, 0.33, 0.30))
		draw_circle(head + Vector2(-3, 3), 7.0, Color(1.0, 0.85, 0.55))
		return
	var after := (part - _METEOR_FALL) / (1.0 - _METEOR_FALL)
	_drawBlink(rect, after * _SECONDS, after)
	draw_circle(center, 18.0 + 60.0 * after, Color(1.0, 0.55, 0.22, 0.75 * pow(1.0 - after, 2.0)))
	draw_circle(center, 40.0 * (1.0 - after), Color(1.0, 0.94, 0.75, 1.0 - after))
	for i in 2:
		draw_arc(center, (90.0 + 60.0 * i) * sqrt(after), 0.0, TAU, 40, Color(1.0, 0.75, 0.45, 1.0 - after), 4.0 - i, true)
	_drawSparks(center, after, Color(1.0, 0.65, 0.30), 100.0)


func _drawSparks(center: Vector2, part: float, color: Color, reach: float = 52.0) -> void:
	for i in 14:
		var direction := Vector2.from_angle(i * 2.4)
		var from := direction * reach * sqrt(part) * (0.55 + 0.45 * fmod(i * 0.37, 1.0))
		from.y += 40.0 * part * part
		draw_line(center + from, center + from + direction * 9.0 * (1.0 - part), Color(color, 1.0 - part), 3.0)


# A glowing front that crosses the whole map once, from right to left.
func _drawStormFront(part: float) -> void:
	if part >= _STORM_CROSSING:
		return
	var way := part / _STORM_CROSSING
	var area := _map.get_global_rect()
	area.position -= global_position
	var x := lerpf(area.end.x, area.position.x, way)
	var tail := minf(x + 260.0, area.end.x)
	var hot := Color(_STORM_COLOR, 0.55 * (1.0 - way * 0.6))
	var none := Color(_STORM_COLOR, 0.0)
	draw_polygon(PackedVector2Array([
		Vector2(x, area.position.y), Vector2(tail, area.position.y), Vector2(tail, area.end.y), Vector2(x, area.end.y)]),
		PackedColorArray([hot, none, none, hot]))
	draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), Color(1.0, 0.93, 0.75, 0.9 * (1.0 - way * 0.6)), 3.0)


# Lightning around a facility whose electronics burn.
func _drawArcs(rect: Rect2, part: float) -> void:
	var center := rect.get_center() + Vector2(0, -14)
	var step := floori(part * 16.0)
	for i in 4:
		var angle := TAU * i / 4.0 + step * 0.9
		var points := PackedVector2Array([center])
		for j in 3:
			points.append(center + Vector2.from_angle(angle + 0.45 * (1 if (j + step) % 2 == 0 else -1)) * 16.0 * (j + 1))
		draw_polyline(points, Color(_STORM_COLOR.lightened(0.35), 1.0 - part), 2.5, true)


# Broken bars, like a screen without a signal.
func _drawNoise(rect: Rect2, part: float) -> void:
	var step := floori(part * 24.0)
	for i in 9:
		var pick := fmod(absf(sin((step * 9 + i) * 12.9898)) * 43758.5453, 1.0)
		draw_rect(Rect2(rect.position + Vector2(6.0 + pick * 40.0, 6.0 + i * rect.size.y / 9.5), Vector2(18.0 + 40.0 * fmod(pick * 7.0, 1.0), 4)),
			Color(Palette.ACCENT.lerp(Color.WHITE, pick), 0.85 * (1.0 - part)))


func _drawColonistHit(sprite: Rect2, part: float) -> void:
	var center := sprite.get_center() - global_position
	for i in 3:
		var ring := fmod(part * 2.0 + i / 3.0, 1.0)
		draw_arc(center, 12.0 + 30.0 * ring, 0.0, TAU, 28, Color(Palette.STRESS, (1.0 - ring) * (1.0 - part)), 4.0, true)
	draw_circle(center, 26.0, Color(Palette.DANGER, 0.35 * (1.0 - part)))
