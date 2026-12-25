## What the player picked in the settings (UI-16): window mode, window size and
## the speed a run starts with. Kept in a file, so the next start has them too. The picture always scales to the window
## (NFR-06), and full screen uses the resolution of the screen.
class_name GameSettings
extends RefCounted

const DEFAULT_PATH := "user://settings.cfg"
const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]

const MIN_SPEED := 1.0
const MAX_SPEED := 5.0
const SPEED_STEP := 0.5

const _WINDOW := "window"
const _GAME := "game"
const _AUDIO := "audio"

## True once the player has picked a window mode or size.
var hasWindow := false
var isFullscreen := false
## The size of the window; kept while the game is full screen.
var windowSize := Vector2i(1920, 1080)
## The game speed every run starts with (FR-CORE-16).
var startSpeed := 1.0
## The volume, from 0 (silent) to 1 (full) (UI-18).
var volume := 0.8

# The window keeps its state between the scenes, so the file is needed once.
static var _isApplied := false


## The window sizes that fit on a screen of [param screen]; at least one.
static func sizesFor(screen: Vector2i) -> Array[Vector2i]:
	var result := SIZES.filter(
		func(size: Vector2i) -> bool: return size.x <= screen.x and size.y <= screen.y)
	return SIZES.slice(0, 1) if result.is_empty() else result


## The settings in the file at [param path]. What is missing or makes no sense
## keeps its default.
static func fromFile(path: String = DEFAULT_PATH) -> GameSettings:
	var result := GameSettings.new()
	var file := ConfigFile.new()
	if not FileAccess.file_exists(path) or file.load(path) != OK:
		return result
	var fullscreen: Variant = file.get_value(_WINDOW, "fullscreen", null)
	var size: Variant = file.get_value(_WINDOW, "size", null)
	if fullscreen is bool and size is Vector2i and size.x >= SIZES[0].x and size.y >= SIZES[0].y:
		result.hasWindow = true
		result.isFullscreen = fullscreen
		result.windowSize = size
	var speed: Variant = file.get_value(_GAME, "start_speed", null)
	if speed is float or speed is int:
		result.startSpeed = clampf(snappedf(speed, SPEED_STEP), MIN_SPEED, MAX_SPEED)
	var volume: Variant = file.get_value(_AUDIO, "volume", null)
	if volume is float or volume is int:
		result.volume = clampf(volume, 0.0, 1.0)
	return result


## Gives [param window] what the player picked in an earlier run of the game.
## Without that it stays as it is.
static func applySaved(window: Window) -> void:
	if _isApplied or DisplayServer.get_name() == "headless":
		return
	_isApplied = true
	var settings := fromFile()
	if not settings.hasWindow:
		return
	# The screen may be a smaller one than last time.
	var sizes := sizesFor(DisplayServer.screen_get_size(window.current_screen))
	if settings.windowSize.x > sizes[-1].x or settings.windowSize.y > sizes[-1].y:
		settings.windowSize = sizes[-1]
	settings.apply(window)


func save(path: String = DEFAULT_PATH) -> void:
	var file := ConfigFile.new()
	if hasWindow:
		file.set_value(_WINDOW, "fullscreen", isFullscreen)
		file.set_value(_WINDOW, "size", windowSize)
	file.set_value(_GAME, "start_speed", startSpeed)
	file.set_value(_AUDIO, "volume", volume)
	if file.save(path) != OK:
		push_warning("GameSettings: cannot write %s." % path)


## Gives [param window] the mode and the size.
func apply(window: Window) -> void:
	if isFullscreen:
		window.mode = Window.MODE_FULLSCREEN
		return
	window.mode = Window.MODE_WINDOWED
	window.size = windowSize
	if window.is_inside_tree():
		_center(window)


# In the middle of the screen, but never with the title bar above its edge.
func _center(window: Window) -> void:
	var free := DisplayServer.screen_get_usable_rect(window.current_screen)
	var border := window.position - window.get_position_with_decorations()
	var outer := window.get_size_with_decorations()
	var corner := free.position + (free.size - outer) / 2
	window.position = Vector2i(corner.x, maxi(corner.y, free.position.y)) + border
