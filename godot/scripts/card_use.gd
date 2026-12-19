extends RefCounted

enum Role { ATTACK, DEFENSE, SKILL, RULE }

const MAX_OBSIDIAN_FORGES := 99
const FORGE_ROLES := {
	"공격 카드": Role.ATTACK, "방어 카드": Role.DEFENSE, "스킬 카드": Role.SKILL, "룰 카드": Role.RULE,
}

const UNPLAYABLE := "unplayable"
const TARGETED := "targeted"
const UNTARGETED := "untargeted"
const MODES := [UNPLAYABLE, TARGETED, UNTARGETED]
const EXECUTION_EFFECTS := ["death_sentence", "gate_key"]
const LEGACY_UNPLAYABLE_EFFECTS := [
	"slime", "soil", "rock", "combat_manual", "grimoire", "beetle_talisman", "wolf_talisman", "turtle_talisman", "saeongjima",
]
const ATTACK_EFFECTS := [
	"radiance", "sweep", "double_hit", "magic_strike", "shockwave", "meteor", "hydra",
]
const UNTARGETED_ATTACK_EFFECTS := [
	"shockwave", "sweep", "divine_wrath", "odin_spear", "meteor", "hydra", "magic_strike", "dice_all_in",
]


static func mode(card: Dictionary) -> String:
	if card.is_empty():
		return UNPLAYABLE
	var effect := str(card.get("effect", ""))
	if effect == "sand_toss" or (effect == "spinning_slash" and bool(card.get("forged", card.get("upgraded", false)))):
		if not card.is_read_only():
			card["use_mode"] = UNTARGETED
		return UNTARGETED
	var stored := str(card.get("use_mode", ""))
	if MODES.has(stored):
		return stored
	# Compatibility for old saves. New catalog entries declare use_mode directly.
	var resolved := UNTARGETED
	if not bool(card.get("playable", true)) or LEGACY_UNPLAYABLE_EFFECTS.has(effect):
		resolved = UNPLAYABLE
	elif effect in ["scale_armor", "spinning_slash"]:
		resolved = TARGETED
	elif is_attack(card):
		resolved = UNTARGETED if UNTARGETED_ATTACK_EFFECTS.has(effect) else TARGETED
	if not card.is_read_only():
		card["use_mode"] = resolved
	return resolved


static func is_attack(card: Dictionary) -> bool:
	return str(card.get("kind", "")) == "strike" or ATTACK_EFFECTS.has(str(card.get("effect", "")))


# Presentation only. Range, hit count and damage rules do not determine the sound.
static func attack_family(card: Dictionary) -> String:
	match card.get("effect", ""):
		"radiance", "solar_fragment", "magic_strike", "shockwave", "meteor", "divine_wrath", "dice_collapse_ray", "kaleidoscope", \
				"death_sentence", "exchange", "dice_all_in":
			return "magic"
		"strike", "double_hit":
			# Basic slash and flurry share effects with charges and the bronze mace.
			if card.get("basic_role") == "attack" or card.get("rarity") == "basic" or card.get("name") in ["베기", "기초 연격"]:
				return "slash"
		"sweep", "spinning_slash", "silver_sword", "obsidian_dagger", "hornet_swarm_dagger", \
				"guillotine", "five_hit", "brave_strike", "breakthrough_finish", "exploit_opening", \
				"dice_twin_fangs", "blood_struggle", "hunting_journal", "ruler_compass", "dice_throw", "dice_lucky_punch":
			return "slash"
	return "impact"


static func grants_base_block(card: Dictionary) -> bool:
	return bool(card.get("grants_block", false)) or card.get("effect") in [
		"defend", "scale_armor", "deflect", "star_guard", "iron_song", "iron_wave", "water_wave",
	]


# Keep the marker, display order and forge eligibility in sync for hybrid cards.
static func role(card: Dictionary) -> Role:
	if bool(card.get("rule", false)):
		return Role.RULE
	if is_attack(card):
		return Role.ATTACK
	if grants_base_block(card):
		return Role.DEFENSE
	return Role.SKILL


# The preview passes base cost. Combat supplies the current effective cost.
static func matches_forge_target(moving: Dictionary, target: Dictionary, target_cost: int) -> bool:
	if target.is_empty():
		return false
	if moving.get("effect") == "obsidian_dagger":
		return moving.get("forge_costs_completed", []).size() < MAX_OBSIDIAN_FORGES and role(target) == Role.ATTACK
	if moving.get("forged", false):
		return false
	if moving.get("effect") == "exchange":
		return moving.has("cost") and target.has("cost")
	if moving.get("forge_any", false):
		return true
	if moving.get("forge_at_least", false):
		return target.has("cost") and target_cost >= int(moving["forge_cost"])
	if moving.has("forge_cost") or moving.has("forge_costs"):
		return target.has("cost") and (moving.get("forge_cost") == target_cost \
			or moving.get("forge_costs", []).has(target_cost))
	var requirement := str(moving.get("forge_target_name", ""))
	if FORGE_ROLES.has(requirement):
		return role(target) == FORGE_ROLES[requirement]
	match requirement:
		"소멸 카드":
			return bool(target.get("exhaust", false))
		"사용 불가 카드":
			return not is_playable(target)
		_:
			return not requirement.is_empty() and requirement == str(target.get("name", ""))


static func is_playable(card: Dictionary) -> bool:
	return mode(card) != UNPLAYABLE


static func requires_target(card: Dictionary) -> bool:
	return mode(card) == TARGETED
