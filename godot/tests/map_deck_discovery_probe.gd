extends SceneTree

const Rules = preload("res://scripts/map_rules.gd")
const Preview = preload("res://scripts/map_deck_preview_data.gd")
const Terrain = preload("res://scripts/special_terrain_controller.gd")

class Host extends Node:
	var run_state := {}


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var player := Vector2i(30, 10)
	var target := player + Vector2i(18, 0)
	var map := {"walkable": {}, "room_types": {player: "wayfinder"},
		"seen": {}, "visible_now": {}, "enemy_positions": [], "enemy_states": []}
	for x in range(player.x, target.x + 1):
		map.walkable[Vector2i(x, player.y)] = true
	var card := {"id": 1, "name": "sight test card", "rarity": "basic", "cost": 1}
	var deck := {"id": "sight-test", "name": "sight test deck", "cards": [card], "capacity": 20}
	var state := {"map": map, "map_seed": 123, "position": player, "next_card_id": 500,
		"floor_deck_drops": [{"x": target.x, "y": target.y, "deck": deck}]}
	Rules.reveal_visible(map, player)
	var host := Host.new()
	host.run_state = state
	Terrain.new().use_wayfinder(host, player)
	assert(map.seen.has(target) and not Rules.has_direct_sight_history(map, target))
	assert(Preview.resolve(state, target).is_empty() and Preview.resolve(state, target, true).is_empty())
	Rules.reveal_visible(map, target - Vector2i(2, 0))
	assert(Preview.resolve(state, target).id == "sight-test")
	Rules.reveal_visible(map, player)
	assert(not map.visible_now.has(target) and Rules.has_direct_sight_history(map, target))
	var restored: Dictionary = bytes_to_var(var_to_bytes(state))
	assert(Preview.resolve(restored, target).id == "sight-test")
	# Old seen records may contain wayfinder reveals, so cannot imply direct sight.
	map.erase("directly_seen")
	assert(Preview.resolve(state, target).is_empty())
	host.free()
	print("PASS: remote wayfinder hides deck contents until real FOV; sight memory persists after leaving and save roundtrip")
	quit()
