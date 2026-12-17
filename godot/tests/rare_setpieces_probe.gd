extends SceneTree

const Rules = preload("res://scripts/map_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Storage = preload("res://scripts/deck_storage_service.gd")
const Save = preload("res://scripts/run_save.gd")
const MapView = preload("res://scripts/map_view.gd")
const SEED := 20
const GROUP := "choice-room-r1"
const BOSS_ALTAR_GROUP := "boss-room-altar-r1"


class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		set_process(false)

	func _save_run() -> bool:
		return true

	func _write_run_checkpoint() -> bool:
		return true

	func _show_map() -> void:
		pass


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var map := Rules.create_empty_map(SEED)
	await Rules.generate_region(map, 1, SEED)
	var hint := Rules.time_room_gateway_hint(SEED, 1)
	assert((hint.x < 0) == (map.gateway_centers[1].x < Rules.WIDTH * 0.5))
	var rooms: Dictionary = map.room_types
	assert(rooms.values().count("choiceRoomEntrance") == 1)
	assert(rooms.values().count("timeRoomGate") == 1)
	var entry: Vector2i = rooms.find_key("choiceRoomEntrance")
	var gate: Vector2i = rooms.find_key("timeRoomGate")
	assert(Rules.is_walkable(map, entry) and not Rules.is_walkable(map, gate))
	var choice_spawns: Array = map.floor_card_spawns.filter(func(spawn): return spawn.choice_group == GROUP)
	assert(choice_spawns.size() == 25)
	var footprint := Rect2i(choice_spawns[0].pos, Vector2i.ONE)
	var cells := {}
	for spawn in choice_spawns:
		var cell: Vector2i = spawn.pos
		footprint = footprint.expand(cell + Vector2i.ONE)
		footprint = footprint.expand(cell)
		assert(not cells.has(cell) and Rules.is_walkable(map, cell))
		assert(not map.enemy_positions.has(cell) and not map.gates.has(cell))
		cells[cell] = true
		assert(spawn.rarity == "mixed")
		assert(is_equal_approx(spawn.sticker_chance, 0.0))
	assert(footprint.size == Vector2i(5, 5))
	for cell: Vector2i in cells:
		for step: Vector2i in Rules.MOVE_EIGHT_DIRECTIONS:
			var neighbor := cell + step
			assert(neighbor == entry or cells.has(neighbor) or not Rules.is_walkable(map, neighbor))

	var game := Game.new()
	root.add_child(game)
	game.screen_name = "map"
	game.run_state = {"map_seed": SEED, "map": map, "position": entry, "gold": 0, "deck": [],
		"floor_cards": [], "next_card_id": 1, "inventory_cards": []}
	var exit_room: Rect2i = map.region_exit_rooms[1]
	var entrance := Rules.region_exit_room_entrance(exit_room)
	var altar_spawns: Array = map.floor_card_spawns.filter(func(spawn): return spawn.choice_group == BOSS_ALTAR_GROUP)
	var rare_altars: Array = map.floor_card_spawns.filter(func(spawn): return spawn.get("altar_tier") == "rare")
	assert(rare_altars.is_empty() and altar_spawns.is_empty())
	assert(not map.choice_altar_tiles.keys().any(func(tile): return exit_room.has_point(tile)))
	var special_altars: Array = map.floor_card_spawns.filter(func(spawn): return spawn.get("altar_tier") == "special")
	assert(not special_altars.is_empty())
	for spawn in special_altars:
		assert(spawn.rarity == "special" and is_equal_approx(spawn.sticker_chance, 0.0))
	assert(map.portal_positions.size() == 3 and map.portal_positions.has(exit_room.get_center()))
	var start := Vector2i(Rules.START.x, Rules.REGION_STRIDE)
	rooms[start] = "wayfinder"
	game.run_state.position = start + Vector2i.DOWN
	var map_view := MapView.new()
	game.add_child(map_view)
	game.active_map_view = map_view
	map_view.configure(map, game.run_state.position, [], Vector2(start) + Vector2(0.5, 0.5), 85.0)
	game._on_map_tile_pressed(start)
	assert(game.run_state.position == start + Vector2i.DOWN and Rules.is_walkable(map, start))
	assert(map_view._wayfinder_burst.origin == start)
	for portal in map.portal_positions:
		assert(map_view._wayfinder_burst.shots.any(func(shot): return shot.target == portal))
	var reveal_bounds := exit_room.grow(1)
	for y in range(reveal_bounds.position.y, reveal_bounds.end.y):
		for x in range(reveal_bounds.position.x, reveal_bounds.end.x):
			var cell := Vector2i(x, y)
			assert(map.seen.has(cell))
	assert(not map.seen.has(Vector2i(exit_room.get_center().x, reveal_bounds.end.y)))
	assert(not map.enemy_encounters.has(entrance))
	game.run_state.position = entry
	for kind in game.NonmodalTerrainRules.NONMODAL_KINDS:
		rooms[entry] = kind
		game._use_current_map_tile()
		assert(game.screen_name == "map" and map_view.misfire_popup_remaining == map_view.MISFIRE_POPUP_DURATION)
		map_view.misfire_popup_remaining = 0.0
	rooms[entry] = "demolitionSite"
	map.region_exit_progress[1] = 1
	game.run_state.floor_deck_drops = [{"x": entry.x - 1, "y": entry.y + 1,
		"deck": {"id": "probe", "cards": [{"id": 71, "name": "검증", "rarity": "basic", "cost": 1}]}}]
	game._use_current_map_tile()
	assert(game.run_state.floor_deck_drops.size() == 1 and rooms[entry] == "demolitionSite")
	assert(map_view.misfire_popup_remaining == map_view.MISFIRE_POPUP_DURATION)
	map_view.misfire_popup_remaining = 0.0
	Rules.initialize_region_exit_progress(map, 1)
	game._use_current_map_tile()
	assert(game.run_state.gold == 0 and game.run_state.floor_deck_drops.is_empty() and rooms[entry] == "empty")
	assert(map_view.misfire_popup_remaining == 0.0 and map_view._terrain_price_failure_remaining == 0.0)
	map.region_exit_progress[1] = 0
	var extract_tile := entry + Vector2i.DOWN
	game.run_state.floor_cards = game.run_state.floor_cards.filter(func(drop):
		return Vector2i(drop.x, drop.y) != extract_tile or drop.card.id != 71)
	rooms[entry] = "choiceRoomEntrance"
	game._use_current_map_tile()
	assert(game.screen_name == "map" and map_view.misfire_popup_remaining == 0.0)
	assert(game._materialize_pending_floor_cards())
	var candidates: Array = game.run_state.floor_cards.filter(func(drop): return drop.get("choice_group", "") == GROUP)
	assert(candidates.size() == 25)
	var names := {}
	for drop in candidates:
		names[drop.card.name] = true
	assert(names.size() == 25)
	var distributions := {}
	var random := RandomNumberGenerator.new()
	for draw_seed in range(8):
		random.seed = draw_seed
		var draw := Catalog.materialize_field_card_spawns(map.floor_card_spawns, 1, random)
		var counts := {"special": 0, "rare": 0}
		for drop in draw.drops:
			assert(not Catalog.STARTER_COPIES.has(drop.card.name))
			assert(drop.card.rarity != "basic")
			var group: String = drop.get("choice_group", "")
			if group == GROUP:
				counts[drop.card.rarity] += 1
			assert(drop.card.effect != "diy" and not drop.card.has("stickers") and not drop.card.has("sticker"))
		distributions[str(counts)] = true
	assert(distributions.size() > 1, "All rarities share one draw pool without fixed counts.")
	var first: Dictionary = candidates[0]
	game.run_state.position = Vector2i(first.x, first.y)
	var other_cards: int = game.run_state.floor_cards.size() - 25
	Storage.collect_floor_cards(game)
	assert(game.run_state.inventory_cards.size() == 1 and game.run_state.inventory_cards[0].id == first.card.id)
	assert(game.run_state.floor_cards.size() == other_cards and map.consumed_choice_altars[GROUP])

	var front := gate
	for direction in Rules.MOVE_EIGHT_DIRECTIONS:
		if Rules.is_walkable(map, gate + direction):
			front = gate + direction
			break
	assert(front != gate)
	game.run_state.position = front
	game._try_move(gate)
	assert(game.screen_name == "map" and game.run_state.in_time_room and game.run_state.gold == 0)
	assert(map_view.misfire_popup_remaining == 0.0)
	assert(game.run_state.floor_deck_drops.size() == 1)
	assert(game.run_state.floor_deck_drops[0].deck.editions.has("giftFromFuture"))
	var future_drop: Dictionary = game.run_state.floor_deck_drops[0]
	var arrival: Vector2i = game.run_state.position
	var gate_region := Rules.region_index_at(gate)
	assert(arrival == Rules.time_room_tile_at(gate_region))
	assert(Rules.time_room_region(Vector2i(future_drop.x, future_drop.y)) == gate_region + 2)
	var legacy: Dictionary = bytes_to_var(var_to_bytes(game.run_state))
	legacy.map.walkable[Vector2i.ZERO] = true
	legacy.map.room_types[Vector2i.ZERO] = "timeReturnPortal"
	legacy.position = arrival + Vector2i.UP
	legacy.map.room_types[legacy.position] = "empty"
	legacy.floor_deck_drops[0].y = legacy.position.y
	Save.normalize_loaded_run(legacy, func(): return "테스트")
	assert(legacy.map.walkable.size() == 7 and legacy.position == arrival)
	assert(legacy.floor_deck_drops[0].y == arrival.y)
	assert(legacy.map.room_types[arrival + Vector2i.UP] == "timeReturnPortal")
	for region in range(1, 6):
		var room := Rules.create_time_room_map(SEED)
		var spawn := Rules.ensure_time_room(room, region)
		assert(room.room_types.size() == 7 and room.room_types.values().count("timeReturnPortal") == 1)
		assert(room.room_types[spawn + Vector2i.UP] == "timeReturnPortal")
		assert(not Rules.is_walkable(room, spawn + Vector2i.UP) and Rules.is_walkable(room, spawn))
		for i in range(7):
			assert(Rules.time_room_region(Rules.time_room_tile_at(i)) == i + 1)
			var marker := Rules.time_room_gateway_hint(SEED, i + 1)
			assert(absi(marker.x) == 2 and marker.y == i + 1 and not Rules.is_walkable(room, marker))
	game.run_state.position = Vector2i(future_drop.x, future_drop.y)
	Storage.quick_pick_up_floor_items(game)
	assert(game.run_state.owned_decks.size() == 1 and game.run_state.floor_deck_drops.is_empty())
	game.run_state.position = arrival
	game._use_current_map_tile(KEY_E)
	game._tick_portal_hold(game._portal_hold_started_ms + 1000)
	assert(game.run_state.position == front and not game.run_state.in_time_room)
	assert(game.run_state.floor_cards.size() == other_cards and not game._materialize_pending_floor_cards())
	var enemy: Vector2i = map.enemy_positions[0]
	var original_encounter: int = map.enemy_encounters[enemy]
	map.enemy_encounters[enemy] = -1
	game.run_state.time_paradox_upgraded_enemies = {"%d,%d" % [enemy.x, enemy.y]: true}
	game.run_state = bytes_to_var(var_to_bytes(game.run_state))
	Save.normalize_loaded_run(game.run_state, func(): return "테스트")
	assert(not game.run_state.has("time_paradox_upgraded_enemies"))
	assert(game.run_state.map.enemy_encounters[enemy] == original_encounter)
	game._try_move(gate)
	assert(game.run_state.in_time_room and game.run_state.gold == 0 and game.run_state.floor_deck_drops.is_empty())
	game._use_current_map_tile(KEY_E)
	game._tick_portal_hold(game._portal_hold_started_ms + 1000)
	_check_portal_opening(game)
	game.run_state.position = map.portal_positions[0] + Vector2i.UP
	game._use_current_map_tile(KEY_E)
	game._tick_portal_hold(game._portal_hold_started_ms + 1000)
	assert(game.run_state.position == map.safe_area_entries[1])
	assert(game.map_visual_motion.camera_position() == Vector2(game.run_state.position) + Vector2(0.5, 0.5))
	game.run_state.player_hp = 1
	game._try_move(game.run_state.position + Vector2i(1, -1))
	assert(game.run_state.player_hp == 1 and Rules.is_safe_area_tile(game.run_state.map, game.run_state.position))
	game._try_move(game.run_state.position + Vector2i(1, -1))
	assert(game.run_state.player_hp == game.run_state.max_hp)
	game.run_state.position = map.safe_portals[1] + Vector2i.LEFT
	game._on_map_tile_pressed(map.safe_portals[1])
	assert(game.screen_name == "map" and game.run_state.position == map.safe_portals[1] + Vector2i.LEFT)
	game.queue_free()
	await process_frame
	print("PASS rare setpieces: choice altars, three portals without loot, time-room entry and portal holds")
	quit()


func _check_portal_opening(game: Game) -> void:
	var floor_cards: Array = game.run_state.floor_cards.duplicate(true)
	var next_id: int = game.run_state.next_card_id
	game.screen_name = "battle"
	var first_enemy: Vector2i = game.run_state.map.enemy_positions[0]
	game.run_state.position = first_enemy
	game.run_state.encounter_position = first_enemy
	game.run_state.defeated_enemies = []
	game.battle_state = {"player_hp": game.run_state.max_hp, "enemies": []}
	game._finish_battle_win()
	assert(game.screen_name == "reward" and game.run_state.defeated_enemies.has(first_enemy))
	assert(game.run_state.region_battle_wins == 1 and game.run_state.map.region_exit_progress[1] == 1)
	assert(game.run_state.floor_cards == floor_cards and game.run_state.next_card_id == next_id)
	game.screen_name = "map"
	for portal in game.run_state.map.portal_positions:
		game.run_state.position = portal + Vector2i.UP
		game._on_map_tile_pressed(portal)
		assert(game.run_state.position == portal + Vector2i.UP, "All three portals stay closed before three wins")
	var enemy: Vector2i = game.run_state.map.enemy_positions[1]
	game.screen_name = "battle"
	game.run_state.position = enemy
	game.run_state.region_battle_wins = 2
	game.run_state.encounter_position = enemy
	game._finish_battle_win()
	assert(game.run_state.floor_cards == floor_cards and game.run_state.next_card_id == next_id)
	var entry: Vector2i = game.run_state.map.safe_area_entries[1]
	for portal in game.run_state.map.portal_positions:
		game.screen_name = "map"
		game.run_state.position = portal + Vector2i.UP
		game._on_map_tile_pressed(portal)
		assert(game.run_state.position == portal + Vector2i.UP)
		game._use_current_map_tile(KEY_E)
		game._tick_portal_hold(game._portal_hold_started_ms + 1000)
		assert(game.run_state.position == entry)
