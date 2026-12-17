extends RefCounted

const CardUse = preload("res://scripts/card_use.gd")
const MapRules = preload("res://scripts/map_rules.gd")
# Per-track gain in dB compensates for the different source masters.
const MUSIC := {
	"title": ["title.ogg", -2.0],
	"battle_night_cave": ["battle_night_cave.mp3", -9.0],
	"battle_decisions": ["battle_decisions.mp3", -11.0],
	"sanctuary": ["sanctuary.ogg", -14.0],
	"region_1": ["region_1.ogg", 0.0],
	"region_2": ["region_2.mp3", -15.0],
	"region_3": ["region_3.ogg", 4.0],
	"region_4": ["region_4.mp3", -13.0],
	"region_5": ["region_5.ogg", -18.0],
	"region_6": ["region_6.ogg", -13.0],
	"region_7": ["region_7.ogg", -15.0],
}
const CROSSFADE_SECONDS := 1.5
const BATTLE_IN_SECONDS := 0.5
const BATTLE_OUT_SECONDS := 2.0

class MusicLayer extends AudioStreamPlayer:
	var power := 0.0
	var gain := 1.0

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
var _last_battle_track := ""

const CARD_SOUNDS := {
	CardUse.Role.ATTACK: "card_attack", CardUse.Role.DEFENSE: "card_defense",
	CardUse.Role.SKILL: "card_skill", CardUse.Role.RULE: "card_rule",
}

var effects_volume := 80
var _effects_player: AudioStreamPlayer
var _effects: AudioStreamPlaybackPolyphonic
var _sounds := {}
var _footstep_index := 0
var _portal_charge_id := -1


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


func battle_music() -> void:
	if _last_battle_track.is_empty():
		_last_battle_track = "battle_night_cave" if RandomNumberGenerator.new().randi_range(0, 1) == 0 else "battle_decisions"
	else:
		_last_battle_track = "battle_decisions" if _last_battle_track == "battle_night_cave" else "battle_night_cave"
	music(_last_battle_track)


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
		layer.play(_positions.get(next, 0.0))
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
		_positions[key] = layer.get_playback_position()
		layer.stop()
		layer.queue_free()
		_layers.erase(key)
	_update_music_volume()


func play_card(card: Dictionary) -> void:
	effect(CARD_SOUNDS[CardUse.role(card)])


func play_footstep() -> void:
	effect("footstep_%d" % (_footstep_index + 1))
	_footstep_index = (_footstep_index + 1) % 4


func effect(sound: String) -> void:
	_play_effect(sound)


func _play_effect(sound: String) -> int:
	if _effects == null:
		return -1
	if not _sounds.has(sound):
		_sounds[sound] = load("res://assets/audio/%s.ogg" % sound)
	return _effects.play_stream(_sounds[sound], 0.0, -7.0)


func start_portal_charge() -> void:
	stop_portal_charge()
	_portal_charge_id = _play_effect("portal_charge")


func stop_portal_charge() -> void:
	if _portal_charge_id >= 0:
		_effects.stop_stream(_portal_charge_id)
		_portal_charge_id = -1
