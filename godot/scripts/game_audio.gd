extends RefCounted

const CardUse = preload("res://scripts/card_use.gd")
const MapRules = preload("res://scripts/map_rules.gd")
# Per-track gain in dB compensates for the different source masters.
const MUSIC := {
	"title": ["title.ogg", -2.0],
	"battle_night_cave": ["battle_night_cave.mp3", -9.0],
	"battle_decisions": ["battle_decisions.mp3", -11.0],
	"sanctuary": ["sanctuary.ogg", -14.0],
	"region_1": ["region_1.mp3", -15.5],
	"region_2": ["region_2.mp3", -15.0],
	"region_3": ["region_3.ogg", 4.0],
	"region_4": ["region_4.mp3", -13.0],
	"region_5": ["region_5.ogg", -18.0],
	"region_6": ["region_6.ogg", -13.0],
	"region_7": ["region_7.ogg", -15.0],
}
var music_volume := 70
var _music_player: AudioStreamPlayer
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


func setup(host: Node) -> void:
	# Screen rebuilds only remove the host's regular children.
	_music_player = AudioStreamPlayer.new()
	host.add_child(_music_player, false, Node.INTERNAL_MODE_BACK)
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
	if is_instance_valid(_music_player) and MUSIC.has(_track):
		_music_player.volume_linear = db_to_linear(MUSIC[_track][1]) * pow(music_volume / 70.0, 2)


func battle_music() -> void:
	if _last_battle_track.is_empty():
		_last_battle_track = "battle_night_cave" if RandomNumberGenerator.new().randi_range(0, 1) == 0 else "battle_decisions"
	else:
		_last_battle_track = "battle_decisions" if _last_battle_track == "battle_night_cave" else "battle_night_cave"
	music(_last_battle_track)


func fade_music(tween: Tween, fade_in: bool, duration: float) -> void:
	if not is_instance_valid(_music_player):
		return
	var level := _music_player.volume_linear
	if fade_in:
		_music_player.volume_linear = 0.0
	tween.parallel().tween_property(_music_player, "volume_linear", level if fade_in else 0.0, duration)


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
	if not is_instance_valid(_music_player) or next == _track:
		return
	if _music_player.playing:
		_positions[_track] = _music_player.get_playback_position()
	_music_player.stop()
	_music_player.stream = null
	_track = next
	if not _track.is_empty():
		# Web Audio keeps exploration music independent of map redraws. The 18-minute
		# sanctuary would need over 400 MB per decoded stereo buffer at 48 kHz.
		var web_sample := OS.has_feature("web") and _track != "sanctuary"
		_music_player.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE if web_sample else AudioServer.PLAYBACK_TYPE_STREAM
		_music_player.stream = load("res://assets/audio/" + MUSIC[_track][0])
		set_music_volume(music_volume)
		_music_player.play(_positions.get(_track, 0.0))


func play_card(card: Dictionary) -> void:
	effect(CARD_SOUNDS[CardUse.role(card)])


func effect(sound: String) -> void:
	if _effects == null:
		return
	if not _sounds.has(sound):
		_sounds[sound] = load("res://assets/audio/%s.ogg" % sound)
	_effects.play_stream(_sounds[sound], 0.0, -7.0)
