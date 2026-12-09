extends RefCounted

const MapRules = preload("res://scripts/map_rules.gd")
const CardCatalog = preload("res://scripts/card_catalog.gd")
const WINS_PER_OPEN := MapRules.REGION_EXIT_WINS_PER_OPEN


static func lit_grooves(map_data: Dictionary, region: int) -> int:
	return int(map_data.get("region_exit_progress", {}).get(region, 0))


static func can_enter(map_data: Dictionary, position: Vector2i) -> bool:
	return MapRules.is_region_exit_portal(map_data, position) \
		and lit_grooves(map_data, MapRules.region_index_at(position)) == WINS_PER_OPEN


static func on_battle_started(map_data: Dictionary, position: Vector2i) -> void:
	var region := MapRules.region_index_at(position)
	if lit_grooves(map_data, region) == WINS_PER_OPEN:
		map_data["region_exit_progress"][region] = 0


static func on_victory(run_state: Dictionary, position: Vector2i) -> void:
	var map_data: Dictionary = run_state["map"]
	var region := MapRules.region_index_at(position)
	if not map_data.get("region_exit_rooms", {}).has(region):
		return
	var progress: Dictionary = map_data["region_exit_progress"]
	var wins := int(run_state["region_battle_wins"])
	var remainder := wins % WINS_PER_OPEN
	if remainder == 0:
		progress[region] = WINS_PER_OPEN
		_add_reward(run_state, map_data, "floor_cards", region, wins)
	elif not MapRules.has_live_region_enemy(map_data, region, run_state["defeated_enemies"]):
		# Clearing the last encounter must leave a way out, even between milestones.
		progress[region] = WINS_PER_OPEN
	else:
		progress[region] = remainder


static func _add_reward(run_state: Dictionary, map_data: Dictionary, cards_key: String, region: int, wins: int) -> void:
	var room: Rect2i = map_data["region_exit_rooms"][region]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(map_data.get("seed", 0)) ^ (region * 2654435761) ^ (wins * 104729) ^ 0x4b0e42
	var draw := CardCatalog.materialize_field_card_spawns([{
		"pos": MapRules.region_exit_reward_tile(room), "region": region, "rarity": "rare",
		"sticker_chance": 1.0 if wins >= 9 else 0.0,
	}], int(run_state.get("next_card_id", 1)), rng)
	var drop: Dictionary = draw.drops[0]
	drop["region_exit_milestone"] = wins
	var cards: Array = run_state.get(cards_key, [])
	cards.push_front(drop)
	run_state[cards_key] = cards
	run_state["next_card_id"] = draw.next_card_id


static func normalize_loaded_run(run_state: Dictionary) -> void:
	var in_time_room := bool(run_state.get("in_time_room", false))
	var map_data: Dictionary = run_state.get("overworld_map" if in_time_room else "map", {})
	var cards_key := "overworld_floor_cards" if in_time_room else "floor_cards"
	var position_key := "time_room_return_position" if in_time_room else "position"
	var legacy_groups := {}
	var reward_tiles := {}
	var rooms: Dictionary = map_data.get("region_exit_rooms", {})
	var room_types: Dictionary = map_data.get("room_types", {})
	for region: int in rooms:
		var room: Rect2i = rooms[region]
		_replace_old_room_layout(run_state, map_data, position_key, region, room)
		var group := MapRules.region_exit_reward_group(region)
		reward_tiles[group] = MapRules.region_exit_reward_tile(room)
		var old_cycle := MapRules.region_exit_portal(room) + Vector2i(2, 0)
		if room_types.get(old_cycle) == "regionRewardCycle":
			room_types.erase(old_cycle)
		if not map_data.get("region_exit_progress", {}).has(region):
			MapRules.initialize_region_exit_progress(map_data, region)
			legacy_groups[group] = true
	if not legacy_groups.is_empty():
		map_data["floor_card_spawns"] = map_data.get("floor_card_spawns", []).filter(
			func(spawn): return not legacy_groups.has(spawn.get("choice_group")))
		run_state[cards_key] = run_state.get(cards_key, []).filter(
			func(drop): return not legacy_groups.has(drop.get("choice_group")))
	_normalize_saved_rewards(run_state.get(cards_key, []), reward_tiles)
	map_data.erase("region_exit_reward_pages")
	var position: Vector2i = run_state.get(position_key, MapRules.START)
	var region := MapRules.region_index_at(position)
	if not rooms.has(region) or MapRules.is_gateway_tile(map_data, position):
		return
	var progress: Dictionary = map_data["region_exit_progress"]
	if not MapRules.has_live_region_enemy(map_data, region, run_state.get("defeated_enemies", [])):
		progress[region] = WINS_PER_OPEN
	var group := MapRules.region_exit_reward_group(region)
	if not legacy_groups.has(group):
		return
	var wins := int(run_state.get("region_battle_wins", 0))
	var battle_started := not in_time_room and run_state.has("battle_retreat_position")
	if progress[region] == WINS_PER_OPEN or (wins > 0 and wins % WINS_PER_OPEN == 0 and not battle_started):
		progress[region] = WINS_PER_OPEN
	else:
		progress[region] = wins % WINS_PER_OPEN
	if map_data.get("consumed_choice_altars", {}).has(group):
		return
	for milestone in range(WINS_PER_OPEN, wins + 1, WINS_PER_OPEN):
		_add_reward(run_state, map_data, cards_key, region, milestone)


static func _replace_old_room_layout(run_state: Dictionary, map_data: Dictionary, position_key: String,
		region: int, room: Rect2i) -> void:
	var center := MapRules.region_exit_portal(room)
	var old_portal := center + Vector2i.DOWN
	var room_types: Dictionary = map_data["room_types"]
	if room_types.get(old_portal) != "portal":
		return
	room_types.erase(old_portal)
	room_types[center] = "portal"
	var portals: Array = map_data.get("portal_positions", [])
	var portal_index := portals.find(old_portal)
	if portal_index >= 0:
		portals[portal_index] = center
	else:
		portals.append(center)
	map_data["portal_positions"] = portals
	room_types.erase(old_portal + Vector2i(2, 0)) # Old reward-page control.
	var item_moves := {center: old_portal}
	if region <= 3:
		var entrance := MapRules.region_exit_room_entrance(room)
		var bypass := entrance + Vector2i.RIGHT
		map_data["walkable"].erase(bypass)
		item_moves[bypass] = entrance
		if run_state.get(position_key) == bypass:
			run_state[position_key] = entrance
		if position_key == "position" and run_state.get("battle_retreat_position") == bypass:
			run_state["battle_retreat_position"] = entrance
	var floor_prefix := "overworld_" if position_key == "time_room_return_position" else ""
	for key in ["floor_cards", "floor_deck_drops", "floor_consumable_drops"]:
		for drop in run_state.get(floor_prefix + key, []):
			var tile := Vector2i(int(drop.get("x", -1)), int(drop.get("y", -1)))
			if item_moves.has(tile) and not drop.has("region_exit_milestone"):
				var destination: Vector2i = item_moves[tile]
				drop["x"] = destination.x
				drop["y"] = destination.y
	var altars: Dictionary = map_data.get("choice_altar_tiles", {})
	var group := MapRules.region_exit_reward_group(region)
	for tile in altars.keys():
		if room.has_point(tile) and altars[tile].get("group_id") == group:
			altars.erase(tile)


static func _normalize_saved_rewards(cards: Array, reward_tiles: Dictionary) -> void:
	for drop in cards:
		var group := str(drop.get("choice_group", ""))
		if not drop.has("region_exit_milestone") or not reward_tiles.has(group):
			continue
		drop.erase("choice_group")
		drop.erase("altar_tier")
		# Only cards hidden by the old pagination need new coordinates.
		if int(drop.get("x", -1)) < 0 or int(drop.get("y", -1)) < 0:
			var tile: Vector2i = reward_tiles[group]
			drop["x"] = tile.x
			drop["y"] = tile.y
