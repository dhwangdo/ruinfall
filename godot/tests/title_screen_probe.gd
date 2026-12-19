extends SceneTree

const Save = preload("res://scripts/run_save.gd")
const Title = preload("res://scripts/title_screen.gd")

class Game extends "res://scripts/main.gd":
	func _load_settings() -> void:
		pass


func _initialize() -> void:
	run.call_deferred()


func _launch(path: String) -> Game:
	var game := Game.new()
	game.run_save_path = path
	game.size = Vector2(1280, 820)
	root.add_child(game)
	return game


func _menu(game: Game) -> Dictionary:
	var title := game.get_node("TitleScreen")
	var items := {}
	for item in title.menu.get_children():
		if item is Button:
			items[item.text] = item
	return items


func _wait_for_map(game: Game) -> void:
	assert(game.title_transition_active)
	assert(game.game_audio._sounds.has("title_enter"))
	assert(not game.game_audio._sounds.has("title_fall"))
	assert(not game.game_audio._sounds.has("title_land"))
	assert(is_equal_approx(Title.DESCENT_SECONDS - Title.FALL_CUE_SECONDS, 1.50))
	var title := game.get_node("TitleScreen")
	var cue_times: Array[float] = []
	title.fall_started.connect(func(): cue_times.append(title._flight_time))
	var landing_offsets: Array[Vector2] = []
	game.title_landed.connect(func():
		landing_offsets.append(game.active_map_view.position)
		landing_offsets.append(game.active_map_view._player_landing_offset)
	, CONNECT_ONE_SHOT)
	game._leave_title(func(): assert(false, "Duplicate title action"))
	var saw_stars := false
	var checked_input := false
	var previous_speed := 0.0
	var deadline := Time.get_ticks_msec() + 8000
	while game.title_transition_active and Time.get_ticks_msec() < deadline:
		await process_frame
		if not game.title_transition_active:
			break
		if title._descent > Title.FIRST_STAR_DEPTH:
			saw_stars = true
			var speed: float = title._descent / title._flight_time
			assert(speed >= previous_speed)
			previous_speed = speed
		if game.screen_name != "map":
			continue
		assert(not is_instance_valid(game.active_map_top_hud))
		assert(not game.has_node("LocationTitle"))
		assert(not game.has_node("MapDeckSelectorHost"))
		assert(not game.game_audio._sounds.has("title_land"))
		assert(not game.active_map_view.is_visible_in_tree())
		assert(game.active_map_view.tile_size == game.map_zoom)
		if not checked_input:
			var key := InputEventKey.new()
			key.keycode = KEY_R
			key.pressed = true
			root.push_input(key)
			assert(game.run_reset_hold.held_sources().is_empty())
			checked_input = true
	assert(saw_stars and checked_input and not game.title_transition_active)
	assert(game.active_map_view.is_visible_in_tree())
	assert(game.active_map_view.tile_size == game.map_zoom)
	assert(cue_times.size() == 1 and cue_times[0] >= 1.34 and cue_times[0] < 1.38)
	assert(game.game_audio._sounds.has("title_fall"))
	assert(game.game_audio._sounds.has("title_land"))
	var shake := Game.MotionSettings.screen_shake and DisplayServer.accessibility_should_reduce_animation() != 1
	assert(landing_offsets == ([Vector2(0, 16), Vector2(0, 7)] if shake else [Vector2.ZERO, Vector2.ZERO]))
	await create_timer(0.42).timeout
	assert(game.active_map_view._player_landing_offset == Vector2.ZERO)
	assert(game.active_map_view.position == Vector2.ZERO)
	assert(game.active_map_view.get_parent().position.y == 0)
	assert(game.active_map_view.camera_center == Vector2(game.run_state.position) + Vector2(0.5, 0.5))
	assert(game.active_map_top_hud.visible)
	assert(game.game_audio._music_player.volume_linear > 0)
	var caption := game.get_node("LocationTitle") as Control
	await create_timer(0.28).timeout
	assert(caption.modulate.a == 0.0)
	await create_timer(0.24).timeout
	assert(caption.modulate.a > 0.0 and caption.modulate.a < 1.0)


func _tap(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event)


func run() -> void:
	var path := "user://title-probe-%d.save" % OS.get_process_id()
	Save.clear_run_save(path)
	var game := _launch(path)
	await process_frame
	assert(game.screen_name == "title" and game.run_state.is_empty())
	assert(game.game_audio._music_player.playing and game.game_audio._track == "title")
	assert(absf(game.game_audio._music_player.stream.get_length() - 134.4) < 0.2)
	assert(game.game_audio._sounds.is_empty())
	assert(not FileAccess.file_exists(path))
	var items := _menu(game)
	assert(items.keys() == ["탐험 시작", "설정"])
	assert(items["탐험 시작"].has_focus())
	_tap(KEY_DOWN)
	assert(items["설정"].has_focus() and game.game_audio._sounds.has("title_move"))
	assert(not game.game_audio._sounds.has("place"))
	_tap(KEY_ENTER)
	assert(is_instance_valid(game.map_settings_overlay))
	_tap(KEY_UP)
	assert(not items["탐험 시작"].has_focus())
	_tap(KEY_ESCAPE)
	await process_frame
	assert(items["설정"].has_focus())
	_tap(KEY_RIGHT)
	_tap(KEY_ENTER)
	await _wait_for_map(game)
	assert(game.screen_name == "map" and FileAccess.file_exists(path))
	assert(game.game_audio._music_player.playing and game.game_audio._track == "region_1")
	assert(game.game_audio._sounds.size() == 4 and not game.game_audio._sounds.has("region_gong"))
	assert(game.get_node("LocationTitle").place == "낙하지점")
	await _check_mirror(game)
	assert(game.run_state.get("steps_taken", 0) == 0)
	game.run_state.steps_taken = 217
	game.run_state.cards_played = 19
	game.run_state.damage_dealt = 100
	var edge: Vector2i = game.run_state.position + Vector2i.DOWN * 9
	var beyond := edge + Vector2i.DOWN
	game.run_state.map.seen[edge] = true
	game.run_state.map.seen[beyond] = true
	assert(game._save_run())
	var avatar: String = game.run_state.player_avatar
	var seed_value: int = game.run_state.map_seed
	game.queue_free()
	await process_frame
	game = _launch(path)
	items = _menu(game)
	assert(game.screen_name == "title" and items.keys() == ["이어하기", "새 탐험", "설정"])
	assert(game.game_audio._music_player.playing and game.game_audio._track == "title")
	assert(game.game_audio._sounds.is_empty())
	_tap(KEY_DOWN)
	assert(items["새 탐험"].has_focus())
	var clock := game.run_reset_hold._clock
	var time := [0.0]
	game.run_reset_hold._clock = func(): return time[0]
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	root.push_input(enter)
	time[0] = 250.0
	assert(is_equal_approx(game.run_reset_hold.progress(), 0.5))
	time[0] = 499.0
	assert(not game.run_reset_hold.tick())
	time[0] = 500.0
	assert(game.run_reset_hold.tick())
	enter.pressed = false
	root.push_input(enter)
	game.run_reset_hold.start("shortcut")
	time[0] = 1000.0
	assert(is_equal_approx(game.run_reset_hold.progress(), 0.5))
	game.run_reset_hold.cancel()
	game.run_reset_hold._clock = clock
	_tap(KEY_ENTER)
	assert(game.run_reset_hold.held_sources().is_empty())
	assert(game.run_state.is_empty() and Save.read_saved_run(path).state.map_seed == seed_value)
	_tap(KEY_LEFT)
	_tap(KEY_ENTER)
	assert(game.title_transition_active and game._descending_title != null)
	assert(game.game_audio._sounds.has("title_enter"))
	assert(not game.game_audio._sounds.has("title_fall"))
	var view := game.active_map_view
	var title := game._descending_title
	var viewport := view.get_parent() as Control
	assert(viewport.clip_contents)
	var shadow := viewport.get_node("ResumeShadow") as TextureRect
	assert(shadow.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	assert(shadow.modulate.a == 1.0)
	var previous_y: float = viewport.position.y
	assert(previous_y == title.size.y)
	assert(title.menu.is_visible_in_tree())
	var saw_stars := false
	var saw_map := false
	while game.title_transition_active:
		assert(view.is_visible_in_tree())
		assert(view._displayed_tiles().has(edge) and not view._displayed_tiles().has(beyond))
		assert(not game.run_state.map.visible_now.has(edge))
		assert(view.position == Vector2.ZERO and viewport.modulate.a == 1.0)
		assert(not game.has_node("LocationTitle"))
		assert(viewport.position.y <= previous_y)
		previous_y = viewport.position.y
		if title._descent > Title.FIRST_STAR_DEPTH and viewport.position.y >= title.size.y:
			saw_stars = true
		if viewport.position.y > 0 and viewport.position.y < title.size.y:
			assert(saw_stars and game.game_audio._sounds.has("title_fall"))
			if not saw_map:
				var approach: float = Title.RESUME_SECONDS - title._flight_time
				assert(approach > 1.75 and approach <= 1.8)
			if title._flight_time >= Title.RESUME_SECONDS - 0.2:
				assert(viewport.position.y <= title.size.y * 0.0015)
				assert(shadow.anchor_bottom < 0.06)
			if title._flight_time >= Title.RESUME_SECONDS - 0.1:
				assert(shadow.modulate.a < 0.01)
			if absf(title._flight_time - (Title.RESUME_SECONDS - 0.9)) < 0.02:
				assert(absf(viewport.position.y / title.size.y - 0.125) < 0.01)
				assert(shadow.modulate.a == 1.0 and shadow.size.x == viewport.size.x)
			saw_map = true
		await process_frame
	assert(saw_map and not game.game_audio._sounds.has("title_land"))
	assert(is_same(view._displayed_tiles(), game.run_state.map.seen))
	assert(view._displayed_tiles().has(beyond))
	assert(viewport.position == Vector2.ZERO)
	assert(not viewport.has_node("ResumeShadow"))
	assert(game.active_map_view.is_visible_in_tree() and game.active_map_top_hud.visible)
	assert(game.active_map_view.position == Vector2.ZERO and game.active_map_view._player_landing_offset == Vector2.ZERO)
	await create_timer(0.2).timeout
	assert(game.get_node("LocationTitle").modulate.a > 0.0)
	assert(game.screen_name == "map" and game.run_state.map_seed == seed_value)
	assert(game.run_state.player_avatar == avatar and game.active_map_view.player_avatar == avatar)
	assert(game.run_state.map.room_types[Game.MapRules.APPEARANCE_MIRROR] == "appearanceMirror")
	assert(game.get_node("LocationTitle").heading == "1지역")
	assert(not game.game_audio._sounds.has("region_gong"))
	assert(game.get_node("LocationTitle").place == "낙하지점")
	assert(not game.has_node("MapDeckSelectorHost"))
	assert(game.game_audio._music_player.playing and game.game_audio._track == "region_1")
	game.queue_free()
	await process_frame
	set_meta("resume_after_f5", true)
	game = _launch(path)
	assert(game.screen_name == "map" and not has_meta("resume_after_f5"))
	assert(not game.has_node("LocationTitle"))
	assert(game.game_audio._sounds.is_empty())
	assert(game.run_state.map_seed == seed_value)
	var last_deck: Dictionary = game.run_state.owned_decks[0].duplicate(true)
	last_deck.merge({"id": "last", "name": "잿빛 별", "editions": ["riggedDice", "openingRoll"]}, true)
	game.run_state.owned_decks.append(last_deck)
	var large: Dictionary = game.run_state.owned_decks[0]
	large.capacity = 48
	large.cards = []
	for i in 48:
		var card: Dictionary = last_deck.cards[0].duplicate(true)
		card.merge({"id": i, "name": "카드 %d" % i}, true)
		large.cards.append(card)
	game.run_state.active_deck_id = "last"
	game.run_state.map_turn = 328
	game.run_state.map.floor_deck_spawn_positions = [game.run_state.position, Vector2i(-1, -1)]
	game.run_state.map.seen[Vector2i(-1, -1)] = true
	game.run_state.defeated_enemies = [Vector2i(1, 1), Vector2i(2, 2)]
	var fight := Game.BattleRules.start_battle([], 1, {"name": "유리 기사", "hp": 20, "actions": [{"damage": 9}]})
	fight.cards_played = 2
	fight.damage_dealt = 8
	game.battle_state = fight
	game._show_battle()
	await process_frame
	game.battle_state = Game.BattleRules.end_turn(fight)
	game._show_battle()
	assert(game.title_transition_active and game.has_node("BattleBackground") and not FileAccess.file_exists(path))
	await create_timer(0.24).timeout
	var curtain := game.get_node("TitleTransition") as ColorRect
	assert(curtain.modulate.a > 0 and curtain.modulate.a < 1 and not game.has_node("DefeatScreen"))
	await create_timer(0.5).timeout
	assert(game.has_node("DefeatScreen") and not game.has_node("BattleBackground"))
	assert(curtain.modulate.a > 0 and curtain.modulate.a < 1)
	await create_timer(0.7).timeout
	assert(not game.title_transition_active and not game.has_node("TitleTransition"))
	assert(game.screen_name == "defeat" and not FileAccess.file_exists(path))
	assert(game.run_state.is_empty() and game.battle_state.is_empty() and game.game_audio._track == "")
	var defeat := game.get_node("DefeatScreen")
	var actions := defeat.get_node("Actions")
	var home := actions.get_child(0) as Button
	assert(actions.get_child_count() == 1 and home.text == "메인 화면으로" and home.is_visible_in_tree())
	assert(defeat._title.text == "탐험 실패" and defeat._avatar == Game.PlayerTileArt.texture_for(avatar))
	assert(defeat.menu.get_node("Place").text.contains("낙하지점"))
	assert(defeat.menu.get_node("Reason").text == "유리 기사의 공격으로 쓰러졌습니다.")
	var stats := defeat.menu.get_node("Stats") as VBoxContainer
	assert(stats.get_node("전투 승리/Value").text == "2회" and stats.get_node("탐험 턴/Value").text == "328턴")
	assert(stats.get_node("이동/Value").text == "217번" and stats.get_node("발견한 덱/Value").text == "1개")
	assert(stats.get_node("카드 사용/Value").text == "21번" and stats.get_node("입힌 피해/Value").text == "108")
	var active := defeat.menu.get_node("ActiveDeck") as Control
	assert(active.get_node("DeckName").text.contains("잿빛 별"))
	assert(active.get_node("Editions").get_child_count() == 2)
	assert(active.get_node("Cards").get_child_count() > 0)
	var scroll := defeat.get_node("Credits") as ScrollContainer
	assert(active.global_position.y > stats.get_global_rect().end.y)
	assert(scroll.get_v_scroll_bar().visible and scroll.scroll_vertical == 0)
	var fixed := home.get_global_rect()
	defeat._seconds = 4.0
	await create_timer(0.25).timeout
	assert(scroll.scroll_vertical > 0)
	var wheel := InputEventMouseButton.new()
	wheel.position = Vector2(400, 340)
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	root.push_input(wheel, true)
	var paused := scroll.scroll_vertical
	await create_timer(0.2).timeout
	assert(not defeat._rolling and scroll.scroll_vertical == paused and paused >= 76,
		str([defeat._rolling, scroll.scroll_vertical, paused, wheel.factor]))
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	root.push_input(wheel, true)
	assert(scroll.scroll_vertical < paused)
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	root.push_input(space)
	assert(defeat._rolling)
	var touch := InputEventScreenTouch.new()
	touch.position = Vector2(640, 540)
	touch.pressed = true
	root.push_input(touch, true)
	var drag := InputEventScreenDrag.new()
	drag.position = touch.position - Vector2(0, 130)
	root.push_input(drag, true)
	assert(not defeat._rolling and scroll.scroll_vertical >= 130)
	drag.position = touch.position
	root.push_input(drag, true)
	assert(scroll.scroll_vertical < paused)
	touch.pressed = false
	root.push_input(touch, true)
	var key := InputEventKey.new()
	key.keycode = KEY_END
	key.pressed = true
	root.push_input(key)
	await process_frame
	assert(defeat._at_end() and not defeat._rolling and home.get_global_rect() == fixed)
	assert(defeat.menu.get_node("OwnedDeck/Cards").get_child_count() == 48)
	root.push_input(space)
	assert(scroll.scroll_vertical == 0 and not FileAccess.file_exists(path))
	home.pressed.emit()
	assert(game.title_transition_active and game.has_node("DefeatScreen"))
	home.pressed.emit()
	await create_timer(0.16).timeout
	curtain = game.get_node("TitleTransition")
	assert(curtain.modulate.a > 0 and curtain.modulate.a < 1 and not game.has_node("TitleScreen"))
	await create_timer(0.38).timeout
	assert(game.has_node("TitleScreen") and not game.has_node("DefeatScreen"))
	assert(curtain.modulate.a > 0 and curtain.modulate.a < 1)
	await create_timer(0.42).timeout
	assert(not game.title_transition_active and not game.has_node("TitleTransition"))
	assert(game.screen_name == "title" and not _menu(game).has("이어하기"))
	game._start_run()
	await process_frame
	assert(game.screen_name == "map" and game.run_state.player_hp == game.run_state.max_hp)
	game.run_state.owned_decks.clear()
	game._show_defeat("사용할 덱이 없어 쓰러졌습니다.")
	assert(game.title_transition_active and is_instance_valid(game.active_map_view))
	await create_timer(1.25).timeout
	defeat = game.get_node("DefeatScreen")
	assert(defeat.get_node("Actions").get_child_count() == 1 and not defeat.menu.has_node("ActiveDeck"))
	assert(defeat.menu.get_node("Stats/카드 사용/Value").text == "0번")
	defeat.get_node("Actions").get_child(-1).pressed.emit()
	await create_timer(0.95).timeout
	assert(game.screen_name == "title" and game.game_audio._track == "title")
	assert(game.game_audio._music_player.volume_linear > 0 and not _menu(game).has("이어하기"))
	game._start_run()
	await process_frame
	game.queue_free()
	await process_frame
	game = _launch(path)
	await process_frame
	items = _menu(game)
	assert(items.has("새 탐험"))
	Game.MotionSettings.screen_shake = false
	game.run_reset_hold.start("pointer")
	await create_timer(1.05).timeout
	await _wait_for_map(game)
	Game.MotionSettings.screen_shake = true
	assert(game.get_node("LocationTitle").place == "낙하지점")
	game._abandon_run()
	assert(game.get_node("TitleTransition") is ColorRect)
	await create_timer(0.8).timeout
	assert(game.screen_name == "title" and not game.title_transition_active)
	assert(_menu(game).has("탐험 시작"))
	game.queue_free()
	await create_timer(0.4).timeout
	Save.clear_run_save(path)
	print("PASS: title, resume, F5, defeat statistics, wheel, touch and title return using an isolated save")
	quit()


func _check_mirror(game: Game) -> void:
	var state := game.run_state
	var start: Vector2i = state.position
	var mirror := start + Vector2i.RIGHT
	var view := game.active_map_view
	assert(state.map.walkable.has(mirror) and state.map.visible_now.has(mirror))
	assert(Game.MapRules.is_walkable(state.map, start + Vector2i.DOWN))
	assert(Game.MapRules.is_walkable(state.map, mirror + Vector2i.DOWN))
	assert(state.map.room_types.values().count("appearanceMirror") == 1)
	assert(not Game.MapRules.is_walkable(state.map, mirror))
	assert(Game.MapTravel.find_enemy_avoiding_route(state.map, start, mirror, []) == [start])
	var original: String = state.player_avatar
	game._on_map_tile_pressed(start + Vector2i.UP * 2)
	assert(view._arrival_tween == null)
	game._on_map_tile_pressed(start + Vector2i.UP)
	await create_timer(0.25).timeout
	assert(game.game_audio._sounds.has("wall_bump") and not game.game_audio._sounds.has("avatar_roll"))
	assert(state.player_avatar == original and view._arrival_offset == Vector2.ZERO)
	var key := InputEventKey.new()
	key.keycode = KEY_RIGHT
	key.pressed = true
	root.push_input(key)
	var first: String = state.player_avatar
	assert(first != original)
	key.echo = true
	root.push_input(key)
	assert(state.player_avatar == first)
	await create_timer(0.25).timeout
	assert(game.game_audio._sounds.has("avatar_roll") and view.player_avatar == first)
	assert(view._arrival_offset == Vector2.ZERO)
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = view._cell_rect(mirror).get_center()
		view._gui_input(click)
	assert(state.player_avatar != first and state.position == start and state.map_turn == 0)
	await create_timer(0.25).timeout
	assert(view.player_avatar == state.player_avatar and view._arrival_offset == Vector2.ZERO)
