extends SceneTree

const GameAudio = preload("res://scripts/game_audio.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var audio := GameAudio.new()
	var host := Node.new()
	root.add_child(host)
	audio.setup(host)
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(0, capture)
	await process_frame
	for card in [{"kind": "strike"}, {"effect": "defend"}, {"effect": "draw"}, {"rule": true}]:
		audio.play_card(card)
	assert(audio._sounds.size() == 4)
	assert(await _has_audio(capture), "No output from card playback")
	for sound in ["portal", "heal", "wayfinder", "leap", "transmute", "lightning", "pickup", "place", "forge",
			"drop", "remove", "insert", "discard", "misfire", "enemy_hit", "enemy_attack", "enemy_death", "victory",
			"turn_player", "turn_enemy", "title_enter", "encounter", "player_hit", "player_block", "denied", "avatar_roll"]:
		audio.effect(sound)
	for sound in audio._sounds.values():
		assert(sound is AudioStreamOggVorbis and not sound.loop and sound.get_length() > 0.0)
	assert(audio._sounds.size() == 30)
	assert(host.get_children(true).size() == 2)
	assert(GameAudio.MUSIC.size() == 11)
	for key in GameAudio.MUSIC:
		audio.music(key)
		assert(audio._music_player.playing and audio._music_player.stream.loop)
		assert(audio._music_player.stream.get_length() > 19)
		audio.set_music_volume(0)
		assert(is_zero_approx(audio._music_player.volume_linear))
		audio.set_music_volume(70)
		assert(audio._music_player.volume_linear > 0)
	var region_y := 3 * GameAudio.MapRules.REGION_STRIDE + 10
	var center := Vector2i(25, region_y)
	var map := {"gateway_centers": {3: center}, "safe_area_entries": {3: center - Vector2i(3, 0)}}
	audio.map_music({"map": map, "position": center + Vector2i(15, 0)})
	assert(audio._track == "region_3")
	audio.map_music({"map": map, "position": Vector2i(5, GameAudio.MapRules.REGION_STRIDE * 5)})
	assert(audio._track == "region_5" and is_equal_approx(audio._music_player.stream.get_length(), 20.0))
	audio.map_music({"map": map, "position": center - Vector2i(3, 0)})
	assert(audio._track == "sanctuary" and audio._music_player.playing)
	assert(absf(audio._music_player.stream.get_length() - 1109.0) < 2.0)
	var playback := audio._music_player.get_stream_playback()
	for tile in [center, center + Vector2i(3, 0)]:
		audio.map_music({"map": map, "position": tile})
		assert(audio._music_player.get_stream_playback() == playback)
	audio.map_music({"map": map, "position": Vector2i(5, GameAudio.MapRules.REGION_STRIDE * 4)})
	assert(audio._track == "region_4" and audio._music_player.playing)
	audio.map_music({"map": map, "position": center, "in_time_room": true, "time_room_entry_region": 3})
	assert(audio._track == "region_3")
	for region in [1, 2]:
		audio.map_music({"map": map, "position": Vector2i(5, GameAudio.MapRules.REGION_STRIDE * region)})
		assert(audio._track == "region_%d" % region and audio._music_player.playing)
		assert(audio._music_player.stream is AudioStreamMP3 and audio._music_player.stream.loop)
		var expected_seconds := 373.43 if region == 1 else 314.46
		assert(absf(audio._music_player.stream.get_length() - expected_seconds) < 1.0)
	var previous := ""
	var lengths := {"battle_night_cave": 110.21, "battle_decisions": 88.56}
	for battle in 5:
		audio.battle_music()
		assert(audio._track in lengths and audio._track != previous)
		assert(absf(audio._music_player.stream.get_length() - lengths[audio._track]) < 0.5)
		previous = audio._track
		audio.music("region_2")
	audio.music()
	assert(not audio._music_player.playing)
	audio.set_volume(0)
	assert(is_zero_approx(audio._effects_player.volume_linear))
	audio.set_volume(80)
	assert(is_equal_approx(audio._effects_player.volume_linear, 1.0))
	await create_timer(1.7).timeout
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	host.free()
	print("PASS: 11 looping tracks, battle alternation, sanctuary transitions, 30 effects, audio output and independent volume")
	quit()


func _has_audio(capture: AudioEffectCapture) -> bool:
	# The dummy mixer ticks independently of the game frame clock.
	var deadline := Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if capture.get_frames_available() == 0:
			continue
		for sample in capture.get_buffer(capture.get_frames_available()):
			if sample.length() > 0.001:
				return true
	return false
