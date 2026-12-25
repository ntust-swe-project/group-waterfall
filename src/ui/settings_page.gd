## The settings in the pause menu: window mode and resolution (UI-16).
class_name SettingsPage
extends VBoxContainer

## Tests replace these three, so that no test changes the real window or file.
var window: Window = null
var path := ""
var screenSize: Callable = func() -> Vector2i: return Vector2i.ZERO
