extends RefCounted

const CardUse = preload("res://scripts/card_use.gd")
const MapRules = preload("res://scripts/map_rules.gd")
# Per-track gain in dB compensates for the different source masters.
const MUSIC := {
	"title": ["title.ogg", -2.0],
	"battle_night_cave": ["battle_night_cave.mp3", -9.0],
	"battle_decisions": ["battle_decisions.ogg", -11.0],
	"battle_drums_of_the_deep": ["battle_drums_of_the_deep.ogg", -7.0],
	"battle_magistar": ["battle_magistar.ogg", -15.9],
	"sanctuary": ["sanctuary.ogg", -14.0],
	"region_1": ["region_1.ogg", 0.0],
	"region_2": ["region_2.ogg", -15.0],
	"region_3": ["region_3.ogg", 4.0],
	"region_4": ["region_4.ogg", -13.0],
	"region_5": ["region_5.ogg", -18.0],
	"region_6": ["region_6.ogg", -13.0],
	"region_7": ["region_7.ogg", -15.0],
}
const BATTLE_TRACKS := ["battle_night_cave", "battle_decisions", "battle_drums_of_the_deep"]
const BOSS_TRACK := "battle_magistar"
const CROSSFADE_SECONDS := 1.5
const BATTLE_IN_SECONDS := 0.5
const BATTLE_OUT_SECONDS := 2.0
const ENCOUNTER_GAP_SECONDS := 0.170

class MusicLayer extends AudioStreamPlayer:
	var power := 0.0
	var gain := 1.0

	func resume_loop(position: float, web_sample: bool) -> void:
		# Godot 4.7 Web Audio repeats the resume offset on every loop and
		# reports cumulative time. Only the first pass should use the offset.
		if web_sample:
			stream = stream.duplicate()
			stream.loop = false
			finished.connect(play)
		play(fposmod(position, stream.get_length()))

var music_volume := 70
var _host: Node
var _layers: Dictionary[String, MusicLayer] = {}
var _music_player: AudioStreamPlayer:
	get:
		return _layers.get(_track)
var _crossfade: Tween
var _screen_gain := 1.0
var _track := ""
var _positions := {}
var _battle_index := -1

const HARMFUL_SKILLS := ["sand_toss", "dice_catastrophe", "odin_spear", "play_script"]
const CARD_SEMITONES := {"card_skill": -0.8, "card_harm": -2.3}
const SAMPLE_ALIASES := {
	"card_skill": "card_buff", "card_harm": "card_skill", "insert": "place", "remove": "place", "pile_deal": "place",
	"portal": "leap", "turn_enemy": "turn_player",
	"volume_commit": "title_move",
}
const ATTACK_SOUNDS := {"slash": "card_attack", "impact": "card_impact", "magic": "card_magic"}
const EFFECT_GAIN_DB := {
	"volume_commit": -2.0,
	"title_land": -5.5,
	"card_defense": -8.0, "card_skill": -5.0, "card_harm": -6.5,
	"player_hit": -5.0, "enemy_hit": -10.0, "pile_deal": -11.0,
}
const ATTACK_PITCHES := [1.0, 0.95, 1.03, 0.98]
const STATUE_CHIP_PITCHES := [1.09, 1.05, 1.07, 0.99, 0.96, 1.01]

var effects_volume := 80
var _encounter_id := -1
var _encounter_deadline_ms := 0
var _effects_player: AudioStreamPlayer
var _effects: AudioStreamPlaybackPolyphonic
var _sounds := {}
var _attack_index := 0
var _recent_hits: Array[int] = []
var _footstep_index := 0
var _portal_charge_id := -1
var _portal_cancel_id := -1


func setup(host: Node) -> void:
	# Screen rebuilds only remove the host's regular children.
	_host = host
	_effects_player = AudioStreamPlayer.new()
	_effects_player.stream = AudioStreamPolyphonic.new()
	_effects_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	host.add_child(_effects_player, false, Node.INTERNAL_MODE_BACK)
	_effects_player.play()
	_effects = _effects_player.get_stream_playback() as AudioStreamPlaybackPolyphonic
	set_volume(effects_volume)


func set_volume(percent: int) -> void:
	effects_volume = clampi(percent, 0, 100)
	if is_instance_valid(_effects_player):
		_effects_player.volume_linear = pow(effects_volume / 80.0, 2)


func set_music_volume(percent: int) -> void:
	music_volume = clampi(percent, 0, 100)
	_update_music_volume()


func _update_music_volume() -> void:
	var volume := _screen_gain * pow(music_volume / 70.0, 2)
	for layer: MusicLayer in _layers.values():
		layer.volume_linear = volume * layer.gain * sqrt(layer.power)


func battle_music(is_boss := false) -> void:
	if is_boss:
		# The boss loop starts at 0:24 of the original, including on a quick retry.
		if _layers.has(BOSS_TRACK):
			_layers[BOSS_TRACK].play()
		music(BOSS_TRACK)
		return
	if _battle_index < 0:
		_battle_index = RandomNumberGenerator.new().randi_range(0, BATTLE_TRACKS.size() - 1)
	else:
		_battle_index = (_battle_index + 1) % BATTLE_TRACKS.size()
	music(BATTLE_TRACKS[_battle_index])


func fade_music(tween: Tween, fade_in: bool, duration: float) -> void:
	if fade_in:
		_set_screen_gain(0.0)
	tween.parallel().tween_method(_set_screen_gain, _screen_gain, 1.0 if fade_in else 0.0, duration)


func _set_screen_gain(value: float) -> void:
	_screen_gain = value
	_update_music_volume()


func map_music(state: Dictionary) -> void:
	var pos: Vector2i = state.get("position", MapRules.START)
	var region := MapRules.region_index_at(pos)
	if state.get("in_time_room", false):
		region = state.get("time_room_entry_region", region)
	elif MapRules.is_gateway_tile(state.get("map", {}), pos):
		music("sanctuary")
		return
	music("region_%d" % region)


func music(key: String = "") -> void:
	var next := key if MUSIC.has(key) else ""
	if _encounter_id >= 0:
		# A reload or a return to the map can interrupt the encounter.
		_effects.stop_stream(_encounter_id)
		_encounter_id = -1
	if not is_instance_valid(_host) or next == _track:
		return
	if _crossfade:
		_crossfade.kill()
		_crossfade = null
	var previous := _track
	_track = next
	if not next.is_empty() and not _layers.has(next):
		# Web Audio keeps exploration music independent of map redraws. The 18-minute
		# sanctuary would need over 400 MB per decoded stereo buffer at 48 kHz.
		var web_sample := OS.has_feature("web") and next != "sanctuary"
		var layer := MusicLayer.new()
		_host.add_child(layer, false, Node.INTERNAL_MODE_BACK)
		_layers[next] = layer
		layer.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE if web_sample else AudioServer.PLAYBACK_TYPE_STREAM
		layer.stream = load("res://assets/audio/" + MUSIC[next][0])
		layer.gain = db_to_linear(MUSIC[next][1])
		layer.volume_linear = 0.0
		layer.resume_loop(_positions.get(next, 0.0), web_sample)
	if previous.is_empty() or next.is_empty() or is_zero_approx(_screen_gain):
		_finish_crossfade()
		return

	var duration := CROSSFADE_SECONDS
	if next.begins_with("battle_"):
		duration = BATTLE_IN_SECONDS
	elif previous.begins_with("battle_"):
		duration = BATTLE_OUT_SECONDS
	# Start from the live mix, including a track we may be returning to mid-fade.
	var start := {}
	for id in _layers:
		start[id] = _layers[id].power
	_crossfade = _host.create_tween().set_ignore_time_scale(true)
	_crossfade.tween_method(_mix_music.bind(start), 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_crossfade.tween_callback(_finish_crossfade)


func _mix_music(weight: float, start: Dictionary) -> void:
	# Sine easing interpolates power, giving cosine/sine gains after sqrt.
	for key in _layers:
		_layers[key].power = lerpf(start[key], 1.0 if key == _track else 0.0, weight)
	_update_music_volume()


func _finish_crossfade() -> void:
	_crossfade = null
	for key in _layers.keys():
		var layer := _layers[key]
		if key == _track:
			layer.power = 1.0
			continue
		if key != BOSS_TRACK:
			_positions[key] = layer.get_playback_position()
		layer.stop()
		layer.queue_free()
		_layers.erase(key)
	_update_music_volume()


static func uses_attack_sound(card: Dictionary) -> bool:
	var kind: String = card.get("effect", "")
	return CardUse.is_attack(card) or kind in ["armor_burst", "solar_fragment"] or kind in CardUse.EXECUTION_EFFECTS


func play_card(card: Dictionary) -> void:
	# Hybrid cards play one cue, with attack and defense taking priority.
	if uses_attack_sound(card):
		play_attack(CardUse.attack_family(card), 0)
	elif CardUse.grants_base_block(card):
		effect("card_defense")
	elif card.get("effect", "") in HARMFUL_SKILLS:
		effect("card_harm")
	else:
		effect("card_skill")


static func attack_gain_db(damage: int) -> float:
	# Actual HP lost per hit. 0 -> -11 dB, 6 -> -6 dB, 42 and up -> -4 dB.
	return minf(-4.0, -3.5 - 22.5 / (maxi(0, damage) + 3.0))


func play_attack(family: String, damage: int) -> void:
	var now := Time.get_ticks_msec()
	while not _recent_hits.is_empty() and now - _recent_hits[0] >= 110:
		_recent_hits.pop_front()
	_recent_hits.append(now)
	# Attenuate overlapping transients from accelerated and very long combos.
	var gain_db := attack_gain_db(damage) - linear_to_db(sqrt(float(_recent_hits.size())))
	var pitch: float = ATTACK_PITCHES[_attack_index]
	_attack_index = (_attack_index + 1) % ATTACK_PITCHES.size()
	_play_effect(ATTACK_SOUNDS.get(family, "card_attack"), gain_db, pitch)


func play_footstep() -> void:
	effect("footstep_%d" % (_footstep_index + 1))
	_footstep_index = (_footstep_index + 1) % 4


func play_statue_chip(hits: int) -> void:
	var progress := inverse_lerp(1.0, MapRules.HEART_STATUE_HITS - 1.0, hits)
	var pitch: float = STATUE_CHIP_PITCHES[(hits - 1) % STATUE_CHIP_PITCHES.size()]
	_play_effect("statue_chip", lerpf(-20.0, -15.0, progress), pitch)


func effect(sound: String) -> void:
	var id := _play_effect(sound)
	if sound == "encounter":
		_encounter_id = id
		if id >= 0:
			# A suspended audio device must not trap the player on the encounter screen.
			_encounter_deadline_ms = Time.get_ticks_msec() + ceili(_sounds.encounter.get_length() * 1000) + 250


func encounter_playing() -> bool:
	return _encounter_id >= 0 and Time.get_ticks_msec() < _encounter_deadline_ms and _effects.is_stream_playing(_encounter_id)


func play_pile_stop(skip_seconds: float) -> void:
	_play_effect("pile_stop", -7.0, 1.0, skip_seconds)


func _play_effect(sound: String, default_gain_db := -7.0, pitch := 1.0, start_sec := 0.0) -> int:
	if _effects == null:
		return -1
	var sample_key: String = SAMPLE_ALIASES.get(sound, sound)
	if not _sounds.has(sample_key):
		_sounds[sample_key] = load("res://assets/audio/%s.ogg" % sample_key)
	var gain_db: float = EFFECT_GAIN_DB.get(sound, default_gain_db)
	if sound in CARD_SEMITONES:
		pitch = pow(2.0, CARD_SEMITONES[sound] / 12.0)
	# Skip the quiet swell near a zero crossing, keeping the full intro for card_harm.
	if sound == "card_skill":
		start_sec = 0.10429
	return _effects.play_stream(_sounds[sample_key], start_sec, gain_db, pitch)


func start_portal_charge() -> void:
	stop_portal_charge()
	if _portal_cancel_id >= 0:
		_effects.stop_stream(_portal_cancel_id)
		_portal_cancel_id = -1
	_portal_charge_id = _play_effect("portal_charge")


func stop_portal_charge(play_release := false) -> void:
	if _portal_charge_id >= 0:
		_effects.stop_stream(_portal_charge_id)
		_portal_charge_id = -1
		if play_release:
			_portal_cancel_id = _play_effect("portal_cancel")
