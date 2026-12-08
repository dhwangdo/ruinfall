extends RefCounted
class_name PortBattleCardPreview

const BattleRules = preload("res://scripts/battle_rules.gd")
const CardUse = preload("res://scripts/card_use.gd")
const TARGET_FROM_STATE := -2

const DEFENSE_EFFECTS := [
	"defend", "scale_armor", "deflect", "star_guard",
	"iron_wave", "iron_song", "water_wave",
	"suppression",
]
const FIXED_DEFENSE_VALUES := {
	"iron_wave": 5,
	"water_wave": 5,
}

static var _attack_pattern: RegEx
static var _defense_pattern: RegEx


static func describe(card: Dictionary, source: String, state: Dictionary, target_index: int = TARGET_FROM_STATE) -> String:
	var result := source
	var effect := str(card.get("effect", ""))
	if CardUse.is_attack(card) and result.contains("피해를"):
		result = _preview_attack_text(card, result, state, target_index)
	if (DEFENSE_EFFECTS.has(effect) or bool(card.get("grants_block", false))) and result.contains("방어"):
		result = _preview_defense_text(card, result, state)
	return result


static func _preview_attack_text(card: Dictionary, source: String, state: Dictionary, target_index: int) -> String:
	var effect := str(card.get("effect", ""))
	if effect == "exploit_opening":
		var selected_index := _selected_index(state, target_index)
		var base_val := int(card.get("value", 11))
		var normal_damage := _damage_per_hit_for_base(card, state, base_val, selected_index)
		var bonus_damage := _damage_per_hit_for_base(card, state, base_val * 2, selected_index)
		var result := source.replace("피해를 %d 줍니다." % base_val, "피해를 %d 줍니다." % normal_damage)
		return result.replace("피해를 %d 줍니다." % (base_val * 2), "피해를 %d 줍니다." % bonus_damage)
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
		base_damage = 4 + maxi(0, int(state.get("radiance_played_this_turn", 0))) * 4 + (3 if state.get("deck_editions", []).has("sharpLight") else 0)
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
	var base_value := int(card.get("block_value", FIXED_DEFENSE_VALUES.get(effect, card.get("value", 0))))
	if not bool(card.get("grants_block", false)) and not FIXED_DEFENSE_VALUES.has(effect) and effect not in [
		"defend", "scale_armor", "deflect", "star_guard", "iron_song",
	]:
		return source
	var multiplier := float(state.get("defense_multiplier", 1.0))
	var agility := int(state.get("agility", 0)) + BattleRules.hand_stat_bonus_delta(state)
	var defense := maxi(0, int(floor(float(base_value + agility) * multiplier)))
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
