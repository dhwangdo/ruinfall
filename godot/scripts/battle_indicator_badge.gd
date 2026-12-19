extends RefCounted

const TooltipBindings = preload("res://scripts/tooltip_bindings.gd")
const StatusRules = preload("res://scripts/battle_status_rules.gd")
const BattleRules = preload("res://scripts/battle_rules.gd")
const Editions = preload("res://scripts/deck_editions.gd")
const POSITIVE := Color("#78ed99")
const NEGATIVE := Color("#ff6577")

const ICONS := {
	"placeholder_buff": preload("res://assets/ui/status/placeholder_buff.svg"),
	"placeholder_debuff": preload("res://assets/ui/status/placeholder_debuff.svg"),
	"relic": preload("res://assets/ui/status/relic.svg"),
	"sand_cleanse": preload("res://assets/ui/status/sand_cleanse.svg"),
	"treasure": preload("res://assets/ui/status/treasure.svg"),
	"mirage": preload("res://assets/ui/status/mirage.svg"),
	"pack_hunt": preload("res://assets/ui/status/pack_hunt.svg"),
	"escort": preload("res://assets/ui/status/escort.svg"),
	"chains": preload("res://assets/ui/status/chains.svg"),
	"execution": preload("res://assets/ui/status/execution.svg"),
	"tyrant": preload("res://assets/ui/status/tyrant.svg"),
	"twin_sovereigns": preload("res://assets/ui/status/twin_sovereigns.svg"),
	"shield_bash": preload("res://assets/ui/status/shield_bash.svg"),
	"last_throes": preload("res://assets/ui/status/last_throes.svg"),
	"rule_recycling": preload("res://assets/ui/status/rule_recycling.svg"),
	"rule_optics_research": preload("res://assets/ui/status/rule_optics_research.svg"),
	"rule_osiris_sun": preload("res://assets/ui/status/rule_osiris_sun.svg"),
	"rule_librarians_privilege": preload("res://assets/ui/status/rule_librarians_privilege.svg"),
	"rule_dice_wheel": preload("res://assets/ui/status/rule_dice_wheel.svg"),
	"rule_dice_rig_fate": preload("res://assets/ui/status/rule_dice_rig_fate.svg"),
	"rule_steel_storm": preload("res://assets/ui/status/rule_steel_storm.svg"),
	"rule_sturdy_stance": preload("res://assets/ui/status/rule_sturdy_stance.svg"),
	"rule_evolution_theory": preload("res://assets/ui/status/rule_evolution_theory.svg"),
	"rule_force_field": preload("res://assets/ui/status/rule_force_field.svg"),
	"rule_economics_research": preload("res://assets/ui/status/rule_economics_research.svg"),
	"rule_requiem": preload("res://assets/ui/status/rule_requiem.svg"),
	"rule_citadel": preload("res://assets/ui/status/rule_citadel.svg"),
	"rule_phoenix": preload("res://assets/ui/status/rule_phoenix.svg"),
	"rule_eridanus": preload("res://assets/ui/status/rule_eridanus.svg"),
	"foresight": preload("res://assets/ui/status/foresight.svg"),
	"battery": preload("res://assets/ui/status/battery.svg"),
	"horologium": preload("res://assets/ui/status/horologium.svg"),
	"iron_song": preload("res://assets/ui/status/iron_song.svg"),
	"light_time": preload("res://assets/ui/status/light_time.svg"),
	"fortitude": preload("res://assets/ui/status/fortitude.svg"),
	"repeat_card": preload("res://assets/ui/status/repeat_card.svg"),
	"double_damage": preload("res://assets/ui/status/double_damage.svg"),
	"self_destruct": preload("res://assets/ui/status/self_destruct.svg"),
	"gnaw": preload("res://assets/ui/status/gnaw.svg"),
	"puppet": preload("res://assets/ui/status/puppet.svg"),
	"ambush": preload("res://assets/ui/status/ambush.svg"),
	"growth": preload("res://assets/ui/status/growth.svg"),
	"enrage": preload("res://assets/ui/status/enrage.svg"),
	"powder": preload("res://assets/ui/status/powder.svg"),
	"tracking": preload("res://assets/ui/status/tracking.svg"),
	"hammer": preload("res://assets/ui/status/hammer.svg"),
	"shackle": preload("res://assets/ui/status/shackle.svg"),
	"seal": preload("res://assets/ui/status/seal.svg"),
	"slime": preload("res://assets/ui/status/slime.svg"),
	"resonance": preload("res://assets/ui/status/resonance.svg"),
	"confiscate": preload("res://assets/ui/status/confiscate.svg"),
	"exposed": preload("res://assets/ui/status/exposed.svg"),
	"boon": preload("res://assets/ui/status/boon.svg"),
	"berserk": preload("res://assets/ui/status/berserk.svg"),
	"thorns": preload("res://assets/ui/status/thorns.svg"),
	"sturdy": preload("res://assets/ui/status/sturdy.svg"),
	"swift": preload("res://assets/ui/status/swift.svg"),
	"edition_recycle": preload("res://assets/ui/status/edition_recycle.svg"),
	"edition_starBarrier": preload("res://assets/ui/status/edition_starBarrier.svg"),
	"edition_reverse": preload("res://assets/ui/status/edition_reverse.svg"),
	"edition_eclipse": preload("res://assets/ui/status/edition_eclipse.svg"),
	"edition_rebirth": preload("res://assets/ui/status/edition_rebirth.svg"),
	"edition_firstSolitaire2": preload("res://assets/ui/status/edition_firstSolitaire2.svg"),
	"edition_sharpLight2": preload("res://assets/ui/status/edition_sharpLight2.svg"),
	"edition_cycle3": preload("res://assets/ui/status/edition_cycle3.svg"),
	"temporary_strength": preload("res://assets/ui/status/temporary_strength.svg"),
	"strength": preload("res://assets/ui/status/strength.svg"),
	"weak": preload("res://assets/ui/status/weak.svg"),
	"vulnerable": preload("res://assets/ui/status/vulnerable.svg"),
	"corrosion": preload("res://assets/ui/status/corrosion.svg"),
	"paralysis": preload("res://assets/ui/status/paralysis.svg"),
	"confusion": preload("res://assets/ui/status/confusion.svg"),
	"edition": preload("res://assets/ui/status/edition.svg"),
	"rule": preload("res://assets/ui/status/rule.svg"),
	"trait": preload("res://assets/ui/status/trait.svg"),
	"buff": preload("res://assets/ui/status/buff.svg"),
	"shield": preload("res://assets/ui/status/shield.svg"),
	"invincible": preload("res://assets/ui/status/invincible.svg"),
	"magic_resistance": preload("res://assets/ui/status/magic_resistance.svg"),
	"repeat_attack": preload("res://assets/ui/status/repeat_attack.svg"),
	"dice": preload("res://assets/ui/status/dice.svg"),
	"stunned": preload("res://assets/ui/status/stunned.svg"),
	"web": preload("res://assets/ui/status/web.svg"),
	"expiry": preload("res://assets/ui/status/expiry.svg"),
	"edition_firstSolitaire": preload("res://assets/ui/status/edition_firstSolitaire.svg"),
	"edition_quickHammer": preload("res://assets/ui/status/edition_quickHammer.svg"),
	"edition_sharpLight": preload("res://assets/ui/status/edition_sharpLight.svg"),
	"edition_cycle": preload("res://assets/ui/status/edition_cycle.svg"),
	"edition_gambit": preload("res://assets/ui/status/edition_gambit.svg"),
	"edition_fantastic": preload("res://assets/ui/status/edition_fantastic.svg"),
	"edition_freeEdit": preload("res://assets/ui/status/rule.svg"),
	"edition_royal": preload("res://assets/ui/status/edition_legendCassiopeia.svg"),
	"edition_openingRoll": preload("res://assets/ui/status/dice.svg"),
	"edition_riggedDice": preload("res://assets/ui/status/edition_riggedDice.svg"),
	"edition_polarization": preload("res://assets/ui/status/edition_polarization.svg"),
}


const ENEMY_TRAITS := {
	"자폭": "self_destruct",
	"갉아먹기": "gnaw",
	"인형 조종": "puppet",
	"빈틈 노리기": "ambush",
	"거미줄": "web",
	"유물": "relic",
	"사슬": "chains",
	"사형 선고": "execution",
	"폭군": "tyrant",
	"쌍왕": "twin_sovereigns",
	"방패 밀치기": "shield_bash",
	"최후의 발악": "last_throes",
	"성장": "growth",
	"격노": "enrage",
	"화약": "powder",
	"추적": "tracking",
	"묵직한 망치": "hammer",
	"족쇄": "shackle",
	"봉인": "seal",
	"발효 점액": "slime",
	"피의 공명": "resonance",
	"압수": "confiscate",
	"무리 사냥": "pack_hunt",
	"호위": "escort",
	"모래 정화": "sand_cleanse",
	"보물": "treasure",
	"분신": "mirage",
	"받는 피해": "exposed",
	"가호": "boon",
	"광폭화": "berserk",
	"가시": "thorns",
	"단단함": "sturdy",
	"재빠름 준비": "swift",
}


static func status(text: String, tooltip: String, enemy := false) -> Dictionary:
	var status_id := "placeholder_buff"
	var category := "buff"
	for kind in StatusRules.DEBUFFS:
		if text.begins_with(StatusRules.LABELS[kind]):
			category = "debuff"
			status_id = kind if ICONS.has(kind) else "placeholder_debuff"
			break
	if category == "buff":
		if text.begins_with("힘 "):
			status_id = "strength"
		elif text.begins_with("임시 힘 ") or text.begins_with("이번 턴 힘 "):
			status_id = "temporary_strength"
		elif text.begins_with("강인함"):
			status_id = "fortitude"
		elif text.begins_with("방어 "):
			status_id = "shield"
		elif text.begins_with("무적"):
			status_id = "invincible"
		elif text.contains("마법 저항"):
			status_id = "magic_resistance"
		elif text.begins_with("다음 공격 피해"):
			status_id = "double_damage"
		elif text.begins_with("다음 카드"):
			status_id = "repeat_card"
		elif text.begins_with("다음 공격"):
			status_id = "repeat_attack"
		elif text.begins_with("주사위"):
			status_id = "dice"
		elif text.begins_with("행동 불가"):
			status_id = "stunned"
		elif enemy or text.begins_with("거미줄"):
			category = "trait"
			status_id = "trait"
			for prefix in ENEMY_TRAITS:
				if text.begins_with(prefix):
					status_id = ENEMY_TRAITS[prefix]
					break
	var parts := text.split(" ", false)
	var title := text
	var number := ""
	if parts.size() > 1 and parts[parts.size() - 1].is_valid_int():
		number = str(int(parts[parts.size() - 1]))
		title = text.substr(0, text.length() - parts[parts.size() - 1].length()).strip_edges()
	return {"id": status_id, "category": category, "text": text,
		"title": title, "number": number, "tooltip": tooltip,
		"tooltip_kind": "enemy" if enemy else "status"}


static func persistent_effects(state: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var editions: Array = state.get("deck_editions", [])
	var groups := {}
	for card in state.get("active_rule_cards", []):
		var effect := str(card.get("effect", ""))
		if not groups.has(effect):
			groups[effect] = []
		groups[effect].append(card)

	var seen := {}
	for id in editions:
		if not Editions.PERSISTENT_BATTLE_IDS.has(id):
			continue
		var family := Editions.family(id)
		var tier := Editions.tier(editions, family)
		if seen.has(family) or Editions.SCORES[id] != tier:
			continue
		seen[family] = true
		var number := ""
		match family:
			"sharpLight": number = str(3 * tier)
			"firstSolitaire": number = str(tier)
			"starBarrier": number = "5"
			"reverse": number = "1"
			"eclipse": number = "4"
			"cycle":
				if state.get("cycle_used", false):
					continue
				number = "3" if tier == 3 else "2"
			"rebirth", "recycle":
				if state.get(family + "_used", false):
					continue
				number = "1"
			"riggedDice":
				number = str(1 + groups.get("dice_rig_fate", []).size())
				groups.erase("dice_rig_fate")
		result.append({"category": "edition", "edition_id": id, "tooltip_kind": "edition", "number": number})

	for effect in groups:
		var cards: Array = groups[effect]
		var number := _rule_number(state, effect, cards)
		if number != "0":
			result.append({"category": "rule", "card": cards[0], "tooltip_kind": "card", "number": number})
	return result


static func _rule_number(state: Dictionary, effect: String, cards: Array) -> String:
	match effect:
		"eridanus":
			return str(BattleRules.eridanus_remaining(state))
		"sturdy_stance":
			if state.get("blessings", []).has("eternity"):
				return "∞"
			return str(BattleRules.block_retention_limit(state))
		"economics_research":
			return str(-3 * cards.size())
		"dice_wheel", "steel_storm", "phoenix", "dice_rig_fate":
			return str(cards.size())
	var total := 0
	for card in cards:
		total += int(card.get("value", 1))
	return str(total)


static func create(indicator: Dictionary, _font_size := 13) -> Control:
	var category := str(indicator.get("category", "trait"))
	var icon_id := str(indicator.get("id", ""))
	if category == "edition":
		icon_id = "edition_" + str(indicator.get("edition_id", ""))
	elif category == "rule" and indicator.has("card"):
		icon_id = "rule_" + str(indicator.card.get("effect", ""))
	if not ICONS.has(icon_id):
		if category in ["buff", "debuff"]:
			icon_id = "placeholder_" + category
		else:
			icon_id = category if ICONS.has(category) else "trait"
	var number := str(indicator.get("number", ""))
	var corner := not number.is_empty() and icon_id != "dice"
	var badge := Control.new()
	badge.custom_minimum_size = Vector2(36, 44 if corner else 36)
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var icon_size := 36 if category == "edition" or icon_id == "dice" else 32
	var icon := create_icon(ICONS[icon_id], icon_size)
	if not corner:
		icon.position = (Vector2(36, 36) - icon.size) * 0.5
	badge.add_child(icon)
	badge.set_meta("tooltip_effect_number", number)
	if not number.is_empty():
		var count_label := Label.new()
		count_label.text = number
		count_label.add_theme_color_override("font_color", NEGATIVE if number.begins_with("-") else POSITIVE)
		count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if icon_id == "dice":
			# A neighboring buff with a count can make the entire flow row taller.
			count_label.size = icon.size + Vector2(8, 0)
			count_label.position = (icon.size - count_label.size) * 0.5
			count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			count_label.add_theme_font_override("font", preload("res://assets/fonts/PretendardVariable700.tres"))
			count_label.add_theme_font_size_override("font_size", 20)
			count_label.add_theme_color_override("font_outline_color", Color.BLACK)
			count_label.add_theme_constant_override("outline_size", 10)
		else:
			var font := preload("res://scripts/game_fonts.gd").make(780)
			var font_size := 20
			while font_size > 12 and font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > 36:
				font_size -= 1
			count_label.add_theme_font_override("font", font)
			count_label.add_theme_font_size_override("font_size", font_size)
			count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			count_label.add_theme_color_override("font_outline_color", Color.BLACK)
			count_label.add_theme_constant_override("outline_size", 5)
		badge.add_child(count_label)
		if corner:
			count_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			count_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			count_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	badge.mouse_filter = Control.MOUSE_FILTER_PASS
	var tooltip_kind := str(indicator.get("tooltip_kind", ""))
	if tooltip_kind == "none":
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return badge
	if tooltip_kind == "edition":
		TooltipBindings.bind_edition(badge, str(indicator.get("edition_id", "")))
	elif tooltip_kind == "card":
		TooltipBindings.bind_rule(badge, indicator.get("card", {}), icon_id)
	else:
		var title := str(indicator.get("title", indicator.get("text", "")))
		if category == "debuff":
			TooltipBindings.bind_debuff(badge, title, str(indicator.get("tooltip", "")), icon_id)
		elif tooltip_kind == "enemy":
			TooltipBindings.bind_enemy(badge, title, str(indicator.get("tooltip", "")), icon_id)
		else:
			TooltipBindings.bind_status(badge, title, str(indicator.get("tooltip", "")), icon_id)
	return badge


static func create_icon(texture: Texture2D, size: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(size, size)
	icon.size = Vector2(size, size)
	return icon
