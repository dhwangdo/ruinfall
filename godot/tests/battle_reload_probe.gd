extends SceneTree

const MapRules = preload("res://scripts/map_rules.gd")
const RunSave = preload("res://scripts/run_save.gd")
const Shortcuts = preload("res://scripts/run_shortcuts.gd")
const MAP_SEED := 93210
const APPROACH := Vector2i(8, MapRules.REGION_STRIDE + 6)
const ENCOUNTER := APPROACH + Vector2i.RIGHT
const OTHER_ENEMY := ENCOUNTER + Vector2i.RIGHT * 2

var save_path := "user://battle-reload-probe-%d.save" % OS.get_process_id()


class AudioLog extends "res://scripts/game_audio.gd":
	var encounters := 0
	func effect(sound: String) -> void:
		if sound == "encounter":
			encounters += 1


class Game extends "res://scripts/main.gd":
	var reload_requests := 0

	func _ready() -> void:
		_install_theme()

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
	root.add_child(game)
	game.size = Vector2(1280, 820)
	return game


func _press(keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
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
	second_deck.cards.pop_back()
	game.run_state.active_deck_id = "second"
	game.run_state.deck = second_deck.cards.duplicate(true)
	assert(RunSave.write_run_save(save_path, game.run_state))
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
	assert(game.run_state.active_deck_id == "starter" and game.run_state.deck.size() == cards.size())
	game.run_state.owned_decks.reverse()
	game._try_move(ENCOUNTER)
	game._finish_map_encounter(ENCOUNTER, game.map_encounter_generation)
	assert(game.screen_name == "battle" and game.run_state.active_deck_id == "second")
	assert(game.run_state.deck.size() == cards.size() - 1)
	assert(game.run_state.owned_decks[1].cards.size() == cards.size())
	assert(game.game_audio.encounters == 2)
	game.queue_free()
	await process_frame

	game = _new_game()
	game._load_saved_run()
	assert(game.screen_name == "map" and game.run_state.position == APPROACH and game.run_state.player_hp == 12)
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
	assert(game.find_child("BattleFleeButton", true, false) == null)
	assert(game.active_battle_give_up_button.offset_right == -14.0)
	game.queue_free()
	await process_frame

	game = _new_game()
	game._load_saved_run()
	assert(game.screen_name == "map" and game.run_state.position == APPROACH)
	assert(game.run_state.owned_decks.size() == 1 and game.run_state.active_deck_id == "second")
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
	# The opening deal commits its pending state when the animation ends.
	while game.battle_draw_presentation.active:
		await process_frame
	game.battle_state = game.BattleRules.draw_opening_hand(game.battle_state)
	game.battle_state.turn = 4
	game.battle_state.pending_discard_count = 1
	game._show_battle()
	assert(game.active_battle_end_button.text == "4턴 종료")
	await process_frame
	await process_frame

	game.battle_state.pending_discard_count = 0
	game._debug_kill_all_enemies()
	var win_result := _result_panel(game, "!")
	assert(win_result.find_children("LitVictoryMark*", "Control", true, false).size() == 1)
	assert(win_result.find_children("*", "Label", true, false).size() == 1)
	var win_result_style := win_result.get_theme_stylebox("panel") as StyleBoxFlat
	assert(win_result_style.bg_color == Color.BLACK)
	var win_title := win_result.find_children("*", "Label", true, false)[0] as Label
	assert(win_title.get_theme_color("font_color") == PortMapTileAppearance.VICTORY_GOLD)
	await create_timer(0.65).timeout
	saved = RunSave.read_saved_run(save_path).get("state", {})
	assert(saved.get("defeated_enemies", []).has(ENCOUNTER) and not saved.has("encounter_position"))
	await _check_wells(game)
	game.queue_free()
	await process_frame
	RunSave.clear_run_save(save_path)
	print("PASS: encounter reload, F5, battle seed, victory and well recovery")
	quit()


func _check_wells(game: Game) -> void:
	var pos: Vector2i = game.run_state.position
	var map: Dictionary = game.run_state.map
	var region := MapRules.region_index_at(pos)
	map.safe_area_entries[region] = pos + Vector2i.LEFT
	map.gateway_centers[region] = pos + Vector2i.RIGHT * 2
	map.room_types[pos] = "heal"
	game.run_state.player_hp = 53
	game._use_current_map_tile()
	assert(game.run_state.player_hp == 80 and game.run_state.max_hp == 80)
	assert(map.room_types[pos] == "empty")
	assert(game._map_hud.hp.value == 53 and game._map_hud.hp.max_value == 70)
	var animation: Tween = game._map_hud.well_tween
	animation.pause()
	await process_frame
	await process_frame
	animation.custom_step(0.2)
	assert(game._map_hud.hp.value > 53 and game._map_hud.hp.value < 70)
	animation.custom_step(0.75)
	var bar: ProgressBar = game._map_hud.hp
	var extension := bar.get_node("WellHpExtension") as ColorRect
	assert(game._map_hud.hp_text.text == "123 / 70")
	assert(extension.color.g > extension.color.b and not bar.clip_contents)
	assert(is_equal_approx(extension.position.x, bar.size.x))
	var peak := extension.size.x
	assert(is_equal_approx(peak, bar.size.x * 53 / 70))
	var inside := pos + Vector2i.RIGHT
	map.walkable[inside] = true
	map.enemy_positions = []
	var old_view = game.active_map_view
	game._try_move(inside)
	assert(game.run_state.position == inside and game.active_map_view != old_view)
	await process_frame
	assert(game._map_hud.hp == bar and game._map_hud.hp_text.text == "123 / 70")
	assert(is_equal_approx(extension.size.x, peak))
	animation.custom_step(0.45)
	assert(bar.max_value > 70 and bar.max_value < 80)
	assert(extension.size.x < peak and extension.size.x > 13)
	game._try_move(pos)
	await process_frame
	assert(game.run_state.position == pos and game._map_hud.well_tween == animation)
	animation.custom_step(0.45)
	assert(extension.color.b > extension.color.g and extension.offset_right == 0)
	assert(is_equal_approx(extension.size.x, 13))
	assert(bar.get_theme_stylebox("fill").bg_color == Color("#b34a42"))
	animation.custom_step(0.6)
	await process_frame
	assert(not is_instance_valid(extension))
	assert(game._map_hud.hp_text.text == "80 / 80")
	game._load_saved_run()
	assert(game.run_state.player_hp == 80 and game.run_state.max_hp == 80)
	map = game.run_state.map
	map.room_types[pos] = "heal"
	game._use_current_map_tile()
	assert(game.run_state.player_hp == 96 and game.run_state.max_hp == 96)
	animation = game._map_hud.well_tween
	animation.pause()
	await process_frame
	await process_frame
	animation.custom_step(0.95)
	bar = game._map_hud.hp
	extension = bar.get_node("WellHpExtension")
	assert(game._map_hud.hp_text.text == "160 / 80" and is_equal_approx(extension.size.x, bar.size.x))
	animation.custom_step(1.5)
	await process_frame
	game.run_state.max_hp = 240
	game.run_state.player_hp = 240
	game._animate_well(200, 200, 200)
	animation = game._map_hud.well_tween
	animation.pause()
	animation.custom_step(1.85)
	var capped := bar.get_node("WellHpExtension") as ColorRect
	assert(capped.color.b > capped.color.g and capped.size.x > 0 and capped.offset_right == 0)
	game.run_state.max_hp = 96
	map.room_types[pos] = "heal"
	map.choice_altar_tiles[pos] = {"group_id": "fork"}
	game.run_state.player_hp = 50
	game._use_current_map_tile()
	assert(game.run_state.player_hp == 69 and game.run_state.max_hp == 96)
	assert(not game._map_hud.hp.has_node("WellHpExtension"))
	assert(map.consumed_choice_altars.has("fork") and map.room_types[pos] == "empty")
	map.room_types[pos] = "heal"
	map.choice_altar_tiles[pos] = {"group_id": "fork2"}
	game.run_state.player_hp = 95
	game._use_current_map_tile()
	assert(game.run_state.player_hp == 96 and game.run_state.max_hp == 96)


func _result_panel(game: Game, caption: String) -> PanelContainer:
	for label in game.find_children("*", "Label", true, false):
		if label.text == caption:
			return label.get_parent().get_parent().get_parent() as PanelContainer
	assert(false, caption)
	return null
