extends RefCounted
class_name PortMapGateRules

const Stickers = preload("res://scripts/stickers.gd")

const CATEGORIES: Array[String] = ["cost", "condition", "trial"]
const DEBUFF_KEYS: Array[String] = [
	"player_weak",
	"player_vulnerable",
	"player_corrosion",
	"player_paralysis",
	"player_confusion",
]
const DEBUFF_NAMES := {
	"player_weak": "약화",
	"player_vulnerable": "취약",
	"player_corrosion": "부식",
	"player_paralysis": "마비",
	"player_confusion": "혼란",
}
const KEYWORD_DEFS := [
	{"id": "dice", "label": "주사위", "min_count": 2, "max_count": 4},
	{"id": "radiance", "label": "광채", "min_count": 2, "max_count": 4},
	{"id": "forge", "label": "재련", "min_count": 2, "max_count": 4},
	{"id": "rule", "label": "룰", "min_count": 1, "max_count": 3},
]


static func create_gate(position: Vector2i, region_index: int, map_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	var hash_seed := int(map_seed) ^ ((position.x + 37) * 73856093) ^ ((position.y + 53) * 19349663) ^ ((region_index + 11) * 83492791)
	rng.seed = hash_seed & 0x7fffffffffffffff

	# Always 3 options: at least 1 [대가](cost) and at least 1 [조건](condition); 3rd slot can repeat any category.
	var third_cat: String = CATEGORIES[rng.randi_range(0, CATEGORIES.size() - 1)]
	var cats: Array[String] = ["cost", "condition", third_cat]
	for i in range(cats.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := cats[i]
		cats[i] = cats[j]
		cats[j] = tmp

	var options: Array[Dictionary] = []
	var used_kinds: Dictionary = {}
	for i in range(cats.size()):
		var opt: Dictionary = {}
		for _attempt in range(24):
			var candidate := _roll_option_for_category(cats[i], maxi(1, region_index), rng)
			var k := str(candidate.get("kind", ""))
			if not used_kinds.has(k):
				opt = candidate
				used_kinds[k] = true
				break
		if opt.is_empty():
			opt = _roll_option_for_category(cats[i], maxi(1, region_index), rng)
		options.append(opt)

	return {
		"position": position,
		"region": region_index,
		"opened": false,
		"options": options,
	}


static func _roll_option_for_category(category: String, region_number: int, rng: RandomNumberGenerator) -> Dictionary:
	match category:
		"cost":
			# Unified [대가]: gold, hp, or inventory card sacrifice.
			var roll := rng.randf()
			if roll < 0.30:
				var base := 95.0 + 25.0 * float(region_number - 1)
				var u := rng.randf()
				var mult := 0.35 + pow(u, 1.35) * 2.05
				var amount := clampi(int(round(base * mult / 5.0)) * 5, 30, 400)
				return {"category": "cost", "kind": "gold", "amount": amount}
			elif roll < 0.60:
				var u_hp := rng.randf()
				var amount_hp := clampi(6 + floori(pow(u_hp, 1.2) * 21.0), 6, 26)
				return {"category": "cost", "kind": "hp", "amount": amount_hp}
			elif roll < 0.74:
				return {"category": "cost", "kind": "inv_rare_card", "count": 1}
			elif roll < 0.87:
				return {"category": "cost", "kind": "inv_sticker_card", "count": 1}
			else:
				var sticker_id: String = Stickers.STICKER_IDS[rng.randi_range(0, Stickers.STICKER_IDS.size() - 1)]
				return {"category": "cost", "kind": "inv_specific_sticker_card", "sticker_id": sticker_id, "count": 1}
		"condition":
			var sub := rng.randi_range(0, 4)
			match sub:
				0:
					return {"category": "condition", "kind": "proof_low_hp", "threshold": rng.randi_range(2, 7) * 5}
				1:
					if rng.randf() < 0.65:
						var cap_step := rng.randi_range(0, 1)
						var cap_threshold := 30 + 5 * mini(region_number - 1, 3) + 5 * cap_step
						return {"category": "condition", "kind": "proof_deck_capacity_high", "threshold": cap_threshold}
					return {"category": "condition", "kind": "proof_deck_capacity_low", "threshold": 20 + 5 * rng.randi_range(0, 1)}
				2:
					var spec_roll := rng.randi_range(0, 2)
					if spec_roll == 0:
						return {"category": "condition", "kind": "proof_deck_rare_count", "threshold": rng.randi_range(2, mini(5, 2 + region_number))}
					elif spec_roll == 1:
						return {"category": "condition", "kind": "proof_deck_sticker_count", "threshold": rng.randi_range(2, mini(6, 2 + region_number))}
					else:
						return {"category": "condition", "kind": "proof_deck_edition_count", "threshold": 1 if (region_number <= 1 or rng.randf() < 0.65) else 2}
				3:
					var kw: Dictionary = KEYWORD_DEFS[rng.randi_range(0, KEYWORD_DEFS.size() - 1)]
					return {
						"category": "condition",
						"kind": "proof_deck_keyword",
						"keyword": str(kw["id"]),
						"keyword_label": str(kw["label"]),
						"threshold": rng.randi_range(int(kw["min_count"]), int(kw["max_count"])),
					}
				_:
					return {"category": "condition", "kind": "proof_region_wins", "threshold": rng.randi_range(2, 5)}
		_:
			var trial_roll := rng.randi_range(0, 2)
			if trial_roll == 0:
				return {"category": "trial", "kind": "debt_random_debuff", "amount": 2}
			elif trial_roll == 1:
				return {"category": "trial", "kind": "debt_enemy_strength", "amount": rng.randi_range(2, 5)}
			else:
				return {"category": "trial", "kind": "debt_vision_shrink", "amount": 3}


static func category_label(category: String) -> String:
	match category:
		"cost", "currency", "inventory_card":
			return "대가"
		"condition", "proof":
			return "조건"
		"trial", "debt":
			return "시련"
	return "대가"


static func option_display_parts(option: Dictionary, eval: Dictionary = {}) -> Dictionary:
	var tag := "[%s]" % category_label(str(option.get("category", "")))
	var kind := str(option.get("kind", ""))
	var matched_deck := str(eval.get("matched_deck_name", "")).strip_edges()
	var deck_suffix := " (덱 %s)" % matched_deck if (bool(eval.get("ok", false)) and not matched_deck.is_empty()) else ""
	match kind:
		"gold":
			return {"tag": tag, "before": "", "currency": true, "sticker_id": "", "after": "%d 소모" % int(option.get("amount", 0))}
		"hp":
			return {"tag": tag, "before": "체력 %d 소모" % int(option.get("amount", 0)), "sticker_id": "", "after": ""}
		"inv_rare_card":
			return {"tag": tag, "before": "인벤토리의 희귀 카드 1장 선택 제거", "sticker_id": "", "after": ""}
		"inv_sticker_card":
			return {"tag": tag, "before": "인벤토리의 스티커 카드 1장 선택 제거", "sticker_id": "", "after": ""}
		"inv_specific_sticker_card":
			return {
				"tag": tag,
				"before": "인벤토리의 ",
				"sticker_id": str(option.get("sticker_id", "")),
				"after": " 스티커가 붙은 카드 1장 선택 제거",
			}
		"proof_low_hp":
			return {"tag": tag, "before": "체력 %d 이하" % int(option.get("threshold", 10)), "sticker_id": "", "after": ""}
		"proof_deck_capacity_high":
			return {"tag": tag, "before": "용량 %d장 이상 덱%s" % [int(option.get("threshold", 30)), deck_suffix], "sticker_id": "", "after": ""}
		"proof_deck_capacity_low":
			return {"tag": tag, "before": "용량 %d장 이하 덱%s" % [int(option.get("threshold", 20)), deck_suffix], "sticker_id": "", "after": ""}
		"proof_deck_rare_count":
			return {"tag": tag, "before": "희귀 카드 %d장 이상 덱%s" % [int(option.get("threshold", 2)), deck_suffix], "sticker_id": "", "after": ""}
		"proof_deck_sticker_count":
			return {"tag": tag, "before": "스티커 카드 %d장 이상 덱%s" % [int(option.get("threshold", 2)), deck_suffix], "sticker_id": "", "after": ""}
		"proof_deck_edition_count":
			return {"tag": tag, "before": "에디션 %d개 이상 덱%s" % [int(option.get("threshold", 1)), deck_suffix], "sticker_id": "", "after": ""}
		"proof_deck_keyword":
			return {"tag": tag, "before": "%s 관련 카드 %d장 이상 덱%s" % [str(option.get("keyword_label", "")), int(option.get("threshold", 2)), deck_suffix], "sticker_id": "", "after": ""}
		"proof_region_wins":
			return {"tag": tag, "before": "이번 지역 전투 %d승 이상" % int(option.get("threshold", 2)), "sticker_id": "", "after": ""}
		"debt_random_debuff":
			return {"tag": tag, "before": "다음 전투 무작위 디버프 %d" % int(option.get("amount", 2)), "sticker_id": "", "after": ""}
		"debt_enemy_strength":
			return {"tag": tag, "before": "다음 전투 적 힘 +%d" % int(option.get("amount", 2)), "sticker_id": "", "after": ""}
		"debt_vision_shrink":
			return {"tag": tag, "before": "포탈 전까지 시야 거리 %d 감소" % int(option.get("amount", 3)), "sticker_id": "", "after": ""}
	return {"tag": tag, "before": "", "sticker_id": "", "after": ""}


static func option_title(option: Dictionary, eval: Dictionary = {}) -> String:
	var parts := option_display_parts(option, eval)
	var sid := str(parts.get("sticker_id", ""))
	if not sid.is_empty():
		var sname := str(Stickers.STICKERS.get(sid, {}).get("name", sid))
		return "%s - %s%s%s" % [parts["tag"], parts["before"], sname, parts["after"]]
	if bool(parts.get("currency", false)):
		return "%s - %s골드 %s" % [parts["tag"], parts["before"], parts["after"]]
	return "%s - %s" % [parts["tag"], parts["before"]]


static func gate_tooltip_summary(gate: Dictionary) -> String:
	var lines: Array[String] = []
	for raw_opt in gate.get("options", []):
		if raw_opt is Dictionary:
			lines.append(option_title(raw_opt as Dictionary))
	return "\n".join(lines)


static func _owned_decks(run_state: Dictionary) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for raw_deck in run_state.get("owned_decks", []):
		if raw_deck is Dictionary:
			list.append(raw_deck as Dictionary)
	return list


static func card_matches_keyword(card: Dictionary, keyword: String) -> bool:
	var desc := str(card.get("description", ""))
	match keyword:
		"dice":
			return str(card.get("effect", "")).begins_with("dice_") or desc.contains("주사위")
		"radiance":
			return desc.contains("광채")
		"forge":
			return card.has("forge_cost") or card.has("forge_costs") or card.has("forge_target_name") \
				or bool(card.get("forge_any", false)) or desc.contains("재련")
		"rule":
			return bool(card.get("rule", false))
	return false


static func card_matches_inventory_option(card: Dictionary, option: Dictionary) -> bool:
	var kind := str(option.get("kind", ""))
	match kind:
		"inv_rare_card":
			return str(card.get("rarity", "")) == "rare"
		"inv_sticker_card":
			return not Stickers.card_sticker_ids(card).is_empty()
		"inv_specific_sticker_card":
			return Stickers.has_sticker(card, str(option.get("sticker_id", "")))
	return false


static func matching_inventory_cards(run_state: Dictionary, option: Dictionary) -> Array[Dictionary]:
	var matches: Array[Dictionary] = []
	for raw_card in run_state.get("inventory_cards", []):
		if raw_card is Dictionary:
			var card: Dictionary = raw_card
			if card_matches_inventory_option(card, option):
				matches.append(card)
	return matches


static func requires_card_selection(option: Dictionary) -> bool:
	return str(option.get("kind", "")).begins_with("inv_")


static func evaluate_option(run_state: Dictionary, option: Dictionary) -> Dictionary:
	var kind := str(option.get("kind", ""))
	match kind:
		"gold":
			var need := int(option.get("amount", 0))
			var have := int(run_state.get("gold", 0))
			return {"ok": have >= need, "status": "보유 %dG / 필요 %dG" % [have, need]}
		"hp":
			var need_hp := int(option.get("amount", 0))
			var have_hp := int(run_state.get("player_hp", 0))
			return {"ok": have_hp > need_hp, "status": "현재 HP %d (지불 후 %d)" % [have_hp, maxi(0, have_hp - need_hp)]}
		"inv_rare_card", "inv_sticker_card", "inv_specific_sticker_card":
			var found := matching_inventory_cards(run_state, option).size()
			return {"ok": found >= 1, "status": "제출 가능 카드 %d장" % found}
		"proof_low_hp":
			var threshold := int(option.get("threshold", 10))
			var cur_hp := int(run_state.get("player_hp", 0))
			return {"ok": cur_hp <= threshold, "status": "현재 HP %d / 기준 %d 이하" % [cur_hp, threshold]}
		"proof_deck_capacity_high":
			var threshold := int(option.get("threshold", 30))
			var best_cap := 0
			var matched_name := ""
			for deck in _owned_decks(run_state):
				var cap := int(deck.get("capacity", 0))
				best_cap = maxi(best_cap, cap)
				if cap >= threshold and matched_name.is_empty():
					matched_name = str(deck.get("name", ""))
			return {"ok": not matched_name.is_empty(), "matched_deck_name": matched_name, "status": "최대 %d장 / 기준 %d장 이상" % [best_cap, threshold]}
		"proof_deck_capacity_low":
			var threshold := int(option.get("threshold", 20))
			var matched_name := ""
			var min_cap := 999
			for deck in _owned_decks(run_state):
				var cap := int(deck.get("capacity", 0))
				min_cap = mini(min_cap, cap)
				if cap <= threshold and matched_name.is_empty():
					matched_name = str(deck.get("name", ""))
			return {"ok": not matched_name.is_empty(), "matched_deck_name": matched_name, "status": "최소 %d장 / 기준 %d장 이하" % [0 if min_cap == 999 else min_cap, threshold]}
		"proof_deck_rare_count":
			var threshold := int(option.get("threshold", 2))
			var best_rare := 0
			var matched_name := ""
			for deck in _owned_decks(run_state):
				var count := 0
				for raw_card in deck.get("cards", []):
					if raw_card is Dictionary and str((raw_card as Dictionary).get("rarity", "")) == "rare":
						count += 1
				best_rare = maxi(best_rare, count)
				if count >= threshold and matched_name.is_empty():
					matched_name = str(deck.get("name", ""))
			return {"ok": not matched_name.is_empty(), "matched_deck_name": matched_name, "status": "최대 %d장 / 기준 %d장" % [best_rare, threshold]}
		"proof_deck_sticker_count":
			var threshold := int(option.get("threshold", 2))
			var best_stk := 0
			var matched_name := ""
			for deck in _owned_decks(run_state):
				var count := 0
				for raw_card in deck.get("cards", []):
					if raw_card is Dictionary and not Stickers.card_sticker_ids(raw_card as Dictionary).is_empty():
						count += 1
				best_stk = maxi(best_stk, count)
				if count >= threshold and matched_name.is_empty():
					matched_name = str(deck.get("name", ""))
			return {"ok": not matched_name.is_empty(), "matched_deck_name": matched_name, "status": "최대 %d장 / 기준 %d장" % [best_stk, threshold]}
		"proof_deck_edition_count":
			var threshold := int(option.get("threshold", 1))
			var best_ed := 0
			var matched_name := ""
			for deck in _owned_decks(run_state):
				var ed_count := (deck.get("editions", []) as Array).size()
				best_ed = maxi(best_ed, ed_count)
				if ed_count >= threshold and matched_name.is_empty():
					matched_name = str(deck.get("name", ""))
			return {"ok": not matched_name.is_empty(), "matched_deck_name": matched_name, "status": "최대 %d개 / 기준 %d개" % [best_ed, threshold]}
		"proof_deck_keyword":
			var kw := str(option.get("keyword", ""))
			var threshold := int(option.get("threshold", 2))
			var best_kw := 0
			var matched_name := ""
			for deck in _owned_decks(run_state):
				var count := 0
				for raw_card in deck.get("cards", []):
					if raw_card is Dictionary and card_matches_keyword(raw_card as Dictionary, kw):
						count += 1
				best_kw = maxi(best_kw, count)
				if count >= threshold and matched_name.is_empty():
					matched_name = str(deck.get("name", ""))
			return {"ok": not matched_name.is_empty(), "matched_deck_name": matched_name, "status": "최대 %d장 / 기준 %d장" % [best_kw, threshold]}
		"proof_region_wins":
			var wins := int(run_state.get("region_battle_wins", 0))
			var threshold := int(option.get("threshold", 2))
			return {"ok": wins >= threshold, "status": "현재 %d승 / 기준 %d승" % [wins, threshold]}
		"debt_random_debuff":
			var cur := int(run_state.get("gate_next_battle_debuffs", 0))
			return {"ok": true, "status": "현재 중첩 %d회 → %d회" % [cur, cur + 1]}
		"debt_enemy_strength":
			var cur_str := int(run_state.get("gate_next_battle_enemy_strength", 0))
			var add_str := int(option.get("amount", 2))
			return {"ok": true, "status": "다음 전투 적 힘 +%d → +%d" % [cur_str, cur_str + add_str]}
		"debt_vision_shrink":
			var cur_pen := int(run_state.get("gate_vision_penalty", 0))
			var cur_rad := maxi(1, 6 - cur_pen)
			var next_rad := maxi(1, 6 - (cur_pen + int(option.get("amount", 3))))
			return {"ok": true, "status": "시야 거리 %d → %d (포탈 전까지)" % [cur_rad, next_rad]}
	return {"ok": false, "status": ""}


static func apply_option(run_state: Dictionary, option: Dictionary, selected_card_id: int = -1) -> bool:
	var eval := evaluate_option(run_state, option)
	if not bool(eval.get("ok", false)):
		return false
	var kind := str(option.get("kind", ""))
	match kind:
		"gold":
			run_state["gold"] = maxi(0, int(run_state.get("gold", 0)) - int(option.get("amount", 0)))
			return true
		"hp":
			run_state["player_hp"] = maxi(1, int(run_state.get("player_hp", 1)) - int(option.get("amount", 0)))
			return true
		"inv_rare_card", "inv_sticker_card", "inv_specific_sticker_card":
			var inv: Array = run_state.get("inventory_cards", [])
			for idx in range(inv.size()):
				var card: Dictionary = inv[idx]
				if int(card.get("id", -1)) == selected_card_id and card_matches_inventory_option(card, option):
					inv.remove_at(idx)
					run_state["inventory_cards"] = inv
					return true
			return false
		"proof_low_hp", "proof_deck_capacity_high", "proof_deck_capacity_low", \
				"proof_deck_rare_count", "proof_deck_sticker_count", "proof_deck_edition_count", \
				"proof_deck_keyword", "proof_region_wins":
			return true
		"debt_random_debuff":
			run_state["gate_next_battle_debuffs"] = int(run_state.get("gate_next_battle_debuffs", 0)) + 1
			return true
		"debt_enemy_strength":
			run_state["gate_next_battle_enemy_strength"] = int(run_state.get("gate_next_battle_enemy_strength", 0)) + int(option.get("amount", 0))
			return true
		"debt_vision_shrink":
			run_state["gate_vision_penalty"] = int(run_state.get("gate_vision_penalty", 0)) + int(option.get("amount", 3))
			return true
	return false
