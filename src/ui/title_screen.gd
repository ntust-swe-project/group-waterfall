## The first screen: the name of the game, start, settings and quit. No run
## exists yet; MainScreen starts one when it opens (FR-CORE-01).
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
@onready var _settings: Button = %SettingsButton
@onready var _quit: Button = %QuitButton
@onready var _settingsCard: Control = %SettingsCard
@onready var _settingsPage: SettingsPage = %SettingsPage


func _ready() -> void:
	theme = GameTheme.build()
	GameSettings.applySaved(get_window())
	get_window().title = (%TitleLabel as Label).text
	(%GoalLabel as Label).text = "讓太空站撐過 %d 天" % GameConfig.fromFile().lastDay
	_start.pressed.connect(func() -> void: openGame.call())
	_quit.pressed.connect(func() -> void: quitGame.call())
	_settings.pressed.connect(_openSettings)
	_settingsPage.back_requested.connect(_closeSettings)
	for button: Button in [_start, _settings, _quit]:
		button.mouse_entered.connect(button.grab_focus)
	_start.grab_focus()
	GameAudio.playMusic(GameAudioPlayer.TITLE)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _settingsCard.visible:
		_closeSettings()
	else:
		quitGame.call()


# The settings take the place of the buttons.
func _openSettings() -> void:
	_showCard(true)
	_settingsPage.open()


func _closeSettings() -> void:
	_showCard(false)
	_settings.grab_focus()


func _showCard(isOpen: bool) -> void:
	_settingsCard.visible = isOpen
	for button: Button in [_start, _settings, _quit]:
		button.visible = not isOpen
