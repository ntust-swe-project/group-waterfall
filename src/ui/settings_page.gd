## The settings in the pause menu: window mode and resolution (UI-16). A choice
## takes effect at once and is saved.
class_name SettingsPage
extends VBoxContainer

signal back_requested

const _WINDOWED := 0
const _FULLSCREEN := 1

## Tests replace these three, so that no test changes the real window or file.
var window: Window = null
var path := DisplaySettings.DEFAULT_PATH
var screenSize: Callable = func() -> Vector2i: return DisplayServer.screen_get_size(window.current_screen)

var _settings := DisplaySettings.new()

@onready var _mode: OptionButton = %WindowModePicker
@onready var _resolution: OptionButton = %ResolutionPicker
@onready var _back: Button = %SettingsBackButton


func _ready() -> void:
	window = get_window()
	_mode.add_item("視窗", _WINDOWED)
	_mode.add_item("全螢幕", _FULLSCREEN)
	_mode.item_selected.connect(_pickMode)
	_resolution.item_selected.connect(_pickResolution)
	_back.pressed.connect(back_requested.emit)
	_back.mouse_entered.connect(_back.grab_focus)


## Shows what the window is like now.
func open() -> void:
	_settings.isFullscreen = window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if _settings.isFullscreen:
		var saved := DisplaySettings.fromFile(path)
		if saved != null:
			_settings.windowSize = saved.windowSize
	else:
		_settings.windowSize = window.size
	_show()
	_back.grab_focus()


func _pickMode(index: int) -> void:
	_settings.isFullscreen = _mode.get_item_id(index) == _FULLSCREEN
	_use()


func _pickResolution(index: int) -> void:
	_settings.windowSize = _resolution.get_item_metadata(index)
	_use()


func _use() -> void:
	_settings.apply(window)
	_settings.save(path)
	_show()


# Full screen has the resolution of the screen, so there is nothing to pick. A
# window that the player has dragged to another size shows that size.
func _show() -> void:
	_mode.select(_mode.get_item_index(_FULLSCREEN if _settings.isFullscreen else _WINDOWED))
	var screen: Vector2i = screenSize.call()
	var current := screen if _settings.isFullscreen else _settings.windowSize
	_resolution.clear()
	for size in DisplaySettings.sizesFor(screen):
		_resolution.add_item(_text(size))
		_resolution.set_item_metadata(-1, size)
	_resolution.disabled = _settings.isFullscreen
	_resolution.select(DisplaySettings.sizesFor(screen).find(current))
	_resolution.text = _text(current)


func _text(size: Vector2i) -> String:
	return "%d × %d" % [size.x, size.y]
