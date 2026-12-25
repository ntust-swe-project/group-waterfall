## The first screen: the name of the game, start and quit. No run exists yet;
## MainScreen starts one when it opens (FR-CORE-01).
##
## The chosen button is the one with the focus. The mouse moves the focus too,
## so there is always exactly one choice. Godot moves it with the arrow keys
## and presses it with Enter.
class_name TitleScreen
extends Control

const GAME_SCENE := "res://src/ui/main_screen.tscn"

## What the two buttons do. Tests replace them, so that no test ends the game.
var openGame: Callable = func() -> void: get_tree().change_scene_to_file(GAME_SCENE)
var quitGame: Callable = func() -> void: get_tree().quit()

@onready var _start: Button = %StartButton
@onready var _quit: Button = %QuitButton


func _ready() -> void:
	theme = GameTheme.build()
	DisplaySettings.applySaved(get_window())
	get_window().title = (%TitleLabel as Label).text
	(%GoalLabel as Label).text = "讓太空站撐過 %d 天" % GameConfig.fromFile().lastDay
	_start.pressed.connect(func() -> void: openGame.call())
	_quit.pressed.connect(func() -> void: quitGame.call())
	for button: Button in [_start, _quit]:
		button.mouse_entered.connect(button.grab_focus)
	_start.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		quitGame.call()
