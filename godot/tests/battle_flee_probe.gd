extends SceneTree

const MapRules = preload("res://scripts/map_rules.gd")
const RunSave = preload("res://scripts/run_save.gd")
const Shortcuts = preload("res://scripts/run_shortcuts.gd")
const MAP_SEED := 93210
const APPROACH := Vector2i(8, MapRules.REGION_STRIDE + 6)
const ENCOUNTER := APPROACH + Vector2i.RIGHT
const OTHER_ENEMY := ENCOUNTER + Vector2i.RIGHT * 2

var save_path := "user://battle-flee-probe-%d.save" % OS.get_process_id()
var hold_clock_ms := 0.0


class AudioLog extends "res://scripts/game_audio.gd":
	var encounters := 0
	func effect(sound: String) -> void:
		if sound == "encounter":
			encounters += 1


class Game extends "res://scripts/main.gd":
	var reload_requests := 0

	func _ready() -> void:
		_install_theme()
		battle_deck_check_enabled = false

	func _start_background_map_generation(_map_seed: int, _start_region: int) -> void:
		pass

	func _reload_last_save() -> void:
		reload_requests += 1
		_load_saved_run.call_deferred()


func _initialize() -> void:
	_run.call_deferred()


func _new_game() -> Game:
	var game := Game.new()
	game.game_audio = AudioLog.new()
	game.run_save_path = save_path
	game.battle_flee_hold = game.RunResetHoldScript.new(func() -> float: return hold_clock_ms)
	root.add_child(game)
	game.size = Vector2(1280, 820)
	return game


func _press(keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	root.push_input(event, true)


func _pointer_button(button: Button, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = button.get_global_rect().get_center()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	root.push_input(event, true)


func _run() -> void:
	create_timer(15.0).timeout.connect(func() -> void:
		RunSave.clear_run_save(save_path)
		quit(2)
	)
	root.size = Vector2i(1280, 820)
	var game := _new_game()
	var map_data := MapRules.create_empty_map(MAP_SEED)
	map_data.walkable = {APPROACH: true, ENCOUNTER: true, OTHER_ENEMY: true}
	map_data.enemy_positions = [ENCOUNTER, OTHER_ENEMY]
	map_data.enemy_encounters = {ENCOUNTER: 1, OTHER_ENEMY: 1}
	var cards := game.CardCatalog.create_region_one_starter_deck_a(1, RandomNumberGenerator.new())
	game.run_state = {
		"position": APPROACH, "map": map_data, "map_seed": MAP_SEED, "player_hp": 12, "max_hp": 50,
		"gold": 7, "player_name": "Probe", "defeated_enemies": [], "deck": cards, "active_deck_id": "starter",
		"owned_decks": [{"id": "starter", "name": "Probe", "capacity": 20, "cards": cards}],
	}
	game._show_map()
	assert(game._save_run())
	var second_deck: Dictionary = game.run_state.owned_decks[0].duplicate(true)
	second_deck.id = "second"
	game.run_state.owned_decks.append(second_deck)
	game.battle_deck_check_enabled = true
	assert(game.game_audio.encounters == 0)
	game._try_move(ENCOUNTER)
	assert(game.game_audio.encounters == 1)
	assert(game.screen_name == "encounter")
	var saved: Dictionary = RunSave.read_saved_run(save_path).get("state", {})
	assert(saved.get("position") == APPROACH and not saved.has("encounter_position"))
	assert(Shortcuts.rows().any(func(row): return row[0] == "F5"))
	_press(KEY_F5)
	await process_frame
	assert(game.reload_requests == 1 and game.screen_name == "map" and game.run_state.position == APPROACH)
	game._try_move(ENCOUNTER)
	game._finish_map_encounter(ENCOUNTER, game.map_encounter_generation)
	assert(game.screen_name == "battleDeckCheck" and game.battle_state.is_empty())
	assert(game.game_audio.encounters == 2)
	game.queue_free()
	await process_frame

	game = _new_game()
	game._load_saved_run()
	assert(game.screen_name == "map" and game.run_state.position == APPROACH and game.run_state.player_hp == 12)
	assert(not game.run_state.map.get("battle_flee_counts", {}).has(ENCOUNTER))
	game.run_state.owned_decks.pop_back()
	game._try_move(ENCOUNTER)
	game._finish_map_encounter(ENCOUNTER, game.map_encounter_generation)
	assert(game.screen_name == "battle")
	assert(game.game_audio.encounters == 1)
	saved = RunSave.read_saved_run(save_path).get("state", {})
	assert(saved.get("position") == ENCOUNTER and saved.get("encounter_position") == ENCOUNTER)
	assert(saved.get("battle_retreat_position") == APPROACH)
	var first_seed: int = game.battle_state.battle_seed
	var other_seed := game._deterministic_battle_seed(OTHER_ENEMY, 1)
	assert(game.active_battle_end_button.text == "첫 손패 뽑기")
	assert(game.active_battle_flee_button.anchor_right == 1.0 and game.active_battle_flee_button.anchor_top == 0.0)
	assert(game.active_battle_flee_button.text == "도주 (체력 -5)" and game.active_battle_flee_button.tooltip_text.is_empty())
	var restart := game._map_restart_button()
	var restart_style := restart.get_theme_stylebox("normal") as Game.MapHudStyle.HoldBackground
	var flee_style := game.active_battle_flee_button.get_theme_stylebox("normal") as Game.MapHudStyle.HoldBackground
	assert(flee_style.base.bg_color == restart_style.base.bg_color and flee_style.base.border_color == restart_style.base.border_color)
	assert(flee_style.progress == game.active_battle_flee_progress and restart_style.progress == game.active_restart_progress)
	restart.free()
	game.queue_free()
	await process_frame

	game = _new_game()
	game._load_saved_run()
	assert(game.screen_name == "map" and game.run_state.position == APPROACH)
	assert(game.run_state.owned_decks.size() == 1 and not game.battle_deck_check_enabled)
	assert(not game.run_state.has("encounter_position") and not game.run_state.has("battle_retreat_position"))
	game.queue_free()
	await process_frame
	game = _new_game()
	game._load_saved_run()
	assert(game.screen_name == "map" and game.run_state.position == APPROACH)
	game._try_move(ENCOUNTER)
	game._finish_map_encounter(ENCOUNTER, game.map_encounter_generation)
	assert(game.screen_name == "battle" and game.battle_state.battle_seed == first_seed)
	game.battle_state.player_hp = 4
	_press(KEY_F5)
	await process_frame
	assert(game.reload_requests == 1 and game.screen_name == "map" and game.run_state.position == APPROACH)
	assert(game.battle_state.is_empty() and game.run_state.player_hp == 12)
	game._try_move(ENCOUNTER)
	game._finish_map_encounter(ENCOUNTER, game.map_encounter_generation)
	assert(game.screen_name == "battle" and game.battle_state.battle_seed == first_seed)
	game.battle_state = game.BattleRules.draw_opening_hand(game.battle_state)
	game.battle_state.turn = 4
	game.battle_state.pending_discard_count = 1
	game._show_battle()
	assert(game.active_battle_end_button.text == "4턴 종료")
	await process_frame
	await process_frame

	game.battle_draw_presentation.pending_final_state = game.battle_state.duplicate(true)
	game.battle_draw_presentation.active = true
	game.battle_turn_resolving = true
	game.battle_play_queue.busy = true
	game.battle_play_queue.entries.append({"card_id": 100})
	game.battle_draw_presentation.pending_final_state.player_hp = 5
	game._update_battle_flee_button()
	assert(game.active_battle_flee_button.disabled)
	game._flee_battle()
	assert(game.screen_name == "battle" and game.run_state.player_hp == 12)
	game.battle_draw_presentation.pending_final_state.player_hp = 6
	game._update_battle_flee_button()
	assert(not game.active_battle_flee_button.disabled)
	_pointer_button(game.active_battle_flee_button, true)
	hold_clock_ms += 400.0
	await process_frame
	await process_frame
	assert(is_equal_approx(game.active_battle_flee_progress.ratio, 0.4))
	_pointer_button(game.active_battle_flee_button, false)
	await process_frame
	await process_frame
	assert(game.active_battle_flee_progress.ratio == 0.0 and game.run_state.player_hp == 12)
	# The preceding damage can still be animating toward 6 when the retreat starts.
	game.active_battle_player_hp.set_meta("hp_target", 6)
	_pointer_button(game.active_battle_flee_button, true)
	hold_clock_ms += 1000.0
	await process_frame
	await process_frame
	assert(game.screen_name == "battleFlee" and game.active_battle_flee_progress.ratio == 1.0)
	var runner := game.get_node("BattleFleePortrait") as TextureRect
	var portrait := game.find_child("PlayerPortrait", true, false) as TextureRect
	var start_x := portrait.global_position.x
	var hit_text: Label = game.battle_turn_presentation.active_popup.get_node("PopupText")
	assert(hit_text.text == "-5")
	assert(game.active_battle_player_hp.value <= 6)
	saved = RunSave.read_saved_run(save_path).get("state", {})
	assert(saved.get("position") == APPROACH and saved.get("player_hp") == 1 and not saved.has("encounter_position"))
	await create_timer(0.42).timeout
	assert(game.active_battle_player_hp_text.text == "1 / 70")
	assert(game.screen_name == "battleFlee" and runner.global_position.x >= start_x - 12.0)
	await create_timer(0.30).timeout
	assert(game.screen_name == "battleFlee" and runner.global_position.x < start_x - 15.0)
	await create_timer(0.35).timeout
	assert(game.screen_name == "reward")
	var flee_result := _result_panel(game, "도주!")
	assert(flee_result.find_children("LitVictoryMark*", "Control", true, false).is_empty())
	var flee_result_style := flee_result.get_theme_stylebox("panel") as StyleBoxFlat
	var flee_result_width := flee_result.custom_minimum_size.x
	var flee_timer := flee_result.get_parent().get_child(1) as Timer
	assert(is_equal_approx(flee_timer.wait_time, 0.5))
	await create_timer(0.5).timeout
	assert(game.screen_name == "map" and game.run_state.position == APPROACH)
	assert(not is_instance_valid(runner))
	assert(game.run_state.player_hp == 1 and game.run_state.gold == 7 and game.run_state.defeated_enemies.is_empty())
	assert(game.battle_state.is_empty() and not game.battle_turn_resolving and not game.battle_draw_presentation.active)
	assert(not game.battle_play_queue.busy and game.battle_play_queue.entries.is_empty())
	game.queue_free()
	await process_frame

	game = _new_game()
	game._load_saved_run()
	assert(game.screen_name == "map" and game.run_state.position == APPROACH and game.run_state.player_hp == 1)
	assert(game._deterministic_battle_seed(OTHER_ENEMY, 1) == other_seed)
	game._try_move(ENCOUNTER)
	game._finish_map_encounter(ENCOUNTER, game.map_encounter_generation)
	assert(game.battle_state.battle_seed != first_seed and game.active_battle_flee_button.disabled)
	game._debug_kill_all_enemies()
	var win_result := _result_panel(game, "!")
	assert(win_result.find_children("LitVictoryMark*", "Control", true, false).size() == 1)
	assert(win_result.find_children("*", "Label", true, false).size() == 1)
	var win_result_style := win_result.get_theme_stylebox("panel") as StyleBoxFlat
	assert(win_result.custom_minimum_size.x == flee_result_width)
	assert(win_result_style.bg_color == Color.BLACK and flee_result_style.bg_color == Color("#f7f5ef"))
	assert(win_result_style.border_color == flee_result_style.border_color)
	var win_title := win_result.find_children("*", "Label", true, false)[0] as Label
	assert(win_title.get_theme_color("font_color") == PortMapTileAppearance.VICTORY_GOLD)
	saved = RunSave.read_saved_run(save_path).get("state", {})
	assert(saved.get("defeated_enemies", []).has(ENCOUNTER) and not saved.has("encounter_position"))
	game.queue_free()
	await process_frame
	RunSave.clear_run_save(save_path)
	print("PASS: encounter and battle reload to the approach tile, F5 shortcut, flee and seed checks")
	quit()


func _result_panel(game: Game, caption: String) -> PanelContainer:
	for label in game.find_children("*", "Label", true, false):
		if label.text == caption:
			return label.get_parent().get_parent().get_parent() as PanelContainer
	assert(false, caption)
	return null
