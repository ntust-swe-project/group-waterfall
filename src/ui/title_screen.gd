## The first screen: the name of the game, start and quit. No run exists yet;
## MainScreen starts one when it opens (FR-CORE-01).
class_name TitleScreen
extends Control

const GAME_SCENE := "res://src/ui/main_screen.tscn"

## What the two buttons do. Tests replace them, so that no test ends the game.
var openGame: Callable = func() -> void: pass
var quitGame: Callable = func() -> void: pass
