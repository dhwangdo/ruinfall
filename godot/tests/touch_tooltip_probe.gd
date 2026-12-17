extends SceneTree

const Rules = preload("res://scripts/map_rules.gd")
const Gates = preload("res://scripts/map_gate_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Bindings = preload("res://scripts/tooltip_bindings.gd")


class Game extends "res://scripts/main.gd":
	var tapped_tiles: Array[Vector2i] = []

	func _ready() -> void:
		_install_theme()

	func _on_map_tile_pressed(destination: Vector2i) -> void:
		tapped_tiles.append(destination)


func _initialize() -> void:
	_run.call_deferred()


func _touch(point: Vector2, pressed: bool, index := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _drag(point: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = 0
	event.position = point
	event.relative = relative
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _hold() -> void:
	await create_timer(Game.TOUCH_INSPECTION_DELAY + 0.12).timeout


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280, 820)
	Input.emulate_mouse_from_touch = true
	var game := Game.new()
	game.size = Vector2(root.size)
	root.add_child(game)
	var player := Vector2i(26, Rules.REGION_STRIDE + 22)
	var deck_tile := player + Vector2i(3, 0)
	var enemy_tile := player + Vector2i(0, 2)
	var gate_tile := player + Vector2i(-3, 0)
	var card_tile := player + Vector2i(2, -2)
	var map := Rules.create_empty_map(123)
	for y in range(player.y - 4, player.y + 5):
		for x in range(player.x - 5, player.x + 6):
			map.walkable[Vector2i(x, y)] = true
	map.enemy_positions.append(enemy_tile)
	map.enemy_encounters[enemy_tile] = 1
	map.gates[gate_tile] = Gates.create_gate(gate_tile, 1)
	Rules.ensure_enemy_states(map, [])
	Rules.reveal_visible(map, player)
	assert(Rules.has_direct_sight_history(map, deck_tile))
	var card := Catalog._make_card(Catalog.BASIC_CARDS[0], 1)
	var deck := {"id": "mobile-test", "name": "미리보기 덱", "capacity": 20, "cards": [card]}
	game.run_state = {"map": map, "map_seed": 123, "position": player, "deck": [card],
		"owned_decks": [deck], "active_deck_id": deck.id, "defeated_enemies": [], "player_hp": 70, "max_hp": 70,
		"floor_cards": [{"x": card_tile.x, "y": card_tile.y, "card": card}],
		"floor_deck_drops": [{"x": deck_tile.x, "y": deck_tile.y, "deck": deck}], "inventory_cards": []}
	game.map_camera_center = Vector2(player) + Vector2(0.5, 0.5)
	game._show_map()
	for frame in range(4):
		await process_frame
	var view := game.active_map_view as PortMapView
	var deck_point := view.gate_anchor_global_rect(deck_tile).get_center()
	_touch(deck_point, true)
	await _hold()
	assert(is_instance_valid(game.active_map_deck_preview))
	_touch(deck_point, false)
	await process_frame
	assert(game.tapped_tiles.is_empty() and is_instance_valid(game.active_map_deck_preview))
	var cards := game.active_map_deck_preview.find_child("DeckCards", true, false) as Control
	var compact := cards.get_child(0).get_child(0) as Control
	var compact_point := compact.get_global_rect().get_center()
	_touch(compact_point, true)
	await _hold()
	assert(is_instance_valid(game.active_card_hover_preview) and is_instance_valid(game.active_map_deck_preview))
	_touch(compact_point, false)

	var card_point := view.gate_anchor_global_rect(card_tile).get_center()
	_touch(card_point, true)
	await _hold()
	assert(is_instance_valid(game.active_card_hover_preview) and not is_instance_valid(game.active_map_deck_preview))
	_touch(card_point, false)
	var gate_point := view.gate_anchor_global_rect(gate_tile).get_center()
	_touch(gate_point, true)
	await _hold()
	assert(game.active_gate_hover_tooltip == null and game.gate_hover_pinned)
	assert(view._focused_gate == gate_tile and not view._gate_can_open)
	_touch(gate_point, false)
	assert(game.tapped_tiles.is_empty())

	var enemy_point := (view.get_global_transform_with_canvas() * (view._enemy_hover_targets[0].rect as Rect2)).get_center()
	_touch(enemy_point, true)
	await _hold()
	_touch(enemy_point, false)
	assert(not view._enemy_hover_rows.is_empty() and not is_instance_valid(game.active_gate_hover_tooltip))
	assert(view._focused_gate == Vector2i(-1, -1))
	assert(game.tapped_tiles.is_empty())

	_touch(deck_point, true)
	_touch(deck_point, false)
	await _hold()
	assert(game.tapped_tiles == [deck_tile] and not is_instance_valid(game.active_map_deck_preview))
	_touch(deck_point, true)
	_drag(deck_point + Vector2(25, 0), Vector2(25, 0))
	await _hold()
	_touch(deck_point + Vector2(25, 0), false)
	assert(game.tapped_tiles == [deck_tile] and not is_instance_valid(game.active_map_deck_preview))
	_touch(deck_point, true)
	_touch(deck_point + Vector2(40, 0), true, 1)
	await _hold()
	_touch(deck_point + Vector2(40, 0), false, 1)
	_touch(deck_point, false)
	assert(game.tapped_tiles == [deck_tile] and not is_instance_valid(game.active_map_deck_preview))

	game._clear_screen()
	game.screen_name = "battle"
	var card_widget := game._card_widget(card)
	card_widget.position = Vector2(310, 420)
	game.add_child(card_widget)
	var badge := Panel.new()
	badge.position = Vector2(700, 430)
	badge.size = Vector2(46, 46)
	game.add_child(badge)
	Bindings.bind_status(badge, "검사 효과", "설명")
	await process_frame
	var full_card_point := card_widget.get_global_rect().get_center()
	_touch(full_card_point, true)
	await _hold()
	_touch(full_card_point, false)
	assert(is_instance_valid(game.active_card_hover_preview))
	_touch(badge.get_global_rect().get_center(), true)
	await _hold()
	_touch(badge.get_global_rect().get_center(), false)
	assert(game.card_info_tooltip.current_kind == "status" and not is_instance_valid(game.active_card_hover_preview))
	_touch(Vector2(1100, 700), true)
	_touch(Vector2(1100, 700), false)
	assert(game.card_info_tooltip.current_kind.is_empty())
	var mouse := InputEventMouseMotion.new()
	mouse.position = badge.get_global_rect().get_center()
	root.push_input(mouse, true)
	for frame in range(4):
		await process_frame
	assert(game.card_info_tooltip.current_kind == "status")
	mouse.position = Vector2(1100, 700)
	root.push_input(mouse, true)
	await process_frame
	assert(game.card_info_tooltip.current_kind.is_empty())
	game.queue_free()
	await process_frame
	print("PASS: native touch map and card inspection, release suppression, tap, drag, and multitouch")
	quit()
