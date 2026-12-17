extends RefCounted
class_name PortMapGenerationRules

const CardStickers = preload("res://scripts/stickers.gd")
const UINT32_MASK := 0xffffffff
const UINT32_SCALE := 4294967296.0
const CARDINAL_DIRECTIONS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const GATEWAY_RADIUS := 2
const GATEWAY_ISLAND_OFFSET := 4
const GATEWAY_HALF_LENGTH := GATEWAY_RADIUS + GATEWAY_ISLAND_OFFSET
const GATEWAY_CHASM_WIDTH := 8
const GATEWAY_RESERVATION_PADDING := GATEWAY_CHASM_WIDTH + 1


static func _u32(value: int) -> int:
	return value & UINT32_MASK


static func _imul(left: int, right: int) -> int:
	var left_low := _u32(left) & 0xffff
	var left_high := _u32(left) >> 16
	var right_low := _u32(right) & 0xffff
	var right_high := _u32(right) >> 16
	var low_product := left_low * right_low
	var cross_product := left_low * right_high + left_high * right_low
	return _u32(low_product + (cross_product << 16))


static func region_layout_seed(seed_value: int, region_number: int) -> int:
	return _u32(seed_value ^ _imul(region_number, 0x9e3779b9))


static func _urshift(value: int, amount: int) -> int:
	return _u32(value) >> amount


static func create_rng(seed_value: int) -> Dictionary:
	return {"state": _u32(seed_value)}


static func next_random(rng: Dictionary) -> float:
	var state := _u32(int(rng.get("state", 0)) + 0x6d2b79f5)
	rng["state"] = state
	var value := _imul(state ^ _urshift(state, 15), 1 | state)
	value = _u32(value ^ _u32(value + _imul(value ^ _urshift(value, 7), 61 | value)))
	return float(_u32(value ^ _urshift(value, 14))) / UINT32_SCALE


static func seeded_roll(position: Vector2i, seed_value: int, salt: int = 0) -> float:
	var value := _imul(position.x + 17 + salt, 374761393) \
		^ _imul(position.y + 29, 668265263) \
		^ _imul(seed_value + 11, 1442695041)
	value = _imul(value ^ _urshift(value, 13), 1274126177)
	return float(_u32(value ^ _urshift(value, 16))) / UINT32_SCALE


static func safe_area_center(seed_value: int, region_index: int, width: int, region_height: int) -> Vector2i:
	var region_point := Vector2i(region_index, 0)
	var left_side := seeded_roll(region_point, seed_value, 8201) < 0.5
	var min_x := 16 if left_side else 163
	var max_x := 53 if left_side else width - GATEWAY_HALF_LENGTH - GATEWAY_RESERVATION_PADDING - 1
	var center_x := min_x + floori(seeded_roll(region_point, seed_value, 8202) * (max_x - min_x + 1))
	var base_y := floori(float(region_height) / 2.0)
	var center_y := base_y + floori(seeded_roll(region_point, seed_value, 8203) * 5.0) - 2
	return Vector2i(center_x, center_y)


static func gateway_half_width(row_offset: int, padding: int) -> int:
	return GATEWAY_HALF_LENGTH + padding - maxi(0, absi(row_offset) - padding)


static func gateway_floor(offset: Vector2i) -> bool:
	# Two diamonds connected along their horizontal axis.
	if offset.y == 0:
		return absi(offset.x) <= GATEWAY_HALF_LENGTH
	return absi(absi(offset.x) - GATEWAY_ISLAND_OFFSET) + absi(offset.y) <= GATEWAY_RADIUS


static func make_blocked_safe_area(width: int, height: int, center: Vector2i) -> PackedByteArray:
	var blocked := PackedByteArray()
	blocked.resize(width * height)
	var radius := GATEWAY_RADIUS + GATEWAY_RESERVATION_PADDING
	for y in range(maxi(0, center.y - radius), mini(height, center.y + radius + 1)):
		var half_width := gateway_half_width(y - center.y, GATEWAY_RESERVATION_PADDING)
		for x in range(maxi(0, center.x - half_width), mini(width, center.x + half_width + 1)):
			blocked[y * width + x] = 1
	return blocked


static func roll_region_location_counts(seed_value: int, region_index: int) -> Dictionary:
	var rng := create_rng(seed_value ^ _imul(region_index + 1, 0x127ae39))
	var floor_decks := 15 + floori(next_random(rng) * 6.0)
	# Reserve two draws to preserve existing seeded location counts.
	next_random(rng)
	next_random(rng)
	# Preserve the draw order for seeded location counts.
	next_random(rng)
	next_random(rng)
	next_random(rng)
	next_random(rng)
	for _index in range(3):
		next_random(rng)
	return {
		"floorDeckSpawn": floor_decks,
		"stickerAltar": int(CardStickers.ENABLED),
		"tinkerer": int(CardStickers.ENABLED),
		# Reserve the two-tile site until the larger event rooms have been fitted.
		"cardTransmuter": 1,
		"wayfinder": 3,
		"demolitionSite": 6,
		"leapOfFaith": 2,
		"timeRoomGate": int(region_index == floori(seeded_roll(Vector2i.ZERO, seed_value, 84619) * 5)),
		"choiceRoom": int(region_index == floori(seeded_roll(Vector2i.ZERO, seed_value, 84683) * 7)),
		"mirrorRoom": int(region_index == floori(seeded_roll(Vector2i.ZERO, seed_value, 92771) * 7)),
	}


static func _append_unique_int(values: Array[int], value: int) -> void:
	if not values.has(value):
		values.append(value)


static func place_region_floor_anchors(seed_value: int, region_index: int, width: int, height: int, blocked: PackedByteArray) -> Array[Vector2i]:
	var rng := create_rng(seed_value ^ _imul(region_index + 1, 0x217ad5))
	var anchors: Array[Vector2i] = []
	var count := 4
	for band in range(count):
		var x := floori((float(band) + 0.2 + next_random(rng) * 0.6) * width / count)
		var rows: Array[int] = []
		for y in range(2, height):
			if not blocked[y * width + x]:
				rows.append(y)
		var separated: Array[int] = []
		for y in rows:
			var is_separated := true
			for previous in anchors:
				if previous.distance_squared_to(Vector2i(x, y)) < 64:
					is_separated = false
					break
			if is_separated:
				separated.append(y)
		if not separated.is_empty():
			rows = separated
		if rows.is_empty():
			assert(false, "No free floor for a required layout anchor")
			return anchors
		var total_weight := 0.0
		for y in rows:
			total_weight += float((y + 1) * (y + 1))
		var cursor := next_random(rng) * total_weight
		var chosen_y: int = int(rows.back())
		for y in rows:
			cursor -= float((y + 1) * (y + 1))
			if cursor < 0.0:
				chosen_y = y
				break
		anchors.append(Vector2i(x, chosen_y))
	return anchors


static func place_region_locations(map_data: Dictionary, counts: Dictionary, seed_value: int, region_index: int, width: int, height: int, start_y: int, safe_center: Vector2i, main_floor: PackedByteArray) -> Dictionary:
	var random := create_rng(seed_value ^ _imul(region_index + 1, 7302) ^ 0x153ab29)
	var walkable: Dictionary = map_data.get("walkable", {})
	var room_types: Dictionary = map_data.get("room_types", {})
	var protected_cells: Dictionary = map_data.get("protected_cells", {})
	var available: Array[int] = []
	var occupied: Array[int] = []
	var landmarks: Dictionary = {}
	for local_y in range(height):
		for x in range(width):
			var position := Vector2i(x, start_y + local_y)
			var index := local_y * width + x
			if room_types.has(position) and ["portal", "floorDeckSpawn"].has(str(room_types[position])):
				occupied.append(index)
				landmarks[index] = str(room_types[position])
			if x >= safe_center.x - 16 and x <= safe_center.x + 2 \
				and abs(local_y - safe_center.y) <= 2:
				continue
			if index < main_floor.size() and main_floor[index] and walkable.has(position) \
				and not protected_cells.has(position) and not room_types.has(position) \
				and index != floori(float(width) / 2.0):
				available.append(index)
	var result: Dictionary = {}
	var kinds: Array[String] = ["floorDeckSpawn", "wayfinder", "stickerAltar", "tinkerer", "cardTransmuter", "demolitionSite", "timeRoomGate"]
	for kind in kinds:
		var count := int(counts.get(kind, 0))
		if count == 0:
			continue
		var same_kind: Array[int] = []
		for index in landmarks.keys():
			if str(landmarks[index]) == kind:
				same_kind.append(int(index))
		var bands: Array = []
		for _band_index in range(count):
			bands.append([])
		for index in available:
			if result.has(index):
				continue
			var band := mini(count - 1, floori(float(index % width) * count / width))
			bands[band].append(index)
		var order: Array[int] = []
		for band in range(count):
			order.append(band)
		_shuffle_ints(order, random)
		for band in order:
			var candidates: Array[int] = []
			for index in bands[band]:
				if not result.has(index):
					candidates.append(index)
			var has_spaced_candidate := false
			for index in candidates:
				if _every_cell_is_far_enough(index, same_kind, width, 6) \
					and _every_cell_is_far_enough(index, occupied, width, 3):
					has_spaced_candidate = true
					break
			if not has_spaced_candidate:
				candidates.clear()
				for index in available:
					if result.has(index):
						continue
					if _every_cell_is_far_enough(index, same_kind, width, 6) \
						and _every_cell_is_far_enough(index, occupied, width, 3):
						candidates.append(index)
			if candidates.is_empty():
				for index in available:
					if not result.has(index):
						candidates.append(index)
			var target_x := (float(band) + 0.2 + next_random(random) * 0.6) * width / count
			var best := -1
			var best_tier := -1
			var best_score := -INF
			for index in candidates:
				if result.has(index):
					continue
				var nearest_same := _nearest_squared_distance(index, same_kind, width)
				var nearest_any := _nearest_squared_distance(index, occupied, width)
				var tier := 1 if nearest_same >= 36.0 and nearest_any >= 9.0 else 0
				var score := minf(nearest_same, 144.0) * 0.15 + minf(nearest_any, 36.0) * 0.25 \
					- absf(float(index % width) - target_x) * count / width * 8.0 + next_random(random) * 8.0
				if tier > best_tier or (tier == best_tier and score > best_score):
					best = index
					best_tier = tier
					best_score = score
			if best < 0:
				assert(false, "Not enough main-continent floor for %s quota" % kind)
				return result
			result[best] = kind
			same_kind.append(best)
			occupied.append(best)
	return result


static func _shuffle_ints(values: Array[int], random: Dictionary) -> void:
	for index in range(values.size() - 1, 0, -1):
		var other := floori(next_random(random) * (index + 1))
		var value := values[index]
		values[index] = values[other]
		values[other] = value


static func _every_cell_is_far_enough(index: int, points: Array[int], width: int, minimum_distance: int) -> bool:
	var minimum_squared := minimum_distance * minimum_distance
	for other in points:
		if _squared_distance(index, other, width) < minimum_squared:
			return false
	return true


static func _nearest_squared_distance(index: int, points: Array[int], width: int) -> float:
	var nearest := INF
	for other in points:
		nearest = minf(nearest, float(_squared_distance(index, other, width)))
	return nearest


static func _squared_distance(left: int, right: int, width: int) -> int:
	return (left % width - right % width) * (left % width - right % width) \
		+ (floori(float(left) / width) - floori(float(right) / width)) * (floori(float(left) / width) - floori(float(right) / width))


static func generate_floor(
	seed_value: int,
	region_number: int,
	width: int,
	height: int,
	start: Vector2i,
	anchors: Array[Vector2i],
	blocked: PackedByteArray,
	budget: RefCounted = null) -> Dictionary:
	var size := width * height
	var random := create_rng(seed_value ^ _imul(region_number, 0x45d9f3b))
	var floor_cells := PackedByteArray()
	floor_cells.resize(size)
	floor_cells.fill(0)
	var fixed_floor := PackedByteArray()
	fixed_floor.resize(size)
	fixed_floor.fill(0)
	var protected_cells := PackedByteArray()
	protected_cells.resize(size)
	protected_cells.fill(0)
	var forbidden := blocked.duplicate()
	var nodes: Array[Dictionary] = []
	var node_xs := PackedInt32Array()
	var node_ys := PackedInt32Array()
	var room_candidates: Array[Dictionary] = []
	var required: Array[int] = []
	for boundary_index in range(anchors.size() + 1):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		var point: Vector2i = start if boundary_index == 0 else anchors[boundary_index - 1]
		var point_index := point.y * width + point.x
		floor_cells[point_index] = 1
		_append_unique_int(required, point_index)
		var center := Vector2i(clampi(point.x, 1, width - 2), clampi(point.y, 1, height - 2))
		var is_anchor := boundary_index > 0
		_add_layout_node(
			nodes, room_candidates, floor_cells, forbidden, random, width, height,
			center.x, center.y, 2.4 if is_anchor else 2.0, 1.5 if is_anchor else 1.4
		)
		node_xs.append(center.x)
		node_ys.append(center.y)

	var target := maxi(nodes.size(), floori(float(size) / 108.0))
	for _attempt in range(target * 90):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if nodes.size() >= target:
			break
		var x := 5 + floori(next_random(random) * (width - 10))
		var y := 5 + floori(next_random(random) * (height - 10))
		var near_node := false
		for ni in range(node_xs.size()):
			var dxn := node_xs[ni] - x
			var dyn := node_ys[ni] - y
			if dxn * dxn + dyn * dyn < 46:
				near_node = true
				break
		if near_node:
			continue
		var area_blocked := false
		for dy in range(-4, 5):
			var yy := y + dy
			if yy < 0 or yy >= height:
				area_blocked = true
				break
			var row_off := yy * width
			for dx in range(-5, 6):
				var xx := x + dx
				if xx < 0 or xx >= width or forbidden[row_off + xx]:
					area_blocked = true
					break
			if area_blocked:
				break
		if not area_blocked:
			_add_layout_node(nodes, room_candidates, floor_cells, forbidden, random, width, height, x, y)
			node_xs.append(x)
			node_ys.append(y)

	var edges := (await _layout_connection_edges(nodes, width, random, budget))
	if budget != null and budget.cancelled:
		return {}
	var costs := PackedFloat32Array()
	costs.resize(size)
	for index in range(size):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		costs[index] = 1.0 + next_random(random) * 6.0
	var astar_distance := PackedFloat64Array()
	astar_distance.resize(size)
	var astar_previous := PackedInt32Array()
	astar_previous.resize(size)
	var astar_stamp := PackedInt32Array()
	astar_stamp.resize(size)
	astar_stamp.fill(0)
	var astar_heap_indices: Array[int] = []
	var astar_heap_priorities: Array[float] = []
	var stamp_id := 0
	for edge in edges:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		var left_exits: Array = nodes[edge[0]]["exits"]
		var right_exits: Array = nodes[edge[1]]["exits"]
		var from_index := int(left_exits[0])
		var to_index := int(right_exits[0])
		if left_exits.size() > 1 or right_exits.size() > 1:
			var best_distance := INF
			for left in left_exits:
				for right in right_exits:
					var candidate_distance := float(_squared_distance(int(left), int(right), width))
					if candidate_distance < best_distance:
						best_distance = candidate_distance
						from_index = int(left)
						to_index = int(right)
		stamp_id += 1
		(await _carve_weighted_corridor(from_index, to_index, width, height, floor_cells, forbidden, costs,
			astar_distance, astar_previous, astar_stamp, stamp_id, astar_heap_indices, astar_heap_priorities, budget))
		if budget != null and budget.cancelled:
			return {}
	var distance := astar_distance
	distance.fill(INF)
	var field_heap_indices: Array[int] = []
	var field_heap_priorities: Array[float] = []
	for source in range(size):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if not floor_cells[source] or forbidden[source]:
			continue
		distance[source] = 0.0
		_heap_push(field_heap_indices, field_heap_priorities, source, 0.0)
	const SQRT2 := sqrt(2.0)
	var w_limit := width - 1
	var h_limit := height - 1
	while not field_heap_indices.is_empty():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		var current: int = field_heap_indices[0]
		var current_distance: float = field_heap_priorities[0]
		_heap_pop_discard(field_heap_indices, field_heap_priorities)
		if current_distance > distance[current]:
			continue
		var current_x := current % width
		@warning_ignore("integer_division")
		var current_y := current / width
		for dy in range(-1, 2):
			var y := current_y + dy
			if y <= 0 or y >= h_limit:
				continue
			var row_off := y * width
			for dx in range(-1, 2):
				if dx == 0 and dy == 0:
					continue
				var x := current_x + dx
				if x <= 0 or x >= w_limit:
					continue
				var index := row_off + x
				if forbidden[index]:
					continue
				var next_distance := current_distance + (SQRT2 if dx != 0 and dy != 0 else 1.0)
				if next_distance > 2.8 or next_distance >= distance[index]:
					continue
				distance[index] = next_distance
				_heap_push(field_heap_indices, field_heap_priorities, index, next_distance)
	for index in range(size):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if is_inf(distance[index]):
			continue
		var x := index % width
		var y := floori(float(index) / width)
		var radius := -0.25 + 1.00 * _spatial_noise(x, y, 8.0, seed_value + 13) \
			+ 0.25 * _spatial_noise(x, y, 3.0, seed_value + 57) \
			+ 0.40 * (_grid_noise(x, y, seed_value + 211) - 0.5)
		if distance[index] <= radius:
			floor_cells[index] = 1
	for candidate in room_candidates:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		var center: int = candidate["center"]
		if _grid_noise(center % width, floori(float(center) / width), seed_value + 417) < 0.62:
			for index in candidate["cells"]:
				floor_cells[index] = 1

	var rough_random := create_rng(seed_value ^ 0x356ead)
	var origins: Array[int] = []
	for index in range(size):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if floor_cells[index] and not forbidden[index]:
			origins.append(index)
	for _branch in range(floori(float(width) / 5.0)):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if origins.is_empty():
			break
		var current := origins[floori(next_random(rough_random) * origins.size())]
		var direction := floori(next_random(rough_random) * CARDINAL_DIRECTIONS.size())
		var length := 2 + floori(next_random(rough_random) * 7.0)
		for _step in range(length):
			if next_random(rough_random) < 0.35:
				direction = floori(next_random(rough_random) * CARDINAL_DIRECTIONS.size())
			var point: Vector2i = Vector2i(current % width, floori(float(current) / width)) + CARDINAL_DIRECTIONS[direction]
			if not _inside_layout(point.x, point.y, width, height) or forbidden[point.y * width + point.x]:
				break
			current = point.y * width + point.x
			floor_cells[current] = 1

	var main := (await _flood_floor(floor_cells, width, height, start.y * width + start.x, budget))
	if budget != null and budget.cancelled:
		return {}
	for index in required:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if not main["cells"][index]:
			return {"floor": floor_cells, "main": main["cells"], "nodes": _node_positions(nodes, width), "valid": false}
	var floor_count := 0
	for index in range(size):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if floor_cells[index]:
			floor_count += 1
	var pocket_random := create_rng(seed_value ^ 0x56d3e9)
	var pocket_target := roundi(float(main["count"]) * (1.0 - 0.97) / 0.97)
	for _attempt in range(1200):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if floor_count - int(main["count"]) >= pocket_target:
			break
		var x := 2 + floori(next_random(pocket_random) * (width - 4))
		var y := 2 + floori(next_random(pocket_random) * (height - 4))
		if forbidden[y * width + x] or _touches_floor(x, y, width, height, floor_cells):
			continue
		var length := 2 + floori(next_random(pocket_random) * 13.0)
		for _step in range(length):
			var index := y * width + x
			if not _inside_layout(x, y, width, height) or forbidden[index] or _touches_floor(x, y, width, height, main["cells"]):
				break
			if not floor_cells[index]:
				floor_cells[index] = 1
				floor_count += 1
			var direction: Vector2i = CARDINAL_DIRECTIONS[floori(next_random(pocket_random) * CARDINAL_DIRECTIONS.size())]
			x += direction.x
			y += direction.y
	var opened := (await open_diagonal_wall_corners(floor_cells, forbidden, width, height, budget))
	if budget != null and budget.cancelled:
		return {}
	if not opened.is_empty():
		floor_count += opened.size()
		main = (await _flood_floor(floor_cells, width, height, start.y * width + start.x, budget))
		if budget != null and budget.cancelled:
			return {}
	for index in range(size):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		if protected_cells[index] and floor_cells[index] != fixed_floor[index]:
			return {"floor": floor_cells, "main": main["cells"], "nodes": _node_positions(nodes, width), "valid": false}
		if blocked[index] and floor_cells[index]:
			return {"floor": floor_cells, "main": main["cells"], "nodes": _node_positions(nodes, width), "valid": false}
	return {
		"floor": floor_cells,
		"main": main["cells"],
		"nodes": _node_positions(nodes, width),
		"floor_count": floor_count,
		"main_floor_count": main["count"],
		"valid": float(main["count"]) / maxf(float(floor_count), 1.0) >= 0.90,
	}


static func _add_layout_node(nodes: Array[Dictionary], room_candidates: Array[Dictionary], floor_cells: PackedByteArray, forbidden: PackedByteArray, random: Dictionary, width: int, height: int, x: int, y: int, rx: float = -1.0, ry: float = -1.0) -> void:
	if rx < 0.0:
		rx = 2.2 + next_random(random) * 1.1
	if ry < 0.0:
		ry = 1.75 + next_random(random) * 0.9
	var index := y * width + x
	var cells: Array[int] = []
	for yy in range(floori(float(y) - ry - 1.0), ceili(float(y) + ry + 1.0)):
		for xx in range(floori(float(x) - rx - 1.0), ceili(float(x) + rx + 1.0)):
			if not _inside_layout(xx, yy, width, height):
				continue
			var cell := yy * width + xx
			if forbidden[cell]:
				continue
			var ellipse := pow((float(xx) - x) / rx, 2.0) + pow((float(yy) - y) / ry, 2.0)
			if ellipse < 0.9 + next_random(random) * 0.25:
				cells.append(cell)
	floor_cells[index] = 1
	room_candidates.append({"center": index, "cells": cells})
	nodes.append({"index": index, "exits": [index]})


static func _node_positions(nodes: Array[Dictionary], width: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for node in nodes:
		var index: int = node["index"]
		result.append(Vector2i(index % width, floori(float(index) / width)))
	return result


static func _layout_connection_edges(nodes: Array[Dictionary], width: int, random: Dictionary, budget: RefCounted = null) -> Array:
	var edges: Array = []
	if nodes.size() < 2:
		return edges
	var selected := PackedByteArray()
	selected.resize(nodes.size())
	selected.fill(0)
	var best := PackedFloat64Array()
	best.resize(nodes.size())
	best.fill(INF)
	var parents := PackedInt32Array()
	parents.resize(nodes.size())
	parents.fill(-1)
	best[0] = 0.0
	for _step in range(nodes.size()):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return []
		var next := -1
		for index in range(nodes.size()):
			if not selected[index] and (next < 0 or best[index] < best[next]):
				next = index
		if next < 0:
			break
		selected[next] = 1
		if parents[next] >= 0:
			edges.append([parents[next], next])
		for candidate in range(nodes.size()):
			if selected[candidate]:
				continue
			var distance := float(_squared_distance(int(nodes[next]["index"]), int(nodes[candidate]["index"]), width))
			if distance < best[candidate]:
				best[candidate] = distance
				parents[candidate] = next
	var tree_distances := (await _tree_path_distances(nodes.size(), edges, nodes, width, budget))
	if budget != null and budget.cancelled:
		return []
	var alternatives: Array = []
	for left in range(nodes.size()):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return []
		for right in range(left + 1, nodes.size()):
			var direct := sqrt(float(_squared_distance(int(nodes[left]["index"]), int(nodes[right]["index"]), width)))
			if direct < 24.0 and float(tree_distances[left][right]) > direct * 1.8:
				alternatives.append([left, right])
	_shuffle_values(alternatives, random)
	var extra_limit := ceili(float(nodes.size()) * 0.34)
	for index in range(mini(extra_limit, alternatives.size())):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return []
		edges.append(alternatives[index])
	return edges


static func _tree_path_distances(node_count: int, edges: Array, nodes: Array[Dictionary], width: int, budget: RefCounted = null) -> Array:
	var adjacency: Array = []
	for _index in range(node_count):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return []
		adjacency.append([])
	for edge in edges:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return []
		var left: int = edge[0]
		var right: int = edge[1]
		var distance := sqrt(float(_squared_distance(int(nodes[left]["index"]), int(nodes[right]["index"]), width)))
		adjacency[left].append({"node": right, "distance": distance})
		adjacency[right].append({"node": left, "distance": distance})
	var matrix: Array = []
	for source in range(node_count):
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return []
		var distances := PackedFloat64Array()
		distances.resize(node_count)
		distances.fill(INF)
		distances[source] = 0.0
		var stack: Array[int] = [source]
		var visited := PackedByteArray()
		visited.resize(node_count)
		visited.fill(0)
		visited[source] = 1
		while not stack.is_empty():
			if budget != null and budget.should_yield():
				await budget.next_frame()
				if budget.cancelled:
					return []
			var current: int = stack.pop_back()
			for edge in adjacency[current]:
				var next: int = edge["node"]
				if visited[next]:
					continue
				visited[next] = 1
				distances[next] = distances[current] + float(edge["distance"])
				stack.append(next)
		matrix.append(distances)
	return matrix


static func _shuffle_values(values: Array, random: Dictionary) -> void:
	for index in range(values.size() - 1, 0, -1):
		var other := floori(next_random(random) * (index + 1))
		var value = values[index]
		values[index] = values[other]
		values[other] = value


static func _carve_weighted_corridor(
	start: int,
	goal: int,
	width: int,
	height: int,
	floor_cells: PackedByteArray,
	forbidden: PackedByteArray,
	costs: PackedFloat32Array,
	distance: PackedFloat64Array,
	previous: PackedInt32Array,
	stamp: PackedInt32Array,
	stamp_id: int,
	heap_indices: Array[int],
	heap_priorities: Array[float],
	budget: RefCounted = null
) -> void:
	heap_indices.clear()
	heap_priorities.clear()
	stamp[start] = stamp_id
	distance[start] = 0.0
	previous[start] = -1
	_heap_push(heap_indices, heap_priorities, start, 0.0)
	var goal_x := goal % width
	@warning_ignore("integer_division")
	var goal_y := goal / width
	var w_limit := width - 1
	var h_limit := height - 1
	while not heap_indices.is_empty():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		var current: int = heap_indices[0]
		var current_priority: float = heap_priorities[0]
		_heap_pop_discard(heap_indices, heap_priorities)
		# The heap key is A* priority; compare the stored path cost separately.
		var current_cost := distance[current]
		var cx := current % width
		@warning_ignore("integer_division")
		var cy := current / width
		if current_priority > current_cost + float(absi(cx - goal_x) + absi(cy - goal_y)):
			continue
		if current == goal:
			break
		# Cardinal directions in exact CARDINAL_DIRECTIONS order: (1,0), (-1,0), (0,1), (0,-1).
		if cx + 1 < w_limit and cx + 1 > 0 and cy > 0 and cy < h_limit:
			var nx := cx + 1
			var next := current + 1
			if not forbidden[next]:
				var next_cost := current_cost + costs[next]
				if stamp[next] != stamp_id or next_cost < distance[next]:
					stamp[next] = stamp_id
					distance[next] = next_cost
					previous[next] = current
					_heap_push(heap_indices, heap_priorities, next, next_cost + float(absi(nx - goal_x) + absi(cy - goal_y)))
		if cx - 1 > 0 and cx - 1 < w_limit and cy > 0 and cy < h_limit:
			var nx := cx - 1
			var next := current - 1
			if not forbidden[next]:
				var next_cost := current_cost + costs[next]
				if stamp[next] != stamp_id or next_cost < distance[next]:
					stamp[next] = stamp_id
					distance[next] = next_cost
					previous[next] = current
					_heap_push(heap_indices, heap_priorities, next, next_cost + float(absi(nx - goal_x) + absi(cy - goal_y)))
		if cy + 1 < h_limit and cy + 1 > 0 and cx > 0 and cx < w_limit:
			var ny := cy + 1
			var next := current + width
			if not forbidden[next]:
				var next_cost := current_cost + costs[next]
				if stamp[next] != stamp_id or next_cost < distance[next]:
					stamp[next] = stamp_id
					distance[next] = next_cost
					previous[next] = current
					_heap_push(heap_indices, heap_priorities, next, next_cost + float(absi(cx - goal_x) + absi(ny - goal_y)))
		if cy - 1 > 0 and cy - 1 < h_limit and cx > 0 and cx < w_limit:
			var ny := cy - 1
			var next := current - width
			if not forbidden[next]:
				var next_cost := current_cost + costs[next]
				if stamp[next] != stamp_id or next_cost < distance[next]:
					stamp[next] = stamp_id
					distance[next] = next_cost
					previous[next] = current
					_heap_push(heap_indices, heap_priorities, next, next_cost + float(absi(cx - goal_x) + absi(ny - goal_y)))
	if stamp[goal] != stamp_id:
		return
	var cursor := goal
	while cursor >= 0:
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return
		floor_cells[cursor] = 1
		if cursor == start:
			break
		cursor = previous[cursor]


static func _heap_push(indices: Array[int], priorities: Array[float], cell: int, priority: float) -> void:
	var cursor := indices.size()
	indices.append(cell)
	priorities.append(priority)
	while cursor > 0:
		var parent := (cursor - 1) >> 1
		var p_prio := priorities[parent]
		if p_prio < priority or (p_prio == priority and indices[parent] <= cell):
			break
		indices[cursor] = indices[parent]
		priorities[cursor] = p_prio
		cursor = parent
	indices[cursor] = cell
	priorities[cursor] = priority


static func _heap_pop_discard(indices: Array[int], priorities: Array[float]) -> void:
	var last_index: int = indices.pop_back()
	var last_priority: float = priorities.pop_back()
	var count := indices.size()
	if count == 0:
		return
	var cursor := 0
	var child := 1
	while child < count:
		if child + 1 < count and (priorities[child + 1] < priorities[child] \
			or (priorities[child + 1] == priorities[child] and indices[child + 1] < indices[child])):
			child += 1
		var c_prio := priorities[child]
		if c_prio > last_priority or (c_prio == last_priority and indices[child] >= last_index):
			break
		indices[cursor] = indices[child]
		priorities[cursor] = c_prio
		cursor = child
		child = (cursor << 1) + 1
	indices[cursor] = last_index
	priorities[cursor] = last_priority


static func _grid_noise(x: int, y: int, seed_value: int) -> float:
	var value := _imul(x, 374761393) ^ _imul(y, 668265263) ^ _imul(seed_value, 1442695041)
	value = _imul(value ^ _urshift(value, 13), 1274126177)
	return float(_u32(value ^ _urshift(value, 16))) / UINT32_SCALE


static func _spatial_noise(x: int, y: int, scale: float, seed_value: int) -> float:
	var xx := float(x) / scale
	var yy := float(y) / scale
	var ix := floori(xx)
	var iy := floori(yy)
	var sx := xx - ix
	var sy := yy - iy
	var tx := sx * sx * (3.0 - 2.0 * sx)
	var ty := sy * sy * (3.0 - 2.0 * sy)
	var a := _grid_noise(ix, iy, seed_value) * (1.0 - tx) + _grid_noise(ix + 1, iy, seed_value) * tx
	var b := _grid_noise(ix, iy + 1, seed_value) * (1.0 - tx) + _grid_noise(ix + 1, iy + 1, seed_value) * tx
	return a * (1.0 - ty) + b * ty


static func open_diagonal_wall_corners(open_cells: PackedByteArray, blocked: PackedByteArray,
		width: int, height: int, budget: RefCounted = null) -> PackedInt32Array:
	var opened := PackedInt32Array()
	var revisit := true
	while revisit:
		revisit = false
		for y in range(height - 1):
			if budget != null and budget.should_yield():
				await budget.next_frame()
				if budget.cancelled:
					return opened
			for x in range(width - 1):
				var top_left := y * width + x
				if open_cells[top_left] != open_cells[top_left + width + 1] \
						or open_cells[top_left + 1] != open_cells[top_left + width] \
						or open_cells[top_left] == open_cells[top_left + 1]:
					continue
				var left_is_open := open_cells[top_left] != 0
				# Opening the lower corner leaves an open edge in the preceding square.
				var wall := top_left + width + (0 if left_is_open else 1)
				if blocked[wall]:
					wall = top_left + (1 if left_is_open else 0)
					if blocked[wall]:
						continue
					# The upper corner can affect a row we already scanned.
					revisit = true
				open_cells[wall] = 1
				opened.append(wall)
	return opened


static func _flood_floor(floor_cells: PackedByteArray, width: int, height: int, start: int, budget: RefCounted = null) -> Dictionary:
	var visited := PackedByteArray()
	visited.resize(floor_cells.size())
	visited.fill(0)
	if not floor_cells[start]:
		return {"cells": visited, "count": 0}
	var queue: Array[int] = [start]
	visited[start] = 1
	var cursor := 0
	while cursor < queue.size():
		if budget != null and budget.should_yield():
			await budget.next_frame()
			if budget.cancelled:
				return {}
		var index := queue[cursor]
		cursor += 1
		var x := index % width
		var y := floori(float(index) / width)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var xx := x + dx
				var yy := y + dy
				if (dx == 0 and dy == 0) or xx < 0 or xx >= width or yy < 0 or yy >= height:
					continue
				var next := yy * width + xx
				if not floor_cells[next] or visited[next]:
					continue
				visited[next] = 1
				queue.append(next)
	return {"cells": visited, "count": queue.size()}


static func _touches_floor(x: int, y: int, width: int, height: int, floor_cells: PackedByteArray) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var xx := x + dx
			var yy := y + dy
			if xx >= 0 and xx < width and yy >= 0 and yy < height and floor_cells[yy * width + xx]:
				return true
	return false


static func _inside_layout(x: int, y: int, width: int, height: int) -> bool:
	return x > 0 and x < width - 1 and y > 0 and y < height - 1
