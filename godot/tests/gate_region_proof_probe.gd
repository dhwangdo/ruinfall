extends SceneTree
const Rules = preload("res://scripts/map_rules.gd")
const Gate = preload("res://scripts/map_gate_rules.gd")
const Terrain = preload("res://scripts/special_terrain_controller.gd")
const Grouping = preload("res://scripts/card_grouping.gd")
class Host extends Node:
	var run_state := {}
class View extends "res://scripts/map_view.gd":
	func _ready() -> void:
		set_process(false)
	func _draw() -> void:
		pass
class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		_install_theme()
		set_process(false)
	func _save_run() -> bool:
		return true
	func _save_settings() -> void:
		pass
func _initialize() -> void:
	run.call_deferred()
func _check_keyword_proof() -> void:
	var option := {"category": "condition", "kind": "proof_deck_keyword", "keyword": "dice", "keyword_label": "주사위", "threshold": 2}
	var first_card := {"id": 1, "name": "던지기", "effect": "dice_throw", "cost": 1}
	var modified_copy := {"id": 2, "name": "던지기", "effect": "dice_throw", "cost": 0, "forged": true, "stickers": ["moonstone"]}
	var second_card := {"id": 3, "name": "운 시험", "effect": "dice_luck_test"}
	var first_deck := {"name": "첫 덱", "cards": [first_card, modified_copy]}
	var state := {"owned_decks": [first_deck, {"name": "둘째 덱", "cards": [second_card]}]}
	var result := Gate.evaluate_option(state, option)
	assert(not result.ok and result.status == "최대 1종 / 기준 2종", "Copies and cards in other decks cannot satisfy a type count")
	assert(not Gate.apply_option(state, option))
	first_deck.cards.append(second_card)
	result = Gate.evaluate_option(state, option)
	assert(result.ok and result.matched_deck_name == "첫 덱")
	assert(Gate.option_display_parts(option, result).before == "주사위 관련 카드가 2종 이상 든 덱 (덱 첫 덱)")
	assert(Gate.apply_option(state, option))
func run() -> void:
	_check_keyword_proof()
	var option := {"category": "condition", "kind": "proof_leap_of_faith", "threshold": 1}
	assert(Gate.option_display_parts(option).before == "이번 지역에서 ")
	var host := Host.new()
	host.run_state = {"map": {"walkable": {}, "room_types": {}, "seen": {}, "enemy_positions": [], "gates": {}}, "leap_of_faith_uses": 999}
	var controller := Terrain.new()
	for region in [1, 2]:
		var origin := Vector2i(100, region * Rules.REGION_STRIDE + 20)
		for x in range(100, 105):
			host.run_state.map.walkable[Vector2i(x, origin.y)] = true
		host.run_state.position = origin
		host.run_state.map.room_types[origin] = "leapOfFaith"
		assert(not Gate.evaluate_option(host.run_state, option, region).ok, "Other regions and old global count must not satisfy the condition")
		var destination := controller.use_leap_of_faith(host, origin)
		assert(destination.x >= 0 and destination != origin)
		assert(host.run_state.leap_of_faith_uses_by_region[region] == 1)
		assert(Gate.evaluate_option(host.run_state, option, region).ok)
		assert(Gate.apply_option(host.run_state, option, -1, region))
	assert(not Gate.evaluate_option(host.run_state, option, 3).ok)
	var failed_origin := Vector2i(100, 3 * Rules.REGION_STRIDE + 20)
	host.run_state.map.walkable[failed_origin] = true
	host.run_state.map.room_types[failed_origin] = "leapOfFaith"
	assert(controller.use_leap_of_faith(host, failed_origin).x < 0)
	assert(not Gate.evaluate_option(host.run_state, option, 3).ok, "Failed jumps must not count")
	var restored: Dictionary = bytes_to_var(var_to_bytes(host.run_state))
	assert(Gate.evaluate_option(restored, option, 1).ok and Gate.evaluate_option(restored, option, 2).ok)
	var game := Game.new()
	root.add_child(game)
	game.screen_name = "map"
	game.run_state = restored
	game.run_state.player_hp = 70
	game.run_state.max_hp = 70
	var position := Vector2i(102, 2 * Rules.REGION_STRIDE + 20)
	game.run_state.map.gates[position] = {"region": 2, "position": position, "opened": false, "options": [option]}
	var view := View.new()
	game.add_child(view)
	view.map_data = game.run_state.map
	view.camera_center = Vector2(position) + Vector2(0.5, 0.5)
	view.size = Vector2(640.0, 480.0)
	view.gate_hover_requested.connect(game._show_map_gate_hover_tooltip)
	view.gate_hover_clear_requested.connect(game._hide_gate_hover_tooltip)
	var pointer := view.size * 0.5
	view._update_deck_hover(pointer)
	assert(game.active_gate_hover_tooltip == null, "Undiscovered gates must remain hidden")
	game.run_state.map.seen[position] = true
	view._update_deck_hover(pointer)
	var tooltip: Control = game.active_gate_hover_tooltip
	assert(is_instance_valid(tooltip) and tooltip.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	var option_labels := tooltip.find_children("*", "Label", true, false)
	assert(option_labels.any(func(label: Label) -> bool:
		return label.text == "이번 지역에서 " and label.get_theme_color("font_color") == Color.WHITE
	), "Hover should evaluate the gate's region even from elsewhere")
	view._update_deck_hover(pointer + Vector2.ONE)
	assert(game.active_gate_hover_tooltip == tooltip, "Motion inside one gate must reuse its tooltip")
	view._update_deck_hover(pointer + Vector2(view.tile_size, 0.0))
	assert(game.active_gate_hover_tooltip == null and not tooltip.visible)
	view._update_deck_hover(pointer)
	assert(is_instance_valid(game.active_gate_hover_tooltip))
	game._open_gate_modal(position)
	assert(is_instance_valid(game.active_gate_modal), "Interactive gate panel must remain available")
	assert(game.active_gate_hover_tooltip == null, "Interaction must dismiss the hover tooltip")
	view._clear_deck_hover()
	view._update_deck_hover(pointer)
	assert(game.active_gate_hover_tooltip == null, "Open interaction must suppress hover tooltips")
	game._close_gate_modal()
	Rules.open_gate_at(game.run_state.map, position)
	view._update_deck_hover(pointer)
	assert(game.active_gate_hover_tooltip == null, "Opened gates must have no tooltip")
	var groups := Grouping.group_cards([{"name": "A", "rarity": "basic", "cost": 1}, {"name": "A", "rarity": "basic", "cost": 1}, {"name": "B", "rarity": "rare", "cost": 2}])
	assert(groups.size() == 2 and groups[0].card.name == "B" and groups[1].count == 2)
	game.queue_free()
	host.free()
	await process_frame
	print("PASS: regional leap proof, unique keyword card types, saved counts, gate hover and interaction")
	quit()
