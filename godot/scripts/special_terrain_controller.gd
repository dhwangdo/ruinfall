class_name PortSpecialTerrainController
extends RefCounted

const CardCatalog = preload("res://scripts/card_catalog.gd")
const MapRules = preload("res://scripts/map_rules.gd")
const RunEconomy = preload("res://scripts/run_economy.gd")
const NonmodalRules = preload("res://scripts/nonmodal_terrain_rules.gd")
const TIME_ROOM_ENTRY_PRICE := 500
const SPECIAL_TERRAIN_KINDS := NonmodalRules.NONMODAL_KINDS + [
	"leapOfFaith", "timeRoomGate", "choiceRoomEntrance", "wayfinder"]


static func time_room_entry_price(run_state: Dictionary) -> int:
	return TIME_ROOM_ENTRY_PRICE if RunEconomy.GOLD_ENABLED and not bool(run_state.get("time_room_generated", false)) else 0


func enter_time_room(host: Node, gate_position: Vector2i) -> bool:
	var run_state: Dictionary = host.run_state
	var price := time_room_entry_price(run_state)
	var gold := int(run_state.get("gold", 0))
	if bool(run_state.get("in_time_room", false)) or (price > 0 and gold < price):
		return false
	var overworld_map: Dictionary = run_state["map"]
	var entry_region := maxi(1, MapRules.region_index_at(gate_position))
	run_state["overworld_map"] = overworld_map
	run_state["overworld_floor_cards"] = run_state.get("floor_cards", [])
	run_state["overworld_floor_deck_drops"] = run_state.get("floor_deck_drops", [])
	run_state["overworld_floor_consumable_drops"] = run_state.get("floor_consumable_drops", [])
	run_state["time_room_return_position"] = run_state["position"]
	run_state["time_room_entry_region"] = entry_region
	var map_seed := int(run_state.get("map_seed", overworld_map.get("seed", 0)))
	var time_map: Dictionary = {}
	if run_state.get("time_room_map", null) is Dictionary and not (run_state["time_room_map"] as Dictionary).is_empty():
		time_map = run_state["time_room_map"]
	else:
		time_map = MapRules.create_time_room_map(map_seed)
	var arrival_tile := MapRules.ensure_time_room(time_map, entry_region)
	run_state["in_time_room"] = true
	run_state["time_room_map"] = time_map
	run_state["map"] = time_map
	run_state["floor_cards"] = run_state.get("time_room_floor_cards", [])
	run_state["floor_deck_drops"] = run_state.get("time_room_floor_deck_drops", [])
	run_state["floor_consumable_drops"] = run_state.get("time_room_floor_consumable_drops", [])
	if not bool(run_state.get("time_room_generated", false)):
		run_state["time_room_generated"] = true
		if price > 0:
			run_state["gold"] = gold - price
		run_state["time_room_first_region"] = entry_region
		var future_region := entry_region + 2
		var rng := RandomNumberGenerator.new()
		rng.seed = (map_seed ^ 0x47f89c31 ^ (entry_region * 9973)) & 0x7fffffffffffffff
		var next_id := int(run_state.get("next_card_id", 1))
		var generated := CardCatalog.create_region_deck(future_region, next_id, rng)
		run_state["next_card_id"] = int(generated.get("next_card_id", next_id))
		var future_deck: Dictionary = generated.get("deck", {}).duplicate(true)
		future_deck["id"] = "time-room-future-deck"
		future_deck["is_future_gift"] = true
		var editions: Array = future_deck.get("editions", []).duplicate()
		if not editions.has("giftFromFuture"):
			editions.append("giftFromFuture")
		future_deck["editions"] = editions
		var deck_name := _ensure_unique_future_deck_name(run_state, str(future_deck.get("name", "미래 덱")))
		future_deck["name"] = deck_name
		var deck_tile := MapRules.time_room_tile_at(future_region - 1)
		var floor_drops: Array = run_state.get("floor_deck_drops", [])
		floor_drops.append({"x": deck_tile.x, "y": deck_tile.y, "deck": future_deck})
		run_state["floor_deck_drops"] = floor_drops
		run_state["time_room_floor_deck_drops"] = floor_drops
	host.safe_area_unlock_pending_animation = false
	run_state["position"] = arrival_tile
	return true


func leave_time_room(host: Node) -> void:
	var run_state: Dictionary = host.run_state
	run_state["time_room_map"] = run_state["map"]
	run_state["time_room_floor_cards"] = run_state.get("floor_cards", [])
	run_state["time_room_floor_deck_drops"] = run_state.get("floor_deck_drops", [])
	run_state["time_room_floor_consumable_drops"] = run_state.get("floor_consumable_drops", [])
	run_state["in_time_room"] = false
	if run_state.get("overworld_map", null) is Dictionary and not (run_state["overworld_map"] as Dictionary).is_empty():
		run_state["map"] = run_state["overworld_map"]
		run_state["floor_cards"] = run_state.get("overworld_floor_cards", [])
		run_state["floor_deck_drops"] = run_state.get("overworld_floor_deck_drops", [])
	run_state["floor_consumable_drops"] = run_state.get("overworld_floor_consumable_drops", [])
	var return_pos: Vector2i = run_state.get("time_room_return_position", MapRules.START)
	host.safe_area_unlock_pending_animation = false
	run_state["position"] = return_pos
	if host.has_method("_materialize_pending_floor_decks"):
		host.call("_materialize_pending_floor_decks")
	if host.has_method("_materialize_pending_floor_cards"):
		host.call("_materialize_pending_floor_cards")


func _ensure_unique_future_deck_name(run_state: Dictionary, base_name: String) -> String:
	var existing: Dictionary = {}
	for d in run_state.get("owned_decks", []):
		if d is Dictionary:
			existing[str(d.get("name", "")).strip_edges()] = true
	for drop_key in ["floor_deck_drops", "overworld_floor_deck_drops", "time_room_floor_deck_drops"]:
		for drop in run_state.get(drop_key, []):
			if drop is Dictionary and drop.get("deck", null) is Dictionary:
				existing[str(drop["deck"].get("name", "")).strip_edges()] = true
	for map_key in ["map", "overworld_map"]:
		var pregen: Variant = run_state.get(map_key, {}).get("pregenerated_floor_decks", {})
		if pregen is Dictionary:
			for d in (pregen as Dictionary).values():
				if d is Dictionary:
					existing[str(d.get("name", "")).strip_edges()] = true
	var trimmed := base_name.strip_edges()
	if trimmed.is_empty():
		trimmed = "시공의 유산"
	if not existing.has(trimmed):
		return trimmed
	return "%s · 미래" % trimmed


func use_wayfinder(host: Node, position: Vector2i) -> Array[Vector2i]:
	if host.has_method("_materialize_pending_floor_decks"):
		host.call("_materialize_pending_floor_decks")
	var run_state: Dictionary = host.run_state
	var map_data: Dictionary = run_state["map"]
	var seen: Dictionary = map_data.get("seen", {})
	var region_index := MapRules.region_index_at(position)
	var revealed_exits: Array[Vector2i] = []
	for exit_room in MapRules.exit_rooms_in_region(map_data, region_index):
		var revealed_exit_room := false
		var entrance := MapRules.region_exit_room_entrance(exit_room)
		var reveal_bounds := exit_room.grow(1)
		for y in range(reveal_bounds.position.y, reveal_bounds.end.y):
			for x in range(reveal_bounds.position.x, reveal_bounds.end.x):
				var cell := Vector2i(x, y)
				if MapRules.is_in_map_bounds(cell) \
						and (exit_room.has_point(cell) or cell == entrance or MapRules.room_type_at(map_data, cell) == "rock"):
					revealed_exit_room = revealed_exit_room or not seen.has(cell)
					seen[cell] = true
		if revealed_exit_room:
			revealed_exits.append(exit_room.get_center())
	var deck_set: Dictionary = {}
	var deck_candidates: Array[Vector2i] = []
	for drop in run_state.get("floor_deck_drops", []):
		var pos := Vector2i(int(drop.get("x", -1)), int(drop.get("y", -1)))
		if MapRules.region_index_at(pos) == region_index and not seen.has(pos) and not deck_set.has(pos):
			deck_set[pos] = true
			deck_candidates.append(pos)
	for raw_pos in map_data.get("floor_deck_spawn_positions", []):
		if raw_pos is Vector2i:
			var pos: Vector2i = raw_pos
			if MapRules.region_index_at(pos) == region_index and not seen.has(pos) and not deck_set.has(pos):
				deck_set[pos] = true
				deck_candidates.append(pos)
	var portal_candidates: Array[Vector2i] = []
	var demolition_candidates: Array[Vector2i] = []
	var special_candidates: Array[Vector2i] = []
	var room_types: Dictionary = map_data.get("room_types", {})
	for raw_pos in room_types.keys():
		if not (raw_pos is Vector2i):
			continue
		var pos: Vector2i = raw_pos
		if pos == position or MapRules.region_index_at(pos) != region_index or seen.has(pos):
			continue
		var rt := MapRules.room_type_at(map_data, pos)
		if rt == "portal":
			portal_candidates.append(pos)
		elif rt == "demolitionSite":
			demolition_candidates.append(pos)
		elif SPECIAL_TERRAIN_KINDS.has(rt):
			special_candidates.append(pos)
	var rng := RandomNumberGenerator.new()
	var map_seed := int(run_state.get("map_seed", map_data.get("seed", 0)))
	rng.seed = (map_seed ^ (position.x * 73856093) ^ (position.y * 19349663) ^ 0x51ed270b) & 0x7fffffffffffffff
	var targets := _pick_weighted_by_inverse_distance(deck_candidates, position, 6, rng)
	targets.append_array(_pick_weighted_by_inverse_distance(portal_candidates, position, 1, rng))
	targets.append_array(_pick_weighted_by_inverse_distance(demolition_candidates, position, 1, rng))
	targets.append_array(_pick_weighted_by_inverse_distance(special_candidates, position, 2, rng))
	for target_pos in targets:
		for y in range(target_pos.y - 2, target_pos.y + 3):
			for x in range(target_pos.x - 2, target_pos.x + 3):
				var cell := Vector2i(x, y)
				if MapRules.is_in_map_bounds(cell) and room_types.get(cell, "") != "boss":
					seen[cell] = true
	map_data["seen"] = seen
	map_data["room_types"][position] = "empty"
	targets.append_array(revealed_exits)
	return targets


## Consumed on use. Successful leaps count toward the current region's gate proof.
func use_leap_of_faith(host: Node, origin: Vector2i, xom3_active: bool = false) -> Vector2i:
	var run_state: Dictionary = host.run_state
	var map_data: Dictionary = run_state.get("map", {})
	var region_index := MapRules.region_index_at(origin)
	var dest := pick_leap_of_faith_destination(run_state, run_state["position"], null, xom3_active)
	map_data["room_types"][origin] = "empty"
	if dest.x >= 0:
		run_state["position"] = dest
		var uses_by_region: Dictionary = run_state.get("leap_of_faith_uses_by_region", {})
		uses_by_region[region_index] = int(uses_by_region.get(region_index, 0)) + 1
		run_state["leap_of_faith_uses_by_region"] = uses_by_region
	return dest


static func pick_leap_of_faith_destination(run_state: Dictionary, origin: Vector2i,
	rng_override: RandomNumberGenerator = null, xom3_active: bool = false) -> Vector2i:
	var map_data: Dictionary = run_state.get("map", {})
	var walkable: Dictionary = map_data.get("walkable", {})
	var seen: Dictionary = map_data.get("seen", {})
	var gold_piles := RunEconomy.gold_piles(map_data)
	var choice_altars: Dictionary = map_data.get("choice_altar_tiles", {})
	var service_slots: Dictionary = map_data.get("service_slot_tiles", {})
	var region_index := MapRules.region_index_at(origin)
	var start_y := region_index * MapRules.REGION_STRIDE
	var end_y := start_y + MapRules.REGION_HEIGHT - 1
	var exit_room: Rect2i = map_data.get("region_exit_rooms", {}).get(region_index, Rect2i())

	var live_enemies: Dictionary = {}
	var defeated_set: Dictionary = {}
	for raw_dp in run_state.get("defeated_enemies", []):
		if raw_dp is Vector2i:
			defeated_set[raw_dp] = true
	for raw_ep in map_data.get("enemy_positions", []):
		if raw_ep is Vector2i and not defeated_set.has(raw_ep):
			live_enemies[raw_ep] = true
	var exit_entrance := MapRules.region_exit_room_entrance(exit_room) if exit_room.has_area() else Vector2i(-1, -1)
	var boss_blocks_exit := live_enemies.has(exit_entrance)
	var blocked_items: Dictionary = {}
	for drop_key in ["floor_cards", "floor_deck_drops", "floor_consumable_drops"]:
		for raw_d in run_state.get(drop_key, []):
			if raw_d is Dictionary:
				var d: Dictionary = raw_d
				blocked_items[Vector2i(int(d.get("x", -9999)), int(d.get("y", -9999)))] = true

	# Find the terrain the leap can cross. Enemies divide it into walking components below.
	var visited: Dictionary = {origin: true}
	var queue: Array[Vector2i] = [origin]
	var head := 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for direction in MapRules.MOVE_EIGHT_DIRECTIONS:
			var nxt := cur + direction
			if visited.has(nxt) or nxt.y < start_y or nxt.y > end_y or not walkable.has(nxt) or MapRules.is_bump_tile(map_data, nxt):
				continue
			if boss_blocks_exit and nxt == exit_entrance:
				continue
			if MapRules.is_closed_gate_tile(map_data, nxt) or MapRules.is_safe_area_tile(map_data, nxt):
				continue
			if MapRules.room_type_at(map_data, nxt) in ["safeArea", "safeEntry"]:
				continue
			visited[nxt] = true
			queue.append(nxt)

	var component_by_tile: Dictionary = {}
	if not live_enemies.is_empty():
		component_by_tile = MapRules.walkable_components(visited, live_enemies)["by_tile"]
	var origin_component := int(component_by_tile.get(origin, -1))
	var other_landings: Dictionary = {}
	var unseen_candidates: Array[Vector2i] = []
	var seen_candidates: Array[Vector2i] = []
	for raw_p in visited.keys():
		var p: Vector2i = raw_p
		if p == origin:
			continue
		if MapRules.room_type_at(map_data, p) != "empty":
			continue
		if live_enemies.has(p) or blocked_items.has(p) or gold_piles.has(p) or choice_altars.has(p) or service_slots.has(p):
			continue
		var component := int(component_by_tile.get(p, origin_component))
		if component != origin_component:
			if not other_landings.has(component):
				other_landings[component] = []
			other_landings[component].append(p)
		elif not seen.has(p):
			unseen_candidates.append(p)
		else:
			seen_candidates.append(p)

	var pool: Array[Vector2i] = unseen_candidates if not unseen_candidates.is_empty() else seen_candidates
	if other_landings.is_empty() and pool.is_empty():
		return Vector2i(-1, -1)

	var rng := rng_override
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	if not other_landings.is_empty():
		var components := other_landings.keys()
		if xom3_active:
			components = _best_leap_components(run_state, region_index, component_by_tile, components)
		var landings: Array = other_landings[components[rng.randi_range(0, components.size() - 1)]]
		return landings[rng.randi_range(0, landings.size() - 1)]

	# Quadratic distance weighting so farther destinations are strongly favored.
	var weights: Array[float] = []
	weights.resize(pool.size())
	var total_w := 0.0
	for i in range(pool.size()):
		var dist := maxf(1.0, Vector2(pool[i] - origin).length())
		var w := dist * dist
		weights[i] = w
		total_w += w
	var roll := rng.randf() * total_w
	var acc := 0.0
	for i in range(pool.size()):
		acc += weights[i]
		if roll <= acc:
			return pool[i]
	return pool[pool.size() - 1]


static func _best_leap_components(run_state: Dictionary, region: int, component_by_tile: Dictionary,
	components: Array) -> Array:
	var map_data: Dictionary = run_state["map"]
	var scores: Dictionary = {}
	for component in components:
		scores[component] = Vector3i.ZERO
	for drop in run_state.get("floor_deck_drops", []):
		if not (drop is Dictionary) or bool(drop.get("player_dropped", false)):
			continue
		var position := Vector2i(int(drop.get("x", -1)), int(drop.get("y", -1)))
		var component := int(component_by_tile.get(position, -1))
		if scores.has(component):
			scores[component] += Vector3i(1, 0, 0)
	var room_types: Dictionary = map_data.get("room_types", {})
	var consumed_rooms: Dictionary = map_data.get("consumed_choice_altars", {})
	for position in room_types:
		var component := int(component_by_tile.get(position, -1))
		if MapRules.is_bump_tile(map_data, position):
			for direction in MapRules.MOVE_EIGHT_DIRECTIONS:
				if component_by_tile.has(position + direction):
					component = component_by_tile[position + direction]
					break
		if not scores.has(component):
			continue
		var kind: String = room_types[position]
		if kind == "choiceRoomEntrance" and bool(consumed_rooms.get(MapRules.choice_room_group_id(region), false)):
			continue
		if SPECIAL_TERRAIN_KINDS.has(kind) or kind == "heal":
			scores[component] += Vector3i(0, 1, 0)
	var gold_piles := RunEconomy.gold_piles(map_data)
	for position in gold_piles:
		var component := int(component_by_tile.get(position, -1))
		if scores.has(component) and int(gold_piles[position]) > 0:
			scores[component] += Vector3i(0, 0, 1)
	var best: Array = []
	var best_score := Vector3i(-1, -1, -1)
	for component in components:
		var score: Vector3i = scores[component]
		if score > best_score:
			best_score = score
			best.clear()
		if score == best_score:
			best.append(component)
	return best


static func _pick_weighted_by_inverse_distance(candidates: Array[Vector2i], origin: Vector2i,
	quota: int, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var pool: Array[Vector2i] = candidates.duplicate()
	var picked: Array[Vector2i] = []
	var count := mini(quota, pool.size())
	for _step in range(count):
		var total_weight := 0.0
		var weights: Array[float] = []
		weights.resize(pool.size())
		for i in range(pool.size()):
			var dist := Vector2(pool[i] - origin).length()
			var w := 1.0 / maxf(dist, 0.001)
			weights[i] = w
			total_weight += w
		var roll := rng.randf() * total_weight
		var chosen_idx := pool.size() - 1
		var acc := 0.0
		for i in range(pool.size()):
			acc += weights[i]
			if roll <= acc:
				chosen_idx = i
				break
		picked.append(pool[chosen_idx])
		pool.remove_at(chosen_idx)
	return picked
