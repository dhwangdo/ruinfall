extends RefCounted
class_name PortMapTravel

const MapRules = preload("res://scripts/map_rules.gd")
const GoldThread = preload("res://scripts/gold_thread.gd")
const RunEconomy = preload("res://scripts/run_economy.gd")
const VISION_RADIUS := MapRules.PLAYER_VISION_RADIUS
const ALERT_RESET_DISTANCE := 5
const INVALID_POSITION := Vector2i(-1, -1)
const DIRECTIONS := [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0),
	Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]


# Snapshot once per trip. A wayfinder can reveal a deck's location before
# its contents are visible, and a revealed floor need not reveal its enemy.
static func discovery_targets(run: Dictionary) -> Dictionary:
	var map: Dictionary = run["map"]
	var seen: Dictionary = map.get("seen", {})
	var targets := {}
	for key in ["floor_cards", "floor_consumable_drops", "floor_deck_drops"]:
		for drop in run.get(key, []):
			var cell := Vector2i(drop.x, drop.y)
			if key == "floor_deck_drops":
				if not MapRules.has_direct_sight_history(map, cell):
					targets[cell] = true
			elif not seen.has(cell):
				targets[cell] = true
	var rooms: Dictionary = map.get("room_types", {})
	for cell in rooms:
		if not seen.has(cell) and rooms[cell] not in ["empty", "rock", "chasm", "void"]:
			targets[cell] = true
	for cell in map.get("gates", {}):
		if not seen.has(cell) and MapRules.is_closed_gate_tile(map, cell):
			targets[cell] = true
	var enemies: Array = map.get("enemy_positions", [])
	var memory: Dictionary = map.get("enemy_memory", {})
	var defeated_set := {}
	for dp in run.get("defeated_enemies", []):
		defeated_set[dp] = true
	for index in enemies.size():
		var cell: Vector2i = enemies[index]
		if not defeated_set.has(cell) and not memory.has(str(index)) and not MapRules.has_direct_sight_history(map, cell):
			targets[cell] = true
	return targets


static func discovered(map: Dictionary, targets: Dictionary) -> bool:
	for cell in map.get("visible_now", {}):
		if targets.has(cell):
			return true
	return false


static func find_enemy_avoiding_route(
	map_data: Dictionary,
	start: Vector2i,
	target: Vector2i,
	defeated_enemies: Array,
	avoid_all_enemies: bool = false
) -> Array[Vector2i]:
	var seen: Dictionary = map_data.get("seen", {})
	if start == target:
		var start_only: Array[Vector2i] = [start]
		return start_only
	var approach := MapRules.is_bump_tile(map_data, target)
	if not seen.has(target) or (not approach and not MapRules.is_walkable(map_data, target)):
		return []
	var source_room := GoldThread.room_at(map_data, start)
	var target_room := GoldThread.room_at(map_data, target)
	if not source_room.is_empty():
		if not target_room.is_empty() and target_room.center == source_room.center:
			return GoldThread.straight_route(source_room, target)
		if start != source_room.spool:
			return []
	if not target_room.is_empty() and target != target_room.spool:
		return []

	var map_walkable: Dictionary = map_data.get("walkable", {})
	var room_types: Dictionary = map_data.get("room_types", {})
	var walkable: Dictionary = {}
	for seen_position in seen.keys():
		if map_walkable.has(seen_position) and room_types.get(seen_position) not in ["mercury", GoldThread.TERRAIN] \
				and not MapRules.is_bump_tile(map_data, seen_position):
			walkable[seen_position] = true
	walkable[start] = true
	if not target_room.is_empty():
		walkable[target] = true
	if approach:
		# Include the final direction in turn scoring but never execute that step.
		walkable[target] = true

	var defeated_set := {}
	for dp in defeated_enemies:
		defeated_set[dp] = true
	var enemy_cells: Dictionary = {}
	var enemies: Array = map_data.get("enemy_positions", []) if avoid_all_enemies \
		else _known_travel_enemy_positions(map_data, defeated_enemies, defeated_set)
	for enemy_position in enemies:
		if walkable.has(enemy_position) and not defeated_set.has(enemy_position):
			enemy_cells[enemy_position] = true
	var gates: Dictionary = map_data.get("gates", {})
	for raw_gate_pos in gates.keys():
		if raw_gate_pos is Vector2i and MapRules.is_closed_gate_tile(map_data, raw_gate_pos):
			enemy_cells[raw_gate_pos] = true

	var first_node := {
		"position": start,
		"exposure": 0,
		"steps": 0,
		"turns": 0,
		"direction": -1,
		"previous": INVALID_POSITION,
		"has_previous": false,
		"order": 0,
	}
	var best: Dictionary = {}
	best[start] = first_node
	var heap: Array[Dictionary] = [first_node]
	var order := 1
	while not heap.is_empty():
		var current := _route_heap_pop(heap)
		var current_position: Vector2i = current["position"]
		var current_best: Dictionary = best.get(current_position, {})
		if current_best.is_empty() or int(current_best["order"]) != int(current["order"]):
			continue
		if current_position == target:
			var route := _rebuild_route(best, target)
			if approach:
				route.pop_back()
			return route
		var cur_exposure: int = int(current["exposure"])
		var cur_steps: int = int(current["steps"])
		var cur_turns: int = int(current["turns"])
		var cur_dir: int = int(current["direction"])
		for direction_index in range(DIRECTIONS.size()):
			var route_neighbor: Vector2i = current_position + DIRECTIONS[direction_index]
			if not walkable.has(route_neighbor):
				continue
			var is_enemy_cell := enemy_cells.has(route_neighbor)
			if route_neighbor != target and (is_enemy_cell or room_types.get(route_neighbor) == "gatewayBoss"):
				continue
			var next_node := {
				"position": route_neighbor,
				"exposure": cur_exposure + (1 if is_enemy_cell else 0),
				"steps": cur_steps + 1,
				"turns": cur_turns + (1 if cur_dir >= 0 and cur_dir != direction_index else 0),
				"direction": direction_index,
				"previous": current_position,
				"has_previous": true,
				"order": order,
			}
			order += 1
			var previous: Dictionary = best.get(route_neighbor, {})
			if not previous.is_empty() and not _route_node_less(next_node, previous):
				continue
			best[route_neighbor] = next_node
			_route_heap_push(heap, next_node)
	return []


static func find_gate_approach_route(map_data: Dictionary, start: Vector2i, gate_pos: Vector2i,
	defeated_enemies: Array) -> Array[Vector2i]:
	if not MapRules.is_closed_gate_tile(map_data, gate_pos):
		return []
	var route := find_enemy_avoiding_route(map_data, start, gate_pos, defeated_enemies, true)
	if route.size() > 1:
		route.pop_back()
	return route


static func _known_travel_enemy_positions(map_data: Dictionary, defeated_enemies: Array, defeated_set: Dictionary = {}) -> Array[Vector2i]:
	var known: Array[Vector2i] = []
	var known_set := {}
	if defeated_set.is_empty() and not defeated_enemies.is_empty():
		for dp in defeated_enemies:
			defeated_set[dp] = true
	var visible_now: Dictionary = map_data.get("visible_now", {})
	var positions: Array = map_data.get("enemy_positions", [])
	var enemy_states := MapRules.ensure_enemy_states(map_data, defeated_enemies)
	var visible_enemy_ids: Dictionary = {}
	for enemy_index in range(positions.size()):
		var visible_position: Vector2i = positions[enemy_index]
		if bool(enemy_states[enemy_index].get("defeated", false)) or not visible_now.has(visible_position):
			continue
		visible_enemy_ids[str(enemy_index)] = true
		if not known_set.has(visible_position):
			known_set[visible_position] = true
			known.append(visible_position)
	var memory: Dictionary = map_data.get("enemy_memory", {})
	for enemy_id in memory.keys():
		if visible_enemy_ids.has(str(enemy_id)):
			continue
		var memory_enemy_index := int(enemy_id)
		if memory_enemy_index >= 0 and memory_enemy_index < enemy_states.size() \
			and bool(enemy_states[memory_enemy_index].get("defeated", false)):
			continue
		var memory_position: Vector2i = memory[enemy_id]
		if defeated_set.has(memory_position) or known_set.has(memory_position):
			continue
		known_set[memory_position] = true
		known.append(memory_position)
	return known


static func _route_node_less(left: Dictionary, right: Dictionary) -> bool:
	var le: int = int(left["exposure"])
	var re: int = int(right["exposure"])
	if le != re:
		return le < re
	var ls: int = int(left["steps"])
	var rs: int = int(right["steps"])
	if ls != rs:
		return ls < rs
	var lt: int = int(left["turns"])
	var rt: int = int(right["turns"])
	if lt != rt:
		return lt < rt
	return int(left["order"]) < int(right["order"])


static func _route_heap_push(heap: Array[Dictionary], node: Dictionary) -> void:
	heap.append(node)
	var index := heap.size() - 1
	while index > 0:
		var parent := (index - 1) >> 1
		if not _route_node_less(node, heap[parent]):
			break
		heap[index] = heap[parent]
		index = parent
	heap[index] = node


static func _route_heap_pop(heap: Array[Dictionary]) -> Dictionary:
	var first: Dictionary = heap[0]
	var last: Dictionary = heap.pop_back()
	var count := heap.size()
	if count == 0:
		return first
	var index := 0
	var child := 1
	while child < count:
		if child + 1 < count and _route_node_less(heap[child + 1], heap[child]):
			child += 1
		if not _route_node_less(heap[child], last):
			break
		heap[index] = heap[child]
		index = child
		child = (index << 1) + 1
	heap[index] = last
	return first


static func _rebuild_route(best: Dictionary, target: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var cursor := target
	while true:
		path.append(cursor)
		var node: Dictionary = best[cursor]
		if not bool(node["has_previous"]):
			break
		cursor = node["previous"]
	path.reverse()
	return path


static func create_auto_explore_progress() -> Dictionary:
	return {
		"threat_history": {},
		"surveyed_rooms": {},
		"avoided_rooms": {},
		"target": INVALID_POSITION,
		"route": [],
		"stop_reason": "",
	}


static func find_safe_path(map_data: Dictionary, start: Vector2i, defeated_enemies: Array, progress: Dictionary) -> Array[Vector2i]:
	var seen: Dictionary = map_data.get("seen", {})
	var avoided := _update_avoided_rooms(map_data, progress, defeated_enemies)
	progress["stop_reason"] = ""
	if not progress.has("surveyed_rooms"):
		progress["surveyed_rooms"] = {}
	if not progress.has("target"):
		progress["target"] = INVALID_POSITION
	if not progress.has("route"):
		progress["route"] = []
	if not seen.has(start) or not MapRules.is_walkable(map_data, start) or not GoldThread.room_at(map_data, start).is_empty():
		progress["route"] = []
		progress["target"] = INVALID_POSITION
		progress["stop_reason"] = "unsafe"
		return []
	if avoided.has(start):
		progress["route"] = []
		progress["target"] = INVALID_POSITION
		progress["stop_reason"] = "unsafe"
		return []

	var surveyed: Dictionary = progress["surveyed_rooms"]
	surveyed[start] = true
	progress["surveyed_rooms"] = surveyed
	var target: Vector2i = progress["target"]
	if target == start:
		progress["target"] = INVALID_POSITION
		progress["route"] = []
		target = INVALID_POSITION
	if target != INVALID_POSITION:
		var gold_piles := RunEconomy.gold_piles(map_data)
		if not gold_piles.has(target) and _count_unseen_boundary(map_data.get("walkable", {}), seen, target) == 0:
			progress["target"] = INVALID_POSITION
			progress["route"] = []
			target = INVALID_POSITION
		else:
			var old_route: Array = progress.get("route", [])
			var route_index := old_route.find(start)
			if route_index >= 0:
				var remaining: Array[Vector2i] = []
				for index in range(route_index, old_route.size()):
					remaining.append(old_route[index])
				var route_is_safe: bool = remaining.size() > 1 and remaining.back() == target
				for index in range(1, remaining.size()):
					if not _is_known_safe_tile(map_data, remaining[index], avoided):
						route_is_safe = false
						break
				if route_is_safe:
					progress["route"] = remaining
					return _route_steps(remaining)
			progress["target"] = INVALID_POSITION
			progress["route"] = []

	var map_walkable: Dictionary = map_data.get("walkable", {})
	var room_types: Dictionary = map_data.get("room_types", {})
	var parents: Dictionary = {start: INVALID_POSITION}
	var distances: Dictionary = {start: 0}
	var queue: Array[Vector2i] = [start]
	var best_goal := INVALID_POSITION
	var best_distance := 1 << 30
	var best_gain := -1
	var best_is_gold := false
	var gold_piles := RunEconomy.gold_piles(map_data)
	var queue_index := 0
	while queue_index < queue.size():
		var position: Vector2i = queue[queue_index]
		queue_index += 1
		var distance := int(distances[position])
		if distance > best_distance:
			break
		if distance > 0:
			var has_gold := int(gold_piles.get(position, 0)) > 0
			var gain := 0
			if not surveyed.has(position) and (has_gold or not best_is_gold):
				gain = _count_unseen_boundary(map_walkable, seen, position)
			if has_gold or gain > 0:
				var is_better := best_goal == INVALID_POSITION or (has_gold and not best_is_gold) \
					or (has_gold == best_is_gold and gain > best_gain)
				if is_better:
					best_goal = position
					best_distance = distance
					best_gain = gain
					best_is_gold = has_gold
				continue
		for direction in DIRECTIONS:
			var neighbor: Vector2i = position + direction
			if parents.has(neighbor) or not seen.has(neighbor) or not map_walkable.has(neighbor) \
					or avoided.has(neighbor) or room_types.get(neighbor) in ["mercury", "gatewayBoss", GoldThread.TERRAIN] or MapRules.is_bump_tile(map_data, neighbor):
				continue
			parents[neighbor] = position
			distances[neighbor] = distance + 1
			queue.append(neighbor)

	if best_goal == INVALID_POSITION:
		progress["target"] = INVALID_POSITION
		progress["route"] = []
		progress["stop_reason"] = "blocked" if not avoided.is_empty() \
			and _has_blocked_frontier(map_data, start, parents) else "complete"
		return []

	var path: Array[Vector2i] = [best_goal]
	var cursor: Vector2i = best_goal
	while cursor != start:
		if not parents.has(cursor):
			progress["target"] = INVALID_POSITION
			progress["route"] = []
			progress["stop_reason"] = "blocked"
			return []
		cursor = parents[cursor]
		path.append(cursor)
	path.reverse()
	progress["target"] = best_goal
	progress["route"] = path
	return _route_steps(path)


static func is_safe_known_tile(map_data: Dictionary, position: Vector2i, start: Vector2i, defeated_enemies: Array, progress: Dictionary) -> bool:
	var avoided := _update_avoided_rooms(map_data, progress, defeated_enemies)
	if avoided.has(start):
		return false
	return _is_known_safe_tile(map_data, position, avoided)


static func _route_steps(path: Array[Vector2i]) -> Array[Vector2i]:
	var steps: Array[Vector2i] = []
	for index in range(1, path.size()):
		steps.append(path[index])
	return steps


static func _update_avoided_rooms(map_data: Dictionary, progress: Dictionary, defeated_enemies: Array) -> Dictionary:
	var memory: Dictionary = map_data.get("enemy_memory", {})
	var memory_states: Dictionary = map_data.get("enemy_memory_states", {})
	var active_ids: Dictionary = {}
	var defeated_lookup: Dictionary = {}
	for defeated_pos in defeated_enemies:
		defeated_lookup[defeated_pos] = true
	var history: Dictionary = progress.get("threat_history", {})
	if not progress.has("threat_history"):
		progress["threat_history"] = history
	for enemy_id_value in memory.keys():
		var enemy_id := str(enemy_id_value)
		var position: Vector2i = memory[enemy_id_value]
		if defeated_lookup.has(position):
			continue
		active_ids[enemy_id] = true
		var state: Dictionary = memory_states.get(enemy_id, {})
		# Old saves do not contain awareness snapshots, so treat those sightings cautiously.
		var awareness := str(state.get("awareness", "alerted"))
		var boss := bool(state.get("is_boss", false))
		var permanent_sleep := bool(state.get("permanent_sleep", false))
		var snapshot_key := "%s:%d:%d:%s:%s" % [enemy_id, position.x, position.y, awareness, str(boss or permanent_sleep)]
		if not history.has(snapshot_key):
			history[snapshot_key] = {
				"id": enemy_id,
				"position": position,
				"awareness": awareness,
				"is_boss": boss,
				"permanent_sleep": permanent_sleep,
			}
	for snapshot_key in history.keys():
		if not active_ids.has(str(history[snapshot_key].get("id", ""))):
			history.erase(snapshot_key)

	var blocked := _blocked_rooms_from_history(map_data, history)
	# Rebuild from the currently remembered threats. Keeping cells from a defeated
	# enemy in this set would make later O-routes avoid safe areas forever.
	progress["avoided_rooms"] = blocked
	return blocked


static func _blocked_rooms_from_history(map_data: Dictionary, history: Dictionary) -> Dictionary:
	var blocked: Dictionary = {}
	for snapshot in history.values():
		var position: Vector2i = snapshot["position"]
		blocked[position] = true
	var gates: Dictionary = map_data.get("gates", {})
	for raw_gate_pos in gates.keys():
		if raw_gate_pos is Vector2i and MapRules.is_closed_gate_tile(map_data, raw_gate_pos):
			blocked[raw_gate_pos] = true
	return blocked


static func _is_known_safe_tile(map_data: Dictionary, position: Vector2i, avoided: Dictionary) -> bool:
	if map_data.get("room_types", {}).get(position) in ["gatewayBoss", GoldThread.TERRAIN]:
		return false
	return map_data.get("seen", {}).has(position) and MapRules.is_walkable(map_data, position) \
		and not avoided.has(position) and map_data.get("room_types", {}).get(position) != "mercury"


static func _count_unseen_boundary(map_walkable: Dictionary, seen: Dictionary, center: Vector2i) -> int:
	var visited: Dictionary = {center: true}
	var unseen_count := 0
	var queue: Array[Vector2i] = [center]
	var queue_index := 0
	var min_x := maxi(0, center.x - VISION_RADIUS)
	var max_x := mini(MapRules.WIDTH - 1, center.x + VISION_RADIUS)
	var min_y := maxi(0, center.y - VISION_RADIUS)
	var max_y := mini(MapRules.HEIGHT - 1, center.y + VISION_RADIUS)
	while queue_index < queue.size():
		var position: Vector2i = queue[queue_index]
		queue_index += 1
		for direction in DIRECTIONS:
			var next: Vector2i = position + direction
			if next.x < min_x or next.x > max_x or next.y < min_y or next.y > max_y or visited.has(next):
				continue
			visited[next] = true
			if not seen.has(next):
				unseen_count += 1
			elif map_walkable.has(next):
				queue.append(next)
	return unseen_count


static func _has_blocked_frontier(map_data: Dictionary, start: Vector2i, safe_reachable: Dictionary) -> bool:
	var seen: Dictionary = map_data.get("seen", {})
	var map_walkable: Dictionary = map_data.get("walkable", {})
	var gold_piles := RunEconomy.gold_piles(map_data)
	var visited: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	var queue_index := 0
	while queue_index < queue.size():
		var position: Vector2i = queue[queue_index]
		queue_index += 1
		if not safe_reachable.has(position) and (int(gold_piles.get(position, 0)) > 0 \
			or _count_unseen_boundary(map_walkable, seen, position) > 0):
			return true
		for direction in DIRECTIONS:
			var next: Vector2i = position + direction
			if visited.has(next) or not seen.has(next) or not MapRules.is_walkable(map_data, next):
				continue
			visited[next] = true
			queue.append(next)
	return false
