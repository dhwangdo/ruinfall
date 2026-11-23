extends SceneTree

const Rules = preload("res://scripts/battle_rules.gd")
const DiceRules = preload("res://scripts/battle_dice_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Editions = preload("res://scripts/deck_editions.gd")
const Keywords = preload("res://scripts/card_keywords.gd")
const Formatter = preload("res://scripts/card_description_formatter.gd")
const Badge = preload("res://scripts/battle_indicator_badge.gd")

var next_id := 5000


func make_card(effect: String, forged: bool = false) -> Dictionary:
	for pool in [Catalog.STARTER_CARDS, Catalog.BASIC_CARDS, Catalog.SPECIAL_CARDS, Catalog.RARE_CARDS, Catalog.LEGENDARY_CARDS]:
		for blueprint in pool:
			if str(blueprint.get("effect", "")) == effect:
				next_id += 1
				var c: Dictionary = blueprint.duplicate(true)
				c["id"] = next_id
				c["revealed"] = true
				if forged:
					c["forged"] = true
				return c
	assert(false, "Missing card effect: " + effect)
	return {}


func make_state(editions: Array = [], enemies: Array = [], supplied_seed: int = 12345) -> Dictionary:
	var enc_enemies: Array = enemies if not enemies.is_empty() else [
		{"name": "적A", "hp": 500, "strength": 0, "weak": 0, "vulnerable": 0, "actions": [{"name": "강타", "damage": 10}]},
		{"name": "적B", "hp": 500, "strength": 0, "weak": 0, "vulnerable": 0, "actions": [{"name": "대기", "damage": 0}]},
	]
	var s := Rules.start_battle([], 100, {"enemies": enc_enemies}, 100, editions, -1, null, supplied_seed)
	s["energy"] = 99
	return s


func play_effect(s: Dictionary, effect: String, forged: bool = false) -> Dictionary:
	var c := make_card(effect, forged)
	s["hand"].append(c)
	return Rules.play_card(s, int(c["id"]))


func _initialize() -> void:
	# 1. Verify all 4 editions exist with exact scores and descriptions
	assert(Editions.SCORES["ace"] == 1 and Editions.NAMES["ace"] == "에이스")
	assert(Editions.SCORES["openingRoll"] == 1 and Editions.NAMES["openingRoll"] == "오프닝 롤")
	assert(Editions.SCORES["bigPocket"] == 2 and Editions.NAMES["bigPocket"] == "큰 주머니")
	assert(Editions.SCORES["arcana"] == 3 and Editions.NAMES["arcana"] == "아르카나")

	# 2. Verify openingRoll starts with 3 dice and dice persist across end_turn
	var s := make_state(["openingRoll"])
	assert(s["dice"].size() == 3, "openingRoll must start with 3 dice")
	var initial_dice: Array = s["dice"].duplicate()
	s = Rules.end_turn(s)
	assert(s["dice"] == initial_dice, "Dice must persist across turns")

	# 3. Capacity 5 default; 6th die discarded without Arcana
	s = make_state()
	s["dice"] = [5, 8, 10, 12, 15]
	var overflow := DiceRules.gain_die(s, 20)
	assert(not bool(overflow["gained"]) and s["dice"].size() == 5 and not s["dice"].has(20))

	# 4. bigPocket increases capacity to 7
	s = make_state(["bigPocket"])
	assert(DiceRules.capacity(s) == 7)
	s["dice"] = [2, 4, 6, 8, 10]
	var gained := DiceRules.gain_die(s, 14)
	assert(bool(gained["gained"]) and s["dice"].size() == 6)

	# 5. Arcana drops lowest die when full
	s = make_state(["arcana"])
	s["dice"] = [3, 8, 10, 12, 15]
	var arc_res := DiceRules.gain_die(s, 14)
	assert(bool(arc_res["gained"]) and int(arc_res["discarded_lowest"]) == 3)
	assert(s["dice"].size() == 5 and not s["dice"].has(3) and s["dice"].has(14))

	# 6. Ace treats 1 as 20
	s = make_state(["ace"])
	s["dice"] = [1, 10]
	assert(DiceRules.effective_value(s, 1) == 20)
	assert(DiceRules.find_lowest_index(s) == 1)
	assert(DiceRules.find_highest_index(s) == 0)
	# Polarize [3, 15] with Ace -> 3 becomes 1 (effective 20!), 15 becomes 17
	s["dice"] = [3, 15]
	s = play_effect(s, "dice_polarize")
	assert(s["dice"] == [1, 17] and DiceRules.effective_value(s, s["dice"][0]) == 20)

	# 7. Lowest qualifying consumption preserves higher dice
	s = make_state()
	s["dice"] = [7, 12, 19]
	s = play_effect(s, "dice_gamble_strike") # 승부수: 10+ -> 25 dmg
	assert(s["enemies"][0]["hp"] == 475, "Expected 25 damage on gamble strike")
	assert(s["dice"] == [7, 19], "Must consume 12 and preserve 19")
	# Without qualifying die -> still playable for base 10 damage
	s["dice"] = [7, 9]
	s = play_effect(s, "dice_gamble_strike")
	assert(s["enemies"][0]["hp"] == 465 and s["dice"] == [7, 9])

	# 8. 던지기, 보물 주머니 (unforged & forged), 운 시험, 주사위 폭포, 대담한 일격, 과감한 투척, 허점 간파
	s = make_state()
	s = play_effect(s, "dice_throw")
	assert(s["enemies"][0]["hp"] == 491 and s["dice"].size() == 1)

	s = make_state()
	s = play_effect(s, "dice_treasure_pouch", false)
	assert(s["player_block"] == 6 and s["dice"].size() == 1)
	s = play_effect(s, "dice_treasure_pouch", true)
	assert(s["player_block"] == 16 and s["dice"].size() == 3)
	var forged_pouch := make_card("dice_treasure_pouch", true)
	assert(Formatter.format(forged_pouch).contains("방어를 10 얻습니다.") and Formatter.format(forged_pouch).contains("주사위를 2개 얻습니다."))

	s = make_state()
	s["piles"] = [[make_card("strike"), make_card("defend")]]
	s = play_effect(s, "dice_luck_test")
	assert(s["dice"].size() == 2 and int(s["pending_draws"]) == 1)

	# 주사위 폭포: gain 3 THEN discard lowest -> net 2 dice from empty
	s = make_state()
	s = play_effect(s, "dice_cascade")
	assert(s["dice"].size() == 2, "Cascade from empty must gain 3 then discard lowest -> 2")

	s = make_state()
	s = play_effect(s, "dice_bold_strike")
	assert(s["enemies"][0]["hp"] == 482 and s["dice"].size() == 2)

	s = make_state()
	var fodder := make_card("strike")
	var toss := make_card("dice_daring_toss")
	s["hand"] = [toss, fodder]
	s = Rules.play_card(s, int(toss["id"]))
	assert(s["dice"].size() == 2 and s["hand"].is_empty())

	# 허점 간파: attacking enemy -> +2 dice; non-attacking enemy -> +0 dice
	s = make_state()
	s["target_enemy_index"] = 0
	s = play_effect(s, "dice_spot_weakness")
	assert(s["enemies"][0]["hp"] == 491 and s["dice"].size() == 2)
	s["target_enemy_index"] = 1
	s = play_effect(s, "dice_spot_weakness")
	assert(s["enemies"][1]["hp"] == 491 and s["dice"].size() == 2)

	# 9. 되치기, 안전책, 럭키펀치, 손금 보기, 굴절 광선, 천운, 기세 꺾기, 파국
	s = make_state()
	s["dice"] = [6]
	s = play_effect(s, "dice_counter_roll")
	assert(s["enemies"][0]["hp"] == 493 and s["dice"].size() == 1)

	s = make_state()
	s["agility"] = 2
	s["dice"] = [9]
	s = play_effect(s, "dice_safety_net") # 7 + 7 + 2 = 16
	assert(s["player_block"] == 16 and s["dice"].is_empty())
	s = play_effect(s, "dice_safety_net") # no die -> 7 + 2 = 9 -> total 25
	assert(s["player_block"] == 25)

	s = make_state()
	s["dice"] = [12]
	s = play_effect(s, "dice_lucky_punch")
	assert(s["enemies"][0]["hp"] == 486 and s["enemies"][0]["weak"] == 2 and s["enemies"][0]["vulnerable"] == 2 and s["dice"].is_empty())

	s = make_state()
	s["piles"] = [[make_card("strike"), make_card("strike"), make_card("strike"), make_card("strike")]]
	s["dice"] = [13]
	s = play_effect(s, "dice_palm_reading")
	assert(int(s["pending_draws"]) == 3 and s["dice"].is_empty())

	s = make_state()
	s["dice"] = [15]
	s = play_effect(s, "dice_refracted_ray")
	assert(s["hand"].size() == 3 and s["dice"].is_empty())

	s = make_state()
	s["piles"] = [[make_card("strike"), make_card("strike")]]
	s["dice"] = [16]
	s["energy"] = 10
	s = play_effect(s, "dice_godsend")
	assert(s["energy"] == 11 and int(s["pending_draws"]) == 2 and s["dice"].is_empty())

	# 기세 꺾기: allows negative enemy strength (-4) and does not exhaust
	s = make_state()
	s["dice"] = [16]
	s = play_effect(s, "dice_break_spirit")
	assert(s["enemies"][0]["weak"] == 1 and s["enemies"][0]["strength"] == -4 and s["dice"].is_empty())
	assert(s["exhausted"].is_empty(), "기세 꺾기 must not exhaust")

	s = make_state()
	s["dice"] = [17]
	s = play_effect(s, "dice_catastrophe")
	for e in s["enemies"]:
		assert(e["weak"] == 2 and e["vulnerable"] == 2)
	assert(s["dice"].is_empty())

	# 10. 크리티컬 (18+, 2x next attack damage, persists across turns)
	s = make_state()
	s["dice"] = [18]
	s = play_effect(s, "dice_critical")
	assert(bool(s["double_next_attack_damage"]) and s["dice"].is_empty())
	s = Rules.end_turn(s)
	assert(bool(s["double_next_attack_damage"]), "Critical persists until next attack")
	s["energy"] = 99
	s = play_effect(s, "dice_throw") # base 9 * 2 = 18
	assert(s["enemies"][0]["hp"] == 482 and not bool(s["double_next_attack_damage"]))

	# 11. 버림수, 융합, 양극화, 황금 주사위, 갬블링, 운명 뒤집기, 수레바퀴, 운명 조작
	s = make_state()
	s["dice"] = [4, 15]
	s = play_effect(s, "dice_discard_lowest")
	assert(s["dice"] == [15])

	s = make_state()
	s["dice"] = [3, 5, 7]
	s = play_effect(s, "dice_fusion")
	assert(s["dice"] == [15])
	s["dice"] = [12, 10]
	s = play_effect(s, "dice_fusion")
	assert(s["dice"] == [12, 10], "Sum > 20 must not fuse")

	s = make_state()
	s["dice"] = [17]
	s = play_effect(s, "dice_golden_die", false)
	assert(s["dice"] == [19])
	s = play_effect(s, "dice_golden_die", true)
	assert(s["dice"] == [20], "Boost must clamp at 20")

	s = make_state()
	s["dice"] = [1, 1, 1]
	s = play_effect(s, "dice_gambling")
	assert(s["dice"].size() == 3)

	s = make_state()
	s["dice"] = [2, 15]
	s = play_effect(s, "dice_flip_fate")
	assert(s["dice"] == [19, 15] and s["exhausted"].size() == 1)

	s = make_state()
	s = play_effect(s, "dice_wheel")
	assert(s["active_rule_cards"].size() == 1)
	s = Rules.end_turn(s)
	assert(s["dice"].size() == 1, "수레바퀴 must grant 1 die at turn start")

	s = make_state()
	s = play_effect(s, "dice_rig_fate")
	assert(DiceRules.has_advantage(s))

	# 12. 금과 은, 올인, 기연, 메아리
	s = make_state()
	s["dice"] = [5, 6, 7, 8] # 4 dice -> only 1 fits, 20 overflows!
	s = play_effect(s, "dice_gold_and_silver")
	assert(s["dice"] == [5, 6, 7, 8, 1] and s["exhausted"].size() == 1)
	s = make_state()
	s = play_effect(s, "dice_gold_and_silver")
	assert(s["dice"] == [1, 20])

	# 올인 with strength + critical
	s = make_state()
	s["strength"] = 2
	s["dice"] = [5, 10, 18] # sorted: 18, 10, 5 -> with +2 strength: 20, 12, 7 = 39; with 2x crit = 78
	s["double_next_attack_damage"] = true
	s = play_effect(s, "dice_all_in")
	assert(s["enemies"][0]["hp"] == 500 - 78 and s["dice"].is_empty() and not bool(s["double_next_attack_damage"]))

	# 기연 (19+ -> random legendary token, no exhaust)
	s = make_state()
	s["dice"] = [19]
	s = play_effect(s, "dice_serendipity")
	assert(s["dice"].is_empty() and s["hand"].size() == 1 and bool(s["hand"][0].get("token", false)))
	assert(str(s["hand"][0].get("rarity", "")) == "legendary" and s["exhausted"].is_empty())

	# 메아리 (20 -> next card triggers 3 times, expires at turn end)
	s = make_state()
	s["dice"] = [20]
	s = play_effect(s, "dice_echo")
	assert(int(s["next_card_echo_triggers"]) == 3 and s["dice"].is_empty() and s["exhausted"].is_empty())
	s = play_effect(s, "dice_throw") # 9 dmg * 3 = 27 dmg, 3 dice gained
	assert(s["enemies"][0]["hp"] == 473 and s["dice"].size() == 3 and int(s["next_card_echo_triggers"]) == 0)

	# 13. Verify keywords and dice badge icon
	var echo_card := make_card("dice_echo")
	assert(Keywords.tooltip_text(echo_card).contains("주사위"))
	var rig_card := make_card("dice_rig_fate")
	assert(Keywords.tooltip_text(rig_card).contains("이점"))
	var badge := Badge.create({"id": "dice", "category": "buff", "text": "주사위 20", "title": "주사위 20", "number": "20", "tooltip": "테스트", "tooltip_kind": "status"})
	assert(badge.get_child_count() == 2)
	badge.free()

	print("PASS: All 29 dice cards, 4 editions, rules, tooltips, and badges verified!")
	quit()
