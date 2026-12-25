# Agent-written tests (Claude, claude.ai) for music, sound and volume: UI-18
# (SRS v1.1 draft, 張晏碩 2026-12-25). Written before the implementation (only
# empty members exist), so they fail at first.
extends GdUnitTestSuite

const TEST_PATH := "user://test_audio.cfg"


func _audio() -> GameAudioPlayer:
	var audio: GameAudioPlayer = auto_free(GameAudioPlayer.new())
	add_child(audio)
	return audio


func after_test() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(TEST_PATH)
	AudioServer.set_bus_mute(0, false)
	AudioServer.set_bus_volume_db(0, 0.0)


# 換音樂時開始播放；同一首再叫一次不會從頭播
func test_music_starts_once() -> void:
	var audio := _audio()
	audio.playMusic(GameAudioPlayer.GAME)
	assert_str(audio.currentMusic).is_equal(GameAudioPlayer.GAME)
	assert_int(audio.musicStarts).is_equal(1)
	audio.playMusic(GameAudioPlayer.GAME)
	assert_int(audio.musicStarts).is_equal(1)
	audio.playMusic(GameAudioPlayer.LOSE)
	assert_str(audio.currentMusic).is_equal(GameAudioPlayer.LOSE)
	assert_int(audio.musicStarts).is_equal(2)


# 首頁、遊戲中與勝利的音樂會循環；失敗只播一次
func test_background_music_loops() -> void:
	var audio := _audio()
	for track: String in [GameAudioPlayer.TITLE, GameAudioPlayer.GAME, GameAudioPlayer.WIN]:
		audio.playMusic(track)
		assert_bool(audio.isLooping()).override_failure_message(track + " should loop").is_true()
	audio.playMusic(GameAudioPlayer.LOSE)
	assert_bool(audio.isLooping()).is_false()


# 每次叫都會播音效
func test_siren_plays_every_time() -> void:
	var audio := _audio()
	audio.playSfx(GameAudioPlayer.SIREN)
	audio.playSfx(GameAudioPlayer.SIREN)
	assert_int(audio.played.get(GameAudioPlayer.SIREN, 0)).is_equal(2)


# 音量 0 是靜音；其他音量會改變大小
func test_volume_zero_mutes() -> void:
	var audio := _audio()
	audio.setVolume(0.0)
	assert_bool(AudioServer.is_bus_mute(0)).is_true()
	audio.setVolume(0.5)
	assert_bool(AudioServer.is_bus_mute(0)).is_false()
	assert_float(AudioServer.get_bus_volume_db(0)).is_equal_approx(linear_to_db(0.5), 0.01)


# 音量預設 80%，存檔後讀得回來，超出範圍會限制在 0～1
func test_volume_is_saved() -> void:
	assert_float(GameSettings.new().volume).is_equal(0.8)
	var settings := GameSettings.new()
	settings.volume = 0.3
	settings.save(TEST_PATH)
	assert_float(GameSettings.fromFile(TEST_PATH).volume).is_equal_approx(0.3, 0.001)
	settings.volume = 1.7
	settings.save(TEST_PATH)
	assert_float(GameSettings.fromFile(TEST_PATH).volume).is_equal(1.0)
