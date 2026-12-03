extends SceneTree

const MapRules = preload("res://scripts/map_rules.gd")
const NonmodalRules = preload("res://scripts/nonmodal_terrain_rules.gd")
const CardStickers = preload("res://scripts/stickers.gd")
const StickerServices = preload("res://scripts/sticker_services.gd")


func _initialize() -> void:
	# 1. Verify service footprints and demolition site counts across three seeds.
	var counts := {"cardTransmuter": 0, "tinkerer": 0, "stickerAltar": 0, "demolitionSite": 0}
	for raw_seed in [101, 2026, 7777]:
		var seed_val := int(raw_seed)
		var map_data := MapRules.create_empty_map(seed_val)
		for region in range(1, MapRules.REGION_COUNT):
			MapRules.generate_region(map_data, region, seed_val)
			var start_y := region * MapRules.REGION_STRIDE
			var end_y := start_y + MapRules.REGION_HEIGHT - 1
			var room_types: Dictionary = map_data["room_types"]
			var slots: Dictionary = map_data["service_slot_tiles"]
			var walkable: Dictionary = map_data["walkable"]
			var gold_piles: Dictionary = map_data["gold_piles"]
			var demolition_sites := 0
			for raw_pos in room_types.keys():
				var pos: Vector2i = raw_pos
				if pos.y < start_y or pos.y > end_y:
					continue
				var rt := str(room_types[pos])
				if not NonmodalRules.is_nonmodal_kind(rt):
					continue
				counts[rt] = int(counts[rt]) + 1
				if rt == "demolitionSite":
					demolition_sites += 1
				assert(walkable.has(pos), "Terrain anchor must be walkable")
				var defs := NonmodalRules.slot_defs_for(rt)
				for sd in defs:
					var sp: Vector2i = pos + (sd["offset"] as Vector2i)
					assert(walkable.has(sp), "Slot tile %s for %s must be walkable" % [str(sp), rt])
					assert(slots.has(sp), "Slot tile %s must be registered in service_slot_tiles" % str(sp))
					assert((slots[sp] as Dictionary).get("terrain_pos") == pos, "Slot back-reference mismatch")
					assert(not gold_piles.has(sp), "Gold pile spawned on altar slot %s" % str(sp))
					assert(NonmodalRules.terrain_for_tile(map_data, sp) == pos, "terrain_for_tile mismatch")
			assert(demolition_sites == 3, "Expected three demolition sites in region %d" % region)

	for kind in counts.keys():
		assert(int(counts[kind]) >= 3 * (MapRules.REGION_COUNT - 1), "Expected %s in every tested region, got %d" % [kind, int(counts[kind])])

	# 2. Functional unit tests for all 4 non-modal terrains.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42

	# 2a. Tinkerer: rejects already-stickered card & 2 stacked cards; accepts clean card & previews sticker.
	var t_pos := Vector2i(10, 10)
	var t_slot := Vector2i(10, 11)
	var fixed_stk := StickerServices.tinkerer_sticker_at(t_pos, 12345)
	var clean_card := {"id": 1, "name": "잽", "rarity": "basic", "type": "attack", "cost": 1, "value": 6, "description": "6 피해를 줍니다."}
	var stickered_card := CardStickers.with_card_stickers(clean_card.duplicate(true), ["moonstone"])
	stickered_card["id"] = 2
	var run_state := {
		"map_seed": 12345,
		"gold": 500,
		"next_card_id": 100,
		"sticker_service_uses": {},
		"map": {
			"seed": 12345,
			"room_types": {t_pos: "tinkerer"},
			"service_slot_tiles": {t_slot: {"terrain_pos": t_pos, "kind": "tinkerer", "role": "input", "slot_index": 0}},
		},
		"floor_cards": [{"x": t_slot.x, "y": t_slot.y, "card": stickered_card}],
		"floor_deck_drops": [],
		"floor_consumable_drops": [],
	}
	var ev_t_bad := NonmodalRules.evaluate_terrain(run_state, t_pos)
	assert(not bool(ev_t_bad["ready"]), "Tinkerer must reject already-stickered card")
	assert(not bool((ev_t_bad["slot_lit"] as Dictionary)[t_slot]), "Tinkerer slot must stay dark for stickered card")

	# Two stacked cards -> rejected
	run_state["floor_cards"] = [
		{"x": t_slot.x, "y": t_slot.y, "card": clean_card.duplicate(true)},
		{"x": t_slot.x, "y": t_slot.y, "card": clean_card.duplicate(true)},
	]
	assert(not bool(NonmodalRules.evaluate_terrain(run_state, t_pos)["ready"]), "Tinkerer must reject 2 stacked cards")

	# Single clean card -> lit white + sticker preview + executes
	run_state["floor_cards"] = [{"x": t_slot.x, "y": t_slot.y, "card": clean_card.duplicate(true)}]
	var ev_t_ok := NonmodalRules.evaluate_terrain(run_state, t_pos)
	assert(bool(ev_t_ok["ready"]), "Tinkerer must accept single clean card")
	assert(bool((ev_t_ok["slot_lit"] as Dictionary)[t_slot]), "Tinkerer slot must light up white")
	assert(CardStickers.has_sticker((ev_t_ok["slot_preview_cards"] as Dictionary)[t_slot], fixed_stk), "Tinkerer preview must include fixed sticker")
	var res_t := NonmodalRules.execute_terrain(run_state, t_pos, rng)
	assert(bool(res_t["ok"]), "Tinkerer execution must succeed")
	assert(CardStickers.has_sticker((run_state["floor_cards"][0] as Dictionary)["card"], fixed_stk), "Floor card must now permanently have sticker")
	assert(int(run_state["gold"]) == 500 - int(ev_t_ok["price"]), "Tinkerer must deduct gold")

	# 2b. Card Transmuter: lights up white, provides transmuter_source, transforms in place.
	var tr_pos := Vector2i(20, 10)
	var tr_slot := Vector2i(20, 11)
	run_state["map"]["room_types"][tr_pos] = "cardTransmuter"
	run_state["map"]["service_slot_tiles"][tr_slot] = {"terrain_pos": tr_pos, "kind": "cardTransmuter", "role": "input", "slot_index": 0}
	run_state["floor_cards"] = [{"x": tr_slot.x, "y": tr_slot.y, "card": clean_card.duplicate(true)}]
	var ev_tr := NonmodalRules.evaluate_terrain(run_state, tr_pos)
	assert(bool(ev_tr["ready"]) and not (ev_tr["transmuter_source"] as Dictionary).is_empty(), "Transmuter must be ready with source")
	var res_tr := NonmodalRules.execute_terrain(run_state, tr_pos, rng)
	assert(bool(res_tr["ok"]), "Transmuter execution must succeed")
	var new_card: Dictionary = (run_state["floor_cards"][0] as Dictionary)["card"]
	assert(str(new_card["rarity"]) == "basic" and str(new_card["name"]) != "잽", "Transmuter must produce different card of same rarity")
	# Must stay latched (inactive) until picked up and re-dropped!
	var ev_tr_latched := NonmodalRules.evaluate_terrain(run_state, tr_pos)
	assert(not bool(ev_tr_latched["slots_ok"]) and not bool(ev_tr_latched["ready"]), "Transmuter must remain latched until picked up and dropped again")
	# Simulate picking up and re-dropping -> re-arms cleanly!
	run_state["floor_cards"] = [{"x": tr_slot.x, "y": tr_slot.y, "card": new_card.duplicate(true)}]
	assert(bool(NonmodalRules.evaluate_terrain(run_state, tr_pos)["ready"]), "Transmuter must re-arm after pick-up and re-drop")

	# 2c. Sticker Altar: [donor | target | result] -> previews merged result, executes and moves result to right slot.
	var a_pos := Vector2i(30, 10)
	var a_donor := Vector2i(29, 11)
	var a_target := Vector2i(30, 11)
	var a_result := Vector2i(31, 11)
	run_state["gold"] = 500
	run_state["map"]["room_types"][a_pos] = "stickerAltar"
	run_state["map"]["service_slot_tiles"][a_donor] = {"terrain_pos": a_pos, "kind": "stickerAltar", "role": "donor", "slot_index": 0}
	run_state["map"]["service_slot_tiles"][a_target] = {"terrain_pos": a_pos, "kind": "stickerAltar", "role": "target", "slot_index": 1}
	run_state["map"]["service_slot_tiles"][a_result] = {"terrain_pos": a_pos, "kind": "stickerAltar", "role": "result", "slot_index": 2}
	run_state["floor_cards"] = [
		{"x": a_donor.x, "y": a_donor.y, "card": stickered_card.duplicate(true)},
		{"x": a_target.x, "y": a_target.y, "card": clean_card.duplicate(true)},
	]
	var ev_a := NonmodalRules.evaluate_terrain(run_state, a_pos)
	assert(bool(ev_a["ready"]), "Sticker altar must be ready")
	assert(bool((ev_a["slot_lit"] as Dictionary)[a_donor]) and bool((ev_a["slot_lit"] as Dictionary)[a_target]) and bool((ev_a["slot_lit"] as Dictionary)[a_result]),
		"All 3 altar slots must light up white when ready")
	assert(CardStickers.has_sticker((ev_a["slot_preview_cards"] as Dictionary)[a_result], "moonstone"), "Result slot must preview merged sticker")
	var res_a := NonmodalRules.execute_terrain(run_state, a_pos, rng)
	assert(bool(res_a["ok"]), "Sticker altar execution must succeed")
	assert((run_state["floor_cards"] as Array).size() == 1, "Donor and target must be consumed leaving 1 result card")
	var merged_entry: Dictionary = run_state["floor_cards"][0]
	assert(int(merged_entry["x"]) == a_result.x and int(merged_entry["y"]) == a_result.y, "Merged card must spawn on right result slot")
	assert(CardStickers.has_sticker(merged_entry["card"], "moonstone"), "Merged card must carry donor sticker")

	# 2d. Demolition Site: [deck | extract_0 | extract_1] -> previews top 2 in Deck Editor order (rare first), destroys deck & consumes terrain.
	var d_pos := Vector2i(40, 10)
	var d_deck := Vector2i(39, 11)
	var d_ex0 := Vector2i(40, 11)
	var d_ex1 := Vector2i(41, 11)
	run_state["map"]["room_types"][d_pos] = "demolitionSite"
	run_state["map"]["service_slot_tiles"][d_deck] = {"terrain_pos": d_pos, "kind": "demolitionSite", "role": "deck", "slot_index": 0}
	run_state["map"]["service_slot_tiles"][d_ex0] = {"terrain_pos": d_pos, "kind": "demolitionSite", "role": "extract_0", "slot_index": 1}
	run_state["map"]["service_slot_tiles"][d_ex1] = {"terrain_pos": d_pos, "kind": "demolitionSite", "role": "extract_1", "slot_index": 2}
	run_state["floor_cards"] = []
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
	run_state["floor_deck_drops"] = [{"x": d_deck.x, "y": d_deck.y, "deck": test_deck}]
	run_state["gold"] = 99
	var short_funds := NonmodalRules.evaluate_terrain(run_state, d_pos)
	assert(short_funds.price == 100 and not short_funds.ready)
	assert(not NonmodalRules.execute_terrain(run_state, d_pos, rng).ok)
	assert(run_state.gold == 99 and run_state.floor_deck_drops.size() == 1 and run_state.floor_cards.is_empty())
	run_state["gold"] = 100
	var ev_d := NonmodalRules.evaluate_terrain(run_state, d_pos)
	assert(bool(ev_d["ready"]), "Demolition site must be ready")
	var prev_ex0: Dictionary = (ev_d["slot_preview_cards"] as Dictionary)[d_ex0]
	var prev_ex1: Dictionary = (ev_d["slot_preview_cards"] as Dictionary)[d_ex1]
	assert(str(prev_ex0["name"]) == "초월", "First preview must be non-bound rare card '초월', got %s" % str(prev_ex0["name"]))
	assert(str(prev_ex1["name"]) == "강타", "Second preview must be next card '강타', got %s" % str(prev_ex1["name"]))
	var res_d := NonmodalRules.execute_terrain(run_state, d_pos, rng)
	assert(bool(res_d["ok"]), "Demolition execution must succeed")
	assert(run_state.gold == 0 and not NonmodalRules.execute_terrain(run_state, d_pos, rng).ok)
	assert((run_state["floor_deck_drops"] as Array).is_empty(), "Deck must be destroyed")
	assert((run_state["floor_cards"] as Array).size() == 2, "2 extracted cards must materialize on floor")
	assert(str(run_state["map"]["room_types"][d_pos]) == "empty", "Demolition site must be consumed after 1 use")

	print("PASS: nonmodal footprints=%s, all 4 non-modal terrains (lit slots, previews, execution) verified" % str(counts))
	quit(0)
