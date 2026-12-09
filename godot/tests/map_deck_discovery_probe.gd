extends SceneTree

const Rules = preload("res://scripts/map_rules.gd")
const Preview = preload("res://scripts/map_deck_preview_data.gd")
const Terrain = preload("res://scripts/special_terrain_controller.gd")

class Host extends Node:
	var run_state := {}


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	_check_wayfinder_quotas()
	_check_wayfinder_portal_entrance()
	var player := Vector2i(30, 10)
	var target := player + Vector2i(18, 0)
	var boss := target + Vector2i.DOWN * 2
	var map := {"walkable": {}, "room_types": {player: "wayfinder"},
		"seen": {}, "visible_now": {}, "enemy_positions": [], "enemy_states": []}
	for x in range(player.x, target.x + 1):
		map.walkable[Vector2i(x, player.y)] = true
	map.walkable[boss] = true
	map.room_types[boss] = "boss"
	var card := {"id": 1, "name": "sight test card", "rarity": "basic", "cost": 1}
	var deck := {"id": "sight-test", "name": "sight test deck", "cards": [card], "capacity": 20}
	var state := {"map": map, "map_seed": 123, "position": player, "next_card_id": 500,
		"floor_deck_drops": [{"x": target.x, "y": target.y, "deck": deck}]}
	Rules.reveal_visible(map, player)
	var host := Host.new()
	host.run_state = state
	var destinations := Terrain.new().use_wayfinder(host, player)
	assert(destinations == [target])
	assert(map.seen.has(target) and not Rules.has_direct_sight_history(map, target))
	assert(not map.seen.has(boss), "A nearby deck reveal must not expose the boss tile")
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


func _check_wayfinder_quotas() -> void:
	var origin := Vector2i(10, Rules.REGION_STRIDE + 10)
	var map := {"walkable": {}, "room_types": {origin: "wayfinder"}, "seen": {}, "floor_deck_spawn_positions": []}
	var host := Host.new()
	var drops: Array = []
	var deck_positions: Array[Vector2i] = []
	for index in range(8):
		var cell := origin + Vector2i(5 + index * 6, 0)
		deck_positions.append(cell)
		if index < 4:
			drops.append({"x": cell.x, "y": cell.y})
		else:
			map.floor_deck_spawn_positions.append(cell)
	map.floor_deck_spawn_positions.append(deck_positions[0])

	var terrain_groups := [
		["demolitionSite", "demolitionSite", "demolitionSite"],
		["cardTransmuter", "tinkerer", "stickerAltar", "wayfinder"],
	]
	var terrain_positions: Array = []
	for row in range(terrain_groups.size()):
		var positions: Array[Vector2i] = []
		for column in range(terrain_groups[row].size()):
			var cell := origin + Vector2i(5 + column * 6, (row + 1) * 6)
			positions.append(cell)
			map.walkable[cell] = true
			map.room_types[cell] = terrain_groups[row][column]
		terrain_positions.append(positions)
	host.run_state = {"map": map, "map_seed": 123, "floor_deck_drops": drops}
	var destinations := Terrain.new().use_wayfinder(host, origin)
	assert(destinations.size() == 9)

	var groups := [deck_positions, terrain_positions[0], terrain_positions[1]]
	var quotas := [6, 1, 2]
	for index in range(groups.size()):
		var revealed: Array = groups[index].filter(func(cell): return map.seen.has(cell))
		assert(revealed.size() == quotas[index])
		for cell: Vector2i in revealed:
			assert(destinations.has(cell))
			for y in range(-2, 3):
				for x in range(-2, 3):
					assert(map.seen.has(cell + Vector2i(x, y)))
	assert(map.seen.size() == 225 and map.room_types[origin] == "empty")
	assert(not map.has("directly_seen"))
	host.free()
	print("PASS: wayfinder reveals six decks, one demolition site and two other terrains in 5x5 areas")


func _check_wayfinder_portal_entrance() -> void:
	var origin := Vector2i(10, Rules.REGION_STRIDE + 10)
	var room := Rect2i(60, Rules.REGION_STRIDE + 40, 5, 5)
	var map := Rules.create_empty_map(123)
	Rules._add_region_exit_room(map, 1, room)
	var entrance := Rules.region_exit_room_entrance(room)
	var approach := entrance + Vector2i.UP
	map.walkable[approach] = true
	map.room_types[origin] = "wayfinder"
	var host := Host.new()
	host.run_state = {"map": map, "position": origin}
	assert(Terrain.new().use_wayfinder(host, origin) == [room.get_center()])
	assert(map.seen.has(entrance) and map.seen.has(entrance + Vector2i.LEFT))
	assert(not map.seen.has(approach) and not Rules.has_direct_sight_history(map, entrance))
	host.free()
