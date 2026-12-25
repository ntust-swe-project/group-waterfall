## Window mode and window size the player picked (UI-16). Kept in a file, so
## the next start has them too. The picture always scales to the window
## (NFR-06), and full screen uses the resolution of the screen.
class_name GameSettings
extends RefCounted

const DEFAULT_PATH := "user://settings.cfg"
const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]

const _SECTION := "window"

## True once the player has picked a window mode or size.
var hasWindow := false
var isFullscreen := false
## The size of the window; kept while the game is full screen.
var windowSize := Vector2i(1920, 1080)
## The game speed every run starts with (FR-CORE-16).
var startSpeed := 1.0

# The window keeps its state between the scenes, so the file is needed once.
static var _isApplied := false


## The window sizes that fit on a screen of [param screen]; at least one.
static func sizesFor(screen: Vector2i) -> Array[Vector2i]:
	var result := SIZES.filter(
		func(size: Vector2i) -> bool: return size.x <= screen.x and size.y <= screen.y)
	return SIZES.slice(0, 1) if result.is_empty() else result


## The settings in the file at [param path], or null when there are none that
## make sense.
static func fromFile(path: String = DEFAULT_PATH) -> GameSettings:
	if not FileAccess.file_exists(path):
		return null
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return null
	var fullscreen: Variant = file.get_value(_SECTION, "fullscreen", null)
	var size: Variant = file.get_value(_SECTION, "size", null)
	if not fullscreen is bool or not size is Vector2i or size.x < SIZES[0].x or size.y < SIZES[0].y:
		return null
	var result := GameSettings.new()
	result.isFullscreen = fullscreen
	result.windowSize = size
	return result


## Gives [param window] what the player picked in an earlier run of the game.
## Without that it stays as it is.
static func applySaved(window: Window) -> void:
	if _isApplied or DisplayServer.get_name() == "headless":
		return
	_isApplied = true
	var settings := fromFile()
	if settings == null:
		return
	# The screen may be a smaller one than last time.
	var sizes := sizesFor(DisplayServer.screen_get_size(window.current_screen))
	if settings.windowSize.x > sizes[-1].x or settings.windowSize.y > sizes[-1].y:
		settings.windowSize = sizes[-1]
	settings.apply(window)


func save(path: String = DEFAULT_PATH) -> void:
	var file := ConfigFile.new()
	file.set_value(_SECTION, "fullscreen", isFullscreen)
	file.set_value(_SECTION, "size", windowSize)
	if file.save(path) != OK:
		push_warning("GameSettings: cannot write %s." % path)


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
