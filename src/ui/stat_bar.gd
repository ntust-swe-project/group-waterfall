## A horizontal bar for one value of a colonist (UI-04, UI-09), drawn in code
## (OOS-08: no art assets).
class_name StatBar
extends Control

const _CAPTION_WIDTH := 40.0
const _FONT_SIZE := 16
const _HEIGHT := 18.0
const _THICKNESS := 10.0

var value: float = 0.0
var maxValue: float = 1.0
## True draws the bar in the warning color.
var isWarning: bool = false

var _caption := ""
var _color := Color.WHITE


## [param caption] stands to the left of the bar, which is [param color].
func _init(caption: String = "", color: Color = Color.WHITE) -> void:
	_caption = caption
	_color = color
	custom_minimum_size.y = _HEIGHT
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows [param p_value] out of [param p_maxValue] from now on.
func showValue(p_value: float, p_maxValue: float, p_isWarning: bool = false) -> void:
	if p_value == value and p_maxValue == maxValue and p_isWarning == isWarning:
		return
	value = p_value
	maxValue = p_maxValue
	isWarning = p_isWarning
	queue_redraw()


## The filled part of the bar, 0～1.
func ratio() -> float:
	return clampf(value / maxValue, 0.0, 1.0) if maxValue > 0.0 else 0.0


func _draw() -> void:
	var color := Palette.DANGER if isWarning else _color
	var font := get_theme_default_font()
	var baseline := (size.y + font.get_ascent(_FONT_SIZE) - font.get_descent(_FONT_SIZE)) / 2.0
	draw_string(font, Vector2(0, baseline), _caption, HORIZONTAL_ALIGNMENT_LEFT, -1, _FONT_SIZE, color)
	drawBar(self, Rect2(_CAPTION_WIDTH, (size.y - _THICKNESS) / 2.0, size.x - _CAPTION_WIDTH, _THICKNESS),
		ratio(), color)


## Draws a bar filled to [param filled] (0～1) on [param canvas].
static func drawBar(canvas: CanvasItem, rect: Rect2, filled: float, color: Color) -> void:
	canvas.draw_rect(rect, Palette.BAR_EMPTY)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x * filled, rect.size.y)), color)
	canvas.draw_rect(rect, Color(color, 0.5), false, 1.0)
