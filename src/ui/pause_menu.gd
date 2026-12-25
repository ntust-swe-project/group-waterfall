## The menu while the run is paused (UI-15): go on, title screen, new run and
## quit, each a picture. The names show when the mouse stays on a button. The
## three that leave the run ask first.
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

@onready var _buttons: Control = %MenuButtons
@onready var _question: Control = %LeaveQuestion
@onready var _resume: Button = %ResumeButton
@onready var _cancel: Button = %CancelLeaveButton


func _ready() -> void:
	var confirm := %ConfirmButton as Button
	var leaving: Dictionary[Button, Signal] = {
		%HomeButton as Button: home_requested,
		%AgainButton as Button: again_requested,
		%QuitButton as Button: quit_requested,
	}
	for button in leaving:
		button.pressed.connect(_ask.bind(button, leaving[button]))
	_resume.pressed.connect(resume_requested.emit)
	confirm.pressed.connect(func() -> void: _asked.emit())
	_cancel.pressed.connect(cancelQuestion)
	for button: Button in leaving.keys() + [_resume, confirm, _cancel]:
		button.mouse_entered.connect(button.grab_focus)


## Shows the menu, with "go on" chosen, or hides it.
func setOpen(isOpen: bool) -> void:
	if visible == isOpen:
		return
	visible = isOpen
	if isOpen:
		cancelQuestion()


## True while the menu asks whether to leave the run.
func isAsking() -> bool:
	return visible and _question.visible


## Goes back from the question to the buttons.
func cancelQuestion() -> void:
	_question.visible = false
	_buttons.visible = true
	_resume.grab_focus()


# "No" is chosen first, so that a quick Enter does not end the run. "Yes" stands
# where "go on" was, so that a double click does not end it either.
func _ask(button: Button, request: Signal) -> void:
	_asked = request
	(%QuestionLabel as Label).text = "確定是否%s？" % button.tooltip_text
	_buttons.visible = false
	_question.visible = true
	_cancel.grab_focus()
