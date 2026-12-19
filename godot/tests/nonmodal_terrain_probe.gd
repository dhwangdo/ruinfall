extends SceneTree

const MapRules = preload("res://scripts/map_rules.gd")
const NonmodalRules = preload("res://scripts/nonmodal_terrain_rules.gd")
const Transmuter = preload("res://scripts/card_transmuter.gd")
const CardCatalog = preload("res://scripts/card_catalog.gd")
const TileAppearance = preload("res://scripts/map_tile_appearance.gd")
const RegionExit = preload("res://scripts/region_exit_rules.gd")


func _check_access(map: Dictionary, region: int) -> void:
	var blocked: Dictionary = map.gates.duplicate()
	for enemy in map.enemy_positions:
		blocked[enemy] = true
	var sides := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for tile: Vector2i in map.room_types:
		if MapRules.region_index_at(tile) != region or not MapRules.is_bump_tile(map, tile):
			continue
		var adjacent: Array[Vector2i] = []
		for i in 4:
			var a: Vector2i = tile + sides[i]
			var b: Vector2i = tile + sides[(i + 1) % 4]
			if not MapRules.is_walkable(map, a) or blocked.has(a):
				continue
			adjacent.append(a)
			if MapRules.is_walkable(map, b) and not blocked.has(b):
				assert(MapRules.is_walkable(map, a + b - tile), "Diagonal pinch at %s, seed %d" % [tile, map.seed])
		assert(not adjacent.is_empty(), "No cardinal approach at %s, seed %d" % [tile, map.seed])
		var reached := {adjacent[0]: true}
		var queue: Array[Vector2i] = [adjacent[0]]
		while not queue.is_empty() and not adjacent.all(func(p): return reached.has(p)):
			var current: Vector2i = queue.pop_back()
			for step: Vector2i in sides:
				var next := current + step
				if not reached.has(next) and not blocked.has(next) and MapRules.is_walkable(map, next):
					reached[next] = true
					queue.append(next)
		assert(adjacent.all(func(p): return reached.has(p)), "Split at %s, seed %d" % [tile, map.seed])


func _initialize() -> void:
	assert(TileAppearance.room_art_texture("demolitionSite").resource_path.ends_with("/makhleb_flame1.png"))
	# Seed 901 exercises the fallback for a lake that cannot fit in region 6.
	var counts := {"cardTransmuter": 0, "demolitionSite": 0}
	for raw_seed in [101, 2026, 7777, 918, 901]:
		var seed_val := int(raw_seed)
		var map_data := MapRules.create_empty_map(seed_val)
		for region in range(1, MapRules.REGION_COUNT):
			MapRules.generate_region(map_data, region, seed_val)
			var start_y := region * MapRules.REGION_STRIDE
			var end_y := start_y + MapRules.REGION_HEIGHT - 1
			var room_types: Dictionary = map_data["room_types"]
			var slots: Dictionary = map_data["service_slot_tiles"]
			var walkable: Dictionary = map_data["walkable"]
			assert(map_data["gold_piles"].is_empty(), "New regions must not generate gold")
			for slot in slots.values():
				assert(slot.kind not in ["tinkerer", "stickerAltar"])
			var demolition_sites := 0
			for raw_pos in room_types.keys():
				var pos: Vector2i = raw_pos
				if pos.y < start_y or pos.y > end_y:
					continue
				var rt := str(room_types[pos])
				assert(rt not in ["tinkerer", "stickerAltar"])
				if not NonmodalRules.is_nonmodal_kind(rt):
					continue
				counts[rt] = int(counts[rt]) + 1
				if rt == "demolitionSite":
					demolition_sites += 1
				assert(walkable.has(pos) and not MapRules.is_walkable(map_data, pos))
				var defs := NonmodalRules.slot_defs_for(rt)
				for sd in defs:
					var sp: Vector2i = pos + (sd["offset"] as Vector2i)
					assert(MapRules.is_walkable(map_data, sp), "Slot tile %s for %s must be walkable" % [str(sp), rt])
					assert(slots.has(sp), "Slot tile %s must be registered in service_slot_tiles" % str(sp))
					assert((slots[sp] as Dictionary).get("terrain_pos") == pos, "Slot back-reference mismatch")
					assert(NonmodalRules.terrain_for_tile(map_data, sp) == pos, "terrain_for_tile mismatch")
			assert(demolition_sites == 6, "Expected six demolition sites in region %d, got %d" % [region, demolition_sites])
			_check_access(map_data, region)

			var has_lake: bool = map_data.floor_card_spawns.any(func(spawn):
				return spawn.region == region and spawn.get("altar_tier") == "lake")
			var has_fork: bool = map_data.floor_card_spawns.any(func(spawn):
				return spawn.region == region and spawn.get("altar_tier") == "fork")
			var local_transmuters := 0
			for tile in room_types:
				if MapRules.region_index_at(tile) == region and room_types[tile] == "cardTransmuter":
					local_transmuters += 1
			assert(local_transmuters <= 1 and int(has_lake) + int(has_fork) + local_transmuters == 2)
			if seed_val == 901 and region == 6:
				assert(not has_lake and has_fork and local_transmuters == 1)
		assert(map_data.mirror_rooms.size() == 1)
		assert(map_data.room_types.values().count("timeRoomGate") == 1)
		assert(map_data.room_types.values().count("choiceRoomEntrance") == 1)
		assert(map_data.floor_card_spawns.filter(func(s): return s.rarity == "mixed").size() == 25)

	# 2. Functional unit tests for active terrains.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42

	var clean_card := {"id": 1, "name": "잽", "rarity": "basic", "type": "attack", "cost": 1, "value": 6, "description": "6 피해를 줍니다."}
	var run_state := {
		"map_seed": 12345, "gold": 0, "next_card_id": 100,
		"map": {"seed": 12345, "room_types": {}, "service_slot_tiles": {}},
		"floor_cards": [], "floor_deck_drops": [], "floor_consumable_drops": [],
	}
	for kind in ["tinkerer", "stickerAltar"]:
		assert(not NonmodalRules.is_nonmodal_kind(kind))

	# 2a. Card Transmuter: lights up white, provides transmuter_source, transforms in place.
	var tr_pos := Vector2i(20, 10)
	var tr_slot := Vector2i(20, 11)
	var transmuter_slot := {"terrain_pos": tr_pos, "kind": "cardTransmuter", "role": "input", "slot_index": 0}
	run_state.map.room_types[tr_pos] = "cardTransmuter"
	run_state.map.service_slot_tiles[tr_slot] = transmuter_slot
	assert(not NonmodalRules.execute_terrain(run_state, tr_pos, rng).ok)
	assert(run_state.map.room_types[tr_pos] == "cardTransmuter" and run_state.map.service_slot_tiles.has(tr_slot))
	for _trial in range(256):
		run_state.map.room_types[tr_pos] = "cardTransmuter"
		run_state.map.service_slot_tiles[tr_slot] = transmuter_slot
		run_state.floor_cards = [{"x": tr_slot.x, "y": tr_slot.y, "card": clean_card}]
		var evaluation := NonmodalRules.evaluate_terrain(run_state, tr_pos)
		assert(evaluation.ready and evaluation.price == 0 and not evaluation.transmuter_source.is_empty())
		var result := NonmodalRules.execute_terrain(run_state, tr_pos, rng)
		assert(result.ok and run_state.gold == 0 and run_state.floor_cards[0].card == result.after_card)
		assert(result.after_card.rarity == "special" and result.after_card.name != clean_card.name)
		assert(not NonmodalRules.evaluate_terrain(run_state, tr_pos).ready)
		run_state.floor_cards[0].erase("service_latched")
		assert(result.destruction.position == tr_slot and result.destruction.terrain_pos == tr_pos)
		assert(result.destruction.terrain_kind == "cardTransmuter")
		assert(run_state.map.room_types[tr_pos] == "empty")
		assert(not run_state.map.service_slot_tiles.has(tr_slot) and not NonmodalRules.evaluate_terrain(run_state, tr_pos).ready)
	for blueprint in CardCatalog.PERMANENT_CARDS:
		var permanent := CardCatalog._make_permanent_card(blueprint, 42 + int(blueprint.tier))
		permanent["stickers"] = ["kite"]
		run_state["floor_cards"] = [{"x": tr_slot.x, "y": tr_slot.y, "card": permanent}]
		run_state.map.room_types[tr_pos] = "cardTransmuter"
		run_state.map.service_slot_tiles[tr_slot] = transmuter_slot
		var permanent_preview := Transmuter.create_transmuter_preview(permanent, rng)
		var permanent_result := NonmodalRules.execute_terrain(run_state, tr_pos, rng)
		assert(permanent_result.ok and run_state.gold == 0)
		assert(permanent_result.destruction.position == tr_slot and run_state.map.room_types[tr_pos] == "empty")
		for transformed in [permanent_preview, permanent_result.after_card]:
			assert(transformed.id == permanent.id and transformed.permanent_origin_id == permanent.id)
			assert(transformed.rarity == "permanent" and transformed.name != permanent.name)
			assert(transformed.tier == mini(int(permanent.tier), 2))
			assert(transformed.description.ends_with("{permanent}영구 소멸."))
			assert(not transformed.has("stickers") and not transformed.has("sticker"))

	# 2b. Every slot accepts the single deck. The other slots receive the previews and cards in order.
	var d_pos := Vector2i(40, MapRules.REGION_STRIDE + 10)
	var d_slots: Array[Vector2i] = []
	run_state["map"]["room_types"][d_pos] = "demolitionSite"
	for definition in NonmodalRules.slot_defs_for("demolitionSite"):
		var slot: Vector2i = d_pos + definition.offset
		d_slots.append(slot)
		run_state["map"]["service_slot_tiles"][slot] = {"terrain_pos": d_pos, "kind": "demolitionSite"}
	var test_deck := {
		"id": "d_demo",
		"name": "테스트 덱",
		"editions": [],
		"cards": [
			{"id": 10, "name": "잽", "rarity": "basic", "cost": 1, "value": 6},
			{"id": 11, "name": "귀속 카드", "rarity": "rare", "cost": 1, "edition_bound": true},
			{"id": 12, "name": "초월", "rarity": "rare", "cost": 2},
			{"id": 13, "name": "강타", "rarity": "special", "cost": 1},
		],
	}
	for input_slot in d_slots:
		var demo := run_state.duplicate(true)
		demo.floor_cards = []
		demo.floor_deck_drops = [{"x": input_slot.x, "y": input_slot.y, "deck": test_deck}]
		demo.map["region_exit_progress"] = {1: 0, 2: RegionExit.WINS_PER_OPEN}
		MapRules.initialize_region_exit_progress(demo.map, 1)
		assert(NonmodalRules.evaluate_terrain(demo, d_pos).ready)
		for wins in range(1, RegionExit.WINS_PER_OPEN):
			demo.map.region_exit_progress[1] = wins
			var closed := NonmodalRules.evaluate_terrain(demo, d_pos)
			assert(not closed.ready and closed.slot_preview_cards.is_empty())
			assert(not NonmodalRules.execute_terrain(demo, d_pos, rng).ok)
			assert(demo.floor_deck_drops.size() == 1 and demo.floor_cards.is_empty())
		demo.map.region_exit_progress[1] = RegionExit.WINS_PER_OPEN
		RegionExit.on_battle_started(demo.map, d_pos)
		assert(NonmodalRules.evaluate_terrain(demo, d_pos).slot_preview_cards.is_empty())
		demo.map.region_exit_progress[1] = RegionExit.WINS_PER_OPEN
		var outputs := d_slots.duplicate()
		outputs.erase(input_slot)
		var first_output: Vector2i = outputs[0]
		var second_output: Vector2i = outputs[1]

		# A second deck blocks the service on a different slot or stacked on the same slot.
		for second_deck_slot in [first_output, input_slot]:
			demo.floor_deck_drops.append({"x": second_deck_slot.x, "y": second_deck_slot.y, "deck": test_deck})
			var ambiguous := NonmodalRules.evaluate_terrain(demo, d_pos)
			assert(not ambiguous.ready and ambiguous.slot_preview_cards.is_empty())
			assert(ambiguous.reason == "파괴소에 덱을 하나만 남겨주세요")
			var invalid_setup := NonmodalRules.execute_terrain(demo, d_pos, rng)
			assert(not invalid_setup.ok and not invalid_setup.has("insufficient_gold"))
			assert(demo.gold == 0 and demo.floor_deck_drops.size() == 2 and demo.floor_cards.is_empty())
			demo.floor_deck_drops.pop_back()

		demo.floor_consumable_drops = [{"x": first_output.x, "y": first_output.y}]
		var obstructed := NonmodalRules.evaluate_terrain(demo, d_pos)
		assert(not obstructed.ready and obstructed.slot_errors.has(first_output))
		assert(not NonmodalRules.execute_terrain(demo, d_pos, rng).ok)
		demo.floor_consumable_drops = []

		var evaluation := NonmodalRules.evaluate_terrain(demo, d_pos)
		assert(evaluation.ready and evaluation.price == 0 and evaluation.extract_slots == outputs)
		assert(evaluation.slot_preview_cards[first_output].id == 12)
		assert(evaluation.slot_preview_cards[second_output].id == 13)
		var result := NonmodalRules.execute_terrain(demo, d_pos, rng)
		assert(result.ok and result.extracted_count == 2)
		assert(RegionExit.is_open(demo.map, 1), "Using the site must leave the regional window open")
		assert(result.destruction.position == input_slot and result.destruction.deck.id == test_deck.id)
		assert(demo.gold == 0 and not NonmodalRules.execute_terrain(demo, d_pos, rng).ok)
		assert(demo.floor_deck_drops.is_empty() and demo.floor_cards.size() == 2)
		assert(Vector2i(demo.floor_cards[0].x, demo.floor_cards[0].y) == first_output and demo.floor_cards[0].card.id == 12)
		assert(Vector2i(demo.floor_cards[1].x, demo.floor_cards[1].y) == second_output and demo.floor_cards[1].card.id == 13)
		assert(demo.map.room_types[d_pos] == "empty")
		demo.floor_cards.clear()
		for slot in d_slots:
			assert(demo.map.spent_demolition_floor.has(slot))
			assert(not demo.map.service_slot_tiles.has(slot))
			assert(NonmodalRules.terrain_for_tile(demo.map, slot).x < 0)

	print("PASS: nonmodal footprints=%s, transmuter and demolition sites without sticker terrain" % str(counts))
	quit(0)
