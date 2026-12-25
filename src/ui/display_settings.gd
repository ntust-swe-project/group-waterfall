## Window mode and window size the player picked (UI-16).
class_name DisplaySettings
extends RefCounted

var isFullscreen := false
var windowSize := Vector2i(1920, 1080)


static func sizesFor(_screen: Vector2i) -> Array[Vector2i]:
	return []


static func fromFile(_path: String) -> DisplaySettings:
	return null


func save(_path: String) -> void:
	pass


func apply(_window: Window) -> void:
	pass
