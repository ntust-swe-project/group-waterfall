## A small text beside what the mouse is on (UI-17). The tooltip of Godot comes
## late and keeps its first text; this one shows at once and follows changes.
class_name HoverTip
extends PanelContainer

const _SPACING := 6.0

# What the mouse is on, or null, and what gives its text.
var _control: Control = null
var _describe := Callable()


func _ready() -> void:
	# Free of the container it is in, and above everything there.
	top_level = true
	z_index = 1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## Shows what [param describe] returns while the mouse is on [param control];
## nothing while that is "".
func watch(control: Control, describe: Callable) -> void:
	control.mouse_entered.connect(_open.bind(control, describe))
	control.mouse_exited.connect(_close.bind(control))
	control.tree_exiting.connect(_close.bind(control))


func _process(_delta: float) -> void:
	_refresh()


func _open(control: Control, describe: Callable) -> void:
	_control = control
	_describe = describe
	_refresh()


# The mouse may already be on the next control.
func _close(control: Control) -> void:
	if _control == control:
		_control = null
		_refresh()


func _refresh() -> void:
	var text: String = "" if _control == null else _describe.call()
	visible = text != ""
	if not visible:
		return
	(%HoverText as Label).text = text
	size = get_combined_minimum_size()
	_placeBeside(_control.get_global_rect())


# Above [param rect], or below it when there is no room, and on the screen.
func _placeBeside(rect: Rect2) -> void:
	var y := rect.position.y - size.y - _SPACING
	if y < 0.0:
		y = rect.end.y + _SPACING
	var rightmost := get_viewport_rect().size.x - size.x
	global_position = Vector2(clampf(rect.get_center().x - size.x / 2.0, 0.0, rightmost), y)
