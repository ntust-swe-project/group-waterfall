## The menu while the run is paused (UI-15): go on, settings, title screen, new
## run and quit, each a picture. The names show when the mouse stays on a
## button. The three that leave the run ask first.
##
## As on the title screen, the chosen button is the one with the focus, and
## the mouse moves the focus too.
class_name PauseMenu
extends CenterContainer

signal resume_requested
signal home_requested
signal again_requested
signal quit_requested

# What happens when the player says yes to the question on the screen.
var _asked := Signal()

# One of these three is on the card.
@onready var _buttons: Control = %MenuButtons
@onready var _question: Control = %LeaveQuestion
@onready var _settings: SettingsPage = %SettingsPage

@onready var _resume: Button = %ResumeButton
@onready var _cancel: Button = %CancelLeaveButton


func _ready() -> void:
	var settings := %SettingsButton as Button
	var confirm := %ConfirmButton as Button
	var leaving: Dictionary[Button, Signal] = {
		%HomeButton as Button: home_requested,
		%AgainButton as Button: again_requested,
		%QuitButton as Button: quit_requested,
	}
	for button in leaving:
		button.pressed.connect(_ask.bind(button, leaving[button]))
	_resume.pressed.connect(resume_requested.emit)
	settings.pressed.connect(_openSettings)
	_settings.back_requested.connect(_openButtons)
	confirm.pressed.connect(func() -> void: _asked.emit())
	_cancel.pressed.connect(_openButtons)
	for button: Button in leaving.keys() + [_resume, settings, confirm, _cancel]:
		button.mouse_entered.connect(button.grab_focus)


## Shows the menu, with "go on" chosen, or hides it.
func setOpen(isOpen: bool) -> void:
	if visible == isOpen:
		return
	visible = isOpen
	if isOpen:
		_openButtons()


## Goes back from the question or the settings to the buttons. False when the
## buttons are already on the card.
func goBack() -> bool:
	if _buttons.visible:
		return false
	_openButtons()
	return true


func _openButtons() -> void:
	_showOnly(_buttons)
	_resume.grab_focus()


func _openSettings() -> void:
	_showOnly(_settings)
	_settings.open()


# "No" is chosen first, so that a quick Enter does not end the run. "Yes" stands
# where "go on" was, so that a double click does not end it either.
func _ask(button: Button, request: Signal) -> void:
	_asked = request
	(%QuestionLabel as Label).text = "確定是否%s？" % button.tooltip_text
	_showOnly(_question)
	_cancel.grab_focus()


func _showOnly(page: Control) -> void:
	for other: Control in [_buttons, _question, _settings]:
		other.visible = other == page
