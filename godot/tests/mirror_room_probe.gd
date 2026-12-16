extends SceneTree

const Rules = preload("res://scripts/map_rules.gd")
const Mirror = preload("res://scripts/mirror_room.gd")
const Save = preload("res://scripts/run_save.gd")
const View = preload("res://scripts/map_view.gd")

class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		set_process(false)

	func _save_run() -> bool:
		return true

	func _show_map() -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var map := Rules.create_empty_map(101)
	var chunk := Rules.create_empty_map(101)
	await Rules.generate_region(chunk, 5, 101)
	Rules.merge_region_chunk(map, chunk, 5)
	assert(map.mirror_rooms.size() == 1)
	var center: Vector2i = map.mirror_rooms.keys()[0]
	var source := center + Vector2i(-2, 1)
	var image := Mirror.reflection(center, source)
	assert(Mirror.reflection(center, image) == source)
	for y in range(-2, 3):
		for x in range(-2, 3):
			assert(map.walkable.has(center + Vector2i(x, y)))
	var game := Game.new()
	root.add_child(game)
	game.screen_name = "map"
	var card := {"id": 12, "name": "시험", "rarity": "permanent", "permanent_origin_id": 12, "cost": 0}
	var deck := {"id": "original", "name": "원본", "capacity": 20, "editions": ["giftFromFuture"],
		"cards": [card.duplicate(true), {"id": 13, "name": "일반", "rarity": "special"}]}
	var state := {"map": map, "map_seed": 101, "position": image, "inventory_consumables": [],
		"floor_consumable_drops": [], "owned_decks": [], "deck": [], "inventory_cards": [],
		"floor_cards": [], "floor_deck_drops": [], "next_card_id": 100, "next_consumable_id": 6}
	game.run_state = state
	var view := View.new()
	game.add_child(view)
	game.active_map_view = view
	Rules.reveal_visible(map, center, 6)
	for i in range(3):
		state.floor_cards.append({"x": source.x, "y": source.y, "card": card.duplicate(true)})
	view.configure(map, source, [], Vector2(center) + Vector2(0.5,0.5), 80.0, state.floor_cards)
	await process_frame
	await process_frame
	assert(view._mirror_items[center][source].size() == 3)
	game._on_map_tile_pressed(image)
	game._quick_pick_up_floor_items()
	assert(not map.mirror_rooms[center] and state.inventory_cards.is_empty() and state.next_card_id == 100)
	state.floor_cards.resize(1)
	state.floor_deck_drops.append({"x": source.x, "y": source.y, "deck": deck})
	game._use_current_map_tile()
	assert(not map.mirror_rooms[center] and state.owned_decks.is_empty())
	state.floor_cards.clear()
	for i in range(game.MAX_OWNED_DECKS):
		state.owned_decks.append({"id": str(i)})
	game._quick_pick_up_floor_items()
	assert(not map.mirror_rooms[center] and state.next_card_id == 100)
	state.owned_decks.clear()
	state.floor_cards.append({"x": source.x, "y": source.y - 1, "card": card})
	view.configure(map, image, [], Vector2(center) + Vector2(0.5,0.5), 80.0, state.floor_cards, state.floor_deck_drops)
	await process_frame
	await process_frame
	var before := state.duplicate(true)
	game._on_map_tile_pressed(image)
	assert(map.mirror_rooms[center] and state.owned_decks.size() == 1)
	var copy: Dictionary = state.owned_decks[0]
	assert(copy.id != deck.id and copy.editions == deck.editions and copy.cards.size() == 2)
	assert(copy.cards[0].id == 100 and copy.cards[0].permanent_origin_id == 100 and copy.cards[1].id == 101)
	copy.cards.clear()
	assert(deck.cards.size() == 2 and state.floor_deck_drops.size() == 1)
	game.run_state = bytes_to_var(var_to_bytes(state))
	Save.normalize_loaded_run(game.run_state, func(): return "test")
	game.run_state.position = image + Vector2i.UP
	game._quick_pick_up_floor_items()
	assert(game.run_state.map.mirror_rooms[center] and game.run_state.inventory_cards.is_empty())
	game.run_state = before
	before.position = image + Vector2i.UP
	for i in range(game.INVENTORY_CAPACITY):
		before.inventory_cards.append({"id": i})
	game._quick_pick_up_floor_items()
	assert(not before.map.mirror_rooms[center])
	before.inventory_cards.clear()
	game._quick_pick_up_floor_items()
	game._quick_pick_up_floor_items()
	assert(before.inventory_cards.size() == 1 and before.inventory_cards[0].id == 100)
	assert(before.floor_cards.size() == 1 and before.map.mirror_rooms[center])
	game.free()
	print("PASS: mirror geometry, stacked items, capacity, deck deep copy, lineage, reload and single claim")
	quit()
