extends SceneTree

const Editions = preload("res://scripts/deck_editions.gd")
const Heading = preload("res://scripts/deck_case_heading.gd")
const CardView = preload("res://scripts/deck_card_view.gd")
const EditorView = preload("res://scripts/deck_editor_view.gd")

class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		pass
	func _process(_delta: float) -> void:
		pass
	func _show_deck() -> void:
		pass


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	root.add_child(game)
	var normal := {"id": 1, "name": "normal", "rarity": "basic", "cost": 1}
	var rare := {"id": 2, "name": "rare", "rarity": "rare", "cost": 1}
	var bound := {"id": 3, "rarity": "legendary", "edition_bound": true}
	game.run_state = {"map": {}, "position": Vector2i.ZERO, "active_deck_id": "free",
		"deck": [normal, rare, bound], "inventory_cards": [], "inventory_consumables": [],
		"owned_decks": [
			{"id": "free", "editions": ["freeEdit"], "capacity": 20, "rare_slot_capacity": 3, "cards": [normal, rare, bound]},
			{"id": "locked", "capacity": 20, "rare_slot_capacity": 3, "cards": []},
		]}
	game._begin_deck_editor_session()
	assert(game._can_transfer_deck_card(rare, false, "free"))
	assert(not game._can_transfer_deck_card(rare, false, "locked"))
	assert(not game._can_transfer_deck_card(bound, false, "free"))
	game._move_deck_card_to_inventory(2, "free")
	assert(game.run_state.inventory_cards.size() == 1 and game.run_state.inventory_cards[0].id == 2)
	game.run_state.map = {"safe_area_entries": {0: Vector2i(99, 23)}}
	game.run_state.position = Vector2i(101, 23)
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	EditorView._on_owned_deck_card_gui_input(right_click, game, "free", normal, true)
	assert(game.run_state.floor_cards.size() == 1 and game.deck_editor_pending_removals.is_empty())
	assert(game.run_state.floor_cards[0].card.id == 1 and game.run_state.inventory_cards.size() == 1)
	game.run_state.position = Vector2i.ZERO
	game._move_external_card_to_deck(2, "inventory", "free")
	assert(game.run_state.inventory_cards.is_empty())
	game._move_card_between_decks_by_id(2, "free", "locked")
	assert(game.run_state.owned_decks[1].cards.size() == 1)
	assert(not game._can_transfer_deck_card(rare, false, "locked"))
	game.free()
	var heading := Heading.new()
	heading.configure("free", ["freeEdit"], 1, 20)
	assert(not heading.find_child("DeckCaseLockTooltip", true, false))
	assert(heading.find_child("DeckCaseEditions", true, false).get_child_count() == 1)
	heading.free()
	var royal := {"capacity": 20, "rare_slot_capacity": 1, "editions": ["royal"], "cards": [normal, rare]}
	assert(Editions.rare_slot_capacity(royal) == 20)
	var view := CardView.create(royal)
	var empty := 0
	var cards := 0
	for item in view.items:
		assert(item.kind not in ["normal-slot", "divider"])
		if item.kind == "rare-slot":
			assert(item.slot == empty)
			empty += 1
		elif item.kind == "card":
			cards += item.group.card_ids.size()
	assert(empty == 18 and cards == 2)
	print("PASS: free edit outside safety, locked/bound guards, edition heading, Royal capacity and occupied slot layout")
	quit()
