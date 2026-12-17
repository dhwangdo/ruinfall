extends SceneTree

const Map = preload("res://scripts/map_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Battle = preload("res://scripts/battle_rules.gd")
const Storage = preload("res://scripts/deck_storage_service.gd")
const Save = preload("res://scripts/run_save.gd")
const Mirror = preload("res://scripts/mirror_room.gd")

class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		set_process(false)

	func _save_run() -> bool:
		Save.sync_active_deck(run_state)
		return true

	func _show_map() -> void:
		pass

	func _show_deck() -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := Game.new()
	root.add_child(game)
	game.screen_name = "map"
	var map := Map.create_empty_map(1901)
	var state := {"map": map, "position": Map.REGION_ONE_START, "deck": [], "active_deck_id": "test",
		"owned_decks": [{"id": "test", "capacity": 20, "cards": []}],
		"floor_cards": [], "inventory_cards": [], "next_card_id": 1}
	game.run_state = state
	for region in range(1, 8):
		Map.generate_region(map, region, 1901)
		assert(game._materialize_pending_floor_cards())
		assert(not game._materialize_pending_floor_cards())
		var keys: Array = state.floor_cards.filter(func(drop):
			return drop.card.effect == "gate_key" and Map.region_index_at(Vector2i(drop.x, drop.y)) == region)
		assert(keys.size() == 2 and keys[0].card.id != keys[1].card.id)
		for drop in keys:
			var tile := Vector2i(drop.x, drop.y)
			assert(Map.is_walkable(map, tile) and not map.room_types.has(tile))
			assert(not map.gates.has(tile) and not map.enemy_encounters.has(tile))
			assert(not map.floor_deck_spawn_positions.has(tile) and not map.service_slot_tiles.has(tile))
			assert(state.floor_cards.filter(func(d): return Vector2i(d.x, d.y) == tile).size() == 1)
	var drop: Dictionary = state.floor_cards.filter(func(d): return d.card.effect == "gate_key")[0]
	var key: Dictionary = drop.card
	assert(key.name == "열쇠" and key.cost == 0 and key.permanent_origin_id == key.id)
	assert(key.use_mode == "targeted")
	var old_key := key.merged({"use_mode": "untargeted", "description": "old"}, true)
	Save._update_saved_cards({"inventory_cards": [old_key]})
	assert(old_key == key)
	var tile := Vector2i(drop.x, drop.y)
	var center := tile + Vector2i.RIGHT
	map.mirror_rooms[center] = false
	state.position = center + Vector2i.RIGHT
	assert(Mirror.try_pickup(game))
	var copy: Dictionary = state.inventory_cards[0]
	assert(copy.id != key.id and copy.permanent_origin_id == copy.id)
	state.position = tile
	Storage.collect_floor_cards(game)
	assert(state.inventory_cards.size() == 2)
	var foe := {"name": "Dummy", "hp": 50, "max_hp": 50, "actions": [{"damage": 0}]}
	var fight := Battle.start_battle(state.deck, 70, foe, 70)
	assert(Battle.play_source_card(fight, key.id).is_empty())
	Storage.move_external_card_to_deck(game, key.id, "inventory", "test")
	Storage.finish_session(game)
	assert(state.inventory_cards == [copy] and state.deck.size() == 1)
	fight = Battle.start_battle(state.deck, 70, foe, 70)
	assert(fight.hand.size() == 1 and fight.hand[0].id == key.id, str([state.deck, fight.hand, fight.piles, key.id]))
	# At 51/120 Death Sentence is legal, but the key must stay in hand.
	fight.enemies.append(foe.merged({"hp": 51, "max_hp": 120}, true))
	fight.enemies[0].physical_block = 80
	fight.piles = [[Catalog.create_god_heart(501)], [], []]
	var energy: int = fight.energy
	var rejected := Battle.play_card(Battle.select_enemy_target(fight, 1), key.id)
	assert(rejected.hand.size() == 1 and not rejected.has("permanent_consumed"))
	assert(rejected.enemies[1].hp == 51 and rejected.energy == energy)
	fight = Battle.play_card(fight, key.id)
	assert(fight.energy == energy and fight.enemies[0].hp == 0 and fight.enemies[1].hp == 51)
	assert(fight.permanent_consumed == {key.id: true})
	assert(fight.hand.is_empty() and fight.piles[0].size() == 1 and fight.pending_pile_draw_count == 0)
	Save.consume_permanent_cards(state, fight.permanent_consumed, {})
	assert(state.deck.is_empty() and state.owned_decks[0].cards.is_empty() and state.inventory_cards == [copy])
	var restored: Dictionary = bytes_to_var(var_to_bytes(state))
	Save.normalize_loaded_run(restored, func(): return "탐험가")
	game.run_state = restored
	assert(not game._materialize_pending_floor_cards() and restored.inventory_cards == [copy])
	assert(restored.deck.is_empty() and restored.owned_decks[0].cards.is_empty())
	var gate: Vector2i = restored.map.gates.keys()[0]
	var approach := Vector2i.ZERO
	for direction in Map.MOVE_EIGHT_DIRECTIONS:
		if Map.is_walkable(restored.map, gate + direction):
			approach = gate + direction
			break
	assert(approach != Vector2i.ZERO)
	restored.position = approach
	game._resolve_gate_option(gate, restored.map.gates[gate].options[0])
	assert(restored.inventory_cards.is_empty() and restored.map.gates[gate].opened)
	var reopened: Dictionary = bytes_to_var(var_to_bytes(restored))
	Save.normalize_loaded_run(reopened, func(): return "탐험가")
	assert(reopened.map.gates[gate].opened and reopened.inventory_cards.is_empty())
	game.free()
	print("PASS: two keys per region, mirror copy, old save, 50 HP execution, rejection, permanent removal and gate save")
	quit()
