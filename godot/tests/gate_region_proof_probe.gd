extends SceneTree
const Rules = preload("res://scripts/map_rules.gd")
const Gate = preload("res://scripts/map_gate_rules.gd")
const Terrain = preload("res://scripts/special_terrain_controller.gd")
const View = preload("res://scripts/map_view.gd")
const Grouping = preload("res://scripts/card_grouping.gd")
class Host extends Node:
	var run_state := {}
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
func run() -> void:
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
	game._open_gate_modal(position)
	assert(is_instance_valid(game.active_gate_modal), "Interactive gate panel must remain available")
	assert(not game.has_method("_show_map_gate_hover_tooltip"))
	var view := View.new()
	for signal_info in view.get_signal_list():
		assert(not str(signal_info.name).begins_with("gate_hover"))
	view.free()
	var groups := Grouping.group_cards([{"name": "A", "rarity": "basic", "cost": 1}, {"name": "A", "rarity": "basic", "cost": 1}, {"name": "B", "rarity": "rare", "cost": 2}])
	assert(groups.size() == 2 and groups[0].card.name == "B" and groups[1].count == 2)
	game.queue_free()
	host.free()
	await process_frame
	print("PASS: leap proof is region-specific and persistent, failed jumps excluded, gate modal works without hover tooltip, shared card grouping preserved")
	quit()
