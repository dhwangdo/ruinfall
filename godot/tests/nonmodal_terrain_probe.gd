extends SceneTree

const MapRules = preload("res://scripts/map_rules.gd")
const NonmodalRules = preload("res://scripts/nonmodal_terrain_rules.gd")
const CardStickers = preload("res://scripts/stickers.gd")
const StickerServices = preload("res://scripts/sticker_services.gd")
const CardCatalog = preload("res://scripts/card_catalog.gd")
const TileAppearance = preload("res://scripts/map_tile_appearance.gd")


func _initialize() -> void:
	assert(TileAppearance.room_art_texture("demolitionSite").resource_path.ends_with("/makhleb_flame1.png"))
	assert(TileAppearance.room_art_texture("stickerAltar").resource_path.ends_with("/kikubaaqudgha.png"))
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
			assert(map_data["gold_piles"].is_empty(), "New regions must not generate gold")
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
					assert(NonmodalRules.terrain_for_tile(map_data, sp) == pos, "terrain_for_tile mismatch")
			assert(demolition_sites == 6, "Expected six demolition sites in region %d, got %d" % [region, demolition_sites])

	for kind in counts.keys():
		assert(int(counts[kind]) >= 3 * (MapRules.REGION_COUNT - 1), "Expected %s in every tested region, got %d" % [kind, int(counts[kind])])

	# 2. Functional unit tests for all 4 non-modal terrains.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42

	# 2a. Tinkerer: replaces a sticker, rejects a duplicate sticker or stacked cards.
	var t_pos := Vector2i(10, 10)
	var t_slot := Vector2i(10, 11)
	var fixed_stk := StickerServices.tinkerer_sticker_at(t_pos, 12345)
	var clean_card := {"id": 1, "name": "잽", "rarity": "basic", "type": "attack", "cost": 1, "value": 6, "description": "6 피해를 줍니다."}
	var stickered_card := CardStickers.with_card_stickers(clean_card.duplicate(true), ["moonstone"])
	stickered_card["id"] = 2
	var old_sticker: Array[String] = ["comet" if fixed_stk != "comet" else "kite"]
	var replacement_card := CardStickers.with_card_stickers(clean_card, old_sticker)
	var run_state := {
		"map_seed": 12345,
		"gold": 0,
		"next_card_id": 100,
		"sticker_service_uses": {},
		"map": {
			"seed": 12345,
			"room_types": {t_pos: "tinkerer"},
			"service_slot_tiles": {t_slot: {"terrain_pos": t_pos, "kind": "tinkerer", "role": "input", "slot_index": 0}},
		},
		"floor_cards": [{"x": t_slot.x, "y": t_slot.y, "card": replacement_card}],
		"floor_deck_drops": [],
		"floor_consumable_drops": [],
	}
	# Two stacked cards -> rejected
	run_state["floor_cards"] = [
		{"x": t_slot.x, "y": t_slot.y, "card": clean_card.duplicate(true)},
		{"x": t_slot.x, "y": t_slot.y, "card": clean_card.duplicate(true)},
	]
	assert(not bool(NonmodalRules.evaluate_terrain(run_state, t_pos)["ready"]), "Tinkerer must reject 2 stacked cards")
	assert(not NonmodalRules.execute_terrain(run_state, t_pos, rng).ok and run_state.map.room_types[t_pos] == "tinkerer")
	run_state["floor_cards"] = [{"x": t_slot.x, "y": t_slot.y, "card": CardStickers.with_card_stickers(clean_card, [fixed_stk])}]
	assert(not NonmodalRules.evaluate_terrain(run_state, t_pos).ready, "Tinkerer must reject duplicates")

	run_state["floor_cards"] = [{"x": t_slot.x, "y": t_slot.y, "card": replacement_card}]
	var ev_t_ok := NonmodalRules.evaluate_terrain(run_state, t_pos)
	assert(bool(ev_t_ok["ready"]), "Tinkerer must accept a stickered card")
	assert(bool((ev_t_ok["slot_lit"] as Dictionary)[t_slot]), "Tinkerer slot must light up white")
	assert(CardStickers.card_sticker_ids(ev_t_ok["slot_preview_cards"][t_slot]) == [fixed_stk])
	var res_t := NonmodalRules.execute_terrain(run_state, t_pos, rng)
	assert(bool(res_t["ok"]), "Tinkerer execution must succeed")
	assert(CardStickers.card_sticker_ids(run_state["floor_cards"][0]["card"]) == [fixed_stk])
	assert(run_state.gold == 0 and ev_t_ok.price == 0)
	assert(res_t.destruction.position == t_pos and run_state.map.room_types[t_pos] == "empty")
	assert(not run_state.map.service_slot_tiles.has(t_slot))
	run_state["floor_cards"][0].erase("service_latched")
	assert(not NonmodalRules.execute_terrain(run_state, t_pos, rng).ok, "Tinkerer must disappear after use")

	# 2b. Card Transmuter: lights up white, provides transmuter_source, transforms in place.
	var tr_pos := Vector2i(20, 10)
	var tr_slot := Vector2i(20, 11)
	var transmuter_slot := {"terrain_pos": tr_pos, "kind": "cardTransmuter", "role": "input", "slot_index": 0}
	var breaks := 0
	for _trial in range(256):
		run_state.map.room_types[tr_pos] = "cardTransmuter"
		run_state.map.service_slot_tiles[tr_slot] = transmuter_slot
		run_state.floor_cards = [{"x": tr_slot.x, "y": tr_slot.y, "card": clean_card}]
		var evaluation := NonmodalRules.evaluate_terrain(run_state, tr_pos)
		assert(evaluation.ready and evaluation.price == 0 and not evaluation.transmuter_source.is_empty())
		var result := NonmodalRules.execute_terrain(run_state, tr_pos, rng)
		assert(result.ok and run_state.gold == 0 and run_state.floor_cards[0].card == result.after_card)
		assert(result.after_card.rarity == "basic" and result.after_card.name != clean_card.name)
		assert(not NonmodalRules.evaluate_terrain(run_state, tr_pos).ready)
		run_state.floor_cards[0].erase("service_latched")
		if result.has("destruction"):
			breaks += 1
			assert(result.destruction.position == tr_pos and result.destruction.terrain_kind == "cardTransmuter")
			assert(run_state.map.room_types[tr_pos] == "empty")
			assert(not run_state.map.service_slot_tiles.has(tr_slot) and not NonmodalRules.evaluate_terrain(run_state, tr_pos).ready)
		else:
			assert(NonmodalRules.evaluate_terrain(run_state, tr_pos).ready, "Surviving transmuter re-arms after re-drop")
	assert(breaks >= 100 and breaks <= 156, "Expected roughly half of successful uses to break the transmuter")
	for blueprint in CardCatalog.PERMANENT_CARDS:
		var permanent := CardCatalog._make_permanent_card(blueprint, 42 + int(blueprint.tier))
		permanent = CardStickers.with_card_stickers(permanent, ["kite"])
		run_state["floor_cards"] = [{"x": tr_slot.x, "y": tr_slot.y, "card": permanent}]
		run_state.map.room_types[tr_pos] = "cardTransmuter"
		run_state.map.service_slot_tiles[tr_slot] = transmuter_slot
		var permanent_preview := StickerServices.create_transmuter_preview(permanent, rng)
		var permanent_result := NonmodalRules.execute_terrain(run_state, tr_pos, rng)
		assert(permanent_result.ok and run_state.gold == 0)
		for transformed in [permanent_preview, permanent_result.after_card]:
			assert(transformed.id == permanent.id and transformed.permanent_origin_id == permanent.id)
			assert(transformed.rarity == "permanent" and transformed.name != permanent.name)
			assert(transformed.tier == mini(int(permanent.tier), 2))
			assert(transformed.description.ends_with("{permanent}영구 소멸."))
			var stickers := CardStickers.card_sticker_ids(transformed)
			assert(stickers.size() == 1 and stickers[0] != "kite")

	# 2c. Sticker Altar: [donor | target | result] -> previews merged result, executes and moves result to right slot.
	var a_pos := Vector2i(30, 10)
	var a_donor := Vector2i(29, 11)
	var a_target := Vector2i(30, 11)
	var a_result := Vector2i(31, 11)
	var diy := clean_card.duplicate(true)
	diy["effect"] = "diy"
	var diy_with_two := CardStickers.with_card_stickers(diy, ["kite", "hook"])
	assert(CardStickers.card_sticker_ids(CardStickers.preview_sticker_attachment(diy_with_two, "moonstone")) == ["kite", "hook", "moonstone"])
	var diy_with_three := CardStickers.with_card_stickers(diy, ["kite", "hook", "bookmark"])
	run_state["map"]["room_types"][a_pos] = "stickerAltar"
	run_state["map"]["service_slot_tiles"][a_donor] = {"terrain_pos": a_pos, "kind": "stickerAltar", "role": "donor", "slot_index": 0}
	run_state["map"]["service_slot_tiles"][a_target] = {"terrain_pos": a_pos, "kind": "stickerAltar", "role": "target", "slot_index": 1}
	run_state["map"]["service_slot_tiles"][a_result] = {"terrain_pos": a_pos, "kind": "stickerAltar", "role": "result", "slot_index": 2}
	run_state["floor_cards"] = [
		{"x": a_donor.x, "y": a_donor.y, "card": stickered_card.duplicate(true)},
		{"x": a_target.x, "y": a_target.y, "card": diy_with_three},
	]
	var ev_a := NonmodalRules.evaluate_terrain(run_state, a_pos)
	assert(ev_a.ready and ev_a.price == 0, "Sticker altar must be ready with no gold")
	assert(bool((ev_a["slot_lit"] as Dictionary)[a_donor]) and bool((ev_a["slot_lit"] as Dictionary)[a_target]) and bool((ev_a["slot_lit"] as Dictionary)[a_result]),
		"All 3 altar slots must light up white when ready")
	assert(CardStickers.card_sticker_ids(ev_a["slot_preview_cards"][a_result]) == ["hook", "bookmark", "moonstone"])
	var res_a := NonmodalRules.execute_terrain(run_state, a_pos, rng)
	assert(res_a.ok and run_state.gold == 0, "Sticker altar execution must succeed with no gold")
	assert(res_a.destruction.position == a_donor and res_a.destruction.card.id == stickered_card.id)
	assert((run_state["floor_cards"] as Array).size() == 1, "Donor and target must be consumed leaving 1 result card")
	var merged_entry: Dictionary = run_state["floor_cards"][0]
	assert(int(merged_entry["x"]) == a_result.x and int(merged_entry["y"]) == a_result.y, "Merged card must spawn on right result slot")
	assert(CardStickers.card_sticker_ids(merged_entry["card"]) == ["hook", "bookmark", "moonstone"])

	# 2d. Every slot accepts the single deck. The other slots receive the previews and cards in order.
	var d_pos := Vector2i(40, 10)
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
		assert(result.destruction.position == input_slot and result.destruction.deck.id == test_deck.id)
		assert(demo.gold == 0 and not NonmodalRules.execute_terrain(demo, d_pos, rng).ok)
		assert(demo.floor_deck_drops.is_empty() and demo.floor_cards.size() == 2)
		assert(Vector2i(demo.floor_cards[0].x, demo.floor_cards[0].y) == first_output and demo.floor_cards[0].card.id == 12)
		assert(Vector2i(demo.floor_cards[1].x, demo.floor_cards[1].y) == second_output and demo.floor_cards[1].card.id == 13)
		assert(demo.map.room_types[d_pos] == "empty")

	print("PASS: nonmodal footprints=%s, all 4 non-modal terrains (lit slots, previews, execution) verified" % str(counts))
	quit(0)
