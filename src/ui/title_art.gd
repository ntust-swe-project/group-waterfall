## The picture of the title screen, drawn in code (OOS-08: no art assets): a
## ringed planet, slow rocks, and a station made of the same facilities and
## colonists as in the game.
class_name TitleArt
extends Control

const _PLANET := Vector2(1405, 400)
const _PLANET_RADIUS := 290.0
const _PLANET_LIGHT := Color(0.96, 0.66, 0.46)
const _PLANET_DARK := Color(0.13, 0.06, 0.20)
const _RING := Color(0.98, 0.82, 0.62)
const _RING_TILT := -0.32
const _RING_FLATNESS := 0.26

## The modules of the station from left to right.
const _MODULES: Array[String] = [
	FacilityCatalog.COMM, FacilityCatalog.MANUAL_FARM, FacilityCatalog.AUTO_FARM,
	FacilityCatalog.MANUAL_FARM, FacilityCatalog.AUTO_FARM, FacilityCatalog.COMM]
const _MODULE_SIZE := Vector2(112, 84)
const _MODULE_SCALE := 2.2
const _MODULE_LEFT := 165.0
const _MODULE_SPACING := 270.0
const _MODULE_TOP := 830.0
const _FLOOR := 72.0

# Each rock: start x and y, size, speed.
const _ROCKS: Array[Vector4] = [
	Vector4(980, 90, 26, 5.0), Vector4(1130, 690, 15, 8.0), Vector4(1790, 640, 20, 6.0)]

var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in _MODULES.size():
		_addModule(i)


func _process(delta: float) -> void:
	_time += RealTime.seconds(delta)
	queue_redraw()


func _draw() -> void:
	_drawPlanet()
	for rock in _ROCKS:
		_drawRock(rock)
	_drawTruss()


# A manual farm gets a colonist, because it only works with one (FR-STN-06).
func _addModule(index: int) -> void:
	var spec := FacilityCatalog.get_spec(_MODULES[index])
	var icon := FacilityIcon.new()
	icon.textTop = _FLOOR
	# On the map it lies behind a button; here it covers the beam.
	icon.show_behind_parent = false
	add_child(icon)
	icon.set_anchors_preset(Control.PRESET_TOP_LEFT)
	icon.size = _MODULE_SIZE
	icon.scale = Vector2.ONE * _MODULE_SCALE
	icon.position = _modulePlace(index)
	var facility: Facility = AutoFacility.new(spec, Vector2i.ZERO)
	if spec.name == FacilityCatalog.COMM:
		facility = FunctionFacility.new(spec, Vector2i.ZERO)
	elif spec.name == FacilityCatalog.MANUAL_FARM:
		facility = ManualFacility.new(spec, Vector2i.ZERO)
		(facility as ManualFacility).operator = Colonist.new()
		_addColonist(icon, index, ColonistSprite.Pose.OPERATE)
	if index == _MODULES.size() - 1:
		_addColonist(icon, index, ColonistSprite.Pose.IDLE)
	facility.built = true
	icon.showFacility(facility, 1.0)


func _addColonist(icon: FacilityIcon, index: int, pose: int) -> void:
	var number := (index - 1) / 2
	var sprite := ColonistSprite.new(["A", "B", "C"][number], Palette.colonist(number))
	sprite.pose = pose
	sprite.position = Vector2(_MODULE_SIZE.x - ColonistSprite.SIZE.x - 2.0, icon.groundY() - ColonistSprite.SIZE.y)
	icon.add_child(sprite)


func _modulePlace(index: int) -> Vector2:
	return Vector2(_MODULE_LEFT + index * _MODULE_SPACING, _MODULE_TOP)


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


# Corridors between the modules, the beam below them and a solar panel at
# both ends.
func _drawTruss() -> void:
	var middle := _MODULE_TOP + _MODULE_SIZE.y * _MODULE_SCALE * 0.62
	var left := _MODULE_LEFT
	var right := _modulePlace(_MODULES.size() - 1).x + _MODULE_SIZE.x * _MODULE_SCALE
	draw_rect(Rect2(left - 40, middle, right - left + 80, 34), Palette.METAL_DARK)
	draw_rect(Rect2(left - 40, middle, right - left + 80, 6), Palette.METAL)
	for x: float in [left - 40.0 - 110.0, right + 40.0]:
		var panel := Rect2(x, middle - 60, 110, 150)
		draw_rect(panel, Color(0.10, 0.22, 0.46))
		for i in 4:
			var y := panel.position.y + panel.size.y * i / 4.0
			draw_line(Vector2(x, y), Vector2(x + 110, y), Palette.ACCENT.darkened(0.35), 2.0)
		draw_line(Vector2(x + 55, panel.position.y), Vector2(x + 55, panel.end.y), Palette.ACCENT.darkened(0.35), 2.0)
		draw_rect(panel, Palette.METAL, false, 4.0)
