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
	audio.effect("card_skill")
	await create_timer(0.3).timeout
	var onset := -1
	var peak := 0.0
	var frames := capture.get_buffer(capture.get_frames_available())
	for i in frames.size():
		var level := absf(frames[i].x)
		if onset < 0 and level > 0.0001:
			onset = i
		if onset >= 0 and i - onset < AudioServer.get_mix_rate() * 0.03:
			peak = maxf(peak, level)
	print("Skill sound first 30ms peak: ", peak)
	assert(peak > 0.025, "Buff sound should be audible immediately")
	await create_timer(0.65).timeout
	capture.clear_buffer()
	for card in [{"kind": "strike"}, {"effect": "defend"}, {"effect": "draw"}, {"rule": true}, {"effect": "sand_toss"}]:
		audio.play_card(card)
	assert(audio._sounds.size() == 4 and audio._sounds.has("card_skill") and audio._sounds.has("card_buff"))
	assert(audio._sounds.card_buff.get_length() > audio._sounds.card_skill.get_length() + 0.12)
	assert(GameAudio.EFFECT_GAIN_DB.card_skill == -5.0)
	assert(GameAudio.attack_gain_db(0) == -11.0)
	assert(GameAudio.attack_gain_db(6) == -6.0)
	assert(GameAudio.attack_gain_db(42) == -4.0)
	assert(GameAudio.attack_gain_db(999999) == -4.0)
	for damage in range(1, 48):
		assert(GameAudio.attack_gain_db(damage) >= GameAudio.attack_gain_db(damage - 1))
	for family in ["slash", "impact", "magic"]:
		audio.play_attack(family, 42)
		assert(audio._sounds.has(GameAudio.ATTACK_SOUNDS[family]))
	assert(await _has_audio(capture), "No output from card playback")
	await create_timer(0.65).timeout
	capture.clear_buffer()
	audio.start_portal_charge()
	var charge := audio._portal_charge_id
	assert(charge >= 0 and absf(audio._sounds.portal_charge.get_length() - 1.0) < 0.01)
	assert(await _has_audio(capture), "No output from portal charge")
	audio.stop_portal_charge(true)
	var release := audio._portal_cancel_id
	assert(release >= 0 and absf(audio._sounds.portal_cancel.get_length() - 0.25) < 0.005)
	audio.stop_portal_charge(true)
	assert(audio._portal_cancel_id == release)
	audio.start_portal_charge()
	assert(audio._portal_cancel_id == -1)
	audio.stop_portal_charge()
	assert(audio._portal_cancel_id == -1)
	await create_timer(0.15).timeout
	assert(audio._portal_charge_id == -1 and not audio._effects.is_stream_playing(charge))
	assert(not audio._effects.is_stream_playing(release))
	capture.clear_buffer()
	for i in range(1, 5):
		audio.play_footstep()
		assert(audio._sounds.has("footstep_%d" % i), "Consecutive steps should all play")
	assert(audio._footstep_index == 0)
	assert(await _has_audio(capture), "No output from footsteps")
	await create_timer(0.7).timeout
	capture.clear_buffer()
	audio.effect("gate_unlock")
	assert(absf(audio._sounds.gate_unlock.get_length() - 0.785) < 0.01)
	assert(await _has_audio(capture), "No output from gate unlock")
	await create_timer(0.85).timeout
	# Hits 1 and 31 use the same pitch, so only the gain changes.
	var first_chip := await _chip_peak(audio, capture, 1)
	var late_chip := await _chip_peak(audio, capture, 31)
	assert(absf(audio._sounds.statue_chip.get_length() - 0.121) < 0.005)
	assert(first_chip > 0.001 and late_chip > first_chip * 1.5, "Statue chips should grow louder")
	capture.clear_buffer()
	# Keep loading the retired rule and windup samples for the review checklist.
	audio.play_pile_stop(0.03)
	for sound in ["card_rule", "statue_break", "debuff", "magic_resist", "dice_roll_1", "dice_roll_2", "dice_roll_3",
			"portal", "heal", "wayfinder", "leap", "transmute", "lightning", "pickup", "place", "forge",
			"drop", "remove", "insert", "discard", "misfire", "enemy_hit", "enemy_attack", "enemy_death", "victory", "pile_clear",
			"pile_sweep", "pile_snap", "turn_player", "turn_enemy", "title_move", "title_enter", "encounter", "player_hit", "player_block", "denied", "avatar_roll", "wall_bump"]:
		audio.effect(sound)
	for sound in audio._sounds.values():
		assert(sound is AudioStreamOggVorbis and not sound.loop and sound.get_length() > 0.0)
	audio.effect("pile_deal")
	audio.effect("volume_commit")
	assert(GameAudio.SAMPLE_ALIASES["volume_commit"] == "title_move" and not audio._sounds.has("volume_commit"))
	assert(GameAudio.EFFECT_GAIN_DB["volume_commit"] == -2.0)
	audio.effect("title_fall")
	audio.effect("title_land")
	assert(audio._sounds.size() == 51)
	assert(absf(audio._sounds.pile_stop.get_length() - 0.19) < 0.005)
	assert(absf(audio._sounds.title_land.get_length() - 2.80) < 0.005)
	assert(absf(audio._sounds.encounter.get_length() - 0.400) < 0.005)
	assert(GameAudio.ENCOUNTER_GAP_SECONDS == 0.170)
	assert(GameAudio.EFFECT_GAIN_DB.title_land == -5.5)
	assert(not audio._sounds.title_land.loop)
	assert(absf(audio._sounds.card_magic.get_length() - 0.330) < 0.005)
	assert(absf(audio._sounds.title_move.get_length() - 0.103) < 0.005)
	assert(absf(audio._sounds.title_enter.get_length() - 1.34) < 0.005)
	assert(absf(audio._sounds.title_fall.get_length() - 2.0) < 0.005)
	assert(GameAudio.SAMPLE_ALIASES["turn_enemy"] == "turn_player")
	assert(audio._sounds.has("turn_player") and not audio._sounds.has("turn_enemy"))
	assert(GameAudio.SAMPLE_ALIASES["portal"] == "leap" and not audio._sounds.has("portal"))
	assert(audio._sounds.has("leap") and audio._sounds.has("portal_charge"))
	assert(absf(audio._sounds.pickup.get_length() - 0.271) < 0.005)
	assert(absf(audio._sounds.drop.get_length() - 0.184) < 0.005)
	assert(absf(audio._sounds.magic_resist.get_length() - 0.400) < 0.005)
	assert(absf(audio._sounds.place.get_length() - 0.179) < 0.005)
	for cue in ["insert", "remove", "pile_deal"]:
		assert(GameAudio.SAMPLE_ALIASES[cue] == "place" and not audio._sounds.has(cue))
	await _check_web_resume(host)
	_check_crossfade(audio)
	await process_frame
	assert(host.get_children(true).size() == 2)
	assert(GameAudio.MUSIC.size() == 13)
	for key in GameAudio.MUSIC:
		audio.music(key)
		if audio._crossfade:
			audio._crossfade.custom_step(2.1)
		assert(audio._music_player.playing and audio._music_player.stream.loop)
		if key == "battle_night_cave":
			assert(audio._music_player.stream is AudioStreamMP3)
		else:
			assert(audio._music_player.stream is AudioStreamOggVorbis)
		assert(is_zero_approx(audio._music_player.stream.loop_offset))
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
	assert(absf(audio._music_player.stream.get_length() - 1085.5) < 0.1)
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
		var stream := audio._music_player.stream
		assert(stream.loop)
		var expected_seconds := 104.72 if region == 1 else 307.2
		assert(absf(audio._music_player.stream.get_length() - expected_seconds) < 1.0)
	var rotation: Array[String] = []
	var lengths := {"battle_night_cave": 110.21, "battle_decisions": 84.0, "battle_drums_of_the_deep": 163.137}
	for battle in 6:
		if battle == 2:
			audio.battle_music(true)
			assert(audio._track == "battle_magistar")
			assert(absf(audio._music_player.stream.get_length() - 157.975) < 0.05)
			audio._music_player.seek(40.0)
			audio.music("sanctuary")
			audio.battle_music(true)
			assert(audio._music_player.get_playback_position() < 0.2)
			audio._music_player.seek(60.0)
			audio.music("sanctuary")
			audio._crossfade.custom_step(2.1)
			assert(not audio._positions.has(GameAudio.BOSS_TRACK))
			audio.battle_music(true)
			assert(audio._music_player.get_playback_position() < 0.2)
		audio.battle_music()
		assert(audio._track in lengths)
		assert(absf(audio._music_player.stream.get_length() - lengths[audio._track]) < 0.05)
		if battle < 3:
			assert(audio._track not in rotation)
			rotation.append(audio._track)
		else:
			assert(audio._track == rotation[battle - 3])
		audio.music("region_1")
		assert(audio._track == "region_1" and audio._music_player.playing)
	audio.music()
	assert(audio._layers.is_empty() and audio._crossfade == null)
	audio.set_volume(0)
	assert(is_zero_approx(audio._effects_player.volume_linear))
	audio.set_volume(80)
	assert(is_equal_approx(audio._effects_player.volume_linear, 1.0))
	await create_timer(1.7).timeout
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	audio._effects_player.stop()
	audio._effects = null
	host.free()
	await create_timer(0.2).timeout
	print("PASS: 13 looping tracks, three regular tracks, boss restart, sanctuary transitions, 51 samples including the CLEAR stop cue, title chime, wind, landing and magic beam, menu navigation, shared turn cue and card placement, increasing statue chips, capped hit gain, gate unlock, pickup, drop, shared portal landing, portal charge cancellation and independent volume")
	quit()


func _check_web_resume(host: Node) -> void:
	# Exercise the web loop policy with the headless stream mixer.
	var layer := GameAudio.MusicLayer.new()
	host.add_child(layer)
	var original: AudioStreamOggVorbis = load("res://assets/audio/region_5.ogg")
	layer.stream = original
	var length := original.get_length()
	layer.resume_loop(2.0 * length - 0.5, true)
	assert(original.loop and not layer.stream.loop)
	assert(absf(layer.get_playback_position() - (length - 0.5)) < 0.1)
	await create_timer(0.9).timeout
	assert(layer.playing and layer.get_playback_position() < 1.0)
	layer.stop()
	layer.queue_free()


func _check_crossfade(audio: GameAudio) -> void:
	audio.music("title")
	var title := audio._music_player
	var initial := title.volume_linear
	audio.music("region_1")
	var region := audio._music_player
	assert(title.playing and region.playing and is_zero_approx(region.volume_linear))
	assert(is_equal_approx(title.volume_linear, initial))
	audio._crossfade.custom_step(0.75)
	assert(is_equal_approx(title.volume_linear / initial, sqrt(0.5)))
	assert(is_equal_approx(region.volume_linear, sqrt(0.5)))
	audio.set_music_volume(0)
	assert(is_zero_approx(title.volume_linear) and is_zero_approx(region.volume_linear))
	audio.set_music_volume(70)
	audio.music("title")
	assert(audio._music_player == title and is_equal_approx(title.volume_linear / initial, sqrt(0.5)))
	audio.music("battle_decisions")
	assert(is_equal_approx(region.volume_linear, sqrt(0.5)))
	audio._crossfade.custom_step(0.51)
	assert(not region.playing and not title.playing and audio._layers.size() == 1)
	var battle := audio._music_player
	audio.music("region_1")
	audio._crossfade.custom_step(1.0)
	assert(battle.playing and is_equal_approx(audio._music_player.volume_linear, sqrt(0.5)))
	audio._crossfade.custom_step(1.01)
	assert(not battle.playing and is_equal_approx(audio._music_player.volume_linear, 1.0))


func _chip_peak(audio: GameAudio, capture: AudioEffectCapture, hits: int) -> float:
	capture.clear_buffer()
	audio.play_statue_chip(hits)
	await create_timer(0.3).timeout
	var peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, absf(sample.x))
	return peak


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
