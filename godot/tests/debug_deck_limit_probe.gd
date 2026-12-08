extends SceneTree

const Selector = preload("res://scripts/map_deck_selector_trigger.gd")

class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		pass
	func _process(_delta: float) -> void:
		pass
	func _show_deck() -> void:
		pass
	func _show_map() -> void:
		pass
	func _save_run() -> bool:
		return true


func _init() -> void:
	run.call_deferred()


func run() -> void:
	var game := Game.new()
	game.run_state = {"position": Vector2i.ZERO, "owned_decks": [], "floor_deck_drops": []}
	for index in range(101):
		game.run_state.floor_deck_drops.append({"x": 0, "y": 0,
			"deck": {"id": str(index), "name": "deck " + str(index), "cards": []}})
	assert(game._owned_deck_limit() == 3)
	for index in range(4):
		game._pick_up_floor_deck(str(index))
	assert(game.run_state.owned_decks.size() == 3)
	var normal_selector := Selector.new()
	root.add_child(normal_selector)
	normal_selector.configure("deck 0", 0, 20, game.run_state.owned_decks, game._owned_deck_limit(), "0")
	assert(normal_selector._menu._slot_count == 3 and normal_selector._menu._entries.size() == 3)
	# Existing four-deck saves can still select the fourth deck.
	var old_deck: Dictionary = game.run_state.floor_deck_drops.pop_front().deck
	game.run_state.owned_decks.append(old_deck)
	game._pick_up_floor_deck("4")
	assert(game.run_state.owned_decks.size() == 4)
	normal_selector.configure("deck 3", 0, 20, game.run_state.owned_decks, game._owned_deck_limit(), "3")
	assert(normal_selector._menu._slot_count == 4 and normal_selector._menu._entries.size() == 4)
	normal_selector.free()
	game.map_debug_controller.session.active = true
	assert(game._owned_deck_limit() == 100)
	for index in range(4, 101):
		game._pick_up_floor_deck(str(index))
	assert(game.run_state.owned_decks.size() == 100 and game.run_state.floor_deck_drops.size() == 1)
	# Turning debug off preserves existing decks but prohibits further pickup.
	game.map_debug_controller.session.active = false
	game._collect_floor_deck_drops()
	assert(game.run_state.owned_decks.size() == 100 and game.run_state.floor_deck_drops.size() == 1)
	var selector := Selector.new()
	root.add_child(selector)
	selector.configure("deck 0", 0, 20, game.run_state.owned_decks, 100, "0")
	assert(selector._large_deck_menu.item_count == 100)
	assert(selector._menu._slot_count == 4, "do not construct 100 radial entries")
	selector.free()
	game.run_state.owned_decks = []
	game.map_debug_controller.session.active = true
	for index in range(101):
		game.run_state.floor_deck_drops.append({"x": 0, "y": 0,
			"deck": {"id": "bulk" + str(index), "cards": []}})
	game._collect_floor_deck_drops()
	assert(game.run_state.owned_decks.size() == 100)
	_check_inventory_limit(game)
	game.free()
	await process_frame
	print("PASS: three ordinary deck slots, 100 debug slots, 12 shared inventory slots, and retained overflow")
	quit()


func _check_inventory_limit(game: Game) -> void:
	game.map_debug_controller.session.active = false
	game.run_state = {
		"position": Vector2i.ZERO,
		"inventory_cards": [],
		"inventory_consumables": [{"id": 11}],
		"floor_cards": [{"x": 0, "y": 0, "card": {"id": 12}}],
		"floor_consumable_drops": [{"x": 0, "y": 0, "consumable": {"id": 16}}],
	}
	for id in range(1, 11):
		game.run_state.inventory_cards.append({"id": id})
	assert(game._inventory_space_available() == 1)
	game._quick_pick_up_floor_items()
	assert(game._inventory_item_count() == 12 and game._inventory_space_available() == 0)
	assert(game.run_state.floor_cards.is_empty() and game.run_state.floor_consumable_drops.size() == 1)
	for id in range(13, 16):
		game.run_state.inventory_cards.append({"id": id})
	game._quick_pick_up_floor_items()
	assert(game._inventory_item_count() == 15 and game.run_state.floor_consumable_drops.size() == 1)
