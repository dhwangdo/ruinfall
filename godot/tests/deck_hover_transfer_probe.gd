extends SceneTree

const Area = preload("res://scripts/deck_case_drop_area.gd")
const DragButton = preload("res://scripts/deck_case_drag_button.gd")
const BattleCardDragSource = preload("res://scripts/battle_card_drag_source.gd")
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


func release_at(point: Vector2) -> void:
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = point
	release.global_position = point
	release.pressed = false
	root.push_input(release)


func _find_deck_panel(game: Game, deck_id: String) -> Control:
	for panel in game.deck_editor_overlay.find_children("*", "PanelContainer", true, false):
		if panel.get_script() == Area and panel.deck_drop_target.get("area") == "owned" \
				and panel.deck_drop_target.get("deck_id") == deck_id:
			return panel
	return null


func _find_floor_panel(game: Game) -> Control:
	for panel in game.deck_editor_overlay.find_children("*", "PanelContainer", true, false):
		if panel.get_script() == Area and panel.deck_drop_target.get("area") == "floor":
			return panel
	return null


func run() -> void:
	root.size = Vector2i(1280, 820)
	var game := Game.new()
	root.add_child(game)
	game.size = Vector2(root.size)
	var cards := []
	for index in 6:
		cards.append({"id": index + 1, "name": "카드%d" % index, "rarity": "rare" if index < 2 else "special",
			"cost": 1, "edition_bound": index == 2})
	var b_existing := {"id": 99, "name": "기존카드", "rarity": "special", "cost": 1, "edition_bound": true}
	var a := {"id": "a", "name": "A", "capacity": 10, "rare_slot_capacity": 2, "editions": ["freeEdit"], "cards": cards}
	var b := {"id": "b", "name": "B", "capacity": 4, "rare_slot_capacity": 1, "editions": [], "cards": [b_existing]}
	var floor_card := {"id": 200, "name": "바닥카드", "rarity": "special", "cost": 1}
	game.run_state = {"map": {}, "position": Vector2i.ZERO, "active_deck_id": "a", "deck": cards.duplicate(true),
		"owned_decks": [a, b], "inventory_cards": [], "inventory_consumables": [],
		"floor_cards": [{"x": 0, "y": 0, "card": floor_card}],
		"floor_deck_drops": [], "floor_consumable_drops": []}
	game._show_deck()
	for frame in 6:
		await process_frame
	var target := _find_deck_panel(game, "b")
	assert(is_instance_valid(target), "Target deck B panel not found")
	var header_button: Button
	for btn in target.find_children("*", "Button", true, false):
		if btn.get_script() == DragButton:
			header_button = btn
			break
	assert(is_instance_valid(header_button), "Header drag button not found in deck B")
	var b_card_widget: Control
	for widget in target.find_children("*", "PanelContainer", true, false):
		if widget.get_script() == BattleCardDragSource:
			b_card_widget = widget
			break
	assert(is_instance_valid(b_card_widget), "Bound card widget not found in deck B")

	var header_point := header_button.get_global_rect().get_center()
	var card_point := b_card_widget.get_global_rect().get_center()
	var right_empty_point := Vector2(target.get_global_rect().end.x - 40.0, target.get_global_rect().get_center().y)
	var outside_point := Vector2(target.get_global_rect().position.x + 20.0, target.get_global_rect().position.y - 160.0)

	# 1. Hover over left header -> immediate swap zone, no hold needed.
	game.force_drag(Payload.duplicate(), null)
	motion(header_point)
	await process_frame
	assert(target.drag_hover_valid and target._hover_zone == "swap",
		"Expected swap hover on header, got valid=%s zone=%s" % [target.drag_hover_valid, target._hover_zone])

	# 2. Move right onto a bound card inside deck B -> immediate transfer zone.
	motion(card_point)
	await process_frame
	assert(target.drag_hover_valid and target._hover_zone == "transfer",
		"Expected transfer hover on card widget, got valid=%s zone=%s" % [target.drag_hover_valid, target._hover_zone])

	# 3. Move further right onto empty card slots -> still transfer zone.
	motion(right_empty_point)
	await process_frame
	assert(target.drag_hover_valid and target._hover_zone == "transfer",
		"Expected transfer hover on right empty area, got valid=%s zone=%s" % [target.drag_hover_valid, target._hover_zone])

	# 4. Leave target row -> highlight resets cleanly.
	motion(outside_point)
	await process_frame
	assert(not target.drag_hover_valid and target._hover_zone.is_empty(),
		"Expected highlight reset after leaving target, got valid=%s zone=%s" % [target.drag_hover_valid, target._hover_zone])

	# 5. Drop directly on top of deck B's bound card widget -> transfers eligible cards immediately.
	motion(card_point)
	await process_frame
	release_at(card_point)
	await process_frame
	var decks: Array = game.run_state.owned_decks
	var ids := func(card): return card.id
	assert(decks[0].id == "a" and decks[1].cards.map(ids) == [99, 1, 4, 5], str(decks))
	assert(decks[0].cards.map(ids) == [2, 3, 6] and game.run_state.deck == decks[0].cards)

	# 6. Drop directly on top of deck B's left header button -> swaps deck positions immediately.
	for frame in 4:
		await process_frame
	target = _find_deck_panel(game, "b")
	assert(is_instance_valid(target))
	header_button = null
	for btn in target.find_children("*", "Button", true, false):
		if btn.get_script() == DragButton:
			header_button = btn
			break
	assert(is_instance_valid(header_button))
	header_point = header_button.get_global_rect().get_center()
	game.force_drag(Payload.duplicate(), null)
	motion(header_point)
	await process_frame
	assert(target.drag_hover_valid and target._hover_zone == "swap")
	release_at(header_point)
	await process_frame
	assert(game.run_state.owned_decks[0].id == "b" and game.run_state.owned_decks[1].id == "a")
	assert(game.run_state.active_deck_id == "b" and game.run_state.deck.map(ids) == [99, 1, 4, 5])
	assert(game.run_state.owned_decks[1].cards.map(ids) == [2, 3, 6])

	# 7. Drop owned deck onto a card widget in the floor row -> drops deck to floor.
	for frame in 4:
		await process_frame
	var floor_panel := _find_floor_panel(game)
	assert(is_instance_valid(floor_panel))
	var floor_card_widget: Control
	for widget in floor_panel.find_children("*", "PanelContainer", true, false):
		if widget.get_script() == BattleCardDragSource:
			floor_card_widget = widget
			break
	assert(is_instance_valid(floor_card_widget))
	var floor_card_point := floor_card_widget.get_global_rect().get_center()
	game.force_drag({"kind": "deck-case", "source_area": "owned", "deck_id": "b"}, null)
	motion(floor_card_point)
	await process_frame
	assert(floor_panel.drag_hover_valid and floor_panel._hover_zone == "full")
	release_at(floor_card_point)
	await process_frame
	assert(game.run_state.owned_decks.size() == 1 and game.run_state.owned_decks[0].id == "a")
	assert(game.run_state.active_deck_id == "a" and game.run_state.deck.map(ids) == [2, 3, 6])
	assert(game.run_state.floor_deck_drops.size() == 1 and game.run_state.floor_deck_drops[0].deck.id == "b")

	game.queue_free()
	await process_frame
	print("PASS: spatial deck swap (left header), immediate card transfer (right cards/widgets), floor drop")
	quit()
