extends SceneTree
const Rules = preload("res://scripts/map_rules.gd")
const Generation = preload("res://scripts/map_generation_rules.gd")
const EXPECTED = [
	"e256f86a2543e31eb81a2b899757de4337d0fdf8371888ab458a1d36c3e2347b",
	"2a41284dff526f7cbf4627aca955d63a3e261c208a10ba7d443c2540e3e8da3e",
	"0b39454c1b2acb013cbddb38ae7c1712ddf906d95648ddf24021e47a6e89619a",
	"2848ad5f87340132cae3700ba669828986cf578234d2c295ad08fb7e7d52f256",
	"603c0501f1c1cd0dc70e0a41f2c33f11f1e19a375b9811477b258402716cff9a",
	"a5f3e3251be56254f88baa2d9ba12eb0256c32ea8643d27ab7db1ccc030750e1",
]
func _initialize() -> void:
	await _check_diagonal_floor_corners()
	var hashes := []
	for seed_value in [123456, 20261118]:
		for region in [1, 4, 7]:
			var map := Rules.create_empty_map(seed_value)
			Rules.generate_region(map, region, seed_value)
			_assert_no_diagonal_walls(map, region)
			_check_exit_room(map, region)
			_check_gateway(map, region)
			if region == 1:
				assert(22 not in map.enemy_encounters.values(), "Silk Weaver is temporarily absent from region one")
			assert(map.gold_piles.is_empty())
			for gate in map.gates.values():
				assert(gate.options.size() == 1 and gate.options[0].kind == "proof_kill_enemy")
			var result := {}
			for key in ["walkable", "chasms", "room_types", "enemy_positions", "gates", "gold_piles", "floor_deck_spawn_positions"]:
				result[key] = map.get(key)
			hashes.append(JSON.stringify(result, "", true).sha256_text())
	assert(hashes == EXPECTED, "Seeded terrain, enemy placement, gates and loot changed: %s" % JSON.stringify(hashes))
	print("PASS: six seeded regions match the generation baseline, with isolated diamond gateways and no diagonal rock walls")
	quit()


func _check_exit_room(map: Dictionary, region: int) -> void:
	var room: Rect2i = map.region_exit_rooms[region]
	var entrance := Rules.region_exit_room_entrance(room)
	var start := Vector2i(Rules.START.x, region * Rules.REGION_STRIDE)
	var portal := Vector2i(start.x, room.position.y + 3)
	assert(room.end.y == start.y + Rules.REGION_HEIGHT - 1)
	assert(entrance.x == start.x and portal.x == start.x and map.portal_positions == [portal])
	assert(Rules.room_type_at(map, portal) == "portal" and not map.room_types.values().has("partialHeal"))
	var room_altars := 0
	for tile: Vector2i in map.choice_altar_tiles:
		if room.has_point(tile):
			assert(tile.y == room.position.y + 1)
			room_altars += 1
	assert(room_altars == (3 if region <= 3 else 0))
	var components: Dictionary = Rules.walkable_components(map.walkable, {})["by_tile"]
	var approach := entrance + Vector2i.UP
	assert(components.has(approach) and components[approach] == components[start])
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			var cell := Vector2i(x, y)
			assert(Rules.is_walkable(map, cell) and not map.enemy_encounters.has(cell) and not map.gates.has(cell))
			for direction: Vector2i in Rules.MOVE_EIGHT_DIRECTIONS:
				var neighbor := cell + direction
				if not room.has_point(neighbor) and neighbor != entrance:
					assert(not Rules.is_walkable(map, neighbor) and not map.chasms.has(neighbor))
	assert(not map.gates.has(entrance) and not Rules.is_gateway_tile(map, entrance))
	assert(map.enemy_encounters.has(entrance) == (region <= 3))
	assert(map.enemy_encounters.get(entrance, -1) == (13 + region if region <= 3 else -1))
	assert(Rules.room_type_at(map, entrance) == ("boss" if region <= 3 else "empty"))
	assert(map.room_types.values().count("heal") == 1)


func _check_gateway(map: Dictionary, region: int) -> void:
	var entry: Vector2i = map.safe_area_entries[region]
	var center := entry + Vector2i(3, 0)
	var exit := entry + Vector2i(6, 0)
	assert(Rules.room_type_at(map, entry) == "safeEntry")
	assert(Rules.room_type_at(map, entry + Vector2i.RIGHT) == "heal")
	if region < Rules.REGION_COUNT - 1:
		assert(Rules.room_type_at(map, exit) == "safePortal" and map.safe_portals[region] == exit)
	else:
		assert(Rules.room_type_at(map, exit) == "empty" and not map.safe_portals.has(region))
	for dy in range(-3, 4):
		var half_width := 3 - absi(dy)
		for dx in range(-half_width, half_width + 1):
			var cell := center + Vector2i(dx, dy)
			var can_edit := absi(dx) <= 1 and absi(dy) <= 1
			assert(Rules.is_walkable(map, cell) and Rules.is_gateway_tile(map, cell))
			assert(Rules.is_safe_area_tile(map, cell) == can_edit)
			assert((Rules.room_type_at(map, cell) == "safeArea") == can_edit)
			for direction: Vector2i in Rules.MOVE_EIGHT_DIRECTIONS:
				var neighbor := Vector2i(dx, dy) + direction
				if absi(neighbor.x) + absi(neighbor.y) > 3:
					assert(Rules.room_type_at(map, center + neighbor) == "chasm")
					assert(not Rules.is_walkable(map, center + neighbor))
	var gateway_tiles := Rules.gateway_tile_regions(map)
	for cell: Vector2i in gateway_tiles:
		if not Rules.is_chasm(map, cell):
			continue
		for direction: Vector2i in Rules.MOVE_EIGHT_DIRECTIONS:
			var neighbor := cell + direction
			if not gateway_tiles.has(neighbor):
				assert(Rules.room_type_at(map, neighbor) == "rock")
	for floor_cell: Vector2i in gateway_tiles:
		if not Rules.is_gateway_tile(map, floor_cell):
			continue
		Rules.reveal_visible(map, floor_cell)
		for visible: Vector2i in map.visible_now:
			assert(gateway_tiles.has(visible))
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var distant_cell := floor_cell + direction * (Rules.PLAYER_VISION_RADIUS + 1)
			assert(Rules.is_chasm(map, distant_cell) and not map.visible_now.has(distant_cell))


func _check_diagonal_floor_corners() -> void:
	var right_wall := PackedByteArray([1, 0, 0, 1])
	assert(await Generation.open_diagonal_wall_corners(right_wall, PackedByteArray([0, 0, 0, 0]), 2, 2) == PackedInt32Array([2]))
	assert(right_wall == PackedByteArray([1, 0, 1, 1]))
	var left_wall := PackedByteArray([0, 1, 1, 0])
	assert(await Generation.open_diagonal_wall_corners(left_wall, PackedByteArray([0, 0, 0, 1]), 2, 2) == PackedInt32Array([0]))
	assert(left_wall == PackedByteArray([1, 1, 1, 0]), "Opening a corner must respect the safe-area reservation")


func _assert_no_diagonal_walls(map: Dictionary, region: int) -> void:
	var top := region * Rules.REGION_STRIDE
	for y in range(top, top + Rules.REGION_HEIGHT - 1):
		for x in range(Rules.WIDTH - 1):
			var position := Vector2i(x, y)
			var top_left := Rules.room_type_at(map, position) == "rock"
			var top_right := Rules.room_type_at(map, position + Vector2i.RIGHT) == "rock"
			var bottom_left := Rules.room_type_at(map, position + Vector2i.DOWN) == "rock"
			var bottom_right := Rules.room_type_at(map, position + Vector2i.ONE) == "rock"
			assert(top_left != bottom_right or top_right != bottom_left or top_left == top_right,
				"Diagonal rock walls at %s in seed %d" % [position, map.seed])
