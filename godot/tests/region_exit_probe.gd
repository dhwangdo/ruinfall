extends SceneTree

const Rules = preload("res://scripts/map_rules.gd")
const Exit = preload("res://scripts/region_exit_rules.gd")
const Save = preload("res://scripts/run_save.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Stickers = preload("res://scripts/stickers.gd")
const MapView = preload("res://scripts/map_view.gd")
const Travel = preload("res://scripts/map_travel.gd")
const Appearance = preload("res://scripts/map_tile_appearance.gd")
const EnemyCatalog = preload("res://scripts/enemy_catalog.gd")
const EnemyCodex = preload("res://scripts/map_debug_enemy_codex.gd")
const ROOM := Rect2i(104, Rules.REGION_STRIDE + 48, 5, 5)
const APPROACH := Vector2i(106, Rules.REGION_STRIDE + 46)
const EXIT_TILE := Vector2i(106, Rules.REGION_STRIDE + 50)


class Game extends "res://scripts/main.gd":
	var checkpoint := {}
	var result_title := ""

	func _ready() -> void:
		set_process(false)

	func _show_map() -> void:
		screen_name = "map"

	func _show_battle_deck_check() -> void:
		screen_name = "battleDeckCheck"

	func _show_battle(_keep_draw_phase: bool = false) -> void:
		screen_name = "battle"

	func _show_battle_result(title_text: String, _save_on_close: bool = true) -> void:
		screen_name = "reward"
		result_title = title_text

	func _refresh_map_after_turn() -> void:
		pass

	func _save_run() -> bool:
		return _write_run_checkpoint()

	func _write_run_checkpoint() -> bool:
		checkpoint = bytes_to_var(var_to_bytes(run_state))
		return true


func _initialize() -> void:
	_run.call_deferred()


func _create_game(encounters: int) -> Game:
	var game := Game.new()
	root.add_child(game)
	var map := Rules.create_empty_map(412)
	map.walkable[APPROACH] = true
	for index in range(encounters):
		var enemy := Vector2i(index + 3, APPROACH.y - 5)
		map.walkable[enemy] = true
		map.walkable[enemy + Vector2i.DOWN] = true
		map.enemy_positions.append(enemy)
		map.enemy_encounters[enemy] = 1
	Rules._add_region_exit_room(map, 1, ROOM)
	Rules._add_gateway_chamber(map, 1, Vector2i(173, APPROACH.y - 18))
	var card := Catalog._make_card(Catalog.BASIC_CARDS[0], 1)
	var deck := {"id": "test", "capacity": 20, "cards": [card], "editions": []}
	game.run_state = {"map": map, "position": APPROACH, "deck": [card], "owned_decks": [deck],
		"active_deck_id": "test", "floor_cards": [], "defeated_enemies": [], "region_battle_wins": 0,
		"player_hp": 70, "max_hp": 70, "next_card_id": 2, "inventory_cards": []}
	game.screen_name = "map"
	return game


func _restore(checkpoint: Dictionary) -> Dictionary:
	var restored: Dictionary = bytes_to_var(var_to_bytes(checkpoint))
	Save.normalize_loaded_run(restored, func() -> String: return "탐험가")
	return restored


func _start(game: Game, enemy: Vector2i) -> void:
	game.run_state.position = enemy
	game.run_state.battle_retreat_position = enemy + Vector2i.DOWN
	game._start_battle_now(enemy)
	assert(game.screen_name == "battle")


func _win(game: Game, enemy: Vector2i) -> void:
	game.run_state.encounter_position = enemy
	game.battle_state = {"player_hp": game.run_state.player_hp, "enemies": []}
	game._finish_battle_win()
	assert(game.result_title == "승리!")
	game.screen_name = "map"


func _check_milestones() -> void:
	var game := _create_game(14)
	var map: Dictionary = game.run_state.map
	var enemies: Array = map.enemy_positions
	assert(not Rules.is_walkable(map, APPROACH + Vector2i(1, 1)), "The wall beside the entrance stays closed")
	assert(map.choice_altar_tiles.is_empty() and map.portal_positions == [ROOM.get_center()])
	var markers := Rules.region_exit_marker_tiles(ROOM)
	assert(markers == [EXIT_TILE + Vector2i(-1, 1), EXIT_TILE + Vector2i.DOWN, EXIT_TILE + Vector2i(1, 1)])
	for marker in markers:
		assert(ROOM.has_point(marker) and Rules.is_walkable(map, marker) and not map.choice_altar_tiles.has(marker))
	game.run_state.position = EXIT_TILE + Vector2i.UP
	game._try_move(EXIT_TILE)
	assert(game.run_state.position == EXIT_TILE and not Exit.can_enter(map, EXIT_TILE))
	var view := MapView.new()
	game.add_child(view)
	game.active_map_view = view
	view.configure(map, EXIT_TILE, [], Vector2(EXIT_TILE) + Vector2(0.5, 0.5), 72.0)
	var floor_entries: Array = view._ensure_region_topology(Rules.region_index_at(EXIT_TILE)).walkable.filter(
		func(entry: Array) -> bool: return ROOM.has_point(entry[0]) and entry[1] == 2)
	assert(floor_entries.size() == 3)
	for entry in floor_entries:
		assert(markers.has(entry[0]) and not Rules.is_safe_area_tile(map, entry[0]))
	view._update_deck_hover(view._cell_rect(EXIT_TILE).get_center())
	assert(view._cursor_hint_kind == "portal" and view._cursor_hint_tile == EXIT_TILE)
	assert(view.misfire_popup_remaining == 0.0)
	game._on_map_tile_pressed(EXIT_TILE)
	assert(game.run_state.position == EXIT_TILE and game.screen_name == "map")
	assert(view.misfire_popup_remaining == view.MISFIRE_POPUP_DURATION)
	game.active_map_view = null
	view.free()
	for index in range(3):
		_win(game, enemies[index])
		assert(Exit.lit_grooves(map, 1) == index + 1)
	assert(game.run_state.floor_cards.size() == 1 and game.run_state.floor_cards[0].card.rarity == "rare")
	assert(Vector2i(game.run_state.floor_cards[0].x, game.run_state.floor_cards[0].y) == EXIT_TILE + Vector2i.UP)
	assert(Exit.can_enter(_restore(game.checkpoint).map, EXIT_TILE))
	var save_path := "user://region-exit-probe-%d.save" % Time.get_ticks_usec()
	assert(Save.write_run_save(save_path, game.checkpoint))
	var saved := Save.read_saved_run(save_path)
	DirAccess.remove_absolute(save_path)
	assert(saved.ok and Exit.can_enter(saved.state.map, EXIT_TILE) and saved.state.floor_cards.size() == 1)
	Rules.reveal_visible(map, EXIT_TILE)
	var route := Travel.find_enemy_avoiding_route(map, EXIT_TILE + Vector2i.UP, EXIT_TILE + Vector2i.DOWN, [])
	assert(not route.is_empty() and not route.has(EXIT_TILE))
	assert(not Travel.is_safe_known_tile(map, EXIT_TILE, EXIT_TILE + Vector2i.UP, [], {}))
	game._prompt_for_battle_deck(enemies[3])
	assert(Exit.can_enter(map, EXIT_TILE), "Deck selection does not start a battle")
	_start(game, enemies[3])
	assert(Exit.lit_grooves(map, 1) == 0)
	var closed := _restore(game.checkpoint)
	assert(not Exit.can_enter(closed.map, EXIT_TILE) and closed.encounter_position == enemies[3])
	assert(closed.floor_cards == game.run_state.floor_cards)
	await game._flee_battle()
	assert(game.result_title == "도주!" and game.run_state.player_hp == 65)
	assert(game.run_state.region_battle_wins == 3 and not Exit.can_enter(map, EXIT_TILE))
	assert(not Exit.can_enter(_restore(game.checkpoint).map, EXIT_TILE))
	assert(not game.run_state.defeated_enemies.has(enemies[3]))
	for index in range(3, 12):
		_start(game, enemies[index])
		_win(game, enemies[index])
		var wins := index + 1
		assert(Exit.lit_grooves(map, 1) == (3 if wins % 3 == 0 else wins % 3))
		if wins % 3 == 0:
			var latest: Dictionary = game.run_state.floor_cards[0]
			assert(latest.region_exit_milestone == wins and Vector2i(latest.x, latest.y) == EXIT_TILE + Vector2i.UP)
	assert(game.run_state.floor_cards.size() == 4)
	var reward_tile := EXIT_TILE + Vector2i.UP
	var reward_ids: Array = []
	for drop in game.run_state.floor_cards:
		assert(Vector2i(drop.x, drop.y) == reward_tile and not drop.has("choice_group"))
		assert(drop.card.rarity == "rare")
		assert(Stickers.card_sticker_ids(drop.card).size() == int(drop.region_exit_milestone >= 9))
		reward_ids.append(drop.card.id)
	game.run_state = _restore(game.checkpoint)
	map = game.run_state.map
	assert(game.run_state.floor_cards.size() == 4)
	game.run_state.position = reward_tile
	game._on_map_tile_pressed(reward_tile)
	assert(game.run_state.inventory_cards.map(func(card): return card.id) == reward_ids)
	assert(game.run_state.floor_cards.is_empty())
	game.run_state = _restore(game.checkpoint)
	map = game.run_state.map
	assert(not map.consumed_choice_altars.has(Rules.region_exit_reward_group(1)))
	for index in range(12, 14):
		_start(game, enemies[index])
		_win(game, enemies[index])
		assert(game.run_state.floor_cards.is_empty())
		assert(Exit.lit_grooves(map, 1) == (1 if index == 12 else 3))
	assert(game.run_state.region_battle_wins == 14 and Exit.can_enter(map, EXIT_TILE))
	game.run_state.position = EXIT_TILE + Vector2i.UP
	game._try_move(EXIT_TILE)
	assert(game.run_state.position == map.safe_area_entries[1] and game.run_state.region_battle_wins == 0)
	game.free()


func _check_independent_rewards() -> void:
	var game := _create_game(10)
	var state := game.run_state
	var map: Dictionary = state.map
	var reward_tile := EXIT_TILE + Vector2i.UP
	var old_group := Rules.region_exit_reward_group(1)
	state.region_battle_wins = 3
	Exit.on_victory(state, map.enemy_positions[0])
	state.position = reward_tile
	game._on_map_tile_pressed(reward_tile)
	assert(state.inventory_cards.size() == 1 and state.floor_cards.is_empty())
	state.region_battle_wins = 6
	map.consumed_choice_altars[old_group] = true
	Exit.on_victory(state, map.enemy_positions[0])
	assert(state.floor_cards.size() == 1 and state.floor_cards[0].region_exit_milestone == 6)
	game._on_map_tile_pressed(reward_tile)
	assert(state.inventory_cards.size() == 2 and state.floor_cards.is_empty())
	game.free()


func _check_saved_reward_pages() -> void:
	var game := _create_game(10)
	var state := game.run_state
	var map: Dictionary = state.map
	var old_group := Rules.region_exit_reward_group(1)
	var reward_tile := EXIT_TILE + Vector2i.UP
	var side_tile := EXIT_TILE + Vector2i(-1, -1)
	var old_cycle := EXIT_TILE + Vector2i(2, 0)
	map.room_types[old_cycle] = "regionRewardCycle"
	map["region_exit_reward_pages"] = {1: 1}
	for wins in [3, 6]:
		state.region_battle_wins = wins
		Exit.on_victory(state, map.enemy_positions[0])
	for drop in state.floor_cards:
		drop["choice_group"] = old_group
		var tile := Vector2i(-1, -1) if drop.region_exit_milestone == 3 else side_tile
		drop["x"] = tile.x
		drop["y"] = tile.y
	game.run_state = _restore(state)
	state = game.run_state
	assert(not state.map.room_types.has(old_cycle) and not state.map.has("region_exit_reward_pages"))
	assert(Vector2i(state.floor_cards[0].x, state.floor_cards[0].y) == side_tile)
	assert(Vector2i(state.floor_cards[1].x, state.floor_cards[1].y) == reward_tile)
	state.position = reward_tile
	game._on_map_tile_pressed(reward_tile)
	assert(state.inventory_cards.size() == 1 and state.floor_cards.size() == 1)
	game.free()


func _check_legacy() -> void:
	var game := _create_game(7)
	var state := game.run_state
	state.map.erase("region_exit_progress")
	_set_previous_room_layout(state.map)
	var entrance := Rules.region_exit_room_entrance(ROOM)
	state.map.enemy_positions.push_front(entrance)
	state.map.enemy_encounters[entrance] = 14
	state.map.room_types[entrance] = "boss"
	state.position = entrance + Vector2i.RIGHT
	state.floor_consumable_drops = [{"x": state.position.x, "y": state.position.y,
		"consumable": {"id": "old-bypass-item", "type": "cardPack"}}]
	state.region_battle_wins = 3
	var group := Rules.region_exit_reward_group(1)
	state.floor_cards.append({"x": 106, "y": ROOM.position.y + 1, "choice_group": group, "card": {"id": 50}})
	var restored := _restore(state)
	assert(restored.floor_cards.size() == 1 and restored.floor_cards[0].region_exit_milestone == 3)
	assert(Exit.can_enter(restored.map, EXIT_TILE) and restored.floor_cards[0].card.id > 50)
	assert(restored.position == entrance and not restored.map.walkable.has(entrance + Vector2i.RIGHT))
	assert(restored.floor_consumable_drops[0].x == entrance.x and restored.floor_consumable_drops[0].y == entrance.y)
	assert(not restored.map.enemy_positions.has(entrance) and not restored.map.enemy_encounters.has(entrance))
	state.map.consumed_choice_altars[group] = true
	state.battle_retreat_position = APPROACH
	restored = _restore(state)
	assert(restored.floor_cards.is_empty() and not Exit.can_enter(restored.map, EXIT_TILE))
	game.free()


func _set_previous_room_layout(map: Dictionary) -> void:
	map.room_types.erase(EXIT_TILE)
	map.portal_positions = [EXIT_TILE + Vector2i.DOWN]
	map.room_types[EXIT_TILE + Vector2i.DOWN] = "portal"
	map.walkable[Rules.region_exit_room_entrance(ROOM) + Vector2i.RIGHT] = true
	for offset in [-1, 0, 1]:
		map.choice_altar_tiles[EXIT_TILE + Vector2i(offset, -1)] = {"group_id": Rules.region_exit_reward_group(1)}


func _check_portal_art() -> void:
	var opened := Appearance.region_exit_portal_texture(true)
	var closed := Appearance.region_exit_portal_texture(false)
	assert(is_same(opened, Appearance.PORTAL_TEXTURE))
	var source := opened.get_image()
	var off := closed.get_image()
	assert(source.get_size() == off.get_size() and source.get_used_rect() == off.get_used_rect())
	for y in range(source.get_height()):
		for x in range(source.get_width()):
			var pixel := off.get_pixel(x, y)
			assert(is_equal_approx(pixel.a, source.get_pixel(x, y).a))
			if pixel.a > 0.0:
				assert(is_equal_approx(pixel.r, pixel.g) and is_equal_approx(pixel.r, pixel.b))


func _check_retired_bosses() -> void:
	var zero := Rules.create_empty_map(412)
	Rules.generate_region(zero, 0, 412)
	assert(zero.enemy_encounters.values().all(func(id): return id in [90, 92]))
	for retired_id in [14, 15, 16, 91]:
		assert(EnemyCatalog._single_encounter_blueprints(retired_id).is_empty())
		assert(not EnemyCodex.get_entries().any(func(entry): return entry.encounter_index == retired_id))


func _run() -> void:
	_check_portal_art()
	_check_retired_bosses()
	await _check_milestones()
	_check_independent_rewards()
	_check_saved_reward_pages()
	_check_legacy()
	var game := _create_game(5)
	var map: Dictionary = game.run_state.map
	for enemy: Vector2i in map.enemy_positions:
		Exit.on_battle_started(map, enemy)
		_win(game, enemy)
	assert(game.run_state.region_battle_wins == 5 and Exit.can_enter(map, EXIT_TILE))
	assert(game.run_state.floor_cards.size() == 1 and game.run_state.floor_cards[0].region_exit_milestone == 3)
	game.free()
	print("PASS: portal milestones, three progress tiles, independent rewards, save restore, retreat, and last encounter safety")
	quit()
