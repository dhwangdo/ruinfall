extends SceneTree

const Area = preload("res://scripts/deck_case_drop_area.gd")
const Storage = preload("res://scripts/deck_storage_service.gd")
const Payload := {"kind": "deck-case", "source_area": "owned", "deck_id": "a"}

class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		_install_theme()
	func _process(_delta: float) -> void:
		pass
	func _save_run() -> bool:
		return true


func _initialize() -> void:
	run.call_deferred()


func motion(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event)


func run() -> void:
	root.size = Vector2i(1280, 820)
	var game := Game.new()
	root.add_child(game)
	game.size = Vector2(root.size)
	var cards := []
	for index in 6:
		cards.append({"id": index + 1, "name": "카드%d" % index, "rarity": "rare" if index < 2 else "special",
			"cost": 1, "edition_bound": index == 2})
	var a := {"id": "a", "name": "A", "capacity": 10, "rare_slot_capacity": 2, "editions": ["freeEdit"], "cards": cards}
	var b := {"id": "b", "name": "B", "capacity": 3, "rare_slot_capacity": 1, "editions": [], "cards": []}
	game.run_state = {"map": {}, "position": Vector2i.ZERO, "active_deck_id": "a", "deck": cards.duplicate(true),
		"owned_decks": [a, b], "inventory_cards": [], "inventory_consumables": [], "floor_cards": [],
		"floor_deck_drops": [], "floor_consumable_drops": []}
	game._show_deck()
	for frame in 6:
		await process_frame
	var target: Control
	for panel in game.deck_editor_overlay.find_children("*", "PanelContainer", true, false):
		if panel.get_script() == Area and panel.deck_drop_target.get("deck_id") == "b":
			target = panel
	assert(is_instance_valid(target))
	var point := target.get_global_rect().get_center()
	game.force_drag(Payload.duplicate(), null)
	motion(point)
	await create_timer(0.72).timeout
	assert(target._progress == 1.0, "Long hover did not arm")
	assert(game.run_state.deck.size() == 6 and game.run_state.owned_decks[1].cards.is_empty())
	motion(point - Vector2(0, 145))
	await process_frame
	assert(target._progress == 0 and target._hover_source.is_empty())
	motion(point)
	await create_timer(0.72).timeout
	assert(target._progress == 1.0)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = point
	release.pressed = false
	root.push_input(release)
	await process_frame
	var decks: Array = game.run_state.owned_decks
	var ids := func(card): return card.id
	assert(decks[0].id == "a" and decks[1].cards.map(ids) == [1, 4, 5], str(decks))
	assert(decks[0].cards.map(ids) == [2, 3, 6] and game.run_state.deck == decks[0].cards)
	var short := Area.new()
	game.add_child(short)
	short.deck_drop_callback = Callable(Storage, "on_deck_case_dropped").bind(game)
	short.deck_drop_target = {"area": "owned", "deck_id": "b"}
	short._drop_data(Vector2.ZERO, Payload)
	assert(game.run_state.owned_decks[0].id == "b" and game.run_state.deck.map(ids) == [2, 3, 6])
	Storage.on_deck_case_dropped({"area": "owned", "deck_id": "a", "transfer_cards": true},
		{"kind": "deck-case", "source_area": "owned", "deck_id": "b"}, game)
	assert(game.run_state.deck.map(ids) == [2, 3, 6])
	game.queue_free()
	await process_frame
	print("PASS: real deck hover, leave, release, capacity, rare slots, bound and locked cards, quick swap")
	quit()
