## The settings (UI-16), in the pause menu and on the title screen: window mode,
## resolution, the volume and, on the title screen only, the speed a run starts with. A
## choice takes effect at once and is saved.
class_name SettingsPage
extends VBoxContainer

signal back_requested

## The title screen also has the speed that runs start with.
@export var hasStartSpeed := false

const _WINDOWED := 0
const _FULLSCREEN := 1

## Tests replace these three, so that no test changes the real window or file.
var window: Window = null
var path := GameSettings.DEFAULT_PATH
var screenSize: Callable = func() -> Vector2i: return DisplayServer.screen_get_size(window.current_screen)

var _settings := GameSettings.new()

@onready var _mode: OptionButton = %WindowModePicker
@onready var _resolution: OptionButton = %ResolutionPicker
@onready var _startSpeed: OptionButton = %StartSpeedPicker
@onready var _back: Button = %SettingsBackButton
@onready var _volume: HSlider = %VolumeSlider
@onready var _volumeValue: Label = %VolumeValue


func _ready() -> void:
	window = get_window()
	_mode.add_item("視窗", _WINDOWED)
	_mode.add_item("全螢幕", _FULLSCREEN)
	_mode.item_selected.connect(_pickMode)
	_resolution.item_selected.connect(_pickResolution)
	var steps := roundi((GameSettings.MAX_SPEED - GameSettings.MIN_SPEED) / GameSettings.SPEED_STEP)
	for i in steps + 1:
		_startSpeed.add_item(UiText.speed(_speedAt(i)))
	_startSpeed.item_selected.connect(_pickStartSpeed)
	_startSpeed.visible = hasStartSpeed
	(%StartSpeedCaption as Label).visible = hasStartSpeed
	_back.pressed.connect(back_requested.emit)
	_back.mouse_entered.connect(_back.grab_focus)
	_volume.value_changed.connect(_pickVolume)


## Shows what the window is like now.
func open() -> void:
	_settings = GameSettings.fromFile(path)
	_settings.isFullscreen = window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if not _settings.isFullscreen:
		_settings.windowSize = window.size
	_show()
	_back.grab_focus()


func _pickMode(index: int) -> void:
	_settings.isFullscreen = _mode.get_item_id(index) == _FULLSCREEN
	_use()


func _pickResolution(index: int) -> void:
	_settings.windowSize = _resolution.get_item_metadata(index)
	_use()


func _pickStartSpeed(index: int) -> void:
	_settings.startSpeed = _speedAt(index)
	_settings.save(path)


# The volume takes effect at once and is kept (UI-18).
func _pickVolume(value: float) -> void:
	_settings.volume = value
	_volumeValue.text = _percent(value)
	GameAudio.setVolume(value)
	_settings.save(path)


# UI-18 counts the volume from 0% to 100%.
func _percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


func _speedAt(index: int) -> float:
	return GameSettings.MIN_SPEED + index * GameSettings.SPEED_STEP


func _use() -> void:
	_settings.hasWindow = true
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
	for size in GameSettings.sizesFor(screen):
		_resolution.add_item(_text(size))
		_resolution.set_item_metadata(-1, size)
	_resolution.disabled = _settings.isFullscreen
	_resolution.select(GameSettings.sizesFor(screen).find(current))
	_resolution.text = _text(current)
	_startSpeed.select(roundi((_settings.startSpeed - GameSettings.MIN_SPEED) / GameSettings.SPEED_STEP))
	_volume.set_value_no_signal(_settings.volume)
	_volumeValue.text = _percent(_settings.volume)


func _text(size: Vector2i) -> String:
	return "%d × %d" % [size.x, size.y]
