extends SceneTree

const Rules = preload("res://scripts/map_rules.gd")
const Title = preload("res://scripts/location_title.gd")

class AudioLog extends "res://scripts/game_audio.gd":
	var played: Array[String] = []
	var battle_started_at := -1

	func battle_music(is_boss := false) -> void:
		battle_started_at = Time.get_ticks_msec()
		super.battle_music(is_boss)

	func effect(sound: String) -> void:
		played.append(sound)
		super.effect(sound)


class Game extends "res://scripts/main.gd":
	func _start_background_map_generation(_seed: int, _start: int) -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var names := ["낙하지점", "형벌소", "마른 바다", "결정림", "군락", "신들의 무덤", "하늘"]
	for region in range(1, Rules.REGION_COUNT):
		var pos := Vector2i(Rules.START.x, region * Rules.REGION_STRIDE)
		var caption := Title.new({"position": pos, "map": {}})
		assert(caption.heading == "%d지역" % region and caption.place == names[region - 1])
		caption.free()

	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280, 820)
	var game := Game.new()
	var audio := AudioLog.new()
	game.game_audio = audio
	game.size = Vector2(root.size)
	game.run_save_path = "user://location-title-%d.save" % OS.get_process_id()
	root.add_child(game)
	await game._start_run()
	assert(game.get_node("LocationTitle").place == "낙하지점")
	assert(not audio.played.has("region_gong"))
	var start: Vector2i = game.run_state.position
	game.run_state.position = game.run_state.map.enemy_positions[0]
	var started := Time.get_ticks_msec()
	game._start_battle(game.run_state.position)
	assert(audio._track.is_empty() and audio._layers.is_empty())
	assert(audio.played.count("encounter") == 1)
	assert(not game.has_node("LocationTitle"))
	var deadline := Time.get_ticks_msec() + 6000
	var cue_ended := -1
	while game.screen_name == "encounter" and Time.get_ticks_msec() < deadline:
		assert(audio._track.is_empty())
		if cue_ended < 0 and not audio.encounter_playing():
			cue_ended = Time.get_ticks_msec()
		await process_frame
	assert(game.screen_name == "battle")
	assert(audio._track in audio.BATTLE_TRACKS)
	assert(cue_ended - started >= 320 and cue_ended - started < 750)
	var gap := audio.battle_started_at - cue_ended
	print("Encounter gap: %d ms" % gap)
	assert(gap >= 135 and gap < 320)
	game._debug_kill_all_enemies()
	await create_timer(0.75).timeout
	assert(game.screen_name == "map" and not game.has_node("LocationTitle"))
	assert(not audio.played.has("region_gong"))
	game.run_state.position = start
	var state := game.run_state
	state.map.room_types[state.position] = "timeRoomGate"
	game._use_current_map_tile()
	_check_special(game, "???")
	game._show_title()
	await game._load_saved_run()
	_check_special(game, "???")
	for frame in 3:
		await process_frame
	Input.emulate_mouse_from_touch = true
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = game.active_map_view.gate_anchor_global_rect(Rules.time_room_tile_at(0)).get_center()
	Input.parse_input_event(touch)
	Input.flush_buffered_events()
	assert(game._portal_hold_started_ms >= 0, "Touch at %s in map %s, hovered %s" % [
		touch.position, game.active_map_view.get_global_rect(), root.gui_get_hovered_control()])
	await create_timer(0.3).timeout
	assert(game.run_state.in_time_room and game.active_map_view._portal_progress > 0.0)
	assert(game.game_audio._portal_charge_id >= 0)
	await create_timer(0.85).timeout
	touch.pressed = false
	Input.parse_input_event(touch)
	Input.flush_buffered_events()
	assert(not game.run_state.in_time_room)
	assert(game.game_audio._portal_charge_id == -1)
	assert(not audio._sounds.has("portal_cancel"))
	assert(not game.has_node("LocationTitle"))

	state = game.run_state
	state.position = Rules.region_exit_portal(state.map.region_exit_rooms[1])
	state.map.region_exit_progress[1] = Rules.REGION_EXIT_WINS_PER_OPEN
	game._use_current_map_tile(KEY_E)
	var release := InputEventKey.new()
	release.keycode = KEY_E
	game._input(release)
	assert(game._portal_hold_started_ms == -1 and audio._portal_cancel_id >= 0)
	game._use_current_map_tile(KEY_E)
	assert(audio._portal_cancel_id == -1)
	game._tick_portal_hold(game._portal_hold_started_ms + 1000)
	assert(audio._portal_cancel_id == -1)
	_check_special(game, "관문")
	game._show_title()
	await game._load_saved_run()
	_check_special(game, "관문")
	assert(not audio.played.has("region_gong"))
	audio.played.clear()
	state = game.run_state
	state.position = state.map.safe_portals[1]
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.pressed = true
	game._unhandled_key_input(key)
	assert(game.screen_name == "map" and state.position == state.map.safe_portals[1])
	game._tick_portal_hold(game._portal_hold_started_ms + 1000)
	while game.screen_name == "runLoading":
		await process_frame
	var title := game.get_node("LocationTitle") as Title
	assert(title.heading == "2지역" and title.place == "형벌소")
	assert(not audio.played.has("region_gong") and not audio.played.has("portal"))
	assert(title.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	game._show_map()
	assert(game.get_node("LocationTitle") == title)
	await create_timer(0.7).timeout
	assert(title.modulate.a > 0.0 and title.modulate.a < 1.0)
	await create_timer(0.7).timeout
	assert(is_equal_approx(title.modulate.a, 1.0))
	await create_timer(3.1).timeout
	assert(not game.has_node("LocationTitle"))
	game._refresh_map_after_turn()
	assert(not game.has_node("LocationTitle"))
	# Replaying a transition into an already announced region stays silent.
	state.position = state.map.safe_portals[1]
	game._use_current_map_tile(KEY_E)
	game._tick_portal_hold(game._portal_hold_started_ms + 1000)
	assert(game.screen_name == "map" and not game.has_node("LocationTitle"))
	assert(not audio.played.has("region_gong"))
	await Rules.generate_region(state.map, 3, state.map_seed)
	state.position = state.map.safe_portals[2]
	game._use_current_map_tile(KEY_E)
	game._tick_portal_hold(game._portal_hold_started_ms + 1000)
	assert(game.get_node("LocationTitle").place == "마른 바다")
	assert(not audio.played.has("region_gong"))
	game._clear_run_save()
	game.queue_free()
	await create_timer(0.25).timeout
	print("PASS: location titles, special rooms, resume, portal, redraw and fade")
	quit()


func _check_special(game: Game, place: String) -> void:
	var title := game.get_node("LocationTitle") as Title
	assert(title.heading.is_empty() and title.place == place)
