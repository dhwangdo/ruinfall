extends RefCounted
class_name PortBattleCardPreview

const BattleRules = preload("res://scripts/battle_rules.gd")
const CardUse = preload("res://scripts/card_use.gd")
const TARGET_FROM_STATE := -2

const FIXED_DEFENSE_VALUES := {
	"iron_wave": 5,
	"water_wave": 5,
}

static var _attack_pattern: RegEx
static var _defense_pattern: RegEx


static func describe(card: Dictionary, source: String, state: Dictionary, target_index: int = TARGET_FROM_STATE) -> String:
	if card.get("effect") == "kaleidoscope":
		return _preview_facets(card, source, state, _selected_index(state, target_index))
	var result := source
	if CardUse.is_attack(card) and result.contains("피해를"):
		result = _preview_attack_text(card, result, state, target_index)
	if CardUse.grants_base_block(card) and result.contains("방어"):
		result = _preview_defense_text(card, result, state)
	return result


static func _preview_facets(card: Dictionary, source: String, state: Dictionary, target: int) -> String:
	var lines := source.split("\n")
	var preview := state.duplicate(false)
	var enemies: Array = state.get("enemies", []).duplicate(true)
	preview["enemies"] = enemies
	for i in mini(card.facets.size(), lines.size()):
		match card.facets[i]:
			"hit", "sweep":
				var base := 5 if card.facets[i] == "hit" else 3
				var damage := _damage_per_hit_for_base(card, preview, base, target)
				lines[i] = lines[i].replace(str(base), str(damage))
			"block":
				var block := 5 + int(preview.get("agility", 0)) + BattleRules.hand_stat_bonus_delta(preview)
				lines[i] = lines[i].replace("5", str(maxi(0, block)))
			"strength", "agility":
				var stat: String = card.facets[i]
				preview[stat] = int(preview.get(stat, 0)) + 1
			"vulnerable":
				if target >= 0 and target < enemies.size():
					enemies[target].vulnerable = int(enemies[target].get("vulnerable", 0)) + 1
	return "\n".join(lines)


static func _preview_attack_text(card: Dictionary, source: String, state: Dictionary, target_index: int) -> String:
	var effect := str(card.get("effect", ""))
	if effect in ["exploit_opening", "guillotine"]:
		var selected_index := _selected_index(state, target_index)
		var base_val := int(card.get("value", 11))
		var normal_damage := _damage_per_hit_for_base(card, state, base_val, selected_index)
		var bonus_damage := _damage_per_hit_for_base(card, state, base_val * 2, selected_index)
		var split := source.split("\n", true, 1)
		split[0] = split[0].replace("피해를 %d 줍니다." % base_val, "피해를 %d 줍니다." % normal_damage)
		if split.size() > 1:
			split[1] = split[1].replace("피해를 %d 줍니다." % (base_val * 2), "피해를 %d 줍니다." % bonus_damage)
		return "\n".join(split)
	var damage := _damage_per_hit(card, state, target_index)
	if effect == "shield_bash":
		var damage_label := "{damage}피해" if source.contains("{damage}") else "피해"
		return source.replace("피해를 줍니다.", "피해를 줍니다. (%s를 %d 줍니다.)" % [damage_label, damage])
	if _attack_pattern == null:
		_attack_pattern = RegEx.create_from_string("피해를\\s*\\d+")
	return _attack_pattern.sub(source, "피해를 %d" % damage, false)


static func _damage_per_hit(card: Dictionary, state: Dictionary, target_index: int = TARGET_FROM_STATE) -> int:
	var effect := str(card.get("effect", ""))
	var base_damage := int(card.get("value", 0))
	if effect == "radiance":
		base_damage = BattleRules._compute_card_base_damage(state, card, effect)
	elif effect == "shield_bash":
		base_damage = maxi(0, int(state.get("player_block", 0)))
	return _damage_per_hit_for_base(card, state, base_damage, _selected_index(state, target_index))


static func _selected_index(state: Dictionary, target_index: int) -> int:
	return int(state.get("preview_target_enemy_index", -1)) if target_index == TARGET_FROM_STATE else target_index


static func _damage_per_hit_for_base(card: Dictionary, state: Dictionary, base_damage: int, selected_index: int) -> int:
	var player_weak := maxi(0, int(state.get("player_weak", 0)) - int(card.get("remove_player_debuffs", {}).get("weak", 0)))
	if selected_index >= 0 and selected_index < state.get("enemies", []).size():
		return BattleRules.preview_attack_hit(state, selected_index, base_damage, player_weak)
	var strength := int(state.get("strength", 0)) + BattleRules.hand_stat_bonus_delta(state)
	var raw_damage := base_damage + strength
	return BattleRules.StatusRules.attack_damage(
		raw_damage,
		player_weak,
		0,
		bool(state.get("double_next_attack_damage", false))
	)


static func _preview_defense_text(card: Dictionary, source: String, state: Dictionary) -> String:
	var effect := str(card.get("effect", ""))
	var base_value := int(card.get("block_value", FIXED_DEFENSE_VALUES.get(effect, BattleRules.base_card_block(state, card))))
	var multiplier := float(state.get("defense_multiplier", 1.0))
	var agility := int(state.get("agility", 0)) + BattleRules.hand_stat_bonus_delta(state)
	var defense := maxi(0, int(floor(float(base_value + agility) * multiplier)))
	if effect in ["last_card_guard", "hold_formation", "star_fortress", "dice_armor"]:
		if not BattleRules.has_play_resources(state, card):
			return source
		return source + " (방어 %d)" % defense
	if _defense_pattern == null:
		_defense_pattern = RegEx.create_from_string("(방어를)\\s*\\d+")
	var matches := _defense_pattern.search_all(source)
	if matches.is_empty():
		return source
	var additional_defense := defense
	if effect == "dice_safety_net":
		var bonus := int(card.get("bonus_block", 0))
		var total_defense := maxi(0, int(floor(float(base_value + agility + bonus) * multiplier)))
		additional_defense = total_defense - defense
	var result := source
	for match_index in range(matches.size() - 1, -1, -1):
		var matched: RegExMatch = matches[match_index]
		var prefix := str(matched.get_string(1))
		var amount := defense if match_index == 0 else additional_defense
		result = result.substr(0, matched.get_start()) + prefix + " " + str(amount) + result.substr(matched.get_end())
	return result
