extends SceneTree

const Rules = preload("res://scripts/map_rules.gd")
const Storage = preload("res://scripts/deck_storage_service.gd")
const MapView = preload("res://scripts/map_view.gd")
const Travel = preload("res://scripts/map_travel.gd")
const SEED := 103 # Region 3 has both the fork and the lake.

class AudioLog extends "res://scripts/game_audio.gd":
	var hits := 0

	func effect(sound: String) -> void:
		if sound == "player_hit":
			hits += 1

class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		set_process(false)

	func _save_run() -> bool:
		return true

	func _write_run_checkpoint() -> bool:
		return true

	func _show_map() -> void:
		pass

	func _show_defeat(reason: String) -> void:
		assert(reason == "수은의 호수에서 쓰러졌습니다.")
		screen_name = "defeat"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var map := Rules.create_empty_map(SEED)
	await Rules.generate_region(map, 3, SEED)
	var game := Game.new()
	var audio := AudioLog.new()
	game.game_audio = audio
	root.add_child(game)
	game.screen_name = "map"
	game.run_state = {"map_seed": SEED, "map": map, "position": Rules.START, "gold": 0,
		"player_hp": 31, "max_hp": 70, "defeated_enemies": [], "deck": [], "floor_cards": [],
		"next_card_id": 1, "inventory_cards": []}
	var heal := Vector2i.ZERO
	var reward := Vector2i.ZERO
	for pos in map.choice_altar_tiles:
		if map.choice_altar_tiles[pos].group_id == "fork-r3":
			if map.room_types.get(pos) == "heal":
				heal = pos
			else:
				reward = pos
	assert(heal != Vector2i.ZERO and reward != Vector2i.ZERO)
	var center := Vector2i.ZERO
	var islands: Array[Vector2i] = []
	var ordinary := 0
	for spawn in map.floor_card_spawns:
		if spawn.get("altar_tier") == "lake":
			if spawn.rarity == "rare":
				islands.append(spawn.pos)
			else:
				center = spawn.pos
		elif spawn.get("choice_group", "").is_empty() and spawn.rarity != "gate_key":
			ordinary += 1
	assert(islands.size() == 2 and islands[0] != islands[1])
	var water_count: int = map.room_types.values().count("mercury")
	assert(ordinary == 22 and water_count >= 50 and water_count < 78)
	for tile in map.walkable:
		assert(not map.chasms.has(tile))
	assert(game._materialize_pending_floor_cards())
	var state: Dictionary = game.run_state.duplicate(true)
	game.run_state.position = reward
	Storage.collect_floor_cards(game)
	assert(game.run_state.inventory_cards[0].rarity == "rare")
	assert(map.room_types[heal] == "empty" and map.consumed_choice_altars["fork-r3"])
	game.run_state = state
	map = state.map
	state.position = heal + (reward - heal).sign()
	game._try_move(heal)
	assert(state.position != heal)
	assert(state.player_hp == 45 and map.room_types[heal] == "empty")
	assert(not state.floor_cards.any(func(drop): return drop.get("choice_group") == "fork-r3"))
	assert(map.consumed_choice_altars["fork-r3"])
	var entry := Vector2i.ZERO
	for d in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		if Rules.is_walkable(map, center + d * 5):
			entry = center + d * 5
	assert(entry != Vector2i.ZERO)
	state.position = entry
	Rules.reveal_visible(map, entry, 6)
	var view := MapView.new()
	game.add_child(view)
	game.active_map_view = view
	view.configure(map, entry, [], Vector2(entry) + Vector2(0.5, 0.5), 65.0, state.floor_cards)
	await process_frame
	await process_frame
	assert(Travel.find_enemy_avoiding_route(map, entry, center, []).is_empty())
	var step := (center - entry).sign()
	assert(not Travel._is_known_safe_tile(map, entry + step, {}))
	for i in [1, 2, 3, 4, 5]:
		game._try_move(entry + step * i)
	assert(state.position == center and state.player_hp == 41)
	assert(state.steps_taken == 5)
	assert(audio.hits == 4)
	assert(view._mercury_flash > 0.0)
	Storage.collect_floor_cards(game)
	assert(state.inventory_cards[0].rarity == "permanent" and state.inventory_cards[0].tier == 3)
	for i in [4, 3, 2, 1, 0]:
		game._try_move(entry + step * i)
	assert(state.position == entry and state.player_hp == 37)
	for island in islands:
		var path: Array[Vector2i] = [entry]
		if Vector2(island - center).dot(Vector2(step)) > 0:
			for i in range(1, 5):
				path.append(entry + step * i)
		var diagonal := (island - entry).sign()
		for i in range(3):
			path.append(path.back() + diagonal)
		for pos in path.slice(1):
			game._try_move(pos)
		assert(state.position == island and not map.room_types.has(island))
		Storage.collect_floor_cards(game)
		assert(state.inventory_cards.back().rarity == "rare")
		path.reverse()
		for pos in path.slice(1):
			game._try_move(pos)
	assert(state.player_hp == 21 and state.inventory_cards.size() == 3)
	state.player_hp = 1
	game._try_move(entry + step)
	assert(game.screen_name == "defeat")
	game.free()
	print("PASS: both fork outcomes, 22 ordinary cards, manual lake travel, reward and lethal damage")
	quit()
