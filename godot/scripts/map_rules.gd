extends RefCounted
class_name PortMapRules

const RunEconomy = preload("res://scripts/run_economy.gd")
const GoldThread = preload("res://scripts/gold_thread.gd")
const CardStickers = preload("res://scripts/stickers.gd")
const WIDTH := 212
const REGION_COUNT := 8
const REGION_HEIGHT := 54
const ROCK_BARRIER_HEIGHT := 15
const REGION_STRIDE := REGION_HEIGHT + ROCK_BARRIER_HEIGHT
const HEIGHT := REGION_COUNT * REGION_HEIGHT + (REGION_COUNT - 1) * ROCK_BARRIER_HEIGHT
const START := Vector2i(106, 23)
const REGION_ONE_START := Vector2i(START.x, REGION_STRIDE)
const APPEARANCE_MIRROR := REGION_ONE_START + Vector2i.RIGHT
const HEART_STATUE_HITS := 33
const HOLD_TERRAINS := ["portal", "safePortal", "timeReturnPortal", "leapOfFaith"]
const BUMP_TERRAINS := HOLD_TERRAINS + ["appearanceMirror", "heartStatue", "heal", "bossWell", "wayfinder",
	"cardTransmuter", "demolitionSite", "timeRoomGate"]
const REGION_EXIT_ROOM_SIDE := 5
const REGION_EXIT_MIN_X_GAP := 40
const REGION_EXIT_WINS_PER_OPEN := 3
const TIME_ROOM_ORIGIN := Vector2i(0, 1) # Keep saved floor items at y = region.
const TIME_ROOM_LENGTH := REGION_COUNT - 1
const MAP_VERSION := 38
const MIN_REGION_GATE_COUNT := 4
const MAX_REGION_GATE_COUNT := 6
const REGION_KEY_COUNT := 2
const ENEMY_MIN_MANHATTAN_DIST := 4
const START_COMPONENT_MIN_TILES := 42
const START_COMPONENT_MAX_TILES := 96
const REGION_COMPONENT_MAX_TILES := 152
const REGION_COMPONENT_TARGET := 40
const PRUNE_MERGE_MAX_TILES := 195
const MIN_SPLIT_FRAGMENT_TILES := 16
const FIELD_CARD_STICKER_CHANCE := 0.20 if CardStickers.ENABLED else 0.0
const CHOICE_ALTAR_COUNT_PER_REGION := 3
const MERCURY_DAMAGE := 1
const CHOICE_ROOM_SIDE := 5
const LAKE_SIDE := 9
const REGION_LOOSE_CARD_COUNTS := [
	{"special": 20, "rare": 2},
	{"special": 19, "rare": 3},
	{"special": 18, "rare": 4},
]
const REGION_PERMANENT_CARD_TIERS := [[1, 1, 1], [1, 1, 2], [1, 2, 2], [2, 2, 2], [2, 2, 3], [2, 3, 3], [3, 3, 3]]
const PLAYER_VISION_RADIUS := 6
const DEBUG_VISION_RADIUS := 18 # Player-centered 37x37 square; walls do not occlude it.
const ENEMY_PERCEPTION_RANGE := 2
const ENEMY_ACTIVE_RADIUS := 4
const ENEMY_START_SAFE_RADIUS := 4
const MAP_ENEMY_SPAWN_CHANCE := 0.045
const ENEMY_CHOKEPOINT_WEIGHT := 4.0
const MOVE_EIGHT_DIRECTIONS: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0),
	Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]
const REGION_GRID_STRIDE := WIDTH + 2
const REGION_GRID_SIZE := REGION_GRID_STRIDE * (REGION_HEIGHT + 2)
const REGION_EIGHT_OFFSETS: Array[int] = [
	-REGION_GRID_STRIDE - 1, -REGION_GRID_STRIDE, -REGION_GRID_STRIDE + 1,
	-1, 1,
	REGION_GRID_STRIDE - 1, REGION_GRID_STRIDE, REGION_GRID_STRIDE + 1,
]
const EnemyCatalog = preload("res://scripts/enemy_catalog.gd")
const MapGenerationRules = preload("res://scripts/map_generation_rules.gd")
const MapGateRules = preload("res://scripts/map_gate_rules.gd")

static func create_map(seed_value: int = 0) -> Dictionary:
	var map_data := create_empty_map(seed_value)
	for region_index in range(REGION_COUNT):
		generate_region(map_data, region_index, seed_value)
	finish_map(map_data)
	return map_data


static func create_empty_map(seed_value: int) -> Dictionary:
	return {
		"legacy_floor_terrain": {},
		"version": MAP_VERSION,
		"seed": seed_value,
		"walkable": {},
		"chasms": {},
		"room_types": {},
		"protected_cells": {},
		"gold_piles": {},
		"gates": {},
		"enemy_positions": [],
		"enemy_encounters": {},
		"enemy_states": [],
		"portal_positions": [],
		"region_exit_rooms": {},
		"region_exit_progress": {},
		"gateway_centers": {},
		"safe_area_entries": {},
		"safe_portals": {},
		"region_zero_vault_presets": {},
		"floor_deck_spawn_positions": [],
		"pregenerated_floor_decks": {},
		"spawned_floor_deck_positions": {},
		"floor_card_spawns": [],
		"spawned_floor_card_regions": {},
		"choice_altar_tiles": {},
		"consumed_choice_altars": {},
		"service_slot_tiles": {},
		"mirror_rooms": {},
		"gold_thread_rooms": {},
		"generated_regions": {},
		"seen": {},
		"visible_now": {},
		"enemy_memory": {},
		"enemy_memory_states": {},
	}


static func finish_map(map_data: Dictionary) -> void:
	ensure_enemy_states(map_data)
	reveal_visible(map_data, START)


static func is_region_generated(map_data: Dictionary, region_index: int) -> bool:
	if region_index < 0 or region_index >= REGION_COUNT:
		return false
	if not map_data.has("generated_regions"):
		return true
	return bool(map_data["generated_regions"].get(region_index, false))


static func next_ungenerated_region(map_data: Dictionary) -> int:
	if not map_data.has("generated_regions"):
		return -1
	var generated: Dictionary = map_data["generated_regions"]
	for region_index in range(REGION_COUNT):
		if not bool(generated.get(region_index, false)):
			return region_index
	return -1


static func merge_region_chunk(target_map: Dictionary, chunk: Dictionary, region_index: int) -> void:
	if is_region_generated(target_map, region_index):
		return
	for dict_key in ["walkable", "chasms", "room_types", "protected_cells", "gold_piles",
			"gates", "enemy_encounters", "region_exit_rooms", "region_exit_progress", "gateway_centers", "safe_area_entries",
			"safe_portals", "region_zero_vault_presets",
			"choice_altar_tiles", "service_slot_tiles", "mirror_rooms", "gold_thread_rooms"]:
		if not target_map.has(dict_key):
			target_map[dict_key] = {}
		var dst: Dictionary = target_map[dict_key]
		var src: Dictionary = chunk.get(dict_key, {})
		for k in src.keys():
			dst[k] = src[k]
	var dst_portals: Array = target_map.get("portal_positions", [])
	for p in chunk.get("portal_positions", []):
		dst_portals.append(p)
	target_map["portal_positions"] = dst_portals
	var dst_enemies: Array = target_map.get("enemy_positions", [])
	for ep in chunk.get("enemy_positions", []):
		dst_enemies.append(ep)
	target_map["enemy_positions"] = dst_enemies
	var dst_floor_decks: Array = target_map.get("floor_deck_spawn_positions", [])
	for dp in chunk.get("floor_deck_spawn_positions", []):
		dst_floor_decks.append(dp)
	target_map["floor_deck_spawn_positions"] = dst_floor_decks
	var dst_floor_cards: Array = target_map.get("floor_card_spawns", [])
	for fc in chunk.get("floor_card_spawns", []):
		dst_floor_cards.append(fc)
	target_map["floor_card_spawns"] = dst_floor_cards
	var dst_pregen: Dictionary = target_map.get("pregenerated_floor_decks", {})
	var src_pregen: Dictionary = chunk.get("pregenerated_floor_decks", {})
	for pk in src_pregen.keys():
		dst_pregen[pk] = src_pregen[pk]
	target_map["pregenerated_floor_decks"] = dst_pregen
	if not target_map.has("generated_regions"):
		target_map["generated_regions"] = {}
	target_map["generated_regions"][region_index] = true
	ensure_enemy_states(target_map)


static func generate_region(map_data: Dictionary, region_index: int, map_seed: int, budget: RefCounted = null) -> void:
	if region_index == 0:
		_generate_region_zero(map_data, map_seed)
		if not map_data.has("generated_regions"):
			map_data["generated_regions"] = {}
		map_data["generated_regions"][0] = true
		return
	var content_region := region_index - 1
	var start_y := region_index * REGION_STRIDE
	var safe_center_local := MapGenerationRules.safe_area_center(map_seed, content_region, WIDTH, REGION_HEIGHT)
	var location_counts := MapGenerationRules.roll_region_location_counts(map_seed, content_region)
	var reserved_cells := MapGenerationRules.make_blocked_safe_area(WIDTH, REGION_HEIGHT, safe_center_local)
	var layout_seed := MapGenerationRules.region_layout_seed(map_seed, content_region + 1)
	var exits := _region_exit_rooms(layout_seed, reserved_cells)
	for room in exits:
		var bounds := room.grow(1)
		for y in range(bounds.position.y, bounds.end.y):
			for x in range(bounds.position.x, bounds.end.x):
				reserved_cells[y * WIDTH + x] = 1
	# Use the 4 band anchor points to ensure the organic dungeon spans all 4 horizontal bands.
	var floor_anchors := MapGenerationRules.place_region_floor_anchors(
		map_seed, content_region, WIDTH, REGION_HEIGHT, reserved_cells
	)
	for room in exits:
		floor_anchors.append(region_exit_room_entrance(room) + Vector2i.UP)
	if budget != null:
		budget.begin_stage("floor_layout")
	var layout := (await MapGenerationRules.generate_floor(
		layout_seed, content_region + 1, WIDTH, REGION_HEIGHT, Vector2i(START.x, 0), floor_anchors,
		reserved_cells, budget))
	if budget != null and budget.cancelled:
		return
	for local_y in range(REGION_HEIGHT):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		for x in range(WIDTH):
			if layout["floor"][local_y * WIDTH + x]:
				map_data["walkable"][Vector2i(x, start_y + local_y)] = true
	_add_gateway_chamber(map_data, region_index, safe_center_local + Vector2i(0, start_y))

	# 1. Partition the organic dungeon with clean chokepoint enemies (no conga-lines, true cycle cuts).
	if budget != null:
		budget.begin_stage("enemy_partition")
	var enemy_cells := (await _place_region_enemy_positions(map_data, map_seed, layout["main"], start_y, budget))
	if budget != null and budget.cancelled:
		return
	# 2. Use the post-enemy zone graph to place services and floor decks.
	if budget != null:
		budget.begin_stage("features")
	var post_features := (await _place_post_enemy_features(
		map_data, layout["main"], start_y, enemy_cells, location_counts, map_seed, content_region, budget, exits))
	if budget != null and budget.cancelled:
		return
	var ordinary_locations: Dictionary = post_features["locations"]
	for pos_key in ordinary_locations.keys():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		var pos: Vector2i = pos_key
		map_data["room_types"][pos] = str(ordinary_locations[pos_key])

	if budget != null:
		budget.begin_stage("gold_and_spawns")
	if RunEconomy.GOLD_ENABLED:
		(await _add_region_gold(map_data, region_index, map_seed, layout["main"], budget))
	if budget != null and budget.cancelled:
		return
	var floor_card_spawns: Array = map_data.get("floor_card_spawns", [])
	var choice_altar_tiles: Dictionary = map_data.get("choice_altar_tiles", {})
	var gold_piles_ref: Dictionary = map_data.get("gold_piles", {})
	for spawn in post_features.get("floor_card_spawns", []):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		floor_card_spawns.append(spawn)
		var sp_pos: Vector2i = spawn.get("pos", Vector2i(-1, -1))
		gold_piles_ref.erase(sp_pos)
	for altar_pos in post_features.get("choice_altar_tiles", {}).keys():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		choice_altar_tiles[altar_pos] = post_features["choice_altar_tiles"][altar_pos]
	var service_slot_tiles: Dictionary = map_data.get("service_slot_tiles", {})
	for slot_pos in post_features.get("service_slot_tiles", {}).keys():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		service_slot_tiles[slot_pos] = post_features["service_slot_tiles"][slot_pos]
		gold_piles_ref.erase(slot_pos)
	map_data["floor_card_spawns"] = floor_card_spawns
	map_data["choice_altar_tiles"] = choice_altar_tiles
	map_data["service_slot_tiles"] = service_slot_tiles
	map_data["gold_piles"] = gold_piles_ref
	var gate_positions := {}
	if content_region < 3:
		var region_cells: Dictionary = {}
		var main_floor: PackedByteArray = layout["main"]
		for local_y in range(REGION_HEIGHT):
			for x in range(WIDTH):
				var idx := local_y * WIDTH + x
				if idx < main_floor.size() and main_floor[idx]:
					var cell := Vector2i(x, start_y + local_y)
					if map_data["walkable"].has(cell):
						region_cells[cell] = true
		gate_positions = _select_non_bridge_gate_positions(region_cells, enemy_cells, region_index, map_seed)
	for enemy_position in enemy_cells:
		if gate_positions.has(enemy_position):
			map_data.gates[enemy_position] = MapGateRules.create_gate(enemy_position, region_index)
			gold_piles_ref.erase(enemy_position)
			continue
		map_data["enemy_positions"].append(enemy_position)
		map_data["enemy_encounters"][enemy_position] = seeded_region_encounter(enemy_position, map_seed)
	var floor_spawns: Array = map_data.get("floor_deck_spawn_positions", [])
	for pos_key in ordinary_locations.keys():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		if str(ordinary_locations[pos_key]) == "floorDeckSpawn":
			var pos: Vector2i = pos_key
			map_data["room_types"].erase(pos)
			floor_spawns.append(pos)
	map_data["floor_deck_spawn_positions"] = floor_spawns
	if budget != null:
		budget.begin_stage("chasms")
	(await _place_region_chasms(map_data, start_y, reserved_cells, map_seed, content_region, post_features, enemy_cells, budget))
	if budget != null and budget.cancelled:
		return
	# Regional chunks can be generated in any order. The three rare draws use only the run seed.
	for kind in ["choice", "mirror"]:
		if location_counts[kind + "Room"] == 0:
			continue
		if not await _place_event_room(map_data, layout["main"], reserved_cells, region_index, map_seed, budget, kind):
			if budget != null and budget.cancelled:
				return
			push_error("No space for %s room in region %d" % [kind, region_index])
	# Omit one of the three ordinary events. Reserve the transmuter until both rooms fit.
	var omit := floori(MapGenerationRules.seeded_roll(Vector2i(region_index, 0), map_seed, 97651) * 3)
	var transmuter: Vector2i = ordinary_locations.find_key("cardTransmuter") if ordinary_locations.values().has("cardTransmuter") else Vector2i(-1, -1)
	var has_lake := false
	if omit != 1 or transmuter.x < 0:
		has_lake = await _place_event_room(map_data, layout["main"], reserved_cells, region_index, map_seed, budget, "mercury")
		if budget != null and budget.cancelled:
			return
	var has_fork := false
	if omit != 2 or not has_lake or transmuter.x < 0:
		has_fork = await _place_event_room(map_data, layout["main"], reserved_cells, region_index, map_seed, budget, "fork")
		if budget != null and budget.cancelled:
			return
	if not has_fork and not has_lake and omit == 1:
		has_lake = await _place_event_room(map_data, layout["main"], reserved_cells, region_index, map_seed, budget, "mercury")
	if has_fork and has_lake and transmuter.x >= 0:
		map_data.room_types.erase(transmuter)
		map_data.service_slot_tiles.erase(transmuter + Vector2i.DOWN)
	if region_index == 1:
		# Finish the landing after enemy and loot placement to preserve the seeded layout.
		for row in 2:
			for dx in range(-1, 2):
				var floor_tile := REGION_ONE_START + Vector2i(dx, row)
				map_data.chasms.erase(floor_tile)
				map_data.walkable[floor_tile] = true
		map_data.room_types[APPEARANCE_MIRROR] = "appearanceMirror"
		_place_heart_statue(map_data, post_features, enemy_cells, map_seed, reserved_cells)
	if not await _place_event_room(map_data, layout["main"], reserved_cells, region_index, map_seed, budget, GoldThread.TERRAIN):
		if budget != null and budget.cancelled:
			return
		push_warning("No space for gold thread room in region %d" % region_index)
	await _open_diagonal_chasm_corners(map_data, start_y, reserved_cells, budget)
	if budget != null and budget.cancelled:
		return
	for room in exits:
		_add_region_exit_room(map_data, region_index, Rect2i(room.position + Vector2i(0, start_y), room.size))
	_place_gate_keys(map_data, post_features, region_index, map_seed)
	if not map_data.has("generated_regions"):
		map_data["generated_regions"] = {}
	map_data["generated_regions"][region_index] = true


static func _place_gate_keys(map_data: Dictionary, features: Dictionary, region: int, map_seed: int) -> void:
	# Draw from the original dungeon floor after all other terrain and loot have settled.
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed ^ (region * 0x61d7) ^ 0x73ae51
	var candidates: Array = features.comp_of.keys()
	var occupied: Dictionary = features.locations.duplicate()
	for spawn in map_data.floor_card_spawns:
		if spawn.region == region:
			occupied[spawn.pos] = true
	var start := Vector2i(START.x, region * REGION_STRIDE)
	var placed := 0
	while placed < REGION_KEY_COUNT and not candidates.is_empty():
		var tile: Vector2i = candidates.pop_at(rng.randi_range(0, candidates.size() - 1))
		if tile == start or occupied.has(tile) or not is_walkable(map_data, tile) \
				or map_data.room_types.has(tile) or map_data.service_slot_tiles.has(tile) \
				or map_data.choice_altar_tiles.has(tile) or map_data.gold_piles.has(tile):
			continue
		map_data.floor_card_spawns.append({"pos": tile, "region": region, "rarity": "gate_key",
			"choice_group": "", "altar_tier": ""})
		placed += 1


static func _place_heart_statue(map_data: Dictionary, features: Dictionary, enemies: Array[Vector2i],
		map_seed: int, reserved: PackedByteArray) -> void:
	# Measure actual walking distance after the landing and all facilities are in place.
	var distance := {REGION_ONE_START: 0}
	var queue: Array[Vector2i] = [REGION_ONE_START]
	var index := 0
	while index < queue.size():
		var tile := queue[index]
		index += 1
		for step: Vector2i in MOVE_EIGHT_DIRECTIONS:
			var next := tile + step
			if distance.has(next) or not is_walkable(map_data, next) or map_data.gates.has(next) \
					or map_data.enemy_encounters.has(next) or _room_type(map_data, next) == "mercury":
				continue
			distance[next] = int(distance[tile]) + 1
			queue.append(next)

	var occupied: Dictionary = features.locations.duplicate()
	for spawn in features.floor_card_spawns:
		occupied[spawn.pos] = true
	var best := Vector2i(-1, -1)
	var best_score := INF
	for tile in queue:
		if (tile - REGION_ONE_START).length_squared() < 9 or not features.comp_of.has(tile) \
				or occupied.has(tile) or map_data.room_types.has(tile) or map_data.service_slot_tiles.has(tile) \
				or map_data.choice_altar_tiles.has(tile) or not _can_place_facility(tile, distance, map_data.room_types, enemies):
			continue
		# Tuck the statue against a wall, near five steps from spawn. Break ties by seed.
		var sides := 0
		for step: Vector2i in MapGenerationRules.CARDINAL_DIRECTIONS:
			sides += int(distance.has(tile + step))
		var score := absi(int(distance[tile]) - 5) + (1.5 if sides == 4 else 0.0) \
				+ MapGenerationRules.seeded_roll(tile, map_seed, 17333)
		if score < best_score:
			best = tile
			best_score = score
	# In narrow starts, recess the statue into the wall without joining two paths.
	if best_score >= 2.0:
		for approach in queue:
			if distance[approach] < 3 or distance[approach] > 5 or not features.comp_of.has(approach):
				continue
			for step: Vector2i in MapGenerationRules.CARDINAL_DIRECTIONS:
				var tile := approach + step
				if tile.y < REGION_ONE_START.y or reserved[(tile.y - REGION_ONE_START.y) * WIDTH + tile.x] \
						or map_data.walkable.has(tile) or map_data.chasms.has(tile) \
						or (tile - REGION_ONE_START).length_squared() < 9:
					continue
				var score := absi(int(distance[approach]) - 4) + MapGenerationRules.seeded_roll(tile, map_seed, 17333)
				if score < best_score and _statue_alcove_fits(map_data, distance, tile, approach):
					best_score = score
					best = tile
	if best.x >= 0:
		map_data.walkable[best] = true
		map_data.room_types[best] = "heartStatue"


static func _statue_alcove_fits(map_data: Dictionary, distance: Dictionary, tile: Vector2i, approach: Vector2i) -> bool:
	for step: Vector2i in MOVE_EIGHT_DIRECTIONS:
		var neighbor := tile + step
		if not map_data.walkable.has(neighbor):
			continue
		if not distance.has(neighbor) or (neighbor - approach).length_squared() > 1:
			return false
	return true


static func _add_gateway_chamber(map_data: Dictionary, region: int, center: Vector2i) -> void:
	var centers: Dictionary = map_data.get("gateway_centers", {})
	var offset := Vector2i.RIGHT * MapGenerationRules.GATEWAY_ISLAND_OFFSET
	centers[region] = center - offset
	map_data["gateway_centers"] = centers
	var radius := MapGenerationRules.GATEWAY_RADIUS
	var chasm_width := MapGenerationRules.GATEWAY_CHASM_WIDTH
	var edit_area := safe_area_bounds(map_data, region)
	var room_types: Dictionary = map_data["room_types"]
	var chasms: Dictionary = map_data["chasms"]
	var extent := radius + chasm_width
	for dy in range(-extent, extent + 1):
		var half_width := MapGenerationRules.gateway_half_width(dy, chasm_width)
		for dx in range(-half_width, half_width + 1):
			var cell := center + Vector2i(dx, dy)
			if not MapGenerationRules.gateway_floor(Vector2i(dx, dy)):
				chasms[cell] = true
				continue
			_add_floor(map_data, cell)
			if edit_area.has_point(cell):
				room_types[cell] = "safeArea"
	var entry := center + Vector2i.LEFT * MapGenerationRules.GATEWAY_HALF_LENGTH
	map_data["safe_area_entries"][region] = entry
	room_types[entry] = "safeEntry"
	room_types[center - offset + Vector2i.UP * radius] = "heal"
	if EnemyCatalog.GATEWAY_BOSSES.has(region):
		room_types[center] = "gatewayBoss"
		room_types[center + offset + Vector2i.UP * radius] = "bossWell"
	if region < REGION_COUNT - 1:
		var portal := center + Vector2i.RIGHT * MapGenerationRules.GATEWAY_HALF_LENGTH
		room_types[portal] = "safePortal"
		map_data["safe_portals"][region] = portal


static func _region_exit_rooms(layout_seed: int, reserved: PackedByteArray) -> Array[Rect2i]:
	var rng := MapGenerationRules.create_rng(layout_seed ^ 0x504f5254)
	var margin := WIDTH / 3
	var bottom_x := margin + floori(MapGenerationRules.next_random(rng) * (WIDTH - 2 * margin))
	var rooms: Array[Rect2i] = []
	var min_y := ceili((REGION_HEIGHT - 1) * 0.35)
	var max_y := floori((REGION_HEIGHT - 1) * 0.75)
	for right_side in [false, true]:
		var y := min_y + floori(MapGenerationRules.next_random(rng) * (max_y - min_y + 1))
		var candidates: Array[int] = []
		for offset in range(8, floori(WIDTH * 0.30)):
			var x := WIDTH - 1 - offset if right_side else offset
			# Leave the walls and the approach outside the gateway reservation.
			var bounds := exit_room_at(Vector2i(x, y)).grow(1).grow_side(SIDE_TOP, 1)
			var clear := true
			for row in range(bounds.position.y, bounds.end.y):
				var start := row * WIDTH + bounds.position.x
				if reserved.slice(start, start + bounds.size.x).has(1):
					clear = false
					break
			if clear:
				candidates.append(x)
		var index := floori(MapGenerationRules.next_random(rng) * candidates.size())
		rooms.append(exit_room_at(Vector2i(candidates[index], y)))
	# Preserve the seeded layout unless the bottom portal crowds a side portal.
	var min_x := maxi(margin, rooms[0].get_center().x + REGION_EXIT_MIN_X_GAP)
	var max_x := mini(WIDTH - 1 - margin, rooms[1].get_center().x - REGION_EXIT_MIN_X_GAP)
	assert(min_x <= max_x)
	if bottom_x < min_x or bottom_x > max_x:
		bottom_x = min_x + floori(MapGenerationRules.next_random(rng) * (max_x - min_x + 1))
	# The primary exit must remain first in region_exit_rooms.
	rooms.push_front(exit_room_at(Vector2i(bottom_x, REGION_HEIGHT - 2 - REGION_EXIT_ROOM_SIDE / 2)))
	return rooms


static func region_exit_room_entrance(room: Rect2i) -> Vector2i:
	return Vector2i(room.get_center().x, room.position.y - 1)


static func region_exit_portal(room: Rect2i) -> Vector2i:
	return room.get_center()


static func region_exit_marker_tiles(room: Rect2i) -> Array[Vector2i]:
	var row_center := region_exit_portal(room) + Vector2i.DOWN
	return [row_center + Vector2i.LEFT, row_center, row_center + Vector2i.RIGHT]


static func exit_room_at(portal: Vector2i) -> Rect2i:
	return Rect2i(portal, Vector2i.ONE).grow(REGION_EXIT_ROOM_SIDE / 2)


static func exit_rooms_in_region(map_data: Dictionary, region: int) -> Array[Rect2i]:
	var rooms: Array[Rect2i] = []
	for portal: Vector2i in map_data.get("portal_positions", []):
		if region > 0 and region_index_at(portal) == region:
			rooms.append(exit_room_at(portal))
	return rooms


static func is_region_exit_portal(map_data: Dictionary, position: Vector2i) -> bool:
	return region_index_at(position) > 0 and map_data.get("portal_positions", []).has(position)


static func region_exit_reward_group(region: int) -> String:
	return "boss-room-altar-r%d" % region


static func region_exit_reward_tile(room: Rect2i) -> Vector2i:
	return region_exit_portal(room) + Vector2i.UP


static func has_live_region_enemy(map_data: Dictionary, region: int, defeated: Array) -> bool:
	for position: Vector2i in map_data.get("enemy_positions", []):
		if region_index_at(position) == region and not defeated.has(position):
			return true
	return false


static func initialize_region_exit_progress(map_data: Dictionary, region: int) -> void:
	var progress: Dictionary = map_data.get("region_exit_progress", {})
	progress[region] = REGION_EXIT_WINS_PER_OPEN
	map_data["region_exit_progress"] = progress


static func _add_region_exit_room(map_data: Dictionary, region: int, room: Rect2i) -> void:
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			_add_floor(map_data, Vector2i(x, y))
	var entrance := region_exit_room_entrance(room)
	_add_floor(map_data, entrance)
	var portal := region_exit_portal(room)
	map_data["room_types"][portal] = "portal"
	map_data["portal_positions"].append(portal)
	var exit_rooms: Dictionary = map_data.get("region_exit_rooms", {})
	# The first room is the central one. All portals share the region's progress.
	if not exit_rooms.has(region):
		exit_rooms[region] = room
		map_data["region_exit_rooms"] = exit_rooms
		initialize_region_exit_progress(map_data, region)


static func _add_choice_altar(tiles: Array[Vector2i], region: int, group_id: String, tier: String,
		altar_tiles: Dictionary, card_spawns: Array) -> void:
	for tile in tiles:
		altar_tiles[tile] = {"group_id": group_id, "tier": tier}
		card_spawns.append({
			"pos": tile,
			"region": region,
			"rarity": tier,
			"sticker_chance": 1.0 if CardStickers.ENABLED and tier == "rare" else FIELD_CARD_STICKER_CHANCE,
			"choice_group": group_id,
			"altar_tier": tier,
		})


static func seeded_region_encounter(position: Vector2i, map_seed: int) -> int:
	var browser_position := Vector2i(position.x - START.x, position.y)
	var encounter_roll := MapGenerationRules.seeded_roll(browser_position, map_seed, 4001)
	var content_region := region_index_at(position) - 1
	return EnemyCatalog.pick_region_encounter_from_roll(content_region, encounter_roll)


static func _open_diagonal_chasm_corners(map_data: Dictionary, start_y: int,
		blocked: PackedByteArray, budget: RefCounted) -> void:
	var chasms: Dictionary = map_data["chasms"]
	if chasms.is_empty():
		return
	var walkable: Dictionary = map_data["walkable"]
	var open_cells := PackedByteArray()
	open_cells.resize(WIDTH * REGION_HEIGHT)
	for local_y in range(REGION_HEIGHT):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		for x in range(WIDTH):
			var cell := Vector2i(x, start_y + local_y)
			open_cells[local_y * WIDTH + x] = int(walkable.has(cell) or chasms.has(cell))
	var opened := (await MapGenerationRules.open_diagonal_wall_corners(open_cells, blocked, WIDTH, REGION_HEIGHT, budget))
	if budget != null and budget.cancelled:
		return
	# Keep enemy and gate routes fixed after placement by extending the chasm.
	for index in opened:
		chasms[Vector2i(index % WIDTH, start_y + index / WIDTH)] = true


static func _place_event_room(map_data: Dictionary, main_floor: PackedByteArray,
		safe_area_blocked: PackedByteArray, region: int, map_seed: int, budget: RefCounted, kind: String) -> bool:
	var start_y := region * REGION_STRIDE
	var walkable: Dictionary = map_data["walkable"]
	var chasms: Dictionary = map_data["chasms"]
	var reserved: Dictionary = map_data["room_types"].duplicate()
	for cell in map_data["floor_deck_spawn_positions"]:
		reserved[cell] = true
	for cell in map_data["enemy_positions"]:
		reserved[cell] = true
	for cell in map_data["gates"]:
		reserved[cell] = true
	for spawn in map_data["floor_card_spawns"]:
		reserved[spawn["pos"]] = true
	for cell in map_data["service_slot_tiles"]:
		reserved[cell] = true
	var side := LAKE_SIDE if kind == "mercury" else CHOICE_ROOM_SIDE
	if kind == GoldThread.TERRAIN:
		side = GoldThread.SIDE
	var max_approach := 9
	var random := RandomNumberGenerator.new()
	random.seed = (map_seed ^ (region * 2654435761) ^ 0x269ef733) & 0x7fffffffffffffff
	if kind == GoldThread.TERRAIN:
		random.seed ^= 0x73696c6b
	var first_cell := random.randi_range(0, main_floor.size() - 1)
	var directions: Array = MapGenerationRules.CARDINAL_DIRECTIONS
	var first_direction := random.randi_range(0, directions.size() - 1)
	for offset in range(main_floor.size()):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return false
		var index := (first_cell + offset) % main_floor.size()
		if main_floor[index] == 0:
			continue
		var anchor := Vector2i(index % WIDTH, start_y + (index / WIDTH))
		if not walkable.has(anchor) or reserved.has(anchor):
			continue
		for direction_offset in range(directions.size()):
			var step: Vector2i = directions[(first_direction + direction_offset) % directions.size()]
			var across := Vector2i(-step.y, step.x)
			# A short straight approach lets wider rooms sit beyond tight corridors.
			for distance in range(1, max_approach + 1):
				var door := anchor + step * distance
				if not _event_row_clear(door, across, 1, start_y, walkable, chasms, safe_area_blocked):
					break
				var clear := true
				for depth in range(side + 2):
					var rim := (side + 1) >> 1
					if kind == "mercury":
						# Narrow the rock margin only where the lake banks taper.
						rim = mini(rim, 3 + depth)
					if not _event_row_clear(door + step * depth, across, rim, start_y, walkable, chasms, safe_area_blocked):
						clear = false
						break
				if not clear:
					continue
				for i in range(1, distance):
					walkable[anchor + step * i] = true
				if kind == "choice":
					_add_choice_room(map_data, door, step, across, region)
				elif kind == "mirror":
					_add_mirror_room(map_data, door, step, across)
				elif kind == "mercury":
					_add_mercury_lake(map_data, door, step, across, region, random)
				elif kind == GoldThread.TERRAIN:
					GoldThread.add_room(map_data, door, step, across, random)
				else:
					_add_fork_room(map_data, door, step, across, region)
				return true
	return false


static func _event_row_clear(center: Vector2i, across: Vector2i, rim: int, start_y: int,
		walkable: Dictionary, chasms: Dictionary, reserved: PackedByteArray) -> bool:
	for lateral in range(-rim, rim + 1):
		var cell := center + across * lateral
		if cell.x < 1 or cell.x >= WIDTH - 1 or cell.y <= start_y or cell.y >= start_y + REGION_HEIGHT - 1:
			return false
		if walkable.has(cell) or chasms.has(cell) or reserved[(cell.y - start_y) * WIDTH + cell.x] != 0:
			return false
	return true


static func _add_mirror_room(map_data: Dictionary, door: Vector2i, step: Vector2i, across: Vector2i) -> void:
	var center := door + step * 3
	map_data.walkable[door] = true
	map_data.mirror_rooms[center] = false
	for depth in range(-2, 3):
		for lateral in range(-2, 3):
			map_data.walkable[center + step * depth + across * lateral] = true


static func choice_room_group_id(region: int) -> String:
	return "choice-room-r%d" % region


static func _add_choice_room(map_data: Dictionary, door: Vector2i, step: Vector2i, across: Vector2i, region: int) -> void:
	var group_id := choice_room_group_id(region)
	var walkable: Dictionary = map_data["walkable"]
	var spawns: Array = map_data["floor_card_spawns"]
	var altars: Dictionary = map_data["choice_altar_tiles"]
	walkable[door] = true
	map_data["room_types"][door] = "choiceRoomEntrance"
	for depth in range(CHOICE_ROOM_SIDE):
		for lateral in range(CHOICE_ROOM_SIDE):
			var cell := door + step * (depth + 1) + across * (lateral - 2)
			walkable[cell] = true
			altars[cell] = {"group_id": group_id}
			spawns.append({"pos": cell, "region": region, "rarity": "mixed",
				"choice_group": group_id, "sticker_chance": FIELD_CARD_STICKER_CHANCE})


static func _add_mercury_lake(map_data: Dictionary, door: Vector2i, step: Vector2i,
		across: Vector2i, region: int, random: RandomNumberGenerator) -> void:
	# Two staggered bays. Vary the banks while keeping open paths to all three islands.
	if random.randi() % 2:
		across = -across
	var left := [random.randi_range(1, 2), 3, 4, 4, random.randi_range(3, 4), 2,
		random.randi_range(3, 4), 2, random.randi_range(0, 1)]
	var right := [1, 2, random.randi_range(2, 3), 2, random.randi_range(3, 4), 4, 4,
		random.randi_range(3, 4), random.randi_range(1, 2)]
	map_data.walkable[door] = true
	for row in range(LAKE_SIDE):
		var axis := door + step * (row + 1)
		for lateral in range(-left[row], right[row] + 1):
			var pos := axis + across * lateral
			map_data.walkable[pos] = true
			map_data.room_types[pos] = "mercury"
	var center := door + step * 5
	var offset := step * 2 + across * 3
	for island in [center - offset, center + offset]:
		map_data.room_types.erase(island)
		map_data.floor_card_spawns.append({"pos": island, "region": region, "rarity": "rare",
			"choice_group": "", "altar_tier": "lake"})
	map_data.room_types.erase(center)
	map_data.floor_card_spawns.append({"pos": center, "region": region, "rarity": "permanent3",
		"permanent_tier": 3, "choice_group": "", "altar_tier": "lake"})


static func _add_fork_room(map_data: Dictionary, door: Vector2i, step: Vector2i,
		across: Vector2i, region: int) -> void:
	var center := door + step * 3
	map_data.walkable[door] = true
	for depth in range(-2, 3):
		for lateral in range(-2, 3):
			if (depth < 0 and lateral != 0) or (depth > 0 and lateral == 0):
				continue
			map_data.walkable[center + step * depth + across * lateral] = true
	var heal := center + step + across * 2
	var reward := center + step - across * 2
	var group := "fork-r%d" % region
	map_data.room_types[heal] = "heal"
	for pos in [heal, reward]:
		map_data.choice_altar_tiles[pos] = {"group_id": group}
	map_data.floor_card_spawns.append({"pos": reward, "region": region,
		"rarity": "rare", "choice_group": group, "altar_tier": "fork"})


static func _generate_region_zero(map_data: Dictionary, map_seed: int) -> void:
	var cy := START.y
	# Starting room (3x3: x = 105..107, y = cy-1..cy+1, centered on START)
	for y in range(cy - 1, cy + 2):
		for x in range(105, 108):
			_add_floor(map_data, Vector2i(x, y))
	# Corridor 1 (x = 108..110, y = cy): Battle 1 (2 rats)
	for x in range(108, 111):
		_add_floor(map_data, Vector2i(x, cy))
	var first_enemy := Vector2i(109, cy)
	map_data["enemy_positions"].append(first_enemy)
	map_data["enemy_encounters"][first_enemy] = 90
	# Deck room (3x3: x = 111..113, y = cy-1..cy+1) at the corner of the ㄱ layout
	for y in range(cy - 1, cy + 2):
		for x in range(111, 114):
			_add_floor(map_data, Vector2i(x, y))
	var deck_positions: Array[Vector2i] = [Vector2i(112, cy - 1), Vector2i(113, cy)]
	var presets: Array[int] = [0, 1]
	var preset_rng := RandomNumberGenerator.new()
	preset_rng.seed = map_seed ^ 0x4a3b2c1d
	if preset_rng.randi_range(0, 1) == 1:
		presets = [1, 0]
	var preset_map: Dictionary = map_data.get("region_zero_vault_presets", {})
	var zero_floor_spawns: Array = map_data.get("floor_deck_spawn_positions", [])
	for idx in range(deck_positions.size()):
		var vpos := deck_positions[idx]
		zero_floor_spawns.append(vpos)
		preset_map["%d,%d" % [vpos.x, vpos.y]] = presets[idx]
	map_data["region_zero_vault_presets"] = preset_map
	map_data["floor_deck_spawn_positions"] = zero_floor_spawns
	# Corridor 2 (vertical downward, x = 112, y = cy+2..cy+4): Battle 2 (3 rats)
	for y in range(cy + 2, cy + 5):
		_add_floor(map_data, Vector2i(112, y))
	var second_enemy := Vector2i(112, cy + 3)
	map_data["enemy_positions"].append(second_enemy)
	map_data["enemy_encounters"][second_enemy] = 92
	# Portal room (3x3: x = 111..113, y = cy+5..cy+7)
	for y in range(cy + 5, cy + 8):
		for x in range(111, 114):
			_add_floor(map_data, Vector2i(x, y))
	var portal_pos := Vector2i(112, cy + 6)
	map_data["room_types"][portal_pos] = "portal"
	map_data["portal_positions"].append(portal_pos)

	# Region 0 gateway chamber: 3x3 safe area, corridor, healing room and portal.
	var safe_entry := Vector2i(133, cy)
	map_data["safe_area_entries"][0] = safe_entry
	_add_floor(map_data, safe_entry)
	map_data["room_types"][safe_entry] = "safeEntry"
	for dy in range(-1, 2):
		for x in range(134, 137):
			var safe_pos := Vector2i(x, cy + dy)
			_add_floor(map_data, safe_pos)
			map_data["room_types"][safe_pos] = "safeArea"
	for x in range(137, 146):
		var corridor_pos := Vector2i(x, cy)
		_add_floor(map_data, corridor_pos)
		map_data["room_types"][corridor_pos] = "empty"
	for dy in range(-1, 2):
		for x in range(146, 149):
			var right_pos := Vector2i(x, cy + dy)
			_add_floor(map_data, right_pos)
			map_data["room_types"][right_pos] = "empty"
	map_data["room_types"][Vector2i(147, cy)] = "heal"
	var safe_portal := Vector2i(149, cy)
	_add_floor(map_data, safe_portal)
	map_data["room_types"][safe_portal] = "safePortal"
	map_data["safe_portals"][0] = safe_portal


static func _compute_corridor_chains(region_cells: Dictionary, budget: RefCounted = null) -> Dictionary:
	var deg2: Dictionary = {}
	for raw_cell in region_cells.keys():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		var cell: Vector2i = raw_cell
		var deg := 0
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if region_cells.has(cell + dir):
				deg += 1
		if deg == 2:
			deg2[cell] = true
	var chain_of: Dictionary = {}
	var next_id := 0
	for raw_cell in deg2.keys():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		var start_cell: Vector2i = raw_cell
		if chain_of.has(start_cell):
			continue
		var cid := next_id
		next_id += 1
		var q: Array[Vector2i] = [start_cell]
		chain_of[start_cell] = cid
		var qi := 0
		while qi < q.size():
			if budget != null and budget.should_yield():
				await budget.next_frame()
				if budget.cancelled:
					return {}
			var cur := q[qi]
			qi += 1
			for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nxt: Vector2i = cur + dir
				if deg2.has(nxt) and not chain_of.has(nxt):
					chain_of[nxt] = cid
					q.append(nxt)
	return chain_of


static func _region_grid_index(pos: Vector2i, start_y: int) -> int:
	return (pos.y - start_y + 1) * REGION_GRID_STRIDE + (pos.x + 1)


static func _region_grid_vec(g: int, start_y: int) -> Vector2i:
	@warning_ignore("integer_division")
	var gy := g / REGION_GRID_STRIDE
	var gx := g - gy * REGION_GRID_STRIDE
	return Vector2i(gx - 1, start_y + gy - 1)


static func _place_region_enemy_positions(
	map_data: Dictionary,
	map_seed: int,
	main_floor: PackedByteArray,
	start_y: int, budget: RefCounted = null) -> Array[Vector2i]:
	var room_types: Dictionary = map_data["room_types"]
	var walkable: Dictionary = map_data["walkable"]
	var safe_start := Vector2i(START.x, start_y)
	var safe_start_g := _region_grid_index(safe_start, start_y)
	var region_cells: Dictionary = {}
	var region_mask := PackedByteArray()
	region_mask.resize(REGION_GRID_SIZE)
	region_mask.fill(0)
	var ordered_grid_cells := PackedInt32Array()
	var detached_floor := {}
	var eligible_chokepoints: Dictionary = {}
	var eligible_mask := PackedByteArray()
	eligible_mask.resize(REGION_GRID_SIZE)
	eligible_mask.fill(0)
	var chokepoint_patterns: Dictionary = {}
	for local_y in range(REGION_HEIGHT):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return []
		var row_grid := (local_y + 1) * REGION_GRID_STRIDE + 1
		var row_floor := local_y * WIDTH
		for x in range(WIDTH):
			var position := Vector2i(x, start_y + local_y)
			if not walkable.has(position) or is_gateway_tile(map_data, position):
				continue
			var index := row_floor + x
			if index >= main_floor.size() or not main_floor[index]:
				detached_floor[position] = true
				continue
			var g := row_grid + x
			region_cells[position] = true
			region_mask[g] = 1
			ordered_grid_cells.append(g)
			if room_types.has(position):
				continue
			if maxi(absi(position.x - safe_start.x), absi(position.y - safe_start.y)) <= ENEMY_START_SAFE_RADIUS:
				continue
			if _is_local_enemy_chokepoint(map_data, position, chokepoint_patterns):
				eligible_chokepoints[position] = true
				eligible_mask[g] = 1
	if ordered_grid_cells.is_empty() or eligible_chokepoints.is_empty():
		return []

	var corridor_chains := (await _compute_corridor_chains(region_cells, budget))
	if budget != null and budget.cancelled:
		return []
	var corridor_chain_grid := PackedInt32Array()
	corridor_chain_grid.resize(REGION_GRID_SIZE)
	corridor_chain_grid.fill(-1)
	for raw_pos in corridor_chains.keys():
		corridor_chain_grid[_region_grid_index(raw_pos as Vector2i, start_y)] = int(corridor_chains[raw_pos])

	var used_chains: Dictionary = {}
	var placed_mask := PackedByteArray()
	placed_mask.resize(REGION_GRID_SIZE)
	placed_mask.fill(0)
	var visited_stamp := PackedInt32Array()
	visited_stamp.resize(REGION_GRID_SIZE)
	visited_stamp.fill(0)
	var visit_token := [0]
	var cell_to_node := PackedInt32Array()
	cell_to_node.resize(REGION_GRID_SIZE)
	cell_to_node.fill(-1)
	var selected: Array[Vector2i] = []
	var components := (await _enemy_partition_components_grid(
		ordered_grid_cells, region_mask, placed_mask, visited_stamp, visit_token, budget))
	if budget != null and budget.cancelled:
		return []
	var max_iterations := mini(220, eligible_chokepoints.size())
	# Detached floor already counts toward the map total. Keep enough zones for loot and gates.
	var target := maxi(20, REGION_COMPONENT_TARGET - int(walkable_components(detached_floor, {}).count))
	for _iter in range(max_iterations):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return []
		var target_index := -1
		var target_is_start := false
		var best_priority := 0
		var first_order := 0
		for index in range(components.size()):
			var comp: PackedInt32Array = components[index]
			var comp_size := comp.size()
			if comp_size <= START_COMPONENT_MAX_TILES:
				continue
			var has_start := comp.has(safe_start_g)
			if not has_start and comp_size <= REGION_COMPONENT_MAX_TILES:
				continue
			var priority := 500000 + comp_size if has_start else comp_size
			var order := comp[0]
			if priority > best_priority or (priority == best_priority and order < first_order):
				best_priority = priority
				first_order = order
				target_index = index
				target_is_start = has_start
		if target_index < 0:
			break

		var target_comp: PackedInt32Array = components.pop_at(target_index)
		var cut := (await _pick_component_split_chokepoint_grid(
			target_comp, safe_start, safe_start_g, start_y, target_is_start,
			eligible_mask, selected, corridor_chain_grid, used_chains,
			map_seed, ENEMY_MIN_MANHATTAN_DIST, cell_to_node, budget))
		if budget != null and budget.cancelled:
			return []
		if cut.x < 0 and target_comp.size() > 160:
			cut = (await _pick_component_split_chokepoint_grid(
				target_comp, safe_start, safe_start_g, start_y, target_is_start,
				eligible_mask, selected, corridor_chain_grid, used_chains,
				map_seed, 3, cell_to_node, budget))
			if budget != null and budget.cancelled:
				return []
		if cut.x < 0 and target_is_start and target_comp.size() > REGION_COMPONENT_MAX_TILES:
			cut = (await _pick_component_split_chokepoint_grid(
				target_comp, safe_start, safe_start_g, start_y, false,
				eligible_mask, selected, corridor_chain_grid, used_chains,
				map_seed, 3, cell_to_node, budget))
			if budget != null and budget.cancelled:
				return []
		if cut.x < 0:
			continue
		var cut_g := _region_grid_index(cut, start_y)
		placed_mask[cut_g] = 1
		selected.append(cut)
		var cut_chain := corridor_chain_grid[cut_g]
		if cut_chain >= 0:
			used_chains[cut_chain] = true
		# Removing a tile can only split its own component. Restore row-major
		# starting order to keep the same breadth-first walks and seeded choices.
		target_comp.sort()
		components.append_array(await _enemy_partition_components_grid(
			target_comp, region_mask, placed_mask, visited_stamp, visit_token, budget))
		if budget != null and budget.cancelled:
			return []
	return (await _prune_redundant_enemies_grid(
		ordered_grid_cells, region_mask, selected, safe_start, safe_start_g, start_y,
		eligible_mask, corridor_chain_grid, used_chains, target, budget))


static func _enemy_partition_components_grid(
	ordered_cells: PackedInt32Array,
	region_mask: PackedByteArray,
	placed_mask: PackedByteArray,
	visited_stamp: PackedInt32Array,
	visit_token: Array,
	budget: RefCounted
) -> Array[PackedInt32Array]:
	visit_token[0] = int(visit_token[0]) + 1
	var stamp: int = int(visit_token[0])
	var components: Array[PackedInt32Array] = []
	for cell in ordered_cells:
		if visited_stamp[cell] == stamp or placed_mask[cell] != 0:
			continue
		var component := PackedInt32Array()
		component.append(cell)
		visited_stamp[cell] = stamp
		var index := 0
		while index < component.size():
			if budget != null and budget.should_yield():
				await budget.next_frame()
				if budget.cancelled:
					return []
			var current := component[index]
			index += 1
			for off in REGION_EIGHT_OFFSETS:
				var neighbor := current + off
				if visited_stamp[neighbor] != stamp and placed_mask[neighbor] == 0 and region_mask[neighbor] != 0:
					visited_stamp[neighbor] = stamp
					component.append(neighbor)
		components.append(component)
	return components


static func _prune_redundant_enemies_grid(
	ordered_grid_cells: PackedInt32Array,
	region_mask: PackedByteArray,
	enemies_in: Array[Vector2i],
	safe_start: Vector2i,
	safe_start_g: int,
	start_y: int,
	eligible_mask: PackedByteArray,
	corridor_chain_grid: PackedInt32Array,
	used_chains: Dictionary,
	target: int,
	budget: RefCounted = null
) -> Array[Vector2i]:
	var enemies: Array[Vector2i] = []
	enemies.assign(enemies_in)
	var split_attempted_pairs: Dictionary = {}
	var enemy_mask := PackedByteArray()
	enemy_mask.resize(REGION_GRID_SIZE)
	enemy_mask.fill(0)
	var comp_of_grid := PackedInt32Array()
	comp_of_grid.resize(REGION_GRID_SIZE)
	var enemy_grids := PackedInt32Array()
	for _pass in range(60):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return []
		enemy_grids.resize(enemies.size())
		for ei in range(enemies.size()):
			var eg := _region_grid_index(enemies[ei], start_y)
			enemy_grids[ei] = eg
			enemy_mask[eg] = 1
		comp_of_grid.fill(-1)
		var comp_tiles: Array[PackedInt32Array] = []
		var comp_sizes: Array[int] = []
		var start_comp := -1
		for cell in ordered_grid_cells:
			if comp_of_grid[cell] != -1 or enemy_mask[cell] != 0:
				continue
			var cid := comp_sizes.size()
			var q := PackedInt32Array()
			q.append(cell)
			comp_of_grid[cell] = cid
			var qi := 0
			while qi < q.size():
				if budget != null and budget.should_yield():
					await budget.next_frame()
					if budget.cancelled:
						return []
				var cur := q[qi]
				qi += 1
				if cur == safe_start_g:
					start_comp = cid
				for off in REGION_EIGHT_OFFSETS:
					var nxt := cur + off
					if region_mask[nxt] != 0 and comp_of_grid[nxt] == -1 and enemy_mask[nxt] == 0:
						comp_of_grid[nxt] = cid
						q.append(nxt)
			comp_tiles.append(q)
			comp_sizes.append(q.size())

		var changed := false
		# 1. Always remove every self-loop enemy (all neighbors in <= 1 component).
		var kept: Array[Vector2i] = []
		var pair_enemies: Dictionary = {} # pair_key -> Array[Vector2i]
		for ei in range(enemies.size()):
			var ep := enemies[ei]
			var eg := enemy_grids[ei]
			var touched: Array[int] = []
			for off in REGION_EIGHT_OFFSETS:
				var cid := comp_of_grid[eg + off]
				if cid >= 0 and not touched.has(cid):
					touched.append(cid)
			if touched.size() <= 1:
				changed = true
				continue
			kept.append(ep)
			if touched.size() == 2:
				var a := mini(touched[0], touched[1])
				var b := maxi(touched[0], touched[1])
				var pk := (a << 14) | b
				if not pair_enemies.has(pk):
					pair_enemies[pk] = []
				(pair_enemies[pk] as Array).append(ep)
		for eg in enemy_grids:
			enemy_mask[eg] = 0
		if changed:
			enemies = kept
			continue

		# 2. Resolve parallel-edge enemies: merge (A, B) if under limit, otherwise split the larger side to form a true 3-zone loop!
		var to_remove: Dictionary = {}
		var best_parallel_pk := -1
		var best_parallel_merged := 999999
		for raw_pk in pair_enemies.keys():
			var pk := int(raw_pk)
			var elist: Array = pair_enemies[pk]
			if elist.size() <= 1:
				continue
			var a := pk >> 14
			var b := pk & 0x3fff
			var merged_sz := comp_sizes[a] + comp_sizes[b] + elist.size()
			var max_allowed := (START_COMPONENT_MAX_TILES + 25) if (a == start_comp or b == start_comp) else PRUNE_MERGE_MAX_TILES
			if merged_sz <= max_allowed and merged_sz < best_parallel_merged:
				best_parallel_merged = merged_sz
				best_parallel_pk = pk
		if best_parallel_pk >= 0:
			for ep_raw in pair_enemies[best_parallel_pk]:
				to_remove[ep_raw] = true
			var next_enemies: Array[Vector2i] = []
			for ep in enemies:
				if not to_remove.has(ep):
					next_enemies.append(ep)
			enemies = next_enemies
			continue

		# 2b. For remaining parallel pairs that are too large to merge, split the larger zone between e1 and e2.
		var added_split := Vector2i(-1, -1)
		for raw_pk in pair_enemies.keys():
			var pk := int(raw_pk)
			var elist: Array = pair_enemies[pk]
			if elist.size() <= 1:
				continue
			var a := pk >> 14
			var b := pk & 0x3fff
			var e1: Vector2i = elist[0]
			var e2: Vector2i = elist[1]
			var attempt_key := "%d,%d|%d,%d" % [e1.x, e1.y, e2.x, e2.y]
			if split_attempted_pairs.has(attempt_key):
				continue
			split_attempted_pairs[attempt_key] = true
			var sides: Array[int] = [a, b]
			if comp_sizes[b] > comp_sizes[a]:
				sides = [b, a]
			for side_cid in sides:
				if side_cid == start_comp and comp_sizes[side_cid] < START_COMPONENT_MIN_TILES + 20:
					continue
				var cut := (await _find_parallel_breaker_cut_grid(
					comp_tiles[side_cid], comp_of_grid, side_cid,
					_region_grid_index(e1, start_y), _region_grid_index(e2, start_y),
					safe_start_g, start_y, side_cid == start_comp,
					eligible_mask, enemies, corridor_chain_grid, used_chains, budget))
				if budget != null and budget.cancelled:
					return []
				if cut.x >= 0:
					added_split = cut
					break
			if added_split.x >= 0:
				break
		if added_split.x >= 0:
			enemies.append(added_split)
			var split_chain := corridor_chain_grid[_region_grid_index(added_split, start_y)]
			if split_chain >= 0:
				used_chains[split_chain] = true
			continue

		# Merge the smallest neighboring zones first, then absorb any tiny fragments.
		var best_tiny_enemy := Vector2i(-1, -1)
		var best_tiny_merged := 999999
		for ei in range(enemies.size()):
			var ep := enemies[ei]
			var eg := enemy_grids[ei]
			var touched: Array[int] = []
			for off in REGION_EIGHT_OFFSETS:
				var cid := comp_of_grid[eg + off]
				if cid >= 0 and not touched.has(cid):
					touched.append(cid)
			if touched.size() != 2:
				continue
			var a := touched[0]
			var b := touched[1]
			if comp_sizes.size() <= target and mini(comp_sizes[a], comp_sizes[b]) > 10:
				continue
			var merged_sz := comp_sizes[a] + comp_sizes[b] + 1
			var max_allowed := (START_COMPONENT_MAX_TILES + 15) if (a == start_comp or b == start_comp) else PRUNE_MERGE_MAX_TILES
			if merged_sz <= max_allowed and merged_sz < best_tiny_merged:
				best_tiny_merged = merged_sz
				best_tiny_enemy = ep
		if best_tiny_enemy.x >= 0:
			var next_enemies: Array[Vector2i] = []
			for ep in enemies:
				if ep != best_tiny_enemy:
					next_enemies.append(ep)
			enemies = next_enemies
			continue
		break
	return enemies


static func _find_parallel_breaker_cut_grid(
	tiles: PackedInt32Array,
	comp_of_grid: PackedInt32Array,
	side_cid: int,
	e1_g: int,
	e2_g: int,
	safe_start_g: int,
	start_y: int,
	is_start: bool,
	eligible_mask: PackedByteArray,
	enemies: Array[Vector2i],
	corridor_chain_grid: PackedInt32Array,
	used_chains: Dictionary,
	budget: RefCounted = null
) -> Vector2i:
	var u1 := -1
	var u2 := -1
	for off in REGION_EIGHT_OFFSETS:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return Vector2i(-1, -1)
		if comp_of_grid[e1_g + off] == side_cid:
			u1 = e1_g + off
		if comp_of_grid[e2_g + off] == side_cid:
			u2 = e2_g + off
	if u1 < 0 or u2 < 0 or u1 == u2:
		return Vector2i(-1, -1)

	# Find shortest path between u1 and u2 inside this component; any separating cut MUST lie on this path!
	var parent := PackedInt32Array()
	parent.resize(REGION_GRID_SIZE)
	parent.fill(-2)
	parent[u1] = -1
	var q := PackedInt32Array()
	q.append(u1)
	var qi := 0
	var found := false
	while qi < q.size():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return Vector2i(-1, -1)
		var cur := q[qi]
		qi += 1
		if cur == u2:
			found = true
			break
		for off in REGION_EIGHT_OFFSETS:
			var nxt := cur + off
			if comp_of_grid[nxt] == side_cid and parent[nxt] == -2:
				parent[nxt] = cur
				q.append(nxt)
	if not found:
		return Vector2i(-1, -1)

	var path := PackedInt32Array()
	var trace := u2
	while trace >= 0:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return Vector2i(-1, -1)
		if trace != u1 and trace != u2:
			path.append(trace)
		trace = parent[trace]

	var vis_stamp := PackedInt32Array()
	vis_stamp.resize(REGION_GRID_SIZE)
	vis_stamp.fill(0)
	var stamp := 0
	var best_cut := Vector2i(-1, -1)
	var best_balance := -1
	for cand_g in path:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return Vector2i(-1, -1)
		if eligible_mask[cand_g] == 0:
			continue
		var cand_chain := corridor_chain_grid[cand_g]
		if cand_chain >= 0 and used_chains.has(cand_chain):
			continue
		var cand := _region_grid_vec(cand_g, start_y)
		var too_close := false
		for ep in enemies:
			if absi(cand.x - ep.x) + absi(cand.y - ep.y) < 3:
				too_close = true
				break
		if too_close:
			continue
		# Check if removing cand truly separates u1 from u2 inside this component!
		stamp += 1
		vis_stamp[u1] = stamp
		var bq := PackedInt32Array()
		bq.append(u1)
		var bqi := 0
		var reaches_u2 := false
		var start_in_u1 := (u1 == safe_start_g)
		while bqi < bq.size():
			if budget != null and budget.should_yield():
				await budget.next_frame()
				if budget.cancelled:
					return Vector2i(-1, -1)
			var cur := bq[bqi]
			bqi += 1
			if cur == u2:
				reaches_u2 = true
				break
			if cur == safe_start_g:
				start_in_u1 = true
			for off in REGION_EIGHT_OFFSETS:
				var nxt := cur + off
				if nxt != cand_g and comp_of_grid[nxt] == side_cid and vis_stamp[nxt] != stamp:
					vis_stamp[nxt] = stamp
					bq.append(nxt)
		if reaches_u2:
			continue
		var sz1 := bq.size()
		var sz2 := tiles.size() - 1 - sz1
		if mini(sz1, sz2) < MIN_SPLIT_FRAGMENT_TILES:
			continue
		if is_start:
			var start_sz := sz1 if start_in_u1 else sz2
			if start_sz < START_COMPONENT_MIN_TILES:
				continue
		var balance := mini(sz1, sz2)
		if balance > best_balance:
			best_balance = balance
			best_cut = cand
	return best_cut


static func _pick_component_split_chokepoint_grid(
	comp: PackedInt32Array,
	safe_start: Vector2i,
	safe_start_g: int,
	start_y: int,
	is_start: bool,
	eligible_mask: PackedByteArray,
	selected_enemies: Array[Vector2i],
	corridor_chain_grid: PackedInt32Array,
	used_chains: Dictionary,
	map_seed: int,
	min_enemy_dist: int,
	cell_to_node: PackedInt32Array,
	budget: RefCounted = null
) -> Vector2i:
	var n := comp.size()
	var root_idx := 0
	for i in range(n):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				for j in range(i):
					cell_to_node[comp[j]] = -1
				return Vector2i(-1, -1)
		var g := comp[i]
		cell_to_node[g] = i
		if is_start and g == safe_start_g:
			root_idx = i

	# Iterative Tarjan DFS for articulation points, subtree sizes, and true cycle membership.
	var disc := PackedInt32Array()
	disc.resize(n)
	disc.fill(-1)
	var low := PackedInt32Array()
	low.resize(n)
	low.fill(0)
	var parent := PackedInt32Array()
	parent.resize(n)
	parent.fill(-1)
	var sub_size := PackedInt32Array()
	sub_size.resize(n)
	sub_size.fill(1)
	var adj: Array = []
	adj.resize(n)
	for i in range(n):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				for g in comp:
					cell_to_node[g] = -1
				return Vector2i(-1, -1)
		var nbrs: Array[int] = []
		var g := comp[i]
		for off in REGION_EIGHT_OFFSETS:
			var nb := cell_to_node[g + off]
			if nb >= 0:
				nbrs.append(nb)
		adj[i] = nbrs
	for g in comp:
		cell_to_node[g] = -1

	var next_edge := PackedInt32Array()
	next_edge.resize(n)
	next_edge.fill(0)
	var detached_sum := PackedInt32Array()
	detached_sum.resize(n)
	detached_sum.fill(0)
	var max_detached := PackedInt32Array()
	max_detached.resize(n)
	max_detached.fill(0)
	var has_cycle_child := PackedByteArray()
	has_cycle_child.resize(n)
	has_cycle_child.fill(0)

	var timer := 0
	disc[root_idx] = 0
	low[root_idx] = 0
	timer = 1
	var stack: Array[int] = [root_idx]
	while not stack.is_empty():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return Vector2i(-1, -1)
		var u: int = stack[stack.size() - 1]
		var nbrs: Array = adj[u]
		var ei := next_edge[u]
		if ei < nbrs.size():
			next_edge[u] = ei + 1
			var v: int = nbrs[ei]
			if disc[v] == -1:
				parent[v] = u
				disc[v] = timer
				low[v] = timer
				timer += 1
				stack.append(v)
			elif v != parent[u]:
				if disc[v] < low[u]:
					low[u] = disc[v]
		else:
			stack.pop_back()
			var p := parent[u]
			if p != -1:
				sub_size[p] += sub_size[u]
				if low[u] < low[p]:
					low[p] = low[u]
				if low[u] <= disc[p] and sub_size[u] >= 2:
					has_cycle_child[p] = 1
				if low[u] >= disc[p]:
					detached_sum[p] += sub_size[u]
					if sub_size[u] > max_detached[p]:
						max_detached[p] = sub_size[u]

	var best_cut := Vector2i(-1, -1)
	var best_score := -1.0
	var fallback_loop_cut := Vector2i(-1, -1)
	var fallback_loop_score := -1.0

	for i in range(n):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return Vector2i(-1, -1)
		if i == root_idx:
			continue
		var g := comp[i]
		if eligible_mask[g] == 0:
			continue
		# Never place a second enemy in the same 1-wide corridor chain.
		var c_chain := corridor_chain_grid[g]
		if c_chain >= 0 and used_chains.has(c_chain):
			continue
		var pos := _region_grid_vec(g, start_y)
		# Hard minimum Manhattan spacing from all already-placed enemies.
		var too_close := false
		for ep in selected_enemies:
			if absi(pos.x - ep.x) + absi(pos.y - ep.y) < min_enemy_dist:
				too_close = true
				break
		if too_close:
			continue
		var jitter := MapGenerationRules.seeded_roll(pos, map_seed, 3107) * 0.5
		var root_side := n - 1 - detached_sum[i]
		if is_start and root_side < START_COMPONENT_MIN_TILES:
			continue

		if max_detached[i] >= MIN_SPLIT_FRAGMENT_TILES and (is_start or root_side >= MIN_SPLIT_FRAGMENT_TILES):
			var split_score := float(mini(root_side, max_detached[i])) + jitter
			if is_start:
				var target_fit := 120.0 - absf(float(root_side) - 55.0)
				split_score = target_fit + minf(float(max_detached[i]), 80.0) * 0.4 + jitter
			if split_score > best_score:
				best_score = split_score
				best_cut = pos
		else:
			# Only break ACTUAL cycles (never dead-end corridor stubs!).
			var on_cycle := (low[i] < disc[i]) or (has_cycle_child[i] != 0)
			if not on_cycle:
				continue
			if (adj[i] as Array).size() < 2:
				continue
			var loop_score := 50.0 + jitter
			if is_start:
				var dist := absi(pos.x - safe_start.x) + absi(pos.y - safe_start.y)
				if dist < 6:
					continue
				loop_score = 100.0 - absf(float(dist) - 11.0) + jitter
			else:
				loop_score = float(mini(sub_size[i], n - sub_size[i])) + jitter
			if loop_score > fallback_loop_score:
				fallback_loop_score = loop_score
				fallback_loop_cut = pos

	return best_cut if best_cut.x >= 0 else fallback_loop_cut


# A connected arc of floor around the anchor replaces every route through it
# with cardinal steps. Reject a new corner pinch even if a longer detour exists.
static func can_block_floor(floor_cells: Dictionary, pos: Vector2i) -> bool:
	const SIDES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	var open_sides := 0
	var links := 0
	for i in 4:
		var a: Vector2i = SIDES[i]
		var b: Vector2i = SIDES[(i + 1) % 4]
		var first := floor_cells.has(pos + a)
		var second := floor_cells.has(pos + b)
		var diagonal := floor_cells.has(pos + a + b)
		if first:
			open_sides += 1
		if first and second:
			if not diagonal:
				return false
			links += 1
		elif diagonal and not first and not second:
			return false
	return open_sides > 0 and links >= open_sides - 1


static func _place_post_enemy_features(
	map_data: Dictionary,
	main_floor: PackedByteArray,
	start_y: int,
	enemy_cells: Array[Vector2i],
	location_counts: Dictionary,
	map_seed: int,
	content_region: int, budget: RefCounted = null, exits: Array = []) -> Dictionary:
	var walkable: Dictionary = map_data["walkable"]
	var safe_start := Vector2i(START.x, start_y)
	var enemy_set: Dictionary = {}
	for ep in enemy_cells:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		enemy_set[ep] = true

	var region_cells: Dictionary = {}
	for local_y in range(REGION_HEIGHT):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		for x in range(WIDTH):
			if main_floor[local_y * WIDTH + x] == 0:
				continue
			var pos := Vector2i(x, start_y + local_y)
			if walkable.has(pos) and not is_gateway_tile(map_data, pos):
				region_cells[pos] = true

	# Build post-enemy component graph (zones = connected components, edges = enemies).
	var comp_of: Dictionary = {}
	var comp_tiles: Array = []
	var comp_centroids: Array[Vector2] = []
	var start_comp := 0
	for raw_cell in region_cells.keys():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		var cell: Vector2i = raw_cell
		if comp_of.has(cell) or enemy_set.has(cell):
			continue
		var cid := comp_tiles.size()
		var tiles: Array[Vector2i] = []
		var q: Array[Vector2i] = [cell]
		comp_of[cell] = cid
		var qi := 0
		var sum_x := 0.0
		var sum_y := 0.0
		while qi < q.size():
			if budget != null and budget.should_yield():
				await budget.next_frame()
				if budget.cancelled:
					return {}
			var cur := q[qi]
			qi += 1
			tiles.append(cur)
			sum_x += float(cur.x)
			sum_y += float(cur.y - start_y)
			if cur == safe_start:
				start_comp = cid
			for dir in MOVE_EIGHT_DIRECTIONS:
				var nxt: Vector2i = cur + dir
				if region_cells.has(nxt) and not comp_of.has(nxt) and not enemy_set.has(nxt):
					comp_of[nxt] = cid
					q.append(nxt)
		comp_tiles.append(tiles)
		comp_centroids.append(Vector2(sum_x / float(tiles.size()), sum_y / float(tiles.size())))

	var comp_count := comp_tiles.size()
	var comp_adj: Array = []
	comp_adj.resize(comp_count)
	for c in range(comp_count):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		comp_adj[c] = []
	for ep in enemy_cells:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		var touched: Array[int] = []
		for dir in MOVE_EIGHT_DIRECTIONS:
			var nxt: Vector2i = ep + dir
			if comp_of.has(nxt):
				var cid := int(comp_of[nxt])
				if not touched.has(cid):
					touched.append(cid)
		for i in range(touched.size()):
			for j in range(i + 1, touched.size()):
				var a := touched[i]
				var b := touched[j]
				if not (comp_adj[a] as Array).has(b):
					(comp_adj[a] as Array).append(b)
				if not (comp_adj[b] as Array).has(a):
					(comp_adj[b] as Array).append(a)

	# BFS battle depth from start_comp.
	var comp_dist := PackedInt32Array()
	comp_dist.resize(comp_count)
	comp_dist.fill(-1)
	if start_comp >= 0 and start_comp < comp_count:
		comp_dist[start_comp] = 0
		var cq: Array[int] = [start_comp]
		var cqi := 0
		while cqi < cq.size():
			if budget != null and budget.should_yield():
				await budget.next_frame()
				if budget.cancelled:
					return {}
			var u := cq[cqi]
			cqi += 1
			for nb in comp_adj[u]:
				var v := int(nb)
				if comp_dist[v] == -1:
					comp_dist[v] = comp_dist[u] + 1
					cq.append(v)

	var rng := MapGenerationRules.create_rng(map_seed ^ MapGenerationRules._imul(content_region + 1, 0x517cc1b))
	var used_tiles: Dictionary = {safe_start: true}
	for ep in enemy_cells:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		used_tiles[ep] = true

	var locations: Dictionary = {} # Vector2i -> kind
	var free_floor := region_cells.duplicate()
	if safe_start == REGION_ONE_START:
		used_tiles[APPEARANCE_MIRROR] = true
		free_floor.erase(APPEARANCE_MIRROR)
	for room in exits:
		used_tiles[region_exit_room_entrance(room) + Vector2i(0, start_y - 1)] = true
	for enemy in enemy_cells:
		free_floor.erase(enemy)

	# Prefer a wayfinder in the starting component, then distribute the remaining facilities.
	var service_comps: Dictionary = {}
	var service_positions: Array[Vector2i] = []
	var total_wayfinders := int(location_counts.get("wayfinder", 0))
	var start_wayfinders := mini(1, total_wayfinders)
	if start_wayfinders > 0 and start_comp >= 0 and start_comp < comp_count:
		var wf_tile := (await _pick_post_enemy_tile(comp_tiles[start_comp], comp_centroids[start_comp], start_y, used_tiles, locations, enemy_cells, 2, 3, budget, free_floor))
		if budget != null and budget.cancelled:
			return {}
		if wf_tile.x >= 0:
			free_floor.erase(wf_tile)
			used_tiles[wf_tile] = true
			service_comps[start_comp] = true
			service_positions.append(wf_tile)
			locations[wf_tile] = "wayfinder"
		else:
			start_wayfinders = 0

	var service_slot_tiles: Dictionary = {}
	var service_list: Array[String] = []
	for _extra_wf in range(maxi(0, total_wayfinders - start_wayfinders)):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		service_list.append("wayfinder")
	for kind in ["stickerAltar", "demolitionSite", "tinkerer", "cardTransmuter", "leapOfFaith", "timeRoomGate"]:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		for _i in range(int(location_counts.get(kind, 0))):
			service_list.append(kind)
	for kind in service_list:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		var slot_defs := _service_slot_defs_for(kind)
		var needs_footprint := not slot_defs.is_empty()
		var placed := false
		for pass_idx in range(2):
			var candidates_c: Array[Dictionary] = []
			for c in range(comp_count):
				if c == start_comp or comp_dist[c] < 1:
					continue
				if pass_idx == 0 and service_comps.has(c):
					continue
				if (comp_tiles[c] as Array).size() < (8 if pass_idx == 0 else 5):
					continue
				var min_sep := 99999.0
				for sp in service_positions:
					var d := Vector2(comp_centroids[c].x - float(sp.x), comp_centroids[c].y - float(sp.y - start_y)).length()
					min_sep = minf(min_sep, d)
				var deg := (comp_adj[c] as Array).size()
				var role_bonus := 6.0 if deg >= 3 else (4.0 if deg == 1 else 0.0)
				var center_dist_x := absf(comp_centroids[c].x - float(WIDTH) * 0.5)
				var depth_penalty := float(maxi(0, comp_dist[c] - 3)) * 2.2
				var score := minf(min_sep, 45.0) * 0.90 + role_bonus - center_dist_x * 0.22 - depth_penalty + MapGenerationRules.next_random(rng) * 14.0
				candidates_c.append({"c": c, "score": score})
			candidates_c.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
			for cand in candidates_c:
				var c: int = int(cand["c"])
				var tile := Vector2i(-1, -1)
				if needs_footprint:
					tile = (await _pick_service_footprint_anchor(comp_tiles[c], comp_centroids[c], start_y, used_tiles, locations, enemy_cells, slot_defs, free_floor, budget))
				else:
					tile = (await _pick_post_enemy_tile(comp_tiles[c], comp_centroids[c], start_y, used_tiles, locations, enemy_cells, 2, 3, budget, free_floor))
				if budget != null and budget.cancelled:
					return {}
				if tile.x >= 0:
					free_floor.erase(tile)
					used_tiles[tile] = true
					for sd in slot_defs:
						var slot_pos: Vector2i = tile + (sd["offset"] as Vector2i)
						used_tiles[slot_pos] = true
						service_slot_tiles[slot_pos] = {
							"terrain_pos": tile,
							"kind": kind,
							"role": str(sd["role"]),
							"slot_index": int(sd["index"]),
						}
					service_comps[c] = true
					service_positions.append(tile)
					locations[tile] = kind
					placed = true
					break
			if placed:
				break

	# 3. Spread most decks across the first few fights. Keep the rest for detours.
	var deck_target := int(location_counts.get("floorDeckSpawn", 20))
	var decks_in_comp := PackedInt32Array()
	decks_in_comp.resize(comp_count)
	decks_in_comp.fill(0)
	var placed_decks := 0

	# A six-win route often revisits a junction to take another branch.
	# Prefer one deck per accessible zone over several in a distant dead end.
	var early_zones: Array[Dictionary] = []
	for c in range(comp_count):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if comp_dist[c] < 1 or comp_dist[c] > 4 or comp_tiles[c].size() < 4:
			continue
		var branches := mini(5, comp_adj[c].size())
		var priority := comp_dist[c] - 0.35 * branches + MapGenerationRules.next_random(rng)
		early_zones.append({"c": c, "priority": priority})
	early_zones.sort_custom(func(a, b): return a.priority < b.priority)
	var early_target := roundi(deck_target * 0.7)
	for zone in early_zones:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if placed_decks >= early_target:
			break
		var c: int = zone.c
		var tile := (await _pick_post_enemy_tile(comp_tiles[c], comp_centroids[c], start_y, used_tiles, locations, enemy_cells, 2, 3, budget))
		if budget != null and budget.cancelled:
			return {}
		if tile.x >= 0:
			used_tiles[tile] = true
			locations[tile] = "floorDeckSpawn"
			decks_in_comp[c] += 1
			placed_decks += 1

	# Offer the remaining decks to dead ends first.
	var dead_ends: Array[int] = []
	for c in range(comp_count):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if c != start_comp and comp_dist[c] >= 1 and decks_in_comp[c] == 0 \
			and (comp_adj[c] as Array).size() == 1 and (comp_tiles[c] as Array).size() >= 10:
			dead_ends.append(c)
	MapGenerationRules._shuffle_ints(dead_ends, rng)
	for c in dead_ends:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if placed_decks >= deck_target:
			break
		var tile := (await _pick_post_enemy_tile(comp_tiles[c], comp_centroids[c], start_y, used_tiles, locations, enemy_cells, 2, 3, budget))
		if budget != null and budget.cancelled:
			return {}
		if tile.x >= 0:
			used_tiles[tile] = true
			locations[tile] = "floorDeckSpawn"
			decks_in_comp[c] += 1
			placed_decks += 1

	for _attempt in range(deck_target * 10):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if placed_decks >= deck_target:
			break
		var best_c := -1
		var best_score := -INF
		for c in range(comp_count):
			if comp_dist[c] < 0:
				continue
			var sz := (comp_tiles[c] as Array).size()
			if sz < 8:
				continue
			var cap := 1 if (c == start_comp or sz < 28) else (3 if sz >= 95 else 2)
			if decks_in_comp[c] >= cap:
				continue
			var score := 0.0
			if c == start_comp:
				score = -6.0
			else:
				score = minf(float(comp_dist[c]), 4.0) * 1.4
				if (comp_adj[c] as Array).size() == 1:
					score += 6.0
				if decks_in_comp[c] == 0:
					score += 6.0
				if sz >= 85:
					score += 3.0
				if service_comps.has(c):
					score -= 2.0
			score += MapGenerationRules.next_random(rng) * 18.0
			if score > best_score:
				best_score = score
				best_c = c
		if best_c < 0:
			break
		var tile := (await _pick_post_enemy_tile(comp_tiles[best_c], comp_centroids[best_c], start_y, used_tiles, locations, enemy_cells, 2, 3, budget))
		if budget != null and budget.cancelled:
			return {}
		if tile.x < 0:
			decks_in_comp[best_c] = 99
			continue
		used_tiles[tile] = true
		locations[tile] = "floorDeckSpawn"
		decks_in_comp[best_c] += 1
		placed_decks += 1

	# 4. Place special choice altars. Rare choice altars are placed in boss rooms.
	var floor_card_spawns: Array = []
	var choice_altar_tiles: Dictionary = {}
	var altar_comps: Dictionary = {}
	var altar_centers: Array[Vector2] = []
	for altar_idx in range(CHOICE_ALTAR_COUNT_PER_REGION):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		# Keep seeded placement stable after removing the rarity roll.
		MapGenerationRules.next_random(rng)
		var group_id := "altar-r%d-%d" % [content_region + 1, altar_idx + 1]
		var chosen_c := -1
		var chosen_trio: Array[Vector2i] = []
		var best_score := -INF
		for pass_idx in range(3):
			for c in range(comp_count):
				if c == start_comp or comp_dist[c] < 1:
					continue
				if pass_idx == 0 and (altar_comps.has(c) or service_comps.has(c)):
					continue
				if pass_idx == 1 and altar_comps.has(c):
					continue
				if (comp_tiles[c] as Array).size() < 12:
					continue
				var trio := (await _pick_choice_altar_trio(comp_tiles[c], comp_centroids[c], start_y, used_tiles, locations, enemy_cells, budget))
				if budget != null and budget.cancelled:
					return {}
				if trio.size() < 3:
					continue
				var min_sep := 45.0
				for prev_center in altar_centers:
					min_sep = minf(min_sep, comp_centroids[c].distance_to(prev_center))
				var center_dist_x := absf(comp_centroids[c].x - float(WIDTH) * 0.5)
				var depth_penalty := float(maxi(0, comp_dist[c] - 4)) * 2.2
				var deg := (comp_adj[c] as Array).size()
				var role_bonus := 4.0 if deg >= 3 else (3.0 if deg == 1 else 0.0)
				var score := minf(min_sep, 45.0) * 0.65 + float(mini((comp_tiles[c] as Array).size(), 120)) * 0.10 \
					+ role_bonus - center_dist_x * 0.18 - depth_penalty + MapGenerationRules.next_random(rng) * 14.0
				if score > best_score:
					best_score = score
					chosen_c = c
					chosen_trio = trio
			if chosen_c >= 0:
				break
		if chosen_c >= 0 and chosen_trio.size() == 3:
			altar_comps[chosen_c] = true
			altar_centers.append(comp_centroids[chosen_c])
			for tile in chosen_trio:
				used_tiles[tile] = true
			_add_choice_altar(chosen_trio, content_region + 1, group_id, "special", choice_altar_tiles, floor_card_spawns)

	# 5. Place loose floor cards using the region's fixed rarity counts.
	var counts_cfg: Dictionary = REGION_LOOSE_CARD_COUNTS[mini(content_region, REGION_LOOSE_CARD_COUNTS.size() - 1)]
	var loose_rarities: Array[String] = []
	for _i in range(int(counts_cfg.get("rare", 0))):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		loose_rarities.append("rare")
	var permanent_tiers: Array = REGION_PERMANENT_CARD_TIERS[clampi(content_region, 0, REGION_PERMANENT_CARD_TIERS.size() - 1)]
	for tier in permanent_tiers:
		loose_rarities.append("permanent%d" % tier)
	for _i in range(int(counts_cfg.get("special", 0)) - permanent_tiers.size()):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		loose_rarities.append("special")
	var cards_in_comp := PackedInt32Array()
	cards_in_comp.resize(comp_count)
	cards_in_comp.fill(0)
	var depth1_card_comps: Array[int] = []
	for c in range(comp_count):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if c != start_comp and comp_dist[c] == 1 and not altar_comps.has(c) and (comp_tiles[c] as Array).size() >= 10:
			depth1_card_comps.append(c)
	MapGenerationRules._shuffle_ints(depth1_card_comps, rng)
	var guaranteed_d1_remaining := mini(2, depth1_card_comps.size())
	var d1_cursor := 0
	for rarity in loose_rarities:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		var chosen_c := -1
		if rarity != "rare" and guaranteed_d1_remaining > 0 and d1_cursor < depth1_card_comps.size():
			chosen_c = depth1_card_comps[d1_cursor]
			d1_cursor += 1
			guaranteed_d1_remaining -= 1
		else:
			var best_score := -INF
			for c in range(comp_count):
				if c == start_comp or comp_dist[c] < 1:
					continue
				var sz := (comp_tiles[c] as Array).size()
				if sz < 10:
					continue
				var cap := 1 if (altar_comps.has(c) or sz < 32) else (3 if sz >= 110 else 2)
				if cards_in_comp[c] >= cap:
					continue
				var score := 0.0
				if cards_in_comp[c] == 0:
					score += 9.0
				if rarity == "rare":
					score += minf(float(comp_dist[c]), 4.0) * 2.5
					if (comp_adj[c] as Array).size() == 1:
						score += 6.0
				else:
					score += minf(float(comp_dist[c]), 3.0) * 1.2
				if altar_comps.has(c):
					score -= 6.0
				if service_comps.has(c):
					score -= 2.0
				score += MapGenerationRules.next_random(rng) * 16.0
				if score > best_score:
					best_score = score
					chosen_c = c
		if chosen_c < 0:
			continue
		var tile := (await _pick_post_enemy_tile(comp_tiles[chosen_c], comp_centroids[chosen_c], start_y, used_tiles, locations, enemy_cells, 2, 2, budget))
		if budget != null and budget.cancelled:
			return {}
		if tile.x < 0:
			tile = (await _pick_post_enemy_tile(comp_tiles[chosen_c], comp_centroids[chosen_c], start_y, used_tiles, locations, enemy_cells, 1, 1, budget))
			if budget != null and budget.cancelled:
				return {}
		if tile.x < 0:
			continue
		used_tiles[tile] = true
		cards_in_comp[chosen_c] += 1
		floor_card_spawns.append({
			"pos": tile,
			"region": content_region + 1,
			"rarity": rarity,
			"permanent_tier": int(rarity.trim_prefix("permanent")) if rarity.begins_with("permanent") else 0,
			"sticker_chance": FIELD_CARD_STICKER_CHANCE,
			"choice_group": "",
			"altar_tier": "",
		})

	return {
		"locations": locations,
		"floor_card_spawns": floor_card_spawns,
		"choice_altar_tiles": choice_altar_tiles,
		"service_slot_tiles": service_slot_tiles,
		"comp_of": comp_of,
		"comp_dist": comp_dist,
		"service_comps": service_comps,
		"altar_comps": altar_comps,
		"decks_in_comp": decks_in_comp,
	}


static func _service_slot_defs_for(kind: String) -> Array[Dictionary]:
	match kind:
		"cardTransmuter", "tinkerer":
			return [
				{"offset": Vector2i(0, 1), "role": "input", "index": 0},
			]
		"stickerAltar":
			return [
				{"offset": Vector2i(-1, 1), "role": "donor", "index": 0},
				{"offset": Vector2i(0, 1), "role": "target", "index": 1},
				{"offset": Vector2i(1, 1), "role": "result", "index": 2},
			]
		"demolitionSite":
			return [
				{"offset": Vector2i(-1, 1), "role": "deck", "index": 0},
				{"offset": Vector2i(0, 1), "role": "extract_0", "index": 1},
				{"offset": Vector2i(1, 1), "role": "extract_1", "index": 2},
			]
	return []


static func _pick_service_footprint_anchor(
	tiles: Array,
	centroid: Vector2,
	start_y: int,
	used_tiles: Dictionary,
	locations: Dictionary,
	enemy_cells: Array[Vector2i],
	slot_defs: Array[Dictionary],
	free_floor: Dictionary,
	budget: RefCounted = null) -> Vector2i:
	var free_set: Dictionary = {}
	for raw_t in tiles:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return Vector2i(-1, -1)
		var t: Vector2i = raw_t
		if used_tiles.has(t):
			continue
		free_set[t] = true
	for relaxed in [false, true]:
		var req_ed := 1 if relaxed else 2
		var best := Vector2i(-1, -1)
		var best_score := -INF
		for raw_t in free_set.keys():
			var anchor: Vector2i = raw_t
			var ok := true
			var cells: Array[Vector2i] = [anchor]
			for sd in slot_defs:
				var sp: Vector2i = anchor + (sd["offset"] as Vector2i)
				if not free_set.has(sp):
					ok = false
					break
				cells.append(sp)
			if not ok:
				continue
			var min_ed := 999
			var min_ld := 999
			for cell in cells:
				for ep in enemy_cells:
					min_ed = mini(min_ed, absi(cell.x - ep.x) + absi(cell.y - ep.y))
				if min_ed < req_ed:
					ok = false
					break
				for raw_loc in locations.keys():
					var lp: Vector2i = raw_loc
					min_ld = mini(min_ld, absi(cell.x - lp.x) + absi(cell.y - lp.y))
			if not ok:
				continue
			var open_neighbors := 0
			for dy in range(-1, 3):
				for dx in range(-2, 3):
					if free_set.has(anchor + Vector2i(dx, dy)):
						open_neighbors += 1
			var cd := Vector2(float(anchor.x) - centroid.x, float(anchor.y - start_y) - centroid.y).length()
			var score := float(open_neighbors) * 2.0 + minf(float(min_ld), 5.0) * 1.4 - cd * 0.85
			if score > best_score and _can_place_facility(anchor, free_floor, locations, enemy_cells):
				best_score = score
				best = anchor
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


static func _pick_choice_altar_trio(
	tiles: Array,
	centroid: Vector2,
	start_y: int,
	used_tiles: Dictionary,
	locations: Dictionary,
	enemy_cells: Array[Vector2i], budget: RefCounted = null) -> Array[Vector2i]:
	var free_set: Dictionary = {}
	for raw_t in tiles:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return []
		var t: Vector2i = raw_t
		if used_tiles.has(t):
			continue
		var near_enemy := false
		for ep in enemy_cells:
			if absi(t.x - ep.x) + absi(t.y - ep.y) < 2:
				near_enemy = true
				break
		if near_enemy:
			continue
		free_set[t] = true
	var patterns: Array = [
		[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0)],
		[Vector2i(0, -1), Vector2i(0, 0), Vector2i(0, 1)],
		[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(0, 1)],
		[Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1)],
		[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(0, -1)],
		[Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, -1)],
	]
	for pat_idx in range(patterns.size()):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return []
		var offsets: Array = patterns[pat_idx]
		var best_trio: Array[Vector2i] = []
		var best_score := -INF
		for raw_c in free_set.keys():
			var center: Vector2i = raw_c
			var ok := true
			var trio: Array[Vector2i] = []
			var min_ld := 999
			for off in offsets:
				var cell: Vector2i = center + (off as Vector2i)
				if not free_set.has(cell):
					ok = false
					break
				for raw_loc in locations.keys():
					var lp: Vector2i = raw_loc
					min_ld = mini(min_ld, absi(cell.x - lp.x) + absi(cell.y - lp.y))
				trio.append(cell)
			if not ok:
				continue
			var open_neighbors := 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if free_set.has(center + Vector2i(dx, dy)):
						open_neighbors += 1
			var cd := Vector2(float(center.x) - centroid.x, float(center.y - start_y) - centroid.y).length()
			var score := float(open_neighbors) * 3.0 + minf(float(min_ld), 5.0) * 1.5 - cd * 0.9
			if score > best_score:
				best_score = score
				best_trio = trio
		if best_trio.size() == 3:
			return best_trio
	return []


static func _can_place_facility(tile: Vector2i, free_floor: Dictionary, locations: Dictionary,
		enemies: Array[Vector2i]) -> bool:
	# Preserve the mirror landing and the approach to earlier facilities, even at a dead end.
	if (tile - APPEARANCE_MIRROR).length_squared() <= 2:
		return false
	for step in MapGenerationRules.CARDINAL_DIRECTIONS:
		if locations.has(tile + step):
			return false
	for enemy in enemies:
		if (enemy - tile).length_squared() <= 2:
			return false
	return can_block_floor(free_floor, tile)


static func _pick_post_enemy_tile(
	tiles: Array,
	centroid: Vector2,
	start_y: int,
	used_tiles: Dictionary,
	locations: Dictionary,
	enemy_cells: Array[Vector2i],
	min_enemy_d: int,
	min_loc_d: int, budget: RefCounted = null, free_floor: Dictionary = {}) -> Vector2i:
	for relaxed in [false, true]:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return Vector2i(-1, -1)
		var best := Vector2i(-1, -1)
		var best_score := -INF
		var req_ed := 1 if relaxed else min_enemy_d
		var req_ld := 1 if relaxed else min_loc_d
		for raw_t in tiles:
			var t: Vector2i = raw_t
			if used_tiles.has(t):
				continue
			var ed := 999
			for ep in enemy_cells:
				ed = mini(ed, absi(t.x - ep.x) + absi(t.y - ep.y))
			if ed < req_ed:
				continue
			if req_ld > 0:
				var ld := 999
				for raw_loc in locations.keys():
					var lp: Vector2i = raw_loc
					ld = mini(ld, absi(t.x - lp.x) + absi(t.y - lp.y))
				if ld < req_ld:
					continue
			var cd := Vector2(float(t.x) - centroid.x, float(t.y - start_y) - centroid.y).length()
			var score := minf(float(ed), 5.0) * 2.5 - cd * 0.9
			if score > best_score:
				if not free_floor.is_empty() and not _can_place_facility(t, free_floor, locations, enemy_cells):
					continue
				best_score = score
				best = t
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


static func _place_region_chasms(
	map_data: Dictionary,
	start_y: int,
	safe_area_blocked: PackedByteArray,
	map_seed: int,
	content_region: int,
	post_features: Dictionary = {},
	enemy_cells: Array[Vector2i] = [], budget: RefCounted = null) -> void:
	var walkable: Dictionary = map_data.get("walkable", {})
	if not map_data.has("chasms"):
		map_data["chasms"] = {}
	var chasms: Dictionary = map_data["chasms"]
	var rng := MapGenerationRules.create_rng(map_seed ^ ((content_region + 1) * 0x5bd1e995))

	var comp_of: Dictionary = post_features.get("comp_of", {})
	var comp_dist: PackedInt32Array = post_features.get("comp_dist", PackedInt32Array())
	var service_comps: Dictionary = post_features.get("service_comps", {})
	var altar_comps: Dictionary = post_features.get("altar_comps", {})
	var decks_in_comp: PackedInt32Array = post_features.get("decks_in_comp", PackedInt32Array())
	var locations: Dictionary = post_features.get("locations", {})
	var choice_altar_tiles: Dictionary = post_features.get("choice_altar_tiles", {})
	var floor_card_spawns: Array = post_features.get("floor_card_spawns", [])

	var enemy_set: Dictionary = {}
	for ep in enemy_cells:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		enemy_set[ep] = true
	var feature_positions: Array[Vector2i] = []
	var feature_set: Dictionary = {}
	for raw_p in locations.keys():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		var p: Vector2i = raw_p
		feature_positions.append(p)
		feature_set[p] = true
	for raw_p in choice_altar_tiles.keys():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		var p: Vector2i = raw_p
		feature_positions.append(p)
		feature_set[p] = true
	for raw_spawn in floor_card_spawns:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		var sp_dict: Dictionary = raw_spawn
		var sp_pos: Vector2i = sp_dict.get("pos", Vector2i(-1, -1))
		if sp_pos.x >= 0:
			feature_positions.append(sp_pos)
			feature_set[sp_pos] = true

	# Mark ineligible cells (region outer rim + padded safe-area/gateway zone).
	var ineligible := PackedByteArray()
	ineligible.resize(WIDTH * REGION_HEIGHT)
	ineligible.fill(0)
	for ly in range(REGION_HEIGHT):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		for x in range(WIDTH):
			var idx := ly * WIDTH + x
			if x <= 3 or x >= WIDTH - 4 or ly <= 3 or ly >= REGION_HEIGHT - 4:
				ineligible[idx] = 1
				continue
			if safe_area_blocked[idx] != 0:
				ineligible[idx] = 1
				continue
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var nx := x + dx
					var ny := ly + dy
					if nx >= 0 and nx < WIDTH and ny >= 0 and ny < REGION_HEIGHT and safe_area_blocked[ny * WIDTH + nx] != 0:
						ineligible[idx] = 1
						break
				if ineligible[idx] != 0:
					break

	var placed_centers: Array[Vector2] = []
	var bridge_centers: Array[Vector2] = []

	# ------------------------------------------------------------------
	# Method B (FIRST priority): Cross-Zone Sightline Overlooks — wide
	# chasm windows (span 2..6, rock thickness 2..5, following natural
	# stepped room edges) STRICTLY between different enemy-gated zones
	# comp_a != comp_b, prioritizing altars/specials/decks.
	# ------------------------------------------------------------------
	var overlook_candidates: Array = []

	# Horizontal dividing rock barriers (north comp_a <-> south comp_b, stepped gaps 2..5)
	var h_pair_runs: Dictionary = {} # Vector2i(ca, cb) -> Array of {x, y0, y1}
	for x in range(4, WIDTH - 4):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		var ly := 4
		while ly <= REGION_HEIGHT - 5:
			if budget != null and budget.should_yield():
				await budget.next_frame()
				if budget.cancelled:
					return
			var p := Vector2i(x, start_y + ly)
			if walkable.has(p) or chasms.has(p) or ineligible[ly * WIDTH + x] != 0:
				ly += 1
				continue
			var r0 := ly
			while ly <= REGION_HEIGHT - 5:
				if budget != null and budget.should_yield():
					await budget.next_frame()
					if budget.cancelled:
						return
				var rp := Vector2i(x, start_y + ly)
				if walkable.has(rp) or chasms.has(rp) or ineligible[ly * WIDTH + x] != 0:
					break
				ly += 1
			var r1 := ly - 1
			var thick := r1 - r0 + 1
			if thick >= 2 and thick <= 5:
				var pn := Vector2i(x, start_y + r0 - 1)
				var ps := Vector2i(x, start_y + r1 + 1)
				if comp_of.has(pn) and comp_of.has(ps):
					var ca := int(comp_of[pn])
					var cb := int(comp_of[ps])
					if ca != cb:
						var key := Vector2i(ca, cb)
						if not h_pair_runs.has(key):
							h_pair_runs[key] = []
						(h_pair_runs[key] as Array).append({"x": x, "r0": r0, "r1": r1})

	for raw_key in h_pair_runs.keys():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		var pair_key: Vector2i = raw_key
		var cols: Array = h_pair_runs[raw_key]
		cols.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["x"]) < int(b["x"]))
		var ci := 0
		while ci < cols.size():
			if budget != null and budget.should_yield():
				await budget.next_frame()
				if budget.cancelled:
					return
			var run: Array = [cols[ci]]
			ci += 1
			while ci < cols.size():
				if budget != null and budget.should_yield():
					await budget.next_frame()
					if budget.cancelled:
						return
				var prev_col: Dictionary = run[run.size() - 1]
				var cur_col: Dictionary = cols[ci]
				if int(cur_col["x"]) == int(prev_col["x"]) + 1 \
					and mini(int(prev_col["r1"]), int(cur_col["r1"])) >= maxi(int(prev_col["r0"]), int(cur_col["r0"])):
					run.append(cur_col)
					ci += 1
				else:
					break
			if run.size() >= 2:
				var span := mini(run.size(), 6)
				var s0 := (run.size() - span) / 2
				var cells: Array[Vector2i] = []
				var sum_x := 0.0
				var sum_y := 0.0
				var avg_gap := 0.0
				for k in range(s0, s0 + span):
					var col_d: Dictionary = run[k]
					var cx: int = int(col_d["x"])
					var cr0: int = int(col_d["r0"])
					var cr1: int = int(col_d["r1"])
					avg_gap += float(cr1 - cr0 + 1)
					for ry in range(cr0, cr1 + 1):
						cells.append(Vector2i(cx, start_y + ry))
						sum_x += float(cx)
						sum_y += float(ry)
				var center := Vector2(sum_x / float(cells.size()), sum_y / float(cells.size()))
				var gap_i := clampi(roundi(avg_gap / float(span)), 2, 5)
				var ca := pair_key.x
				var cb := pair_key.y
				var score := _score_overlook_candidate(
					ca, cb, span, gap_i, center, start_y,
					comp_dist, altar_comps, service_comps, decks_in_comp, feature_positions, rng
				)
				overlook_candidates.append({
					"cells": cells,
					"center": center,
					"pair": Vector2i(mini(ca, cb), maxi(ca, cb)),
					"score": score,
				})

	# Vertical dividing rock barriers (west comp_a <-> east comp_b, stepped gaps 2..5)
	var v_pair_runs: Dictionary = {} # Vector2i(ca, cb) -> Array of {ly, r0, r1}
	for ly in range(4, REGION_HEIGHT - 4):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		var x := 4
		while x <= WIDTH - 5:
			if budget != null and budget.should_yield():
				await budget.next_frame()
				if budget.cancelled:
					return
			var p := Vector2i(x, start_y + ly)
			if walkable.has(p) or chasms.has(p) or ineligible[ly * WIDTH + x] != 0:
				x += 1
				continue
			var r0 := x
			while x <= WIDTH - 5:
				if budget != null and budget.should_yield():
					await budget.next_frame()
					if budget.cancelled:
						return
				var rp := Vector2i(x, start_y + ly)
				if walkable.has(rp) or chasms.has(rp) or ineligible[ly * WIDTH + x] != 0:
					break
				x += 1
			var r1 := x - 1
			var thick := r1 - r0 + 1
			if thick >= 2 and thick <= 5:
				var pw := Vector2i(r0 - 1, start_y + ly)
				var pe := Vector2i(r1 + 1, start_y + ly)
				if comp_of.has(pw) and comp_of.has(pe):
					var ca := int(comp_of[pw])
					var cb := int(comp_of[pe])
					if ca != cb:
						var key := Vector2i(ca, cb)
						if not v_pair_runs.has(key):
							v_pair_runs[key] = []
						(v_pair_runs[key] as Array).append({"ly": ly, "r0": r0, "r1": r1})

	for raw_key in v_pair_runs.keys():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		var pair_key: Vector2i = raw_key
		var rows: Array = v_pair_runs[raw_key]
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["ly"]) < int(b["ly"]))
		var ri := 0
		while ri < rows.size():
			if budget != null and budget.should_yield():
				await budget.next_frame()
				if budget.cancelled:
					return
			var run: Array = [rows[ri]]
			ri += 1
			while ri < rows.size():
				if budget != null and budget.should_yield():
					await budget.next_frame()
					if budget.cancelled:
						return
				var prev_row: Dictionary = run[run.size() - 1]
				var cur_row: Dictionary = rows[ri]
				if int(cur_row["ly"]) == int(prev_row["ly"]) + 1 \
					and mini(int(prev_row["r1"]), int(cur_row["r1"])) >= maxi(int(prev_row["r0"]), int(cur_row["r0"])):
					run.append(cur_row)
					ri += 1
				else:
					break
			if run.size() >= 2:
				var span := mini(run.size(), 6)
				var s0 := (run.size() - span) / 2
				var cells: Array[Vector2i] = []
				var sum_x := 0.0
				var sum_y := 0.0
				var avg_gap := 0.0
				for k in range(s0, s0 + span):
					var row_d: Dictionary = run[k]
					var cy: int = int(row_d["ly"])
					var cr0: int = int(row_d["r0"])
					var cr1: int = int(row_d["r1"])
					avg_gap += float(cr1 - cr0 + 1)
					for rx in range(cr0, cr1 + 1):
						cells.append(Vector2i(rx, start_y + cy))
						sum_x += float(rx)
						sum_y += float(cy)
				var center := Vector2(sum_x / float(cells.size()), sum_y / float(cells.size()))
				var gap_i := clampi(roundi(avg_gap / float(span)), 2, 5)
				var ca := pair_key.x
				var cb := pair_key.y
				var score := _score_overlook_candidate(
					ca, cb, span, gap_i, center, start_y,
					comp_dist, altar_comps, service_comps, decks_in_comp, feature_positions, rng
				)
				overlook_candidates.append({
					"cells": cells,
					"center": center,
					"pair": Vector2i(mini(ca, cb), maxi(ca, cb)),
					"score": score,
				})

	overlook_candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	var used_pairs: Dictionary = {}
	var target_overlooks := 24
	var overlooks_placed := 0
	var card_dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for raw_cand in overlook_candidates:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		if overlooks_placed >= target_overlooks:
			break
		var cand: Dictionary = raw_cand
		var pair: Vector2i = cand["pair"]
		if int(used_pairs.get(pair, 0)) >= 2:
			continue
		var center: Vector2 = cand["center"]
		var too_close := false
		for prev in placed_centers:
			if center.distance_to(prev) < 7.5:
				too_close = true
				break
		if too_close:
			continue
		var cells: Array = cand["cells"]
		var overlaps := false
		for raw_c in cells:
			var cp: Vector2i = raw_c
			if walkable.has(cp) or chasms.has(cp):
				overlaps = true
				break
			for d in card_dirs:
				if chasms.has(cp + d):
					overlaps = true
					break
			if overlaps:
				break
		if overlaps:
			continue
		for raw_c in cells:
			var cp: Vector2i = raw_c
			chasms[cp] = true
		used_pairs[pair] = int(used_pairs.get(pair, 0)) + 1
		placed_centers.append(center)
		overlooks_placed += 1

	# ------------------------------------------------------------------
	# Method A (SECOND, scenic accent): 2..3 dramatic Canyon Bridge Corridors
	# kept as occasional architectural spice (prioritizing bridges that also
	# overlook another room rather than dead rock walls).
	# ------------------------------------------------------------------
	var bridge_candidates: Array = []

	# Horizontal bridges
	for ly in range(6, REGION_HEIGHT - 6):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		var x := 5
		while x <= WIDTH - 6:
			if budget != null and budget.should_yield():
				await budget.next_frame()
				if budget.cancelled:
					return
			var run_start := x
			while x <= WIDTH - 6:
				if budget != null and budget.should_yield():
					await budget.next_frame()
					if budget.cancelled:
						return
				var p := Vector2i(x, start_y + ly)
				if not walkable.has(p) or enemy_set.has(p) or feature_set.has(p) or ineligible[ly * WIDTH + x] != 0:
					break
				var flank_ok := true
				for d in [1, 2]:
					var pn := Vector2i(x, start_y + ly - d)
					var ps := Vector2i(x, start_y + ly + d)
					if walkable.has(pn) or walkable.has(ps) or chasms.has(pn) or chasms.has(ps) \
						or ineligible[(ly - d) * WIDTH + x] != 0 or ineligible[(ly + d) * WIDTH + x] != 0:
						flank_ok = false
						break
				if not flank_ok:
					break
				x += 1
			var run_len := x - run_start
			if run_len >= 3:
				var span := mini(run_len, 5)
				var s0 := run_start + (run_len - span) / 2
				var left_exit := Vector2i(s0 - 1, start_y + ly)
				var right_exit := Vector2i(s0 + span, start_y + ly)
				if walkable.has(left_exit) and walkable.has(right_exit):
					var n_depth := 2
					var s_depth := 2
					var sees_other_room := false
					for test_d in [3]:
						if ly - test_d >= 3:
							var ok_n := true
							for bx in range(s0, s0 + span):
								var pnt := Vector2i(bx, start_y + ly - test_d)
								if walkable.has(pnt) or chasms.has(pnt) or ineligible[(ly - test_d) * WIDTH + bx] != 0:
									ok_n = false
									if walkable.has(pnt):
										sees_other_room = true
							if ok_n:
								n_depth = test_d
						if ly + test_d < REGION_HEIGHT - 3:
							var ok_s := true
							for bx in range(s0, s0 + span):
								var pst := Vector2i(bx, start_y + ly + test_d)
								if walkable.has(pst) or chasms.has(pst) or ineligible[(ly + test_d) * WIDTH + bx] != 0:
									ok_s = false
									if walkable.has(pst):
										sees_other_room = true
							if ok_s:
								s_depth = test_d
					for bx in range(s0, s0 + span):
						if ly - n_depth - 1 >= 0 and walkable.has(Vector2i(bx, start_y + ly - n_depth - 1)):
							sees_other_room = true
						if ly + s_depth + 1 < REGION_HEIGHT and walkable.has(Vector2i(bx, start_y + ly + s_depth + 1)):
							sees_other_room = true
					var cells: Array[Vector2i] = []
					for bx in range(s0, s0 + span):
						for d in range(1, n_depth + 1):
							cells.append(Vector2i(bx, start_y + ly - d))
						for d in range(1, s_depth + 1):
							cells.append(Vector2i(bx, start_y + ly + d))
					var score := float(span) * 4.5 + float(n_depth + s_depth) * 1.5 \
						+ (24.0 if sees_other_room else 0.0) + MapGenerationRules.next_random(rng) * 5.0
					bridge_candidates.append({
						"cells": cells,
						"center": Vector2(float(s0) + float(span) * 0.5, float(ly)),
						"score": score,
					})
			x += 1

	# Vertical bridges
	for x in range(6, WIDTH - 6):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		var ly := 5
		while ly <= REGION_HEIGHT - 6:
			if budget != null and budget.should_yield():
				await budget.next_frame()
				if budget.cancelled:
					return
			var run_start := ly
			while ly <= REGION_HEIGHT - 6:
				if budget != null and budget.should_yield():
					await budget.next_frame()
					if budget.cancelled:
						return
				var p := Vector2i(x, start_y + ly)
				if not walkable.has(p) or enemy_set.has(p) or feature_set.has(p) or ineligible[ly * WIDTH + x] != 0:
					break
				var flank_ok := true
				for d in [1, 2]:
					var pw := Vector2i(x - d, start_y + ly)
					var pe := Vector2i(x + d, start_y + ly)
					if walkable.has(pw) or walkable.has(pe) or chasms.has(pw) or chasms.has(pe) \
						or ineligible[ly * WIDTH + (x - d)] != 0 or ineligible[ly * WIDTH + (x + d)] != 0:
						flank_ok = false
						break
				if not flank_ok:
					break
				ly += 1
			var run_len := ly - run_start
			if run_len >= 3:
				var span := mini(run_len, 5)
				var s0 := run_start + (run_len - span) / 2
				var top_exit := Vector2i(x, start_y + s0 - 1)
				var bot_exit := Vector2i(x, start_y + s0 + span)
				if walkable.has(top_exit) and walkable.has(bot_exit):
					var w_depth := 2
					var e_depth := 2
					var sees_other_room := false
					for test_d in [3]:
						if x - test_d >= 3:
							var ok_w := true
							for by in range(s0, s0 + span):
								var pwt := Vector2i(x - test_d, start_y + by)
								if walkable.has(pwt) or chasms.has(pwt) or ineligible[by * WIDTH + (x - test_d)] != 0:
									ok_w = false
									if walkable.has(pwt):
										sees_other_room = true
							if ok_w:
								w_depth = test_d
						if x + test_d < WIDTH - 3:
							var ok_e := true
							for by in range(s0, s0 + span):
								var pet := Vector2i(x + test_d, start_y + by)
								if walkable.has(pet) or chasms.has(pet) or ineligible[by * WIDTH + (x + test_d)] != 0:
									ok_e = false
									if walkable.has(pet):
										sees_other_room = true
							if ok_e:
								e_depth = test_d
					for by in range(s0, s0 + span):
						if x - w_depth - 1 >= 0 and walkable.has(Vector2i(x - w_depth - 1, start_y + by)):
							sees_other_room = true
						if x + e_depth + 1 < WIDTH and walkable.has(Vector2i(x + e_depth + 1, start_y + by)):
							sees_other_room = true
					var cells: Array[Vector2i] = []
					for by in range(s0, s0 + span):
						for d in range(1, w_depth + 1):
							cells.append(Vector2i(x - d, start_y + by))
						for d in range(1, e_depth + 1):
							cells.append(Vector2i(x + d, start_y + by))
					var score := float(span) * 4.5 + float(w_depth + e_depth) * 1.5 \
						+ (24.0 if sees_other_room else 0.0) + MapGenerationRules.next_random(rng) * 5.0
					bridge_candidates.append({
						"cells": cells,
						"center": Vector2(float(x), float(s0) + float(span) * 0.5),
						"score": score,
					})
			ly += 1

	bridge_candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	var target_bridges := 3
	var bridges_placed := 0
	for raw_cand in bridge_candidates:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		if bridges_placed >= target_bridges:
			break
		var cand: Dictionary = raw_cand
		var center: Vector2 = cand["center"]
		var too_close := false
		for prev in bridge_centers:
			if center.distance_to(prev) < 26.0:
				too_close = true
				break
		if not too_close:
			for prev in placed_centers:
				if center.distance_to(prev) < 10.0:
					too_close = true
					break
		if too_close:
			continue
		var cells: Array = cand["cells"]
		var overlaps := false
		for raw_c in cells:
			var cp: Vector2i = raw_c
			if chasms.has(cp) or walkable.has(cp):
				overlaps = true
				break
			for d in card_dirs:
				if chasms.has(cp + d):
					overlaps = true
					break
			if overlaps:
				break
		if overlaps:
			continue
		for raw_c in cells:
			var cp: Vector2i = raw_c
			chasms[cp] = true
		bridge_centers.append(center)
		placed_centers.append(center)
		bridges_placed += 1

	map_data["chasms"] = chasms


static func _score_overlook_candidate(
	ca: int,
	cb: int,
	span: int,
	gap: int,
	center: Vector2,
	start_y: int,
	comp_dist: PackedInt32Array,
	altar_comps: Dictionary,
	service_comps: Dictionary,
	decks_in_comp: PackedInt32Array,
	feature_positions: Array[Vector2i],
	rng: Dictionary
) -> float:
	var gap_bonus := 6.0 if gap == 2 else (3.5 if gap == 3 else 1.0)
	var score := float(mini(span, 5)) * 4.5 + gap_bonus
	if altar_comps.has(ca) or altar_comps.has(cb):
		score += 30.0
	if service_comps.has(ca) or service_comps.has(cb):
		score += 22.0
	if (ca >= 0 and ca < decks_in_comp.size() and decks_in_comp[ca] > 0) \
		or (cb >= 0 and cb < decks_in_comp.size() and decks_in_comp[cb] > 0):
		score += 10.0
	if ca >= 0 and ca < comp_dist.size() and cb >= 0 and cb < comp_dist.size():
		var da := comp_dist[ca]
		var db := comp_dist[cb]
		if da >= 0 and db >= 0:
			score += float(mini(absi(da - db), 3)) * 5.0
			if mini(da, db) <= 2 and maxi(da, db) >= 2:
				score += 10.0
	var world_center := Vector2(center.x, float(start_y) + center.y)
	for fp in feature_positions:
		if Vector2(float(fp.x), float(fp.y)).distance_to(world_center) <= 5.5:
			score += 18.0
			break
	score += MapGenerationRules.next_random(rng) * 6.0
	return score


static func _is_local_enemy_chokepoint(map_data: Dictionary, position: Vector2i, pattern_cache: Dictionary = {}) -> bool:
	var neighbors: Array[Vector2i] = []
	var mask := 0
	var bit := 1
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			var neighbor := position + Vector2i(dx, dy)
			if is_walkable(map_data, neighbor) and not is_gateway_tile(map_data, neighbor):
				neighbors.append(neighbor)
				mask |= bit
			bit <<= 1
	if pattern_cache.has(mask):
		return bool(pattern_cache[mask])
	if neighbors.size() < 2:
		pattern_cache[mask] = false
		return false
	var visited := PackedByteArray()
	visited.resize(neighbors.size())
	visited.fill(0)
	var component_count := 0
	for start_index in range(neighbors.size()):
		if visited[start_index] != 0:
			continue
		component_count += 1
		if component_count >= 2:
			pattern_cache[mask] = true
			return true
		var queue: Array[int] = [start_index]
		visited[start_index] = 1
		var queue_index := 0
		while queue_index < queue.size():
			var index := queue[queue_index]
			queue_index += 1
			for next_index in range(neighbors.size()):
				if visited[next_index] != 0:
					continue
				var offset: Vector2i = neighbors[next_index] - neighbors[index]
				if maxi(absi(offset.x), absi(offset.y)) == 1:
					visited[next_index] = 1
					queue.append(next_index)
	pattern_cache[mask] = false
	return false


static func _add_region_gold(map_data: Dictionary, region_index: int, map_seed: int, main_floor: PackedByteArray, budget: RefCounted = null) -> void:
	var region_point := Vector2i(region_index, 0)
	var pile_count := 14 + floori(MapGenerationRules.seeded_roll(region_point, map_seed, 7304) * 4.0)
	var start_y := region_index * REGION_STRIDE
	var room_types: Dictionary = map_data["room_types"]
	var walkable: Dictionary = map_data["walkable"]
	var protected_cells: Dictionary = map_data.get("protected_cells", {})
	var candidates: Array[Dictionary] = []
	for local_y in range(REGION_HEIGHT):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		for x in range(WIDTH):
			var index := local_y * WIDTH + x
			if index >= main_floor.size() or not main_floor[index]:
				continue
			var position := Vector2i(x, start_y + local_y)
			if not walkable.has(position) or room_types.has(position) or protected_cells.has(position):
				continue
			var browser_position := Vector2i(x - START.x, position.y)
			var key := "%d:%d" % [browser_position.x, browser_position.y]
			candidates.append({
				"position": position,
				"key": key,
				"score": MapGenerationRules.seeded_roll(browser_position, map_seed, 7301),
			})
	candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		var left_score := float(left["score"])
		var right_score := float(right["score"])
		return left_score < right_score if left_score != right_score else str(left["key"]) < str(right["key"])
	)

	var selected: Array[Dictionary] = []
	for candidate in candidates:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		if selected.size() >= pile_count:
			break
		var position: Vector2i = candidate["position"]
		var spaced := true
		for other in selected:
			var other_position: Vector2i = other["position"]
			if maxi(absi(position.x - other_position.x), absi(position.y - other_position.y)) < 5:
				spaced = false
				break
		if spaced:
			selected.append(candidate)
	if selected.size() < pile_count:
		for candidate in candidates:
			if selected.size() >= pile_count:
				break
			if not selected.has(candidate):
				selected.append(candidate)
	if selected.is_empty():
		return

	var weights: Array[Dictionary] = []
	var total_weight := 0.0
	for pile in selected:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		var position: Vector2i = pile["position"]
		var browser_position := Vector2i(position.x - START.x, position.y)
		var roll := MapGenerationRules.seeded_roll(browser_position, map_seed, 7302)
		var weight := 0.65 + roll * 0.70
		total_weight += weight
		weights.append({
			"position": position,
			"weight": weight,
			"remainder": 0.0,
			"tie_break": MapGenerationRules.seeded_roll(browser_position, map_seed, 7303),
			"amount": 0,
		})
	var region_gold_total := 500
	var allocated := 0
	for item in weights:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		var exact := float(region_gold_total - selected.size()) * float(item["weight"]) / total_weight
		item["amount"] = floori(exact) + 1
		item["remainder"] = exact - floori(exact)
		allocated += int(item["amount"])
	weights.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		var left_remainder := float(left["remainder"])
		var right_remainder := float(right["remainder"])
		return left_remainder > right_remainder if left_remainder != right_remainder else float(left["tie_break"]) < float(right["tie_break"])
	)
	var undistributed := region_gold_total - allocated
	for index in range(undistributed):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		weights[index]["amount"] = int(weights[index]["amount"]) + 1
	for item in weights:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		map_data["gold_piles"][item["position"]] = int(item["amount"])


static func _carve_route(map_data: Dictionary, from: Vector2i, to: Vector2i, rng: RandomNumberGenerator) -> void:
	var current := from
	var guard := 0
	while current != to and guard < WIDTH + REGION_HEIGHT:
		_add_floor(map_data, current)
		var can_move_x := current.x != to.x
		var can_move_y := current.y != to.y
		if can_move_x and (not can_move_y or rng.randf() < 0.5):
			current.x += 1 if to.x > current.x else -1
		else:
			current.y += 1 if to.y > current.y else -1
		_add_floor(map_data, current, 1 if rng.randf() < 0.18 else 0)
		guard += 1
	_add_floor(map_data, to)


static func _add_floor(map_data: Dictionary, position: Vector2i, radius: int = 0) -> void:
	for y_offset in range(-radius, radius + 1):
		for x_offset in range(-radius, radius + 1):
			var point := position + Vector2i(x_offset, y_offset)
			if point.x < 0 or point.x >= WIDTH:
				continue
			var region_index := _region_index(point.y)
			if region_index < 0:
				continue
			map_data["walkable"][point] = true


static func is_time_room_map(map_data: Dictionary) -> bool:
	return bool(map_data.get("is_time_room_map", false))


static func is_time_room_tile(position: Vector2i) -> bool:
	return position.x == TIME_ROOM_ORIGIN.x \
		and position.y >= TIME_ROOM_ORIGIN.y \
		and position.y < TIME_ROOM_ORIGIN.y + TIME_ROOM_LENGTH


static func time_room_tile_at(index: int) -> Vector2i:
	return Vector2i(TIME_ROOM_ORIGIN.x, TIME_ROOM_ORIGIN.y + clampi(index, 0, TIME_ROOM_LENGTH - 1))


static func time_room_region(position: Vector2i) -> int:
	if not is_time_room_tile(position):
		return -1
	return position.y - TIME_ROOM_ORIGIN.y + 1


static func time_room_gateway_hint(seed_value: int, region: int) -> Vector2i:
	var center := MapGenerationRules.safe_area_center(seed_value, region - 1, WIDTH, REGION_HEIGHT)
	var side := Vector2i.LEFT if center.x < WIDTH * 0.5 else Vector2i.RIGHT
	return time_room_tile_at(region - 1) + side * 2


static func create_time_room_map(seed_value: int) -> Dictionary:
	var time_map := {
		"legacy_floor_terrain": {},
		"version": MAP_VERSION,
		"seed": seed_value,
		"is_time_room_map": true,
		"walkable": {},
		"chasms": {},
		"room_types": {},
		"seen": {},
		"visible_now": {},
		"enemy_positions": [],
		"enemy_encounters": {},
		"enemy_states": [],
		"enemy_memory": {},
		"enemy_memory_states": {},
		"gold_piles": {},
		"gates": {},
		"safe_areas": {},
		"safe_portals": {},
		"gateway_tiles": {},
		"protected_cells": {},
		"generated_regions": {0: true},
	}
	for i in range(TIME_ROOM_LENGTH):
		var tile := time_room_tile_at(i)
		time_map["walkable"][tile] = true
		time_map["room_types"][tile] = "empty"
		time_map["seen"][tile] = true
		time_map["visible_now"][tile] = true
	return time_map


static func ensure_time_room(map_data: Dictionary, entry_region: int) -> Vector2i:
	var walkable: Dictionary = map_data.get("walkable", {})
	var room_types: Dictionary = map_data.get("room_types", {})
	var seen: Dictionary = map_data.get("seen", {})
	var visible_now: Dictionary = map_data.get("visible_now", {})
	for i in range(TIME_ROOM_LENGTH):
		var tile := time_room_tile_at(i)
		walkable[tile] = true
		room_types[tile] = "empty"
		seen[tile] = true
		visible_now[tile] = true
	# Older rooms had an extra portal above region 1.
	for cells in [walkable, room_types, seen, visible_now]:
		cells.erase(TIME_ROOM_ORIGIN + Vector2i.UP)
	room_types[time_room_tile_at(entry_region - 1)] = "timeReturnPortal"
	map_data["is_time_room_map"] = true
	map_data["walkable"] = walkable
	map_data["room_types"] = room_types
	map_data["seen"] = seen
	map_data["visible_now"] = visible_now
	return time_room_tile_at(entry_region)


static func _is_sight_transparent(map_data: Dictionary, cell: Vector2i) -> bool:
	if is_time_room_map(map_data):
		return true
	return is_in_map_bounds(cell) and (map_data.walkable.has(cell) or is_chasm(map_data, cell))


static func _fov_quadrant_cell(origin: Vector2i, quadrant: int, depth: int, col: int) -> Vector2i:
	match quadrant:
		0: # North
			return Vector2i(origin.x + col, origin.y - depth)
		1: # South
			return Vector2i(origin.x + col, origin.y + depth)
		2: # East
			return Vector2i(origin.x + depth, origin.y + col)
		_: # West
			return Vector2i(origin.x - depth, origin.y + col)


static func _reveal_visible(map_data: Dictionary, position: Vector2i, vision_radius: int = PLAYER_VISION_RADIUS) -> void:
	var visible_now: Dictionary = {}
	var seen: Dictionary = map_data.get("seen", {})
	if is_time_room_map(map_data):
		for i in range(TIME_ROOM_LENGTH):
			var cell := time_room_tile_at(i)
			visible_now[cell] = true
			seen[cell] = true
		map_data["seen"] = seen
		map_data["visible_now"] = visible_now
		return

	# 4-Quadrant Inclusive Shadowcasting (intuitive straight-line FOV; walkable & chasm transparent, rock opaque).
	# Step 1: Collect straight-line-visible transparent cells (exact cell-midpoint slopes, zero wall-punching).
	var walkable: Dictionary = map_data.get("walkable", {})
	var chasms: Dictionary = map_data.get("chasms", {})
	var r := maxi(1, vision_radius)
	var max_dist_sq := r * r + r + (3 if r >= 4 else 1) # 45 for r=6, 13 for r=3, 3 for r=1
	var raw_open: Dictionary = {position: true}
	for quadrant in range(4):
		var stack: Array = [[1, -1.0, 1.0]]
		while not stack.is_empty():
			var row: Array = stack.pop_back()
			var depth: int = int(row[0])
			var start_slope: float = float(row[1])
			var end_slope: float = float(row[2])
			if depth > r or start_slope > end_slope + 1e-6:
				continue
			var min_col := int(floor(float(depth) * start_slope + 0.5))
			var max_col := int(ceil(float(depth) * end_slope - 0.5))
			var prev_state := 0 # 0 = none, 1 = opaque, 2 = transparent
			for col in range(min_col, max_col + 1):
				var tile := _fov_quadrant_cell(position, quadrant, depth, col)
				var in_bounds := tile.x >= 0 and tile.x < WIDTH and tile.y >= -ROCK_BARRIER_HEIGHT and tile.y < HEIGHT
				var in_radius := depth * depth + col * col <= max_dist_sq
				var transparent := in_bounds and (walkable.has(tile) or chasms.has(tile))
				# Prevent diagonal sight leaks through a 0-width pinhole between two orthogonal walls at origin.
				var pinched_diag := false
				if depth == 1 and absi(col) == 1 and transparent:
					var orth_a := Vector2i(tile.x, position.y)
					var orth_b := Vector2i(position.x, tile.y)
					var a_open := orth_a.x >= 0 and orth_a.x < WIDTH and orth_a.y >= -ROCK_BARRIER_HEIGHT and orth_a.y < HEIGHT \
						and (walkable.has(orth_a) or chasms.has(orth_a))
					var b_open := orth_b.x >= 0 and orth_b.x < WIDTH and orth_b.y >= -ROCK_BARRIER_HEIGHT and orth_b.y < HEIGHT \
						and (walkable.has(orth_b) or chasms.has(orth_b))
					if not a_open and not b_open:
						transparent = false
						pinched_diag = true
				var is_wall := not transparent
				if in_bounds and in_radius and not pinched_diag and transparent:
					raw_open[tile] = true
				var left_slope := (2.0 * float(col) - 1.0) / (2.0 * float(depth))
				if prev_state == 1 and not is_wall:
					start_slope = maxf(start_slope, left_slope)
				elif prev_state == 2 and is_wall:
					if depth < r:
						var child_end := minf(end_slope, left_slope)
						if start_slope <= child_end + 1e-6:
							stack.append([depth + 1, start_slope, child_end])
				prev_state = 1 if is_wall else 2
			if prev_state == 2 and depth < r:
				stack.append([depth + 1, start_slope, end_slope])

	# Step 2: Keep only the 4-connected open component containing the player so detached rooms or
	# diagonal corner-grazing islands can NEVER appear floating behind walls.
	const CARD_OFFSETS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	var open_visible: Array[Vector2i] = [position]
	visible_now[position] = true
	var bfs_idx := 0
	while bfs_idx < open_visible.size():
		var cur := open_visible[bfs_idx]
		bfs_idx += 1
		for card_off in CARD_OFFSETS:
			var nxt: Vector2i = cur + card_off
			if raw_open.has(nxt) and not visible_now.has(nxt):
				visible_now[nxt] = true
				open_visible.append(nxt)

	# Step 3: Cardinal wall framing — every solid rock wall directly touching a visible floor/chasm tile
	# is revealed (walls render subjectively from seen cells only, so nothing behind the wall leaks),
	# ensuring blurry unexplored fog ONLY appears where open dungeon space truly continues!
	for cell in open_visible:
		for card_off in CARD_OFFSETS:
			var adj: Vector2i = cell + card_off
			if adj.x >= 0 and adj.x < WIDTH and adj.y >= -ROCK_BARRIER_HEIGHT and adj.y < HEIGHT \
					and not visible_now.has(adj) and not walkable.has(adj) and not chasms.has(adj):
				visible_now[adj] = true

	# Step 4: Inner-corner rock polish — reveal any solid corner brick flanked by two visible orthogonal walls
	# so 90-degree room corners never show a missing notch.
	var corner_rocks: Array[Vector2i] = []
	const DIAG_OFFSETS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
	for cell in open_visible:
		for diag_off in DIAG_OFFSETS:
			var diag: Vector2i = cell + diag_off
			if diag.x < 0 or diag.x >= WIDTH or diag.y < -ROCK_BARRIER_HEIGHT or diag.y >= HEIGHT \
					or visible_now.has(diag) or walkable.has(diag) or chasms.has(diag):
				continue
			var c1 := Vector2i(cell.x + diag_off.x, cell.y)
			var c2 := Vector2i(cell.x, cell.y + diag_off.y)
			if visible_now.has(c1) and visible_now.has(c2) \
					and not walkable.has(c1) and not chasms.has(c1) \
					and not walkable.has(c2) and not chasms.has(c2):
				corner_rocks.append(diag)
	for cr in corner_rocks:
		visible_now[cr] = true

	for visible_position in visible_now.keys():
		seen[visible_position] = true
	map_data["seen"] = seen
	map_data["visible_now"] = visible_now


static func is_in_map_bounds(position: Vector2i) -> bool:
	return position.x >= 0 and position.x < WIDTH and position.y >= -ROCK_BARRIER_HEIGHT and position.y < HEIGHT


static func is_in_map_bounds_for(map_data: Dictionary, position: Vector2i) -> bool:
	if is_time_room_map(map_data):
		return is_time_room_tile(position)
	return is_in_map_bounds(position)


static func is_cell_seen_for_display(map_data: Dictionary, position: Vector2i, debug_mode: bool = false) -> bool:
	if debug_mode:
		return is_in_map_bounds_for(map_data, position)
	return map_data.get("seen", {}).has(position)


static func is_cell_visible_for_display(map_data: Dictionary, position: Vector2i, debug_mode: bool = false) -> bool:
	if debug_mode:
		return is_in_map_bounds(position)
	return map_data.get("visible_now", {}).has(position)


static func display_visibility(map_data: Dictionary, position: Vector2i, debug_mode: bool = false) -> Dictionary:
	if not debug_mode:
		return {"seen": map_data.get("seen", {}), "visible_now": map_data.get("visible_now", {})}
	var visible: Dictionary = {}
	var seen: Dictionary = map_data.get("seen", {}).duplicate()
	for y in range(maxi(-ROCK_BARRIER_HEIGHT, position.y - DEBUG_VISION_RADIUS), mini(HEIGHT - 1, position.y + DEBUG_VISION_RADIUS) + 1):
		for x in range(maxi(0, position.x - DEBUG_VISION_RADIUS), mini(WIDTH - 1, position.x + DEBUG_VISION_RADIUS) + 1):
			var cell := Vector2i(x, y)
			visible[cell] = true
			seen[cell] = true
	# Debug display never permanently reveals distant cells in the saved map.
	return {"seen": seen, "visible_now": visible}


static func reveal_visible(map_data: Dictionary, position: Vector2i, vision_radius: int = PLAYER_VISION_RADIUS) -> void:
	_reveal_visible(map_data, position, vision_radius)
	# The thread lights its own board, even under a vision penalty.
	var room := GoldThread.room_at(map_data, position)
	if not room.is_empty():
		for y in range(-3, 4):
			for x in range(-3, 4):
				var cell: Vector2i = room.center + Vector2i(x, y)
				map_data.visible_now[cell] = true
				map_data.seen[cell] = true
	# Entering the gateway reveals its guardian even with a vision penalty.
	var boss := visible_gateway_boss(map_data, position)
	if boss.x >= 0:
		map_data.visible_now[boss] = true
		map_data.seen[boss] = true
	# Remote map reveals also populate seen; only real FOV belongs in this ledger.
	var directly_seen: Dictionary = map_data.get("directly_seen", {})
	directly_seen.merge(map_data.get("visible_now", {}), true)
	map_data["directly_seen"] = directly_seen
	refresh_enemy_memory(map_data)


static func has_direct_sight_history(map_data: Dictionary, position: Vector2i) -> bool:
	return map_data.get("visible_now", {}).has(position) or map_data.get("directly_seen", {}).has(position)


static func is_closed_gate_tile(map_data: Dictionary, position: Vector2i) -> bool:
	var gates: Dictionary = map_data.get("gates", {})
	if not gates.has(position):
		return false
	var gate: Variant = gates[position]
	return typeof(gate) == TYPE_DICTIONARY and not bool((gate as Dictionary).get("opened", false))


static func gate_at(map_data: Dictionary, position: Vector2i) -> Dictionary:
	var gates: Dictionary = map_data.get("gates", {})
	var gate: Variant = gates.get(position, null)
	return gate if typeof(gate) == TYPE_DICTIONARY else {}


static func open_gate_at(map_data: Dictionary, position: Vector2i) -> void:
	var gates: Dictionary = map_data.get("gates", {})
	if gates.has(position) and typeof(gates[position]) == TYPE_DICTIONARY:
		(gates[position] as Dictionary)["opened"] = true


static func _select_non_bridge_gate_positions(
	region_cells: Dictionary,
	enemy_cells: Array[Vector2i],
	region_index: int,
	map_seed: int
) -> Dictionary:
	var selected_gates: Dictionary = {}
	if enemy_cells.size() <= 1:
		return selected_gates
	var enemy_set: Dictionary = {}
	for ep in enemy_cells:
		enemy_set[ep] = true
	var components := walkable_components(region_cells, enemy_set)
	var comp_of: Dictionary = components["by_tile"]
	var num_comps: int = components["count"]
	if num_comps <= 1:
		return selected_gates

	# Record which components each chokepoint touches (8-way adjacent).
	var edge_comps: Array = []
	for ep in enemy_cells:
		var touched: Array[int] = []
		for dir in MOVE_EIGHT_DIRECTIONS:
			var nxt: Vector2i = ep + dir
			if comp_of.has(nxt):
				var cid := int(comp_of[nxt])
				if not touched.has(cid):
					touched.append(cid)
		edge_comps.append(touched)

	var active: PackedByteArray = PackedByteArray()
	active.resize(enemy_cells.size())
	active.fill(1)
	var base_cc := _count_zone_graph_components(num_comps, edge_comps, active, -1)

	var order: Array[int] = []
	for i in range(enemy_cells.size()):
		order.append(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = (int(map_seed) ^ (region_index * 0x51a7c3) ^ 0x29e1b7) & 0x7fffffffffffffff
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := order[i]
		order[i] = order[j]
		order[j] = tmp

	var target_count := rng.randi_range(MIN_REGION_GATE_COUNT, MAX_REGION_GATE_COUNT)
	for idx in order:
		if selected_gates.size() >= target_count:
			break
		var touched: Array = edge_comps[idx]
		if touched.size() < 2:
			continue
		if _count_zone_graph_components(num_comps, edge_comps, active, idx) == base_cc:
			active[idx] = 0
			selected_gates[enemy_cells[idx]] = true
	return selected_gates


static func walkable_components(walkable: Dictionary, blocked: Dictionary) -> Dictionary:
	var by_tile: Dictionary = {}
	var count := 0
	for start: Vector2i in walkable:
		if by_tile.has(start) or blocked.has(start):
			continue
		var component := count
		count += 1
		var queue: Array[Vector2i] = [start]
		by_tile[start] = component
		var head := 0
		while head < queue.size():
			var current := queue[head]
			head += 1
			for direction in MOVE_EIGHT_DIRECTIONS:
				var next := current + direction
				if walkable.has(next) and not by_tile.has(next) and not blocked.has(next):
					by_tile[next] = component
					queue.append(next)
	return {"by_tile": by_tile, "count": count}


static func _count_zone_graph_components(num_comps: int, edge_comps: Array, active: PackedByteArray, skip_idx: int) -> int:
	var adj: Array = []
	adj.resize(num_comps)
	for i in range(num_comps):
		adj[i] = []
	for e in range(edge_comps.size()):
		if e == skip_idx or active[e] == 0:
			continue
		var touched: Array = edge_comps[e]
		for a_i in range(touched.size()):
			var u := int(touched[a_i])
			for b_i in range(a_i + 1, touched.size()):
				var v := int(touched[b_i])
				(adj[u] as Array).append(v)
				(adj[v] as Array).append(u)
	var visited := PackedByteArray()
	visited.resize(num_comps)
	visited.fill(0)
	var groups := 0
	for start_c in range(num_comps):
		if visited[start_c] != 0:
			continue
		groups += 1
		var q: Array[int] = [start_c]
		visited[start_c] = 1
		var qi := 0
		while qi < q.size():
			var cur := q[qi]
			qi += 1
			for nb in adj[cur]:
				var nid := int(nb)
				if visited[nid] == 0:
					visited[nid] = 1
					q.append(nid)
	return groups


static func refresh_enemy_memory(map_data: Dictionary) -> void:
	var visible_now: Dictionary = map_data.get("visible_now", {})
	var enemy_positions: Array = map_data.get("enemy_positions", [])
	var enemy_states := ensure_enemy_states(map_data)
	var memory: Dictionary = map_data.get("enemy_memory", {})
	if not map_data.has("enemy_memory"):
		map_data["enemy_memory"] = memory
	var memory_states: Dictionary = map_data.get("enemy_memory_states", {})
	if not map_data.has("enemy_memory_states"):
		map_data["enemy_memory_states"] = memory_states
	for enemy_id in memory.keys():
		var index := int(enemy_id)
		var last_position: Vector2i = memory[enemy_id]
		if index < 0 or index >= enemy_positions.size() \
			or bool(enemy_states[index].get("defeated", false)) \
			or (visible_now.has(last_position) and enemy_positions[index] != last_position):
			memory.erase(enemy_id)
			memory_states.erase(enemy_id)
	for enemy_index in range(enemy_positions.size()):
		var position: Vector2i = enemy_positions[enemy_index]
		if not visible_now.has(position):
			continue
		if bool(enemy_states[enemy_index].get("defeated", false)):
			continue
		var enemy_id := str(enemy_index)
		memory[enemy_id] = position
		var state: Dictionary = enemy_states[enemy_index]
		memory_states[enemy_id] = {
			"awareness": str(state.get("awareness", "sleeping")),
			"is_boss": bool(state.get("is_boss", false)),
			"permanent_sleep": bool(state.get("permanent_sleep", false)),
		}


static func ensure_enemy_states(map_data: Dictionary, defeated_positions: Array = []) -> Array:
	var raw_states = map_data.get("enemy_states", null)
	var states: Array = raw_states if typeof(raw_states) == TYPE_ARRAY else []
	if typeof(raw_states) != TYPE_ARRAY:
		map_data["enemy_states"] = states
	var enemy_positions: Array = map_data.get("enemy_positions", [])
	if defeated_positions.is_empty() and states.size() == enemy_positions.size() \
		and (states.is_empty() or (states[0].size() >= 5 and states[states.size() - 1].size() >= 5)):
		return states
	var encounters: Dictionary = map_data.get("enemy_encounters", {})
	var defeated_lookup: Dictionary = {}
	for defeated_pos in defeated_positions:
		defeated_lookup[defeated_pos] = true
	while states.size() < enemy_positions.size():
		var enemy_index := states.size()
		var position: Vector2i = enemy_positions[enemy_index]
		var encounter_index := int(encounters.get(position, 0))
		states.append({
			"encounter_index": encounter_index,
			"awareness": "sleeping",
			"is_boss": false,
			"permanent_sleep": false,
			"defeated": defeated_lookup.has(position),
		})
	var check_count := mini(states.size(), enemy_positions.size())
	var has_defeated := not defeated_lookup.is_empty()
	for enemy_index in range(check_count):
		var state: Dictionary = states[enemy_index]
		var position: Vector2i = enemy_positions[enemy_index]
		if state.size() < 5:
			if not state.has("encounter_index"):
				state["encounter_index"] = int(encounters.get(position, 0))
			if not state.has("awareness"):
				state["awareness"] = "sleeping"
			if not state.has("is_boss"):
				state["is_boss"] = false
			if not state.has("permanent_sleep"):
				state["permanent_sleep"] = false
			if not state.has("defeated"):
				state["defeated"] = false
		if has_defeated and defeated_lookup.has(position):
			state["defeated"] = true
	return states


static func mark_enemy_defeated(map_data: Dictionary, position: Vector2i) -> void:
	var enemy_positions: Array = map_data.get("enemy_positions", [])
	var states := ensure_enemy_states(map_data)
	for enemy_index in range(enemy_positions.size()):
		if enemy_positions[enemy_index] != position or bool(states[enemy_index].get("defeated", false)):
			continue
		var state: Dictionary = states[enemy_index]
		state["defeated"] = true
		states[enemy_index] = state
		map_data["enemy_states"] = states
		if str(map_data.get("room_types", {}).get(position, "")) == "boss":
			map_data["room_types"][position] = "empty"
		forget_enemy_memory_at(map_data, position)
		return


static func forget_enemy_memory_at(map_data: Dictionary, position: Vector2i) -> void:
	var memory: Dictionary = map_data.get("enemy_memory", {}).duplicate()
	var memory_states: Dictionary = map_data.get("enemy_memory_states", {}).duplicate(true)
	for enemy_id in memory.keys():
		if memory[enemy_id] == position:
			memory.erase(enemy_id)
			memory_states.erase(enemy_id)
	map_data["enemy_memory"] = memory
	map_data["enemy_memory_states"] = memory_states


static func is_chasm(map_data: Dictionary, position: Vector2i) -> bool:
	if is_time_room_map(map_data):
		return not map_data.walkable.has(position)
	return map_data.get("chasms", {}).has(position)


static func room_type_at(map_data: Dictionary, position: Vector2i) -> String:
	# The mirror occupies a floor tile. It blocks movement but leaves the floor visible.
	if not map_data.get("walkable", {}).get(position, false):
		return "chasm" if is_chasm(map_data, position) else "rock"
	return _room_type(map_data, position)


static func is_safe_area_tile(map_data: Dictionary, position: Vector2i) -> bool:
	return safe_area_bounds(map_data, _region_index(position.y)).has_point(position)


static func safe_area_bounds(map_data: Dictionary, region_index: int) -> Rect2i:
	var centers: Dictionary = map_data.get("gateway_centers", {})
	if centers.has(region_index):
		return Rect2i(Vector2i(centers[region_index]) - Vector2i.ONE, Vector2i(3, 3))
	var entries: Dictionary = map_data.get("safe_area_entries", {})
	if not entries.has(region_index):
		return Rect2i()
	var entry: Vector2i = entries[region_index]
	return Rect2i(entry + Vector2i(1, -1), Vector2i(3, 3))


static func is_gateway_tile(map_data: Dictionary, position: Vector2i) -> bool:
	var region_index := _region_index(position.y)
	if region_index < 0:
		return false
	var entries: Dictionary = map_data.get("safe_area_entries", {})
	if not entries.has(region_index):
		return false
	var entry: Vector2i = entries[region_index]
	var centers: Dictionary = map_data.get("gateway_centers", {})
	if centers.has(region_index):
		var center: Vector2i = centers[region_index]
		# Stored single-island maps have a three-tile entry offset.
		if center.x - entry.x == MapGenerationRules.GATEWAY_RADIUS:
			var midpoint := center + Vector2i.RIGHT * MapGenerationRules.GATEWAY_ISLAND_OFFSET
			return MapGenerationRules.gateway_floor(position - midpoint)
		var offset := (position - center).abs()
		return offset.x + offset.y <= center.x - entry.x
	if position.y == entry.y and position.x >= entry.x and position.x <= entry.x + 16:
		return true
	if absi(position.y - entry.y) == 1:
		return (position.x >= entry.x + 1 and position.x <= entry.x + 3) \
			or (position.x >= entry.x + 13 and position.x <= entry.x + 15)
	return false


static func visible_gateway_boss(map_data: Dictionary, observer: Vector2i) -> Vector2i:
	var region := region_index_at(observer)
	if EnemyCatalog.GATEWAY_BOSSES.has(region) and is_gateway_tile(map_data, observer):
		var entry: Vector2i = map_data.safe_area_entries[region]
		var bridge := entry + Vector2i.RIGHT * MapGenerationRules.GATEWAY_HALF_LENGTH
		if room_type_at(map_data, bridge) == "gatewayBoss":
			return bridge
	return Vector2i(-1, -1)


static func gateway_boss_encounter(map_data: Dictionary, position: Vector2i) -> int:
	var pool: Array = EnemyCatalog.GATEWAY_BOSSES[region_index_at(position)]
	var roll := MapGenerationRules.seeded_roll(position, int(map_data.seed), 9327)
	return pool[floori(roll * pool.size())]


static func gateway_tile_regions(map_data: Dictionary) -> Dictionary:
	var entries: Dictionary = map_data.get("safe_area_entries", {})
	var centers: Dictionary = map_data.get("gateway_centers", {})
	var walkable: Dictionary = map_data.get("walkable", {})
	var tiles := {}
	var queue: Array[Vector2i] = []
	for region: int in entries:
		var entry: Vector2i = entries[region]
		var bounds := Rect2i(entry + Vector2i.UP, Vector2i(17, 3))
		if centers.has(region):
			var center: Vector2i = centers[region]
			var radius := center.x - entry.x
			bounds = Rect2i(center - Vector2i.ONE * radius, Vector2i.ONE * (2 * radius + 1))
			if radius == MapGenerationRules.GATEWAY_RADIUS:
				bounds.size.x += 2 * MapGenerationRules.GATEWAY_ISLAND_OFFSET
		for y in range(bounds.position.y, bounds.end.y):
			for x in range(bounds.position.x, bounds.end.x):
				var cell := Vector2i(x, y)
				if walkable.has(cell) and is_gateway_tile(map_data, cell):
					tiles[cell] = region
					queue.append(cell)
	var chasms: Dictionary = map_data.get("chasms", {})
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		for offset: Vector2i in MOVE_EIGHT_DIRECTIONS:
			var neighbor := cell + offset
			if chasms.has(neighbor) and not tiles.has(neighbor):
				tiles[neighbor] = tiles[cell]
				queue.append(neighbor)
	return tiles


static func _room_type(map_data: Dictionary, position: Vector2i) -> String:
	return str(map_data.get("room_types", {}).get(position, "empty"))


static func region_index_at(position: Vector2i) -> int:
	return _region_index(position.y)


static func _region_index(y: int) -> int:
	if y < 0 or y >= HEIGHT:
		return -1
	var region_index := floori(float(y) / REGION_STRIDE)
	if y - region_index * REGION_STRIDE >= REGION_HEIGHT:
		return -1
	return region_index


static func is_walkable(map_data: Dictionary, position: Vector2i) -> bool:
	if not map_data.get("walkable", {}).get(position, false):
		return false
	var kind := _room_type(map_data, position)
	if kind == GoldThread.TERRAIN:
		return not GoldThread.room_at(map_data, position).items.has(position)
	return not _blocks_movement(map_data, position, kind)


static func is_bump_tile(map_data: Dictionary, position: Vector2i) -> bool:
	return _blocks_movement(map_data, position, _room_type(map_data, position))


static func _blocks_movement(map_data: Dictionary, position: Vector2i, kind: String) -> bool:
	return kind in BUMP_TERRAINS and not map_data.get("legacy_floor_terrain", {}).has(position)
