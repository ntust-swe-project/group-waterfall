## The menu while the run is paused (UI-15): go on, title screen, new run and
## quit, each a picture. The names show when the mouse stays on a button.
##
## As on the title screen, the chosen button is the one with the focus, and
## the mouse moves the focus too.
class_name PauseMenu
extends CenterContainer

signal resume_requested
signal home_requested
signal again_requested
signal quit_requested

@onready var _resume: Button = %ResumeButton


func _ready() -> void:
	var requests: Dictionary[Button, Signal] = {
		_resume: resume_requested,
		%HomeButton as Button: home_requested,
		%AgainButton as Button: again_requested,
		%QuitButton as Button: quit_requested,
	}
	for button in requests:
		button.pressed.connect(requests[button].emit)
		button.mouse_entered.connect(button.grab_focus)


## Shows the menu, with "go on" chosen, or hides it.
func setOpen(isOpen: bool) -> void:
	if visible == isOpen:
		return
	visible = isOpen
	if isOpen:
		_resume.grab_focus()
