extends SceneTree
const Rules = preload("res://scripts/map_rules.gd")
const Generation = preload("res://scripts/map_generation_rules.gd")
const EXPECTED = [
	"7983a04a03870487a6d7d1ed345c79cf7df4a914b7c537eff9bd71bcba397030",
	"035acb3ffe572184dcda16cac7b596d2ccf1b1b6ce28f1099bea1f39e75b3c9c",
	"3d5d66c159c7a4701ec466a7ce71b1829e9104e23df89d5ab531f5b8891020eb",
	"580787785737331cfb2e63963aec9032a915f62653ef7a92c2afc97c7088608f",
	"0fc31fd5772c8704e17a3cf1821e48f15e98e544a8b253f271cf92a87b2ba100",
	"84003354d3fbdb612e9f19481306b65db25addb758617a149e58d92cd388ae7d",
]
func _initialize() -> void:
	_check_portal_spacing()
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
				assert(map.room_types.values().count("heartStatue") == 1)
				var statue: Vector2i = map.room_types.find_key("heartStatue")
				assert(not Rules.is_walkable(map, statue) and (statue - Rules.REGION_ONE_START).length_squared() >= 9)
				assert(22 not in map.enemy_encounters.values(), "Silk Weaver is temporarily absent from region one")
			assert(map.gold_piles.is_empty())
			var keys: Array = map.floor_card_spawns.filter(func(spawn): return spawn.rarity == "gate_key")
			assert(keys.size() == 2 and keys[0].pos != keys[1].pos)
			for gate in map.gates.values():
				assert(gate.options.size() == 1 and gate.options[0].kind == "gate_key")
			var result := {}
			for key in ["walkable", "chasms", "room_types", "enemy_positions", "gates", "gold_piles", "floor_deck_spawn_positions"]:
				result[key] = map.get(key)
			hashes.append(JSON.stringify(result, "", true).sha256_text())
	assert(hashes == EXPECTED, "Seeded terrain, enemy placement, gates and loot changed: %s" % JSON.stringify(hashes))
	print("PASS: six seeded regions match the generation baseline, with isolated diamond gateways and no diagonal rock walls")
	quit()


func _check_portal_spacing() -> void:
	for seed_value in range(256):
		for region in range(1, Rules.REGION_COUNT):
			var center := Generation.safe_area_center(seed_value, region - 1, Rules.WIDTH, Rules.REGION_HEIGHT)
			var reserved := Generation.make_blocked_safe_area(Rules.WIDTH, Rules.REGION_HEIGHT, center)
			var rooms := Rules._region_exit_rooms(Generation.region_layout_seed(seed_value, region), reserved)
			var bottom_x := rooms[0].get_center().x
			assert(bottom_x - rooms[1].get_center().x >= 40)
			assert(rooms[2].get_center().x - bottom_x >= 40)
			assert(bottom_x >= Rules.WIDTH / 3 and bottom_x < Rules.WIDTH - Rules.WIDTH / 3)


func _check_exit_room(map: Dictionary, region: int) -> void:
	var room: Rect2i = map.region_exit_rooms[region]
	var entrance := Rules.region_exit_room_entrance(room)
	var start := Vector2i(Rules.START.x, region * Rules.REGION_STRIDE)
	var portal := room.get_center()
	assert(room.end.y == start.y + Rules.REGION_HEIGHT - 1)
	assert(map.portal_positions.size() == 3 and map.portal_positions[0] == portal)
	assert(portal.x >= Rules.WIDTH / 3 and portal.x < Rules.WIDTH - Rules.WIDTH / 3)
	assert(map.portal_positions[1].x < Rules.WIDTH * 0.30)
	assert(map.portal_positions[2].x >= Rules.WIDTH * 0.70)
	assert(Rules.room_type_at(map, portal) == "portal" and not map.room_types.values().has("partialHeal"))
	assert(map.region_exit_progress[region] == Rules.REGION_EXIT_WINS_PER_OPEN and map.enemy_positions.size() >= 3)
	assert(not map.choice_altar_tiles.keys().any(func(tile): return room.has_point(tile)))
	var components: Dictionary = Rules.walkable_components(map.walkable, map.gates)["by_tile"]
	for exit_pos: Vector2i in map.portal_positions:
		assert(Rules.is_region_exit_portal(map, exit_pos))
		if exit_pos != portal:
			var depth := float(exit_pos.y - start.y) / (Rules.REGION_HEIGHT - 1)
			assert(depth >= 0.35 and depth <= 0.75)
		assert(start.distance_to(exit_pos) >= 45)
		assert(components[Rules.region_exit_room_entrance(Rules.exit_room_at(exit_pos)) + Vector2i.UP] == components[start])
		assert(components[exit_pos] == components[start])
		assert(not map.enemy_encounters.has(exit_pos))
	var approach := entrance + Vector2i.UP
	assert(components.has(approach) and components[approach] == components[start])
	assert(components[portal] == components[start], "The portal is reachable after the last battle")
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			var cell := Vector2i(x, y)
			assert(Rules.is_walkable(map, cell) == (cell != portal))
			assert(not map.enemy_encounters.has(cell) and not map.gates.has(cell))
			for direction: Vector2i in Rules.MOVE_EIGHT_DIRECTIONS:
				var neighbor := cell + direction
				if not room.has_point(neighbor) and neighbor != entrance:
					assert(not Rules.is_walkable(map, neighbor) and not map.chasms.has(neighbor))
	assert(not map.gates.has(entrance) and not Rules.is_gateway_tile(map, entrance))
	assert(not map.enemy_encounters.has(entrance) and Rules.room_type_at(map, entrance) == "empty")
	var forks: Array = map.floor_card_spawns.filter(func(spawn): return spawn.get("altar_tier") == "fork")
	assert(forks.size() <= 1)
	assert(map.room_types.values().count("heal") == 1 + forks.size())


func _check_gateway(map: Dictionary, region: int) -> void:
	var entry: Vector2i = map.safe_area_entries[region]
	var center := entry + Vector2i(2, 0)
	var exit := entry + Vector2i(12, 0)
	assert(Rules.room_type_at(map, entry) == "safeEntry")
	var well := entry + Vector2i(2, -2)
	assert(Rules.room_type_at(map, well) == "heal" and Rules.is_walkable(map, entry + Vector2i.RIGHT))
	if region < Rules.REGION_COUNT - 1:
		assert(Rules.room_type_at(map, exit) == "safePortal" and map.safe_portals[region] == exit)
	else:
		assert(Rules.room_type_at(map, exit) == "empty" and not map.safe_portals.has(region))
	for dy in range(-3, 4):
		for dx in range(-3, 12):
			var cell := center + Vector2i(dx, dy)
			var floor_here := mini(absi(dx), absi(dx - 8)) + absi(dy) <= 2 or (dy == 0 and dx in [3, 4, 5])
			assert(Rules.is_gateway_tile(map, cell) == floor_here)
			if not floor_here:
				assert(Rules.is_chasm(map, cell) and not Rules.is_walkable(map, cell))
				continue
			var can_edit := absi(dx) <= 1 and absi(dy) <= 1
			assert(Rules.is_walkable(map, cell) == (cell != well and cell != map.safe_portals.get(region)))
			assert(Rules.is_safe_area_tile(map, cell) == can_edit)
			assert((Rules.room_type_at(map, cell) == "safeArea") == can_edit)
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
			assert(gateway_tiles.has(distant_cell) and not map.visible_now.has(distant_cell))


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
