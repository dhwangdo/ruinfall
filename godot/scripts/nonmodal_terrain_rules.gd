extends RefCounted
class_name PortNonmodalTerrainRules

## Berlin-Interpretation non-modal rules for the 4 crafting/extraction special terrains:
##   - cardTransmuter (1x2): [below] 1 card -> transmute same rarity
##   - tinkerer       (1x2): [below] 1 sticker-free compatible card -> attach fixed sticker
##   - stickerAltar   (3x2): [(-1,1) donor] [(0,1) target] [(1,1) result preview/output]
##   - demolitionSite (3x2): [(-1,1) deck]  [(0,1) extract_0] [(1,1) extract_1] (100 gold, one use)

const CardStickers = preload("res://scripts/stickers.gd")
const StickerServices = preload("res://scripts/sticker_services.gd")
const DeckStorageService = preload("res://scripts/deck_storage_service.gd")

const NONMODAL_KINDS: Array[String] = [
	"cardTransmuter",
	"tinkerer",
	"stickerAltar",
	"demolitionSite",
]


static func is_nonmodal_kind(kind: String) -> bool:
	return NONMODAL_KINDS.has(kind)


static func slot_defs_for(kind: String) -> Array[Dictionary]:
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


static func terrain_for_tile(map_data: Dictionary, tile_pos: Vector2i) -> Vector2i:
	var room_types: Dictionary = map_data.get("room_types", {})
	if room_types.has(tile_pos) and is_nonmodal_kind(str(room_types[tile_pos])):
		return tile_pos
	var slots: Dictionary = map_data.get("service_slot_tiles", {})
	if slots.has(tile_pos):
		var meta: Dictionary = slots[tile_pos]
		var tpos: Vector2i = meta.get("terrain_pos", Vector2i(-1, -1))
		if room_types.has(tpos) and is_nonmodal_kind(str(room_types[tpos])):
			return tpos
	return Vector2i(-1, -1)


static func _service_uses(run_state: Dictionary, terrain_pos: Vector2i) -> int:
	var uses: Dictionary = run_state.get("sticker_service_uses", {})
	return int(uses.get("%d,%d" % [terrain_pos.x, terrain_pos.y], 0))


static func _floor_cards_at(run_state: Dictionary, pos: Vector2i) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for raw in run_state.get("floor_cards", []):
		if raw is Dictionary:
			var entry: Dictionary = raw
			if int(entry.get("x", -9999)) == pos.x and int(entry.get("y", -9999)) == pos.y:
				result.append(entry)
	return result


static func _floor_decks_at(run_state: Dictionary, pos: Vector2i) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for raw in run_state.get("floor_deck_drops", []):
		if raw is Dictionary:
			var entry: Dictionary = raw
			if int(entry.get("x", -9999)) == pos.x and int(entry.get("y", -9999)) == pos.y:
				result.append(entry)
	return result


static func _floor_consumables_at(run_state: Dictionary, pos: Vector2i) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for raw in run_state.get("floor_consumable_drops", []):
		if raw is Dictionary:
			var entry: Dictionary = raw
			if int(entry.get("x", -9999)) == pos.x and int(entry.get("y", -9999)) == pos.y:
				result.append(entry)
	return result


## Returns up to the first 2 non-edition-bound cards of `deck` in exact Deck Editor left-to-right order.
static func demolition_extract_preview(deck: Dictionary) -> Array[Dictionary]:
	var raw_cards: Array = deck.get("cards", [])
	var by_id: Dictionary = {}
	for raw in raw_cards:
		if raw is Dictionary:
			var c: Dictionary = raw
			by_id[int(c.get("id", -1))] = c
	var rare_groups: Array[Dictionary] = []
	var normal_groups: Array[Dictionary] = []
	var royal: bool = deck.get("editions", []).has("royal")
	for group in DeckStorageService.group_cards(raw_cards):
		var rep := DeckStorageService.group_representative(group)
		if royal or DeckStorageService.is_rare_slot_card(rep):
			rare_groups.append(group)
		else:
			normal_groups.append(group)
	var ordered_groups: Array[Dictionary] = []
	ordered_groups.append_array(rare_groups)
	ordered_groups.append_array(normal_groups)

	var picked: Array[Dictionary] = []
	for group in ordered_groups:
		var ids: Array = group.get("ids", [])
		for raw_id in ids:
			var cid := int(raw_id)
			if not by_id.has(cid):
				continue
			var card: Dictionary = by_id[cid]
			if bool(card.get("edition_bound", false)):
				continue
			picked.append(card.duplicate(true))
			if picked.size() >= 2:
				return picked
	return picked


static func evaluate_terrain(run_state: Dictionary, terrain_pos: Vector2i) -> Dictionary:
	var map_data: Dictionary = run_state.get("map", {})
	var room_types: Dictionary = map_data.get("room_types", {})
	var kind := str(room_types.get(terrain_pos, ""))
	if not is_nonmodal_kind(kind):
		return {"valid_terrain": false, "kind": "", "ready": false}

	var map_seed := int(run_state.get("map_seed", map_data.get("seed", 0)))
	var uses := _service_uses(run_state, terrain_pos)
	var fixed_sticker := StickerServices.tinkerer_sticker_at(terrain_pos, map_seed) if kind == "tinkerer" else ""
	var price := StickerServices.service_price(kind, uses, fixed_sticker)
	var gold := int(run_state.get("gold", 0))
	var gold_ok := gold >= price

	var slot_lit: Dictionary = {}
	var slot_preview_cards: Dictionary = {}
	var slot_errors: Dictionary = {}
	var slots_ok := false
	var reason := ""
	var transmuter_source: Dictionary = {}
	var deck_drop: Dictionary = {}
	var extract_cards: Array[Dictionary] = []

	for sd in slot_defs_for(kind):
		var sp: Vector2i = terrain_pos + (sd["offset"] as Vector2i)
		slot_lit[sp] = false

	match kind:
		"cardTransmuter":
			var s0 := terrain_pos + Vector2i(0, 1)
			var cards := _floor_cards_at(run_state, s0)
			var decks := _floor_decks_at(run_state, s0)
			var cons := _floor_consumables_at(run_state, s0)
			if not decks.is_empty() or not cons.is_empty():
				reason = "카드 1장만 올려놓으세요"
				slot_errors[s0] = reason
			elif cards.is_empty():
				reason = "아래 제단에 카드 1장을 내려놓으세요"
			elif cards.size() > 1:
				reason = "제단에 카드 1장만 올려놓으세요"
				slot_errors[s0] = reason
			elif bool(cards[0].get("service_latched", false)):
				reason = "카드를 주웠다가 다시 내려놓으세요"
			else:
				var card: Dictionary = cards[0].get("card", {})
				if StickerServices.transmuter_candidates(card).is_empty():
					reason = "변환할 수 없는 카드입니다"
					slot_errors[s0] = reason
				else:
					slot_lit[s0] = true
					slots_ok = true
					transmuter_source = card.duplicate(true)

		"tinkerer":
			var s0 := terrain_pos + Vector2i(0, 1)
			var cards := _floor_cards_at(run_state, s0)
			var decks := _floor_decks_at(run_state, s0)
			var cons := _floor_consumables_at(run_state, s0)
			if not decks.is_empty() or not cons.is_empty():
				reason = "카드 1장만 올려놓으세요"
				slot_errors[s0] = reason
			elif cards.is_empty():
				reason = "아래 제단에 스티커 없는 카드 1장을 내려놓으세요"
			elif cards.size() > 1:
				reason = "제단에 카드 1장만 올려놓으세요"
				slot_errors[s0] = reason
			elif bool(cards[0].get("service_latched", false)):
				reason = "카드를 주웠다가 다시 내려놓으세요"
			else:
				var card: Dictionary = cards[0].get("card", {})
				if not CardStickers.card_sticker_ids(card).is_empty():
					reason = "이미 스티커가 있는 카드입니다"
					slot_errors[s0] = reason
				elif fixed_sticker.is_empty() or not CardStickers.compatible_stickers(card).has(fixed_sticker):
					reason = "이 카드에는 해당 스티커를 붙일 수 없습니다"
					slot_errors[s0] = reason
				else:
					slot_lit[s0] = true
					slots_ok = true
					var preview := CardStickers.with_card_stickers(card.duplicate(true), [fixed_sticker])
					slot_preview_cards[s0] = preview

		"stickerAltar":
			var s_donor := terrain_pos + Vector2i(-1, 1)
			var s_target := terrain_pos + Vector2i(0, 1)
			var s_result := terrain_pos + Vector2i(1, 1)

			var donor_cards := _floor_cards_at(run_state, s_donor)
			var donor_other := not _floor_decks_at(run_state, s_donor).is_empty() or not _floor_consumables_at(run_state, s_donor).is_empty()
			var target_cards := _floor_cards_at(run_state, s_target)
			var target_other := not _floor_decks_at(run_state, s_target).is_empty() or not _floor_consumables_at(run_state, s_target).is_empty()
			var result_empty := _floor_cards_at(run_state, s_result).is_empty() \
				and _floor_decks_at(run_state, s_result).is_empty() \
				and _floor_consumables_at(run_state, s_result).is_empty()

			var donor: Dictionary = {}
			var donor_ok := false
			if donor_other or donor_cards.size() > 1:
				slot_errors[s_donor] = "제물 칸에는 카드 1장만 올려놓으세요"
			elif donor_cards.size() == 1:
				var dc: Dictionary = donor_cards[0].get("card", {})
				var d_stk := CardStickers.card_sticker_ids(dc)
				if bool(dc.get("edition_bound", false)):
					slot_errors[s_donor] = "에디션 귀속 카드는 제물로 쓸 수 없습니다"
				elif d_stk.is_empty():
					slot_errors[s_donor] = "제물 카드에 스티커가 없습니다"
				elif d_stk.size() > 1:
					slot_errors[s_donor] = "스티커가 1개인 카드만 제물로 쓸 수 있습니다"
				else:
					donor = dc
					donor_ok = true
					slot_lit[s_donor] = true

			var target: Dictionary = {}
			var target_ok := false
			if target_other or target_cards.size() > 1:
				slot_errors[s_target] = "대상 칸에는 카드 1장만 올려놓으세요"
			elif target_cards.size() == 1:
				var tc: Dictionary = target_cards[0].get("card", {})
				if donor_ok:
					var problem := StickerServices._altar_transfer_problem(donor, tc)
					if not problem.is_empty():
						slot_errors[s_target] = problem
					else:
						target = tc
						target_ok = true
						slot_lit[s_target] = true
				else:
					if not CardStickers.compatible_stickers(tc).is_empty():
						target = tc
						target_ok = true
						slot_lit[s_target] = true
					else:
						slot_errors[s_target] = "스티커를 붙일 수 없는 카드입니다"

			if not result_empty:
				slot_errors[s_result] = "오른쪽 결과 칸을 비워주세요"

			if donor_ok and target_ok and result_empty:
				var d_stk := CardStickers.card_sticker_ids(donor)
				var merged_stickers := CardStickers.card_sticker_ids(target)
				merged_stickers.append(d_stk[0])
				var preview := CardStickers.with_card_stickers(target.duplicate(true), merged_stickers)
				slot_lit[s_result] = true
				slot_preview_cards[s_result] = preview
				slots_ok = true
			else:
				if slot_errors.has(s_donor):
					reason = str(slot_errors[s_donor])
				elif slot_errors.has(s_target):
					reason = str(slot_errors[s_target])
				elif not result_empty:
					reason = str(slot_errors[s_result])
				elif not donor_ok and not target_ok:
					reason = "좌(제물) · 중(대상) 제단에 카드를 내려놓으세요"
				elif not donor_ok:
					reason = "좌측 제단에 스티커 카드(제물) 1장을 내려놓으세요"
				else:
					reason = "중앙 제단에 스티커를 받을 카드 1장을 내려놓으세요"

		"demolitionSite":
			var s_deck := terrain_pos + Vector2i(-1, 1)
			var s_ex0 := terrain_pos + Vector2i(0, 1)
			var s_ex1 := terrain_pos + Vector2i(1, 1)

			var decks := _floor_decks_at(run_state, s_deck)
			var deck_other := not _floor_cards_at(run_state, s_deck).is_empty() or not _floor_consumables_at(run_state, s_deck).is_empty()
			var ex0_empty := _floor_cards_at(run_state, s_ex0).is_empty() and _floor_decks_at(run_state, s_ex0).is_empty()
			var ex1_empty := _floor_cards_at(run_state, s_ex1).is_empty() and _floor_decks_at(run_state, s_ex1).is_empty()

			if deck_other or decks.size() > 1:
				reason = "좌측 제단에 덱 1개만 내려놓으세요"
				slot_errors[s_deck] = reason
			elif decks.is_empty():
				reason = "좌측 제단에 파괴할 덱을 내려놓으세요"
			else:
				deck_drop = decks[0]
				var deck: Dictionary = deck_drop.get("deck", {})
				extract_cards = demolition_extract_preview(deck)
				slot_lit[s_deck] = true
				var need_ex0 := extract_cards.size() >= 1
				var need_ex1 := extract_cards.size() >= 2
				if need_ex0 and not ex0_empty:
					reason = "중앙 추출 칸을 비워주세요"
					slot_errors[s_ex0] = reason
				elif need_ex1 and not ex1_empty:
					reason = "우측 추출 칸을 비워주세요"
					slot_errors[s_ex1] = reason
				else:
					if need_ex0:
						slot_lit[s_ex0] = true
						slot_preview_cards[s_ex0] = extract_cards[0]
					if need_ex1:
						slot_lit[s_ex1] = true
						slot_preview_cards[s_ex1] = extract_cards[1]
					slots_ok = true

	var ready := slots_ok and gold_ok
	if slots_ok and not gold_ok:
		reason = "골드 부족 (필요 %d)" % price

	return {
		"valid_terrain": true,
		"kind": kind,
		"terrain_pos": terrain_pos,
		"price": price,
		"uses": uses,
		"fixed_sticker": fixed_sticker,
		"gold_ok": gold_ok,
		"slots_ok": slots_ok,
		"ready": ready,
		"reason": reason,
		"slot_lit": slot_lit,
		"slot_preview_cards": slot_preview_cards,
		"slot_errors": slot_errors,
		"transmuter_source": transmuter_source,
		"deck_drop": deck_drop,
		"extract_cards": extract_cards,
	}


static func execute_terrain(run_state: Dictionary, terrain_pos: Vector2i, rng: RandomNumberGenerator) -> Dictionary:
	var eval := evaluate_terrain(run_state, terrain_pos)
	if not bool(eval.get("ready", false)):
		return {"ok": false, "reason": str(eval.get("reason", "조건이 맞지 않습니다."))}

	var kind := str(eval["kind"])
	var price := int(eval["price"])
	var uses := int(eval["uses"])
	var fixed_sticker := str(eval["fixed_sticker"])
	var floor_cards: Array = run_state.get("floor_cards", [])

	match kind:
		"cardTransmuter", "tinkerer":
			var s0 := terrain_pos + Vector2i(0, 1)
			var entry_idx := -1
			for i in range(floor_cards.size()):
				var entry: Dictionary = floor_cards[i]
				if int(entry.get("x", -9999)) == s0.x and int(entry.get("y", -9999)) == s0.y:
					entry_idx = i
					break
			if entry_idx < 0:
				return {"ok": false, "reason": "카드를 찾을 수 없습니다."}
			var card: Dictionary = floor_cards[entry_idx].get("card", {})
			var res := StickerServices.resolve(kind, [card], int(card.get("id", -1)), -1, fixed_sticker, uses, rng)
			if not bool(res.get("ok", false)):
				return {"ok": false, "reason": str(res.get("message", "실행에 실패했습니다."))}
			var after_card: Dictionary = (res["after"] as Dictionary).duplicate(true)
			var updated_entry: Dictionary = (floor_cards[entry_idx] as Dictionary).duplicate(true)
			updated_entry["card"] = after_card
			updated_entry["service_latched"] = true
			floor_cards[entry_idx] = updated_entry
			run_state["floor_cards"] = floor_cards
			run_state["gold"] = maxi(0, int(run_state.get("gold", 0)) - price)
			_increment_service_uses(run_state, terrain_pos)
			return {"ok": true, "kind": kind, "affected_positions": [terrain_pos, s0], "after_card": after_card}

		"stickerAltar":
			var s_donor := terrain_pos + Vector2i(-1, 1)
			var s_target := terrain_pos + Vector2i(0, 1)
			var s_result := terrain_pos + Vector2i(1, 1)
			var donor_idx := -1
			var target_idx := -1
			for i in range(floor_cards.size()):
				var entry: Dictionary = floor_cards[i]
				var ex := int(entry.get("x", -9999))
				var ey := int(entry.get("y", -9999))
				if ex == s_donor.x and ey == s_donor.y:
					donor_idx = i
				elif ex == s_target.x and ey == s_target.y:
					target_idx = i
			if donor_idx < 0 or target_idx < 0:
				return {"ok": false, "reason": "제물 또는 대상 카드를 찾을 수 없습니다."}
			var donor_card: Dictionary = floor_cards[donor_idx].get("card", {})
			var target_card: Dictionary = floor_cards[target_idx].get("card", {})
			var res := StickerServices.resolve("stickerAltar", [donor_card, target_card],
				int(donor_card.get("id", -1)), int(target_card.get("id", -1)), "", uses, rng)
			if not bool(res.get("ok", false)):
				return {"ok": false, "reason": str(res.get("message", "이식에 실패했습니다."))}
			var after_card: Dictionary = (res["after"] as Dictionary).duplicate(true)
			# Remove donor and target (highest index first)
			var remove_hi := maxi(donor_idx, target_idx)
			var remove_lo := mini(donor_idx, target_idx)
			floor_cards.remove_at(remove_hi)
			floor_cards.remove_at(remove_lo)
			floor_cards.append({"x": s_result.x, "y": s_result.y, "card": after_card})
			run_state["floor_cards"] = floor_cards
			run_state["gold"] = maxi(0, int(run_state.get("gold", 0)) - price)
			_increment_service_uses(run_state, terrain_pos)
			return {"ok": true, "kind": kind, "affected_positions": [terrain_pos, s_donor, s_target, s_result], "after_card": after_card}

		"demolitionSite":
			var s_deck := terrain_pos + Vector2i(-1, 1)
			var s_ex0 := terrain_pos + Vector2i(0, 1)
			var s_ex1 := terrain_pos + Vector2i(1, 1)
			var drops: Array = run_state.get("floor_deck_drops", [])
			var deck_idx := -1
			for i in range(drops.size()):
				var d: Dictionary = drops[i]
				if int(d.get("x", -9999)) == s_deck.x and int(d.get("y", -9999)) == s_deck.y:
					deck_idx = i
					break
			if deck_idx < 0:
				return {"ok": false, "reason": "파괴할 덱을 찾을 수 없습니다."}
			var extracted: Array = eval.get("extract_cards", [])
			drops.remove_at(deck_idx)
			run_state["floor_deck_drops"] = drops
			var next_id := int(run_state.get("next_card_id", 1))
			for idx in range(mini(2, extracted.size())):
				var card_copy: Dictionary = (extracted[idx] as Dictionary).duplicate(true)
				if int(card_copy.get("id", -1)) <= 0:
					card_copy["id"] = next_id
					next_id += 1
				var target_slot := s_ex0 if idx == 0 else s_ex1
				floor_cards.append({"x": target_slot.x, "y": target_slot.y, "card": card_copy})
			run_state["next_card_id"] = next_id
			run_state["floor_cards"] = floor_cards
			run_state["gold"] = int(run_state.get("gold", 0)) - price
			var map_data: Dictionary = run_state.get("map", {})
			map_data["room_types"][terrain_pos] = "empty"
			return {"ok": true, "kind": kind, "affected_positions": [terrain_pos, s_deck, s_ex0, s_ex1], "extracted_count": extracted.size()}

	return {"ok": false, "reason": "알 수 없는 지형입니다."}


static func _increment_service_uses(run_state: Dictionary, terrain_pos: Vector2i) -> void:
	var use_counts: Dictionary = run_state.get("sticker_service_uses", {})
	var key := "%d,%d" % [terrain_pos.x, terrain_pos.y]
	use_counts[key] = int(use_counts.get(key, 0)) + 1
	run_state["sticker_service_uses"] = use_counts
