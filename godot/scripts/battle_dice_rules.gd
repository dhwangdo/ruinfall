extends RefCounted
class_name PortBattleDiceRules

const BASE_CAPACITY := 6
const BIG_POCKET_BONUS := 4
const MIN_FACE := 1
const MAX_FACE := 20
const REQUIRED_CARD_FACES := {
	"dice_palm_reading": 10,
	"dice_collapse_ray": 15,
	"dice_godsend": 16,
	"dice_critical": 17,
	"dice_catastrophe": 18,
	"dice_echo": MAX_FACE,
}


static func capacity(state: Dictionary) -> int:
	return BASE_CAPACITY + (BIG_POCKET_BONUS if state.get("deck_editions", []).has("bigPocket") else 0)


static func has_ace(state: Dictionary) -> bool:
	return state.get("deck_editions", []).has("ace")


static func has_arcana(state: Dictionary) -> bool:
	return state.get("deck_editions", []).has("arcana")


static func effective_value(state: Dictionary, raw_value: int) -> int:
	if raw_value == MIN_FACE and has_ace(state):
		return MAX_FACE
	return clampi(raw_value, MIN_FACE, MAX_FACE)


static func _next_rng(state: Dictionary) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(state.get("battle_seed", 0)) + 9876543
	if state.has("dice_random_state"):
		rng.state = int(state["dice_random_state"])
	return rng


static func _roll(rng: RandomNumberGenerator, state: Dictionary) -> int:
	var value := rng.randi_range(MIN_FACE, MAX_FACE)
	if state.get("blessings", []).has("extreme"):
		while value >= 8 and value <= 12:
			value = rng.randi_range(MIN_FACE, MAX_FACE)
	return value


static func _ammo(state: Dictionary, face: int) -> void:
	if state.get("blessings", []).has("ammo"):
		state.get_or_add("ammo_hits", []).append(effective_value(state, face))


static func roll_die_value(state: Dictionary) -> int:
	var rng := _next_rng(state)
	var chosen := _roll(rng, state)
	for rule_card in state.get("active_rule_cards", []):
		if rule_card.get("effect", "") != "dice_rig_fate":
			continue
		var rolled := _roll(rng, state)
		if effective_value(state, rolled) > effective_value(state, chosen):
			chosen = rolled
	state["dice_random_state"] = rng.state
	return chosen


static func record_roll(view: Variant, face: int) -> void:
	if view is Dictionary:
		if not view.has("dice_rolls"):
			view["dice_rolls"] = []
		view["dice_rolls"].append(face)


static func gain_die(state: Dictionary, fixed_value: int = -1, view: Variant = null) -> Dictionary:
	var raw_val := clampi(fixed_value, MIN_FACE, MAX_FACE) if fixed_value >= MIN_FACE else roll_die_value(state)
	var dice: Array = state.get("dice", [])
	var cap := capacity(state)
	var gained := dice.size() < cap or has_arcana(state)
	var dropped := -1
	if gained and state.get("blessings", []).has("laplace") and state.get("laplace_turn", 0) != state.turn:
		raw_val = 20
		state.laplace_turn = state.turn
	if fixed_value < MIN_FACE:
		_ammo(state, raw_val)
	if gained:
		dice.append(raw_val)
		state["dice"] = dice
		record_roll(view, effective_value(state, raw_val))
		if dice.size() > cap:
			dropped = int(dice.pop_at(find_lowest_index(state)))
	return {
		"gained": gained,
		"value": raw_val,
		"effective": effective_value(state, raw_val),
		"discarded_lowest": dropped,
	}


static func gain_dice(state: Dictionary, count: int, view: Variant = null) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for _i in range(maxi(0, count)):
		results.append(gain_die(state, -1, view))
	return results


static func find_lowest_index(state: Dictionary, exclude_index: int = -1) -> int:
	var dice: Array = state.get("dice", [])
	if dice.is_empty():
		return -1
	var best_idx := -1
	var best_eff := MAX_FACE + 1
	for i in range(dice.size()):
		if i == exclude_index and dice.size() > 1:
			continue
		var eff := effective_value(state, int(dice[i]))
		if eff < best_eff:
			best_eff = eff
			best_idx = i
	return best_idx


static func find_highest_index(state: Dictionary, exclude_index: int = -1) -> int:
	var dice: Array = state.get("dice", [])
	if dice.is_empty():
		return -1
	var best_idx := -1
	var best_eff := -1
	for i in range(dice.size()):
		if i == exclude_index and dice.size() > 1:
			continue
		var eff := effective_value(state, int(dice[i]))
		if eff > best_eff:
			best_eff = eff
			best_idx = i
	return best_idx


static func find_lowest_qualifying_index(state: Dictionary, min_effective: int) -> int:
	var dice: Array = state.get("dice", [])
	var best_idx := -1
	var best_eff := MAX_FACE + 1
	for i in range(dice.size()):
		var eff := effective_value(state, int(dice[i]))
		if eff >= min_effective and eff < best_eff:
			best_eff = eff
			best_idx = i
	return best_idx


static func consume_qualifying(state: Dictionary, min_effective: int) -> Dictionary:
	var idx := find_lowest_qualifying_index(state, min_effective)
	if idx < 0:
		return {"consumed": false, "value": 0, "effective": 0}
	var dice: Array = state.get("dice", [])
	var raw := int(dice.pop_at(idx))
	state["dice"] = dice
	return {"consumed": true, "value": raw, "effective": effective_value(state, raw)}


static func has_required_dice(state: Dictionary, card: Dictionary) -> bool:
	var effect := str(card.get("effect", ""))
	if REQUIRED_CARD_FACES.has(effect):
		return find_lowest_qualifying_index(state, REQUIRED_CARD_FACES[effect]) >= 0
	if effect == "dice_fusion":
		var total := _fusion_total(state)
		return total > 0 and total <= MAX_FACE
	if effect == "dice_polarize":
		return state.get("dice", []).size() >= 2
	if effect == "dice_armor":
		return not state.get("dice", []).is_empty()
	return true


static func consume_card_die(state: Dictionary, effect: String) -> Dictionary:
	return consume_qualifying(state, REQUIRED_CARD_FACES[effect])


static func discard_lowest(state: Dictionary) -> Dictionary:
	var idx := find_lowest_index(state)
	if idx < 0:
		return {"discarded": false, "value": 0, "effective": 0}
	var dice: Array = state.get("dice", [])
	var raw := int(dice.pop_at(idx))
	state["dice"] = dice
	return {"discarded": true, "value": raw, "effective": effective_value(state, raw)}


static func consume_all(state: Dictionary) -> Array[int]:
	var dice: Array = state.get("dice", [])
	var values: Array[int] = []
	for raw in dice:
		values.append(effective_value(state, int(raw)))
	values.sort()
	values.reverse()
	state["dice"] = []
	return values


static func _fusion_total(state: Dictionary) -> int:
	var dice: Array = state.get("dice", [])
	if dice.size() < 2:
		return 0
	var total := 0
	for raw in dice:
		total += effective_value(state, int(raw))
	return total


static func fuse_if_at_most_20(state: Dictionary) -> Dictionary:
	var total := _fusion_total(state)
	var count: int = state.get("dice", []).size()
	if total == 0 or total > MAX_FACE:
		return {"fused": false, "value": total, "count": count}
	state["dice"] = [total]
	return {"fused": true, "value": total, "count": count}


static func polarize(state: Dictionary) -> Dictionary:
	var dice: Array = state.get("dice", [])
	if dice.size() < 2:
		return {"applied": false}
	var low_idx := find_lowest_index(state)
	var high_idx := find_highest_index(state, low_idx)
	if low_idx < 0 or high_idx < 0 or low_idx == high_idx:
		return {"applied": false}
	var low_before := effective_value(state, int(dice[low_idx]))
	var high_before := effective_value(state, int(dice[high_idx]))
	var low_after := maxi(MIN_FACE, low_before - 3)
	var high_after := mini(MAX_FACE, high_before + 3)
	dice[low_idx] = low_after
	dice[high_idx] = high_after
	state["dice"] = dice
	return {
		"applied": true,
		"low_before": low_before,
		"low_after": effective_value(state, low_after),
		"high_before": high_before,
		"high_after": effective_value(state, high_after),
	}


static func boost_highest(state: Dictionary, amount: int) -> Dictionary:
	var high_idx := find_highest_index(state)
	if high_idx < 0:
		return {"applied": false}
	var dice: Array = state.get("dice", [])
	var before := effective_value(state, int(dice[high_idx]))
	var after := mini(MAX_FACE, before + amount)
	dice[high_idx] = after
	state["dice"] = dice
	return {"applied": true, "before": before, "after": after}


static func boost_random(state: Dictionary, amount: int) -> bool:
	var dice: Array = state.get("dice", [])
	if dice.is_empty():
		return false
	var rng := _next_rng(state)
	var index := rng.randi_range(0, dice.size() - 1)
	state["dice_random_state"] = rng.state
	dice[index] = mini(MAX_FACE, effective_value(state, int(dice[index])) + amount)
	return true


static func reroll_all(state: Dictionary) -> Array[int]:
	var dice: Array = state.get("dice", [])
	var next_dice: Array = []
	var results: Array[int] = []
	for _i in range(dice.size()):
		var rolled := roll_die_value(state)
		_ammo(state, rolled)
		next_dice.append(rolled)
		results.append(effective_value(state, rolled))
	state["dice"] = next_dice
	return results


static func flip_lowest(state: Dictionary) -> Dictionary:
	var low_idx := find_lowest_index(state)
	if low_idx < 0:
		return {"applied": false}
	var dice: Array = state.get("dice", [])
	var before := effective_value(state, int(dice[low_idx]))
	var flipped := clampi(21 - before, MIN_FACE, MAX_FACE)
	dice[low_idx] = flipped
	state["dice"] = dice
	return {"applied": true, "before": before, "after": effective_value(state, flipped)}


static func sorted_display_entries(state: Dictionary) -> Array[Dictionary]:
	var dice: Array = state.get("dice", [])
	var entries: Array[Dictionary] = []
	var ace := has_ace(state)
	for raw in dice:
		var raw_val := int(raw)
		var eff_val := effective_value(state, raw_val)
		entries.append({
			"raw": raw_val,
			"effective": eff_val,
			"ace_boosted": ace and raw_val == MIN_FACE,
		})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["effective"]) != int(b["effective"]):
			return int(a["effective"]) > int(b["effective"])
		return int(a["raw"]) > int(b["raw"])
	)
	return entries
