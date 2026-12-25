## Music and sound effects (UI-18). It is an autoload named GameAudio, so the
## music goes on when the scene changes. Only the music of the run's end
## (LOSE) plays once; the others start again at their end.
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

const _FILES := {
	TITLE: "res://assets/audio/bookworm.ogg",
	GAME: "res://assets/audio/loading_loop.ogg",
	WIN: "res://assets/audio/victory.ogg",
	LOSE: "res://assets/audio/lose.ogg",
	SIREN: "res://assets/audio/siren.ogg",
}
const _ONCE := [LOSE]

var _music := AudioStreamPlayer.new()
var _sfx := AudioStreamPlayer.new()


func _ready() -> void:
	add_child(_music)
	add_child(_sfx)
	setVolume(GameSettings.fromFile().volume)


## Plays [param track]. The music that is already playing does not start over.
func playMusic(track: String) -> void:
	if track == currentMusic:
		return
	currentMusic = track
	musicStarts += 1
	# A copy, so that the loop flag never changes the shared resource.
	var stream := (load(_FILES[track]) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	stream.loop = not track in _ONCE
	_music.stream = stream
	_music.play()


func playSfx(track: String) -> void:
	played[track] = played.get(track, 0) + 1
	_sfx.stream = load(_FILES[track])
	_sfx.play()


## True when the music that is playing starts again at its end.
func isLooping() -> bool:
	var stream := _music.stream as AudioStreamOggVorbis
	return stream != null and stream.loop


## [param value] goes from 0 (silent) to 1 (full).
func setVolume(value: float) -> void:
	AudioServer.set_bus_mute(0, value <= 0.0)
	if value > 0.0:
		AudioServer.set_bus_volume_db(0, linear_to_db(value))
