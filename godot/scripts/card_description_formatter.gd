extends RefCounted
class_name PortCardDescriptionFormatter

const BattleCardPreview = preload("res://scripts/battle_card_preview.gd")
const CardCatalog = preload("res://scripts/card_catalog.gd")
const CardKeywords = preload("res://scripts/card_keywords.gd")
const CardUse = preload("res://scripts/card_use.gd")

static var _forge_condition: RegEx


static func format(card: Dictionary, battle_state: Dictionary = {}, use_battle_context: bool = false) -> String:
	return CardKeywords.plain_text(format_markup(card, battle_state, use_battle_context))


static func format_compact(card: Dictionary) -> String:
	return CardKeywords.plain_text(format_markup(card, {}, false, true))


static func format_markup(card: Dictionary, battle_state: Dictionary = {}, use_battle_context: bool = false, compact: bool = false) -> String:
	var description := str(card.get("description", ""))
	# Saved cards can retain old copy, so current catalog descriptions are normalized below.
	var effect := str(card.get("effect", ""))
	if effect == "egg":
		description += "\n(%d/%d)" % [int(card.get("value", 0)), CardCatalog.EGG_HATCH_TURNS]
	if effect == "hunting_journal":
		description = CardCatalog.EventRules.JOURNAL_DESCRIPTION % [card.value, CardCatalog.EventRules.JOURNAL_GAIN]
	if effect in ["strategy_book", "obsidian_dagger", "combat_manual", "exchange", "dice_golden_die", "dice_gambling", "dice_wheel"]:
		var source_cards: Array = CardCatalog.RARE_CARDS
		if effect in ["exchange", "combat_manual", "dice_golden_die", "dice_gambling", "dice_wheel"]:
			source_cards = CardCatalog.SPECIAL_CARDS
		for blueprint in source_cards:
			if str(blueprint.get("effect", "")) == effect:
				description = str(blueprint.get("description", description))
				break
	if effect == "dice_golden_die" and bool(card.get("forged", card.get("upgraded", false))):
		description = description.replace("12[16]", "16")
	if effect == "iron_song" and bool(card.get("forged", card.get("upgraded", false))):
		description = description.replace("다음 턴[과 다다음 턴]", "다음 턴과 다다음 턴")
	if card.has("upgraded_draw") and bool(card.get("forged", card.get("upgraded", false))):
		description = description.replace("%d[%d]장" % [int(card["draw"]), int(card["upgraded_draw"])], "%d장" % int(card["upgraded_draw"]))
	if effect == "obsidian_dagger":
		var completed_forges: Array = card.get("forge_costs_completed", [])
		var hits := 1 + completed_forges.size()
		if hits > 1:
			description = description.replace(
				"피해를 %d 줍니다." % int(card.get("value", 10)),
				"피해를 %d씩 %d번 줍니다." % [int(card.get("value", 11)), hits]
			)
			description += "\n{forge_done}재련됨."
		var remaining := CardUse.MAX_OBSIDIAN_FORGES - completed_forges.size()
		if remaining > 0:
			description += "\n{forge}재련 x%d: [공격 카드]" % remaining
	elif bool(card.get("forged", false)):
		if effect == "double_hit":
			description = description.replace("1[2]번", "2번")
			description = description.replace("[한 번 더 공격합니다.]", "한 번 더 공격합니다.")
		elif effect == "spinning_slash":
			description = description.replace("[모든 적을 공격합니다.]", "모든 적을 공격합니다.")
		elif effect == "exchange":
			description = description.replace("\n[밑패와 비용을 교환합니다.]", "").replace("[밑패와 비용을 교환합니다.]", "")
		if card.has("upgraded_value"):
			var base_value := int(card.get("value", 0))
			var forged_value := int(card.get("upgraded_value", base_value))
			description = description.replace("%d[%d]" % [base_value, forged_value], str(forged_value))
	elif effect == "double_hit" and not compact:
		description = description.replace("씩 1[2]번 줍니다.", " 줍니다.\n[한 번 더 공격합니다.]")
	description = _star_gain_description(card, description)
	if use_battle_context:
		# File/hand cards show ordinary damage. Enemy-specific mitigation belongs
		# only to the temporary drag preview built while pointing at that enemy.
		description = BattleCardPreview.describe(card, description, battle_state, -1)
	if bool(card.get("token", false)) and not description.contains("{token}토큰."):
		description += "\n{token}토큰."
	if bool(card.get("retain", false)) and not description.contains("{retain}보존."):
		description += " {retain}보존."
	if str(card.get("rarity", "")) == "permanent" and not description.contains("{permanent}영구 소멸."):
		description += "\n{permanent}영구 소멸."
	return _add_rule_marker(card, _append_forge_description(card, description))


static func _append_forge_description(card: Dictionary, description: String) -> String:
	var effect := str(card.get("effect", ""))
	if effect in ["obsidian_dagger", "astronomy_research", "necromancy_research", "mass_deal"]:
		return description
	if bool(card.get("forged", false)):
		if _forge_condition == null:
			_forge_condition = RegEx.create_from_string("\\n?(?:\\{forge\\})?재련:[^\\n]*")
		return _forge_condition.sub(description, "") + "\n{forge_done}재련됨."
	if description.contains("{forge}재련:"):
		return description
	var requirement := ""
	if card.has("forge_cost"):
		requirement = "%d코스트" % int(card["forge_cost"])
	elif card.has("forge_costs"):
		var costs: Array[String] = []
		for cost in card["forge_costs"]:
			costs.append(str(cost))
		requirement = " 또는 ".join(costs) + "코스트"
	elif card.has("forge_target_name"):
		requirement = str(card["forge_target_name"])
	elif effect == "exchange":
		requirement = "비용이 있는 카드"
	elif bool(card.get("forge_any", false)):
		requirement = "아무거나"
	match requirement:
		"사용 불가 카드": requirement = "{unusable}사용 불가 카드"
		"소멸 카드": requirement = "{exhaust}소멸 카드"
	return description if requirement.is_empty() else description + "\n{forge}재련: [%s]" % requirement


static func _star_gain_description(card: Dictionary, fallback: String) -> String:
	var effect := str(card.get("effect", ""))
	var amount := maxi(0, int(card.get("value", 0)))
	var draw_count := maxi(0, int(card.get("draw", 0)))
	match effect:
		"ruler_compass":
			var ruler_text := "{damage}피해를 %d 줍니다.\n{star}★을 얻습니다." % int(card.get("value", 0))
			if draw_count > 0:
				ruler_text += "\n카드를 %d장 뽑습니다." % draw_count
			return ruler_text
		"battle_plan":
			var parts := PackedStringArray()
			if amount > 0:
				parts.append("%s을 얻습니다." % "{star}★".repeat(amount))
			if draw_count > 0:
				parts.append("카드를 %d장 뽑습니다." % draw_count)
			return "\n".join(parts)
		"nebula":
			return "{radiance}광채 1장을 얻습니다.\n{star}★{star}★을 얻습니다."
		"starlight":
			return "%s을 얻습니다." % "{star}★".repeat(amount)
		"star_guard", "star_ark":
			return fallback.replace("★를 1 얻습니다", "★을 얻습니다")
		"super_strategist":
			var parts := PackedStringArray()
			if amount > 0:
				parts.append("%s을 얻습니다." % "{star}★".repeat(amount))
			if draw_count > 0:
				parts.append("카드를 %d장 뽑습니다." % draw_count)
			if bool(card.get("exhaust", false)):
				parts.append("{exhaust}소멸.")
			return "\n".join(parts)
	return fallback


static func _add_rule_marker(card: Dictionary, description: String) -> String:
	if not bool(card.get("rule", false)) or description.contains("{rule}룰."):
		return description
	var marker := "{rule}룰.\u00a0"
	if str(card.get("effect", "")) in ["mass_deal", "evolution_theory", "sturdy_stance", "steel_storm"]:
		var split_at := description.find("\n")
		if split_at >= 0:
			return description.substr(0, split_at + 1) + marker + description.substr(split_at + 1)
	return marker + description
