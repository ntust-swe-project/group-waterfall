## Music and sound effects (UI-18). It is an autoload named GameAudio, so the
## music goes on when the scene changes. Skeleton: the methods are empty.
class_name GameAudioPlayer
extends Node

const TITLE := "title"
const GAME := "game"
const WIN := "win"
const LOSE := "lose"
const SIREN := "siren"

## The music that is playing; "" when there is none.
var currentMusic := ""
## How many times music has started, for the tests.
var musicStarts := 0
## How many times each sound effect has played, for the tests.
var played := {}


## Plays [param track]. The music that is already playing does not start over.
func playMusic(_track: String) -> void:
	pass


func playSfx(_track: String) -> void:
	pass


## True when the music that is playing starts again at its end.
func isLooping() -> bool:
	return false


## [param value] goes from 0 (silent) to 1 (full).
func setVolume(_value: float) -> void:
	pass
