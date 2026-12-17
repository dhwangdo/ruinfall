extends RefCounted
class_name PortRunSave

const MapRules = preload("res://scripts/map_rules.gd")
const MapGateRules = preload("res://scripts/map_gate_rules.gd")
const PlayerTileArt = preload("res://scripts/player_tile_art.gd")
const CardCatalog = preload("res://scripts/card_catalog.gd")
const CardStickers = preload("res://scripts/stickers.gd")
const RegionExit = preload("res://scripts/region_exit_rules.gd")
const PLAYER_MAX_HP := 70
const RETIRED_BOSS_ENCOUNTERS := [14, 15, 16, 91]


static func read_saved_run(save_path: String) -> Dictionary:
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return {"ok": false, "reason": "unreadable"}
	var saved_state = file.get_var(false)
	var saved_map: Dictionary = {}
	if typeof(saved_state) == TYPE_DICTIONARY and typeof(saved_state.get("map", null)) == TYPE_DICTIONARY:
		saved_map = saved_state["map"]
	if typeof(saved_state) != TYPE_DICTIONARY or not saved_state.has("position") or not saved_state.has("deck") \
			or int(saved_map.get("version", -1)) != MapRules.MAP_VERSION:
		return {"ok": false, "reason": "version_mismatch"}
	return {"ok": true, "state": saved_state}


static func normalize_loaded_run(run_state: Dictionary, random_player_name: Callable) -> void:
	run_state.erase("rare_card_drop_chance") # Retired ordinary battle drop setting.
	_restore_legacy_time_room_encounters(run_state)
	for map_key in ["map", "overworld_map", "time_room_map"]:
		var map_data = run_state.get(map_key)
		if map_data is Dictionary:
			if MapRules.is_time_room_map(map_data) and map_data.get("room_types", {}).has(Vector2i.ZERO):
				var region := int(run_state.get("time_room_entry_region", 1))
				var arrival := MapRules.ensure_time_room(map_data, region)
				var portal := MapRules.time_room_tile_at(region - 1)
				if map_key == "map" and run_state["position"] in [Vector2i.ZERO, portal]:
					run_state["position"] = arrival
				var prefix := "time_room_" if map_key == "time_room_map" else ""
				for key in ["floor_cards", "floor_deck_drops", "floor_consumable_drops"]:
					for drop in run_state.get(prefix + key, []):
						if Vector2i(drop.x, drop.y) in [Vector2i.ZERO, portal]:
							drop.y = arrival.y
			MapGateRules.normalize_closed_gate_costs(map_data)
			_remove_retired_bosses(run_state, map_data, map_key == "map")
			if not CardStickers.ENABLED:
				_clear_sticker_terrain(map_data)
	var maximum := PLAYER_MAX_HP + maxi(0, int(run_state.get("well_bonus_hp", 0)))
	run_state["max_hp"] = maximum
	run_state["player_hp"] = clampi(int(run_state.get("player_hp", maximum)), 0, maximum)
	if not run_state.has("player_name") or str(run_state.get("player_name", "")).strip_edges().is_empty():
		run_state["player_name"] = str(random_player_name.call())
	if not run_state.has("player_avatar") or str(run_state.get("player_avatar", "")).strip_edges().is_empty():
		run_state["player_avatar"] = PlayerTileArt.random_avatar_id()
	else:
		run_state["player_avatar"] = PlayerTileArt.normalize_avatar_id(str(run_state.get("player_avatar", "")))
	var defaults := {
		"map_turn": 0,
		"sticker_service_uses": {},
		"region_battle_wins": 0,
		"leap_of_faith_uses_by_region": {},
		"gate_next_battle_debuffs": 0,
		"gate_next_battle_enemy_strength": 0,
		"gate_vision_penalty": 0,
		"inventory_cards": [],
		"inventory_consumables": [],
		"next_consumable_id": 1,
		"floor_cards": [],
		"floor_deck_drops": [],
		"floor_consumable_drops": [],
	}
	for key in defaults:
		if not run_state.has(key):
			run_state[key] = defaults[key]
	# Clear charges granted by region entry in older saves.
	run_state["gods_lament_charges"] = 0
	if not run_state.has("owned_decks") or typeof(run_state["owned_decks"]) != TYPE_ARRAY:
		run_state["active_deck_id"] = "starter"
		run_state["owned_decks"] = [{"id": "starter", "name": "시작 덱", "capacity": 20,
			"rare_slot_capacity": 0, "cards": run_state["deck"].duplicate(true), "editions": []}]
	elif run_state["owned_decks"].is_empty():
		# An intentionally empty collection is valid after dropping the last deck.
		run_state["active_deck_id"] = ""
		run_state["deck"] = []
	else:
		var saved_active_id := str(run_state.get("active_deck_id", ""))
		var has_saved_active_deck := false
		for deck in run_state["owned_decks"]:
			if str(deck.get("id", "")) == saved_active_id:
				has_saved_active_deck = true
				break
		if not has_saved_active_deck:
			var fallback_deck: Dictionary = run_state["owned_decks"][0]
			run_state["active_deck_id"] = str(fallback_deck.get("id", ""))
			run_state["deck"] = fallback_deck.get("cards", []).duplicate(true)
	for deck in run_state.get("owned_decks", []):
		if str(deck.get("id", "")) in ["starter", "starter_b"]:
			deck["rare_slot_capacity"] = 0
	deduplicate_deck_ids(run_state)
	_remove_retired_cards(run_state)
	_update_saved_cards(run_state)
	var highest_id := highest_saved_card_id(run_state)
	run_state["next_card_id"] = maxi(int(run_state.get("next_card_id", 1)), highest_id + 1)
	RegionExit.normalize_loaded_run(run_state)
	_keep_legacy_access(run_state, "map", "")
	_keep_legacy_access(run_state, "overworld_map", "overworld_")
	_keep_legacy_access(run_state, "time_room_map", "time_room_")
	MapRules.ensure_enemy_states(run_state["map"], run_state.get("defeated_enemies", []))
	var vision_radius := maxi(1, MapRules.PLAYER_VISION_RADIUS - int(run_state.get("gate_vision_penalty", 0)))
	MapRules.reveal_visible(run_state["map"], run_state["position"], vision_radius)


# Older maps allowed facilities in corridors and items on top of them. Retain
# floor interaction at just those sites instead of moving saved items or rooms.
static func _keep_legacy_access(state: Dictionary, map_key: String, prefix: String) -> void:
	var data = state.get(map_key)
	if not data is Dictionary or data.has("legacy_floor_terrain"):
		return
	var exceptions := {}
	data["legacy_floor_terrain"] = exceptions
	var occupied := {}
	var standing = state.get("time_room_return_position" if prefix == "overworld_" else "position")
	if standing is Vector2i:
		occupied[standing] = true
	for key in ["floor_cards", "floor_deck_drops", "floor_consumable_drops"]:
		for drop in state.get(prefix + key, []):
			occupied[Vector2i(int(drop.get("x", -1)), int(drop.get("y", -1)))] = true
	var cells: Dictionary = data.get("walkable", {}).duplicate()
	var enemies: Array = data.get("enemy_positions", []).duplicate()
	enemies.append_array(data.get("gates", {}).keys())
	var approaches := {}
	for enemy in enemies:
		cells.erase(enemy)
		for step in MapRules.MOVE_EIGHT_DIRECTIONS:
			approaches[enemy + step] = true
	cells.erase(MapRules.APPEARANCE_MIRROR)
	for tile: Vector2i in data.get("room_types", {}):
		if not cells.has(tile) or not MapRules.is_bump_tile(data, tile):
			continue
		if occupied.has(tile) or approaches.has(tile) or not MapRules.can_block_floor(cells, tile):
			exceptions[tile] = true
		else:
			cells.erase(tile)


static func _clear_sticker_terrain(map_data: Dictionary) -> void:
	# Leave the floor and any items the player put on the service slots intact.
	var rooms: Dictionary = map_data.get("room_types", {})
	var slots: Dictionary = map_data.get("service_slot_tiles", {})
	for tile in slots.keys():
		if slots[tile].get("kind") in CardStickers.TERRAIN_KINDS:
			slots.erase(tile)
	for tile in rooms.keys():
		if rooms[tile] in CardStickers.TERRAIN_KINDS:
			rooms.erase(tile)


static func _remove_retired_bosses(run_state: Dictionary, map_data: Dictionary, active_map: bool) -> void:
	var positions: Array = map_data.get("enemy_positions", [])
	var encounters: Dictionary = map_data.get("enemy_encounters", {})
	var room_types: Dictionary = map_data.get("room_types", {})
	var retired := {}
	for position: Vector2i in positions:
		if encounters.get(position) in RETIRED_BOSS_ENCOUNTERS or room_types.get(position) == "boss":
			retired[position] = true
	if retired.is_empty():
		return
	var states := MapRules.ensure_enemy_states(map_data, run_state.get("defeated_enemies", []))
	var memory: Dictionary = map_data.get("enemy_memory", {})
	var memory_states: Dictionary = map_data.get("enemy_memory_states", {})
	var remaining_positions: Array[Vector2i] = []
	var remaining_states := []
	var remaining_memory := {}
	var remaining_memory_states := {}
	for index in range(positions.size()):
		var position: Vector2i = positions[index]
		if retired.has(position):
			encounters.erase(position)
			room_types.erase(position)
			continue
		var old_id := str(index)
		var new_id := str(remaining_positions.size())
		if memory.has(old_id):
			remaining_memory[new_id] = memory[old_id]
		if memory_states.has(old_id):
			remaining_memory_states[new_id] = memory_states[old_id]
		remaining_positions.append(position)
		remaining_states.append(states[index])
	map_data["enemy_positions"] = remaining_positions
	map_data["enemy_states"] = remaining_states
	map_data["enemy_memory"] = remaining_memory
	map_data["enemy_memory_states"] = remaining_memory_states
	if active_map and retired.has(run_state.get("encounter_position")):
		run_state.erase("encounter_position")
		run_state.erase("battle_retreat_position")


static func _restore_legacy_time_room_encounters(run_state: Dictionary) -> void:
	var upgraded: Dictionary = run_state.get("time_paradox_upgraded_enemies", {})
	for key in ["time_paradox_track_index", "time_paradox_rolled_enemies", "time_paradox_upgraded_enemies", "time_room_deck_name"]:
		run_state.erase(key)
	if upgraded.is_empty():
		return
	var map_key := "overworld_map" if bool(run_state.get("in_time_room", false)) else "map"
	var map_data: Dictionary = run_state.get(map_key, {})
	var seed_value := int(run_state.get("map_seed", map_data.get("seed", 0)))
	var positions: Array = map_data.get("enemy_positions", [])
	var encounters: Dictionary = map_data.get("enemy_encounters", {})
	var states: Array = map_data.get("enemy_states", [])
	var memory: Dictionary = map_data.get("enemy_memory_states", {})
	var defeated: Array = run_state.get("defeated_enemies", [])
	for index in range(positions.size()):
		var position: Vector2i = positions[index]
		if not upgraded.has("%d,%d" % [position.x, position.y]) or defeated.has(position):
			continue
		if index < states.size() and bool(states[index].get("defeated", false)):
			continue
		var encounter := MapRules.seeded_region_encounter(position, seed_value)
		encounters[position] = encounter
		if index < states.size():
			states[index]["encounter_index"] = encounter
		var mem_key := str(index)
		if memory.has(mem_key):
			memory[mem_key]["encounter_index"] = encounter
		elif memory.has(index):
			memory[index]["encounter_index"] = encounter


static func deduplicate_deck_ids(run_state: Dictionary) -> void:
	var seen_ids: Dictionary = {}
	for deck in _saved_decks(run_state, true):
		_assign_unique_deck_id(deck, seen_ids)


static func _saved_decks(run_state: Dictionary, include_pregenerated: bool) -> Array[Dictionary]:
	var decks: Array[Dictionary] = []
	for deck in run_state.get("owned_decks", []):
		if typeof(deck) == TYPE_DICTIONARY:
			decks.append(deck)
	for drop_key in ["floor_deck_drops", "overworld_floor_deck_drops", "time_room_floor_deck_drops"]:
		for drop in run_state.get(drop_key, []):
			if typeof(drop) == TYPE_DICTIONARY and typeof(drop.get("deck", null)) == TYPE_DICTIONARY:
				decks.append(drop["deck"])
	if not include_pregenerated:
		return decks
	for map_key in ["map", "overworld_map"]:
		var saved_map: Variant = run_state.get(map_key, null)
		if typeof(saved_map) == TYPE_DICTIONARY:
			var pregen: Variant = saved_map.get("pregenerated_floor_decks", null)
			if typeof(pregen) == TYPE_DICTIONARY:
				for deck in (pregen as Dictionary).values():
					if typeof(deck) == TYPE_DICTIONARY:
						decks.append(deck)
	return decks


static func _assign_unique_deck_id(deck: Dictionary, seen_ids: Dictionary) -> void:
	var base_id := str(deck.get("id", "")).strip_edges()
	if base_id.is_empty():
		base_id = "deck"
	if not seen_ids.has(base_id):
		deck["id"] = base_id
		seen_ids[base_id] = true
		return
	var suffix := 2
	var candidate := "%s-dup%d" % [base_id, suffix]
	while seen_ids.has(candidate):
		suffix += 1
		candidate = "%s-dup%d" % [base_id, suffix]
	deck["id"] = candidate
	seen_ids[candidate] = true


static func _saved_card_arrays(saved: Dictionary, include_pregenerated: bool) -> Array:
	var card_arrays: Array = [saved.get("deck", []), saved.get("inventory_cards", [])]
	for deck in _saved_decks(saved, include_pregenerated):
		card_arrays.append(deck.get("cards", []))
	for card_key in ["floor_cards", "overworld_floor_cards", "time_room_floor_cards"]:
		for drop in saved.get(card_key, []):
			if typeof(drop) == TYPE_DICTIONARY:
				card_arrays.append([drop.get("card", {})])
	return card_arrays


const RETIRED_BASIC_NAMES := ["개척 베기", "길 트는 베기", "돌진", "맞받아치기", "반격", "선제 베기",
	"자와 컴퍼스", "잽", "기회 창출", "별의 장막"]


static func _remove_retired_cards(saved: Dictionary) -> void:
	var keep_card := func(card: Variant) -> bool:
		if not card is Dictionary:
			return true
		if card.get("effect") in ["iron_rampage", "sulfur_quill", "aries", "dice_serendipity"]:
			return false
		return not (str(card.get("rarity", "")) == "basic" and RETIRED_BASIC_NAMES.has(str(card.get("name", ""))))
	for key in ["deck", "inventory_cards"]:
		saved[key] = saved.get(key, []).filter(keep_card)
	for deck in _saved_decks(saved, true):
		deck["cards"] = deck.get("cards", []).filter(keep_card)
		if deck.has("editions"):
			deck.editions = deck.editions.filter(func(id):
				return id not in ["metallurgy", "sunkenLegend", "giant"] and not str(id).begins_with("legend"))
	for key in ["floor_cards", "overworld_floor_cards", "time_room_floor_cards"]:
		if saved.has(key):
			saved[key] = saved[key].filter(func(drop): return not drop is Dictionary or keep_card.call(drop.get("card")))


static func _update_saved_cards(saved: Dictionary) -> void:
	var descriptions := {}
	var rebalanced_basics := {}
	var rebalanced_special_defenses := {}
	for blueprint in CardCatalog.BASIC_CARDS:
		rebalanced_basics[blueprint["name"]] = blueprint
	for pool in [CardCatalog.BASIC_CARDS, CardCatalog.SPECIAL_CARDS,
			CardCatalog.RARE_CARDS, CardCatalog.LEGENDARY_CARDS,
			[CardCatalog.GOD_HEART], CardCatalog.DEBUG_EVENT_CARDS]:
		for blueprint in pool:
			var key := _saved_description_key(blueprint)
			descriptions[key] = blueprint["description"]
			if blueprint["name"] in ["무리한 방어", "과감한 회피", "철의 노래", "재주넘기", "얼음 방패",
					"약점 보완", "황동 주사위", "안전책", "위압"]:
				rebalanced_special_defenses[key] = blueprint
	for blueprint in CardCatalog.PERMANENT_CARDS + [CardCatalog.GATE_KEY]:
		descriptions["permanent|%s" % blueprint["effect"]] = blueprint["description"] + "\n{permanent}영구 소멸."
	for cards in _saved_card_arrays(saved, true):
		if not cards is Array:
			continue
		for card in cards:
			if not card is Dictionary:
				continue
			# Old permanent blueprints kept this flag on their cards.
			if str(card.get("rarity", "")) == "permanent" and bool(card.get("comet", false)):
				card.erase("comet")
				var stickers := CardStickers.saved_sticker_ids(card)
				stickers.erase("comet")
				card.erase("sticker")
				if stickers.is_empty():
					card.erase("stickers")
				else:
					card["stickers"] = stickers
			if card.get("name") == "과감한 회피" and card.get("effect") == "defend":
				card["cost"] = 0
			if card.get("name") == "무리한 방어" and card.get("effect") == "defend":
				card["self_debuffs"] = {"vulnerable": 1}
			if card.get("rarity") == "basic":
				var name := str(card.get("name", ""))
				match name:
					"길 트기":
						name = "베기"
					"연속 베기":
						name = "기초 연격"
					"몸 사리기":
						name = "수비"
					"자세 정비":
						name = "회피"
				if rebalanced_basics.has(name):
					card.merge(rebalanced_basics[name], true)
			match card.get("effect"):
				"absolute_zero":
					# Older copies keep their original block and do not exhaust.
					if not card.get("exhaust", false):
						continue
				"diy":
					if not CardStickers.ENABLED:
						card["description"] = ""
				"solar_fragment":
					card.merge(CardCatalog.SOLAR_FRAGMENT, true)
				"star_flood", "meteor":
					if card.get("rarity") == "permanent":
						card.merge(CardCatalog.STAR_CHART, true)
				"death_sentence":
					card["cost"] = 0
				"gate_key":
					card["use_mode"] = CardCatalog.GATE_KEY.use_mode
				"blood_struggle":
					card["value"] = 12
				"quick_step":
					card.merge(CardCatalog.QUICK_STEP, true)
					card.erase("forge_cost")
					card.erase("upgraded_draw")
					card.erase("forged")
					card.erase("upgraded")
				"dash":
					card.merge(CardCatalog.DASH, true)
				"blank_contract":
					card["name"] = CardCatalog.BLANK_CHECK_NAME
					card["draw"] = CardCatalog.BLANK_CHECK["draw"]
				"recycling":
					card["rarity"] = "special"
				"sturdy_stance":
					card["cost"] = 1
				"obsidian_dagger":
					if int(card.get("value", 11)) == 11:
						card["value"] = 10
				"dice_echo":
					card["cost"] = 0
				"dice_wheel":
					card["value"] = 3
				"librarians_privilege":
					card["value"] = 2
				"law_research":
					card["rarity"] = "special"
					card["cost"] = 1
			var key := _saved_description_key(card)
			if rebalanced_special_defenses.has(key):
				var blueprint: Dictionary = rebalanced_special_defenses[key]
				card["value"] = blueprint["value"]
				if blueprint.has("bonus_block"):
					card["bonus_block"] = blueprint["bonus_block"]
			if card.get("effect") == "kaleidoscope" and card.has("facets"):
				CardCatalog.EventRules.set_facets(card, card.facets)
			elif descriptions.has(key):
				card["description"] = descriptions[key]


static func _saved_description_key(card: Dictionary) -> String:
	var effect := str(card.get("effect", ""))
	if card.get("rarity") == "permanent":
		return "permanent|%s" % effect
	return "%s|%s" % [effect, card.get("name", "")]


static func apply_egg_updates(run_state: Dictionary, battle: Dictionary) -> void:
	var updates: Dictionary = battle.get("egg_updates", {})
	if updates.is_empty():
		return
	for cards in [run_state.deck, run_state.get("inventory_cards", [])]:
		for index in cards.size():
			var card: Dictionary = cards[index]
			if card.get("effect") != "egg" or not updates.has(card.id):
				continue
			if updates[card.id] >= CardCatalog.EGG_HATCH_TURNS:
				cards[index] = CardCatalog.hatch_egg(card.id, battle.battle_seed)
			else:
				card.value = updates[card.id]


static func consume_permanent_cards(run_state: Dictionary, consumed: Dictionary, previous: Dictionary) -> void:
	var removed: Dictionary = {}
	for origin in consumed:
		if not previous.has(origin):
			removed[origin] = true
	if removed.is_empty() or run_state.is_empty():
		return
	var keep := func(card):
		# A Phoenix can revive the player before its egg is committed at victory.
		if card.get("effect") in ["phoenix", "egg"]:
			return not removed.has(int(card.get("id", -1)))
		return not removed.has(int(card.get("permanent_origin_id", -1)))
	run_state["deck"] = run_state.get("deck", []).filter(keep)
	run_state["inventory_cards"] = run_state.get("inventory_cards", []).filter(keep)
	for deck in _saved_decks(run_state, false):
		deck["cards"] = deck.get("cards", []).filter(keep)
	for key in ["floor_cards", "overworld_floor_cards", "time_room_floor_cards"]:
		if run_state.has(key):
			run_state[key] = run_state[key].filter(func(drop): return keep.call(drop.get("card", {})))


static func highest_saved_card_id(saved: Dictionary) -> int:
	var highest_id := 0
	for card_array in _saved_card_arrays(saved, false):
		if typeof(card_array) != TYPE_ARRAY:
			continue
		for card in card_array:
			if typeof(card) == TYPE_DICTIONARY:
				highest_id = maxi(highest_id, int(card.get("id", 0)))
	return highest_id


static func sync_active_deck(run_state: Dictionary) -> void:
	if run_state.is_empty() or not run_state.has("deck"):
		return
	var decks: Array = run_state.get("owned_decks", [])
	if decks.is_empty():
		run_state["owned_decks"] = []
		run_state["active_deck_id"] = ""
		run_state["deck"] = []
		return
	var active_id := str(run_state.get("active_deck_id", ""))
	if active_id.is_empty():
		var first_deck: Dictionary = decks[0]
		run_state["active_deck_id"] = str(first_deck.get("id", ""))
		run_state["deck"] = first_deck.get("cards", []).duplicate(true)
		return
	for index in range(decks.size()):
		if str(decks[index].get("id", "")) != active_id:
			continue
		var updated: Dictionary = decks[index].duplicate(true)
		updated["cards"] = run_state["deck"].duplicate(true)
		decks[index] = updated
		run_state["owned_decks"] = decks
		return
	var fallback_deck: Dictionary = decks[0]
	run_state["active_deck_id"] = str(fallback_deck.get("id", ""))
	run_state["deck"] = fallback_deck.get("cards", []).duplicate(true)


static func write_run_save(save_path: String, snapshot: Dictionary) -> bool:
	# Replace the previous checkpoint after the new file has been written and closed.
	var pending_path := save_path + ".tmp"
	var file := FileAccess.open(pending_path, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_var(snapshot, false)
	file.close()
	if not written or DirAccess.rename_absolute(pending_path, save_path) != OK:
		DirAccess.remove_absolute(pending_path)
		return false
	return true


static func clear_run_save(save_path: String) -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
