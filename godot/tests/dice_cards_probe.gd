extends SceneTree

const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")

const Rules = preload("res://scripts/battle_rules.gd")
const DiceRules = preload("res://scripts/battle_dice_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Editions = preload("res://scripts/deck_editions.gd")
const Keywords = preload("res://scripts/card_keywords.gd")
const Formatter = preload("res://scripts/card_description_formatter.gd")
const Badge = preload("res://scripts/battle_indicator_badge.gd")

var next_id := 5000


func make_card(effect: String, forged: bool = false) -> Dictionary:
	for pool in [PlainCards.CARDS, Catalog.BASIC_CARDS, Catalog.SPECIAL_CARDS, Catalog.RARE_CARDS, Catalog.LEGENDARY_CARDS]:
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
	_check_required_dice()
	_check_opening_editions()
	# 1. Verify all 4 editions exist with exact scores and descriptions
	assert(Editions.SCORES["ace"] == 1 and Editions.NAMES["ace"] == "에이스")
	assert(Editions.SCORES["openingRoll"] == 1 and Editions.NAMES["openingRoll"] == "오프닝 롤")
	assert(Editions.SCORES["bigPocket"] == 2 and Editions.NAMES["bigPocket"] == "큰 주머니")
	assert(Editions.SCORES["arcana"] == 3 and Editions.NAMES["arcana"] == "아르카나")

	# 2. Opening Roll rolls three dice, then discards the lowest.
	var s := make_state(["openingRoll"])
	var opening_reference := make_state()
	DiceRules.gain_dice(opening_reference, 3)
	DiceRules.discard_lowest(opening_reference)
	assert(s["dice"].size() == 2 and s["dice"] == opening_reference["dice"])
	var initial_dice: Array = s["dice"].duplicate()
	s = Rules.end_turn(s)
	assert(s["dice"] == initial_dice, "Dice must persist across turns")

	# 3. Capacity 6 default; the seventh die is discarded without Arcana.
	s = make_state()
	assert(DiceRules.capacity(s) == 6)
	s["dice"] = [5, 8, 10, 12, 15, 17]
	var overflow := DiceRules.gain_die(s, 20)
	assert(not bool(overflow["gained"]) and s["dice"].size() == 6 and not s["dice"].has(20))

	# 4. Big Pocket raises the capacity to 10.
	s = make_state(["bigPocket"])
	assert(DiceRules.capacity(s) == 10 and s.dice.size() == 3)
	s["dice"] = [2, 4, 6, 8, 10, 12, 13, 15, 17]
	var gained := DiceRules.gain_die(s, 14)
	assert(bool(gained["gained"]) and s["dice"].size() == 10)
	assert(not DiceRules.gain_die(s, 20).gained)

	# 5. Arcana drops lowest die when full
	s = make_state(["arcana"])
	assert(s.dice.size() == 5)
	s["dice"] = [3, 8, 10, 12, 15, 17]
	var arc_res := DiceRules.gain_die(s, 14)
	assert(bool(arc_res["gained"]) and int(arc_res["discarded_lowest"]) == 3)
	assert(s["dice"].size() == 6 and not s["dice"].has(3) and s["dice"].has(14))

	# 6. Ace treats 1 as 20
	s = make_state(["ace"])
	s["dice"] = [1, 10]
	assert(DiceRules.effective_value(s, 1) == 20)
	assert(DiceRules.find_lowest_index(s) == 1)
	assert(DiceRules.find_highest_index(s) == 0)
	# Polarize [3, 15] with Ace -> 3 becomes 1 (effective 20!), 15 becomes 18
	s["dice"] = [3, 15]
	s = play_effect(s, "dice_polarize")
	assert(s["dice"] == [1, 18] and DiceRules.effective_value(s, s["dice"][0]) == 20)

	# 7. Lowest qualifying consumption preserves higher dice
	s = make_state()
	s["dice"] = [6, 9, 19]
	s = play_effect(s, "dice_gamble_strike") # 승부수: 8+ -> 20 dmg
	assert(s["enemies"][0]["hp"] == 480, "Expected 20 damage on gamble strike")
	assert(s["dice"] == [6, 19], "Must consume 9 and preserve 19")
	# Without qualifying die -> still playable for base 10 damage
	s["dice"] = [5, 7]
	s = play_effect(s, "dice_gamble_strike")
	assert(s["enemies"][0]["hp"] == 470 and s["dice"] == [5, 7])

	var seven_view := {}
	s = make_state()
	var seven := make_card("dice_lucky_seven")
	s.hand = [seven]
	s = Rules.play_card(s, seven.id, seven_view)
	assert(s.energy == 98 and s.enemies[0].hp == 493 and s.player_block == 7)
	assert(s.dice == [7, 7] and seven_view.dice_rolls == [7, 7])

	var keepsake := make_card("dice_keepsake")
	s = make_state()
	s.hand = [keepsake]
	s = Rules.play_card(s, keepsake.id)
	assert(s.hand.size() == 1 and s.dice.is_empty())
	assert(Rules.end_turn(s).dice.is_empty())
	var discard_view := {}
	var keepsake_toss := make_card("dice_daring_toss")
	s.hand.append(keepsake_toss)
	s = Rules.play_card(s, keepsake_toss.id, discard_view)
	assert(s.dice.size() == 5 and discard_view.dice_rolls == s.dice)
	s = make_state()
	s.piles = [[keepsake]]
	s.pending_pile_operation = "discardTop"
	var file_view := {}
	s = Rules.resolve_pile_operation(s, 0, file_view)
	assert(s.dice.size() == 3 and file_view.dice_rolls == s.dice)
	s = make_state()
	s.dice = [2, 3, 4, 5]
	s.piles = [[keepsake]]
	s.enemies[0].discard_pile_index = 0
	Rules._discard_targeted_file_top(s, 0, 1, discard_view)
	assert(s.dice.size() == 6 and discard_view.dice_rolls.size() == 2)

	s = make_state()
	var initial_stars := int(s.stars)
	s = play_effect(s, "dice_shooting_star")
	assert(s.stars == initial_stars + 1 and s.dice.size() == 1 and s.energy == 99)

	s = play_effect(make_state(), "dice_shield")
	assert(s.player_block == 9 and s.dice.size() == 1 and s.energy == 98)
	s = make_state()
	s.strength = 1
	s = play_effect(s, "dice_twin_fangs")
	assert(s.enemies[0].hp == 488 and s.dice.size() == 2 and s.energy == 98)

	var coin_faces := {}
	for coin_seed in range(1, 201):
		s = make_state([], [], coin_seed)
		s.piles = [[make_card("strike")]]
		s = play_effect(s, "dice_lucky_coin")
		assert(s.dice.size() == 1 and s.pending_draws == 1 and s.exhausted.size() == 1)
		assert(s.energy == (100 if s.dice[0] >= 11 else 99))
		coin_faces[s.dice[0]] = true
		if coin_faces.has(10) and coin_faces.has(11):
			break
	assert(coin_faces.has(10) and coin_faces.has(11))

	# 8. 투척 도끼, 보물 주머니, 십이각 방패, 운 시험, 삼중투척, 주사위 강타, 과감한 투척
	s = make_state()
	s = play_effect(s, "dice_throw")
	assert(s["enemies"][0]["hp"] == 488 and s["dice"] == [10])

	s = make_state()
	s = play_effect(s, "dice_treasure_pouch")
	assert(s["dice"] == [5, 15])

	s = make_state()
	s = play_effect(s, "dice_brass_die")
	assert(s["player_block"] == 7 and s["dice"] == [12])

	s = make_state()
	s["piles"] = [[make_card("strike"), make_card("defend")]]
	s = play_effect(s, "dice_luck_test")
	assert(s["dice"].size() == 2 and int(s["pending_draws"]) == 1)

	# 삼중투척: gain 3 THEN discard lowest -> net 2 dice from empty
	s = make_state()
	s = play_effect(s, "dice_cascade")
	assert(s["dice"].size() == 2, "Cascade from empty must gain 3 then discard lowest -> 2")

	s = make_state()
	s = play_effect(s, "dice_bold_strike")
	assert(s["enemies"][0]["hp"] == 482 and s["dice"] == [8, 10, 15])

	s = make_state()
	var fodder := make_card("strike")
	var toss := make_card("dice_daring_toss")
	s["hand"] = [toss, fodder]
	s = Rules.play_card(s, int(toss["id"]))
	assert(s["dice"].size() == 2 and s["hand"].is_empty())

	# 9. 되치기, 안전책, 행운의 칼날, 손금 보기, 분광 렌즈, 운수대통, 분해 광선, 파국
	s = make_state()
	s["dice"] = [6]
	s["energy"] = 0
	s = play_effect(s, "dice_counter_roll")
	assert(s["enemies"][0]["hp"] == 494 and s["dice"].size() == 1 and s["energy"] == 0)

	s = make_state()
	s["agility"] = 2
	s["dice"] = [5]
	var safety_net := make_card("dice_safety_net")
	var text := Formatter.format(safety_net)
	assert(text.contains("방어를 5 얻습니다.") and text.contains("방어를 5 더 얻습니다."))
	var preview := Formatter.format(safety_net, s, true)
	assert(preview.contains("방어를 7 얻습니다.") and preview.contains("방어를 5 더 얻습니다."))
	s = play_effect(s, "dice_safety_net")
	assert(s["player_block"] == 12 and s["dice"].is_empty())
	s["dice"] = [4]
	s = play_effect(s, "dice_safety_net")
	assert(s["player_block"] == 19 and s["dice"] == [4])
	s = make_state()
	s["dice"] = [5]
	s = play_effect(s, "dice_safety_net")
	assert(s["player_block"] == 10 and s["dice"].is_empty())

	s = make_state()
	s["dice"] = [12]
	s["energy"] = 0
	s = play_effect(s, "dice_lucky_punch")
	assert(s["enemies"][0]["hp"] == 493 and s["enemies"][0]["weak"] == 1 and s["enemies"][0]["vulnerable"] == 1 and s["dice"].is_empty())

	s = make_state()
	s["piles"] = [[make_card("strike"), make_card("strike"), make_card("strike"), make_card("strike")]]
	var palm_stars := int(s["stars"])
	var palm := make_card("dice_palm_reading")
	s["hand"].append(palm)
	s["dice"] = [9]
	s = Rules.play_card(s, palm.id)
	assert(s["dice"] == [9] and s["hand"] == [palm] and s["stars"] == palm_stars)
	s["dice"] = [10]
	s = Rules.play_card(s, palm.id)
	assert(s["pending_draws"] == 0 and s["hand"].size() == 3 and s["dice"].is_empty())
	assert(s["piles"][0].size() == 1 and s["stars"] == palm_stars + 1)
	assert(Formatter.format(make_card("dice_palm_reading")).contains("카드를 무작위로 3장 뽑고"))

	s = make_state()
	s["piles"] = [[make_card("strike"), make_card("strike")], [make_card("strike")]]
	s["enemies"][0].merge({"seals_pile": true, "sealed_turn": s["turn"], "sealed_pile_index": 0}, true)
	s["dice"] = [10]
	s = play_effect(s, "dice_palm_reading")
	assert(s["hand"].size() == 1 and s["pending_draws"] == 0)
	assert(s["piles"][0].size() == 2 and s["piles"][1].is_empty())

	s = make_state()
	s["dice"] = [15]
	s = play_effect(s, "dice_refracted_ray")
	assert(s["hand"].size() == 3 and s["dice"].is_empty())

	s = make_state()
	s["piles"] = [[make_card("strike"), make_card("strike")]]
	s["dice"] = [16]
	s["energy"] = 0
	s = play_effect(s, "dice_godsend")
	assert(s["energy"] == 2 and int(s["pending_draws"]) == 2 and s["dice"].is_empty())

	s = make_state()
	s["dice"] = [15]
	s["energy"] = 0
	s = play_effect(s, "dice_collapse_ray")
	assert(s["enemies"][0]["hp"] == 485 and s["enemies"][0]["weak"] == 2 and s["enemies"][0]["vulnerable"] == 2 and s["dice"].is_empty())

	s = make_state()
	s["dice"] = [18]
	s = play_effect(s, "dice_catastrophe")
	for e in s["enemies"]:
		assert(e["weak"] == 3 and e["vulnerable"] == 3)
	assert(s["dice"].is_empty())

	# 10. 크리티컬 (17+, 2x next attack damage, persists across turns)
	s = make_state()
	s["dice"] = [17]
	s = play_effect(s, "dice_critical")
	assert(bool(s["double_next_attack_damage"]) and s["dice"].is_empty())
	s = Rules.draw_refilled_hand(Rules.end_turn(s))
	assert(bool(s["double_next_attack_damage"]), "Critical persists until next attack")
	s["energy"] = 99
	s = play_effect(s, "dice_throw") # Base 12 × 2.
	assert(s["enemies"][0]["hp"] == 476 and not bool(s["double_next_attack_damage"]))

	# 11. 버림수, 융합, 양극화, 황금 주사위, 재굴림, 운명 뒤집기, 수레바퀴, 사기 주사위
	s = make_state()
	s["stars"] = 1
	s["dice"] = [4, 15, 7]
	s = play_effect(s, "dice_discard_lowest")
	assert(s["dice"].is_empty() and s["stars"] == 4)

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

	var forged_gold := Formatter.format(make_card("dice_golden_die", true))
	assert(forged_gold.contains("대신 16") and not forged_gold.contains("12[16]"))
	assert(play_effect(make_state(), "dice_golden_die").dice == [12])
	assert(play_effect(make_state(), "dice_golden_die", true).dice == [16])
	assert(play_effect(make_state(), "dice_gambling").dice.size() == 1)
	s = make_state()
	s["dice"] = [1, 1, 1]
	var expected := s.duplicate(true)
	DiceRules.gain_die(expected)
	DiceRules.reroll_all(expected)
	s = play_effect(s, "dice_gambling")
	assert(s.dice.size() == 4 and s.dice == expected.dice)

	s = make_state()
	s["dice"] = [2, 15]
	s = play_effect(s, "dice_flip_fate")
	assert(s["dice"] == [19, 15] and s["exhausted"].is_empty())

	s = make_state()
	s = play_effect(s, "dice_wheel")
	assert(s["active_rule_cards"].size() == 1)
	var wheel_view := {}
	s = Rules.end_turn(s, wheel_view)
	assert(s.dice.size() == 1 and wheel_view.dice_rolls == s.dice)
	s["dice"] = [6, 9]
	s = Rules.end_turn(s)
	assert(s["dice"] in [[9, 9], [6, 12]], "Wheel boosts one die by three")
	s["dice"] = [19]
	s = Rules.end_turn(s)
	assert(s["dice"] == [20], "Wheel caps a boosted die at 20")

	for editions in [[], ["ace"]]:
		s = make_state(editions)
		for copies in range(4):
			var reference := DiceRules._next_rng(s)
			var highest := 0
			for _roll in range(copies + 1):
				highest = maxi(highest, DiceRules.effective_value(s, reference.randi_range(1, 20)))
			var gain := DiceRules.gain_die(s)
			assert(gain.effective == highest and s.dice.size() == copies + 1)
			assert(s.dice_random_state == reference.state, "Each active copy adds exactly one roll")
			s = play_effect(s, "dice_rig_fate")

	# 12. 금과 은, 올인 (1코, 무작위 적), 메아리
	s = make_state()
	s["dice"] = [5, 6, 7, 8, 9] # Five dice leave only one slot free.
	s = play_effect(s, "dice_gold_and_silver")
	assert(s["dice"] == [5, 6, 7, 8, 9, 1] and s["exhausted"].size() == 1)
	s = make_state()
	s = play_effect(s, "dice_gold_and_silver")
	assert(s["dice"] == [1, 20])

	# 올인: 1코, 각 주사위의 눈만큼 무작위 적 공격 (strength + critical 적용)
	s = make_state()
	s["energy"] = 1
	s["strength"] = 2
	s["dice"] = [5, 10, 18] # with +2 strength: 20, 12, 7 = 39; with 2x crit = 78 total across enemies
	s["double_next_attack_damage"] = true
	s = play_effect(s, "dice_all_in")
	var total_hp_left := int(s["enemies"][0]["hp"]) + int(s["enemies"][1]["hp"])
	assert(s["energy"] == 0 and total_hp_left == 1000 - 78 and s["dice"].is_empty() and not bool(s["double_next_attack_damage"]))

	assert(not Catalog.RARE_CARDS.any(func(c): return c.effect == "dice_serendipity"))

	# 메아리 (20 -> next card triggers 3 times, expires at turn end)
	s = make_state()
	s["dice"] = [20]
	s = play_effect(s, "dice_echo")
	assert(int(s["next_card_echo_triggers"]) == 3 and s["dice"].is_empty() and s["exhausted"].is_empty())
	s = play_effect(s, "dice_throw") # Three hits for 12, three dice showing 10.
	assert(s["enemies"][0]["hp"] == 464 and s["dice"] == [10, 10, 10] and int(s["next_card_echo_triggers"]) == 0)

	# 13. Verify keywords and dice badge icon
	var echo_card := make_card("dice_echo")
	assert(Keywords.tooltip_text(echo_card).contains("주사위"))
	var rig_card := make_card("dice_rig_fate")
	assert(Keywords.tooltip_text(rig_card).contains("주사위"))
	assert(rig_card.description.contains("1개 더 굴려 가장 높은 눈 하나") and not rig_card.description.contains("중첩"))
	var badge := Badge.create({"id": "dice", "category": "buff", "text": "주사위 20", "title": "주사위 20", "number": "20", "tooltip": "테스트", "tooltip_kind": "status"})
	assert(badge.get_child_count() == 2)
	badge.free()

	print("PASS: Dice cards, editions, rules, tooltips, and badges verified!")
	quit()


func _check_opening_editions() -> void:
	var enemy := {"hp": 100, "actions": [{"damage": 0}]}
	var editions := ["arcana", "bigPocket", "openingRoll"]
	var pending := Rules.start_battle([], 70, enemy, 70, editions, 10, null, 12345, true)
	assert(pending.dice.is_empty())
	var trace := {}
	var opened := Rules.draw_opening_hand(pending, trace)
	assert(trace.dice_rolls.size() == 11 and opened.dice.size() == 10)
	var expected: Array = trace.dice_rolls.duplicate()
	expected.erase(expected.slice(0, 3).min())
	assert(opened.dice == expected)
	assert(Rules.draw_opening_hand(opened, trace).dice == expected and trace.dice_rolls.size() == 11)
	assert(Rules.end_turn(opened).dice == expected)
	var immediate := Rules.start_battle([], 70, enemy, 70, ["bigPocket", "arcana"], 10, null, 12345)
	assert(immediate.dice == trace.dice_rolls.slice(0, 8))
	var capped := Rules.start_battle([], 70, enemy, 70, ["openingRoll", "arcana"], 10, null, 12345)
	expected.resize(7)
	expected.erase(expected.min())
	assert(capped.dice == expected and capped.dice.size() == 6)


func _check_required_dice() -> void:
	for test in [
		["dice_palm_reading", [9]], ["dice_collapse_ray", [14]], ["dice_godsend", [15]],
		["dice_critical", [16]], ["dice_catastrophe", [17]],
		["dice_echo", [19]], ["dice_fusion", [20]], ["dice_fusion", [12, 9]], ["dice_polarize", [20]],
	]:
		var before := make_state()
		var card := make_card(test[0])
		before.hand = [card]
		before.dice = test[1]
		before.free_card_contracts = [2]
		before.next_card_echo_triggers = 3
		var view := {}
		assert(Rules.play_card(before, card.id, view) == before, test[0])
		assert(view.hits.is_empty())

	var ace := make_state(["ace"])
	ace.dice = [1, 2]
	var fusion := make_card("dice_fusion")
	ace.hand = [fusion]
	assert(Rules.play_card(ace, fusion.id) == ace, "Fusion uses the effective dice total")
	ace.dice = [1]
	var echo := play_effect(ace, "dice_echo")
	assert(echo.next_card_echo_triggers == 3 and echo.dice.is_empty())
