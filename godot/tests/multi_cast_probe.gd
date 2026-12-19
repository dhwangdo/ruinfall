extends SceneTree

const Rules = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const RunSave = preload("res://scripts/run_save.gd")

var _next_id := 1000


func _card(effect: String, name_filter := "") -> Dictionary:
	for pool in [Catalog.BASIC_CARDS, Catalog.SPECIAL_CARDS, Catalog.RARE_CARDS, Catalog.LEGENDARY_CARDS]:
		for bp in pool:
			if str(bp.get("effect", "")) == effect and (name_filter.is_empty() or str(bp.get("name", "")) == name_filter):
				_next_id += 1
				var c: Dictionary = bp.duplicate(true)
				c["id"] = _next_id
				c["revealed"] = true
				return c
	assert(false, "Missing card: " + effect)
	return {}


func _state(enemy_hps: Array = [100, 100, 100], seed_val := 42) -> Dictionary:
	var enemies: Array = []
	for i in range(enemy_hps.size()):
		enemies.append({
			"name": "적%d" % i, "hp": int(enemy_hps[i]), "max_hp": int(enemy_hps[i]),
			"weak": 0, "vulnerable": 0, "actions": [{"damage": 1}],
		})
	var s := Rules.start_battle([], 100, {"enemies": enemies}, seed_val)
	s["energy"] = 20
	s["hand"] = []
	s["piles"] = [[_card("defend"), _card("defend")], [_card("defend"), _card("defend")], [_card("defend")]]
	return s


func _play(s: Dictionary, c: Dictionary) -> Dictionary:
	s["hand"].append(c)
	return Rules.play_card(s, int(c["id"]))


func _play_leo(s: Dictionary) -> Dictionary:
	var next := _play(s, _card("leo"))
	assert(next.pending_draws == 1)
	return Rules.draw_from_file(next, 2)


func _expected_dice(state: Dictionary, count: int) -> Array:
	var copy := state.duplicate(true)
	Rules.DiceRules.gain_dice(copy, count)
	return copy.dice


func _initialize() -> void:
	# 1. 레오 + 주사위 강타: deals 18 twice AND rolls three fresh dice per cast
	var s := _state([100, 100])
	s = _play_leo(s)
	var expected := _expected_dice(s, 6)
	s = _play(s, _card("dice_bold_strike"))
	assert(s["enemies"][0]["hp"] == 64, "Leo + bold strike must deal 36 total")
	assert(s["dice"] == expected, "Leo + bold strike must grant 3 dice twice, got: %s" % [s["dice"]])

	# 2. 연사 + 주사위 강타: same full repeat, consumes rapid_fire after attack
	s = _state([100, 100])
	s = _play(s, _card("rapid_fire"))
	assert(Rules.rapid_fire_stacks(s) == 1)
	expected = _expected_dice(s, 6)
	s = _play(s, _card("dice_bold_strike"))
	assert(s["enemies"][0]["hp"] == 64 and s["dice"] == expected)
	assert(Rules.rapid_fire_stacks(s) == 0 and not bool(s["repeat_next_attack"]))

	# 3. Retarget to random living enemy when target dies on cast 1
	var hit_enemy_1 := false
	var hit_enemy_2 := false
	for seed_val in range(1, 40):
		var st := _state([10, 100, 100], seed_val)
		st = _play_leo(st)
		expected = _expected_dice(st, 6)
		st = _play(st, _card("dice_bold_strike"))
		assert(st["enemies"][0]["hp"] == 0, "Enemy 0 must die on cast 1")
		assert(st["dice"] == expected)
		var dmg1: int = 100 - int(st["enemies"][1]["hp"])
		var dmg2: int = 100 - int(st["enemies"][2]["hp"])
		assert((dmg1 == 18 and dmg2 == 0) or (dmg1 == 0 and dmg2 == 18), "Cast 2 must hit exactly one living enemy")
		if dmg1 == 18:
			hit_enemy_1 = true
		if dmg2 == 18:
			hit_enemy_2 = true
	assert(hit_enemy_1 and hit_enemy_2, "Retargeting must choose randomly among living enemies")

	# 4. 레오 + 균열 내기: the second hit benefits from the first (6 + 9 = 15 damage, 4 vulnerable)
	s = _state([100])
	s = _play_leo(s)
	s = _play(s, _card("shatter"))
	assert(s["enemies"][0]["hp"] == 85 and s["enemies"][0]["vulnerable"] == 4)

	# 5. 레오 + 기초 연격 repeats the complete two-hit card effect.
	s = _state([100])
	s = _play_leo(s)
	s = _play(s, _card("double_hit", "기초 연격"))
	assert(s["enemies"][0]["hp"] == 84)

	# 6. 레오 + 광채: cast 1 deals 4, cast 2 deals 8 (total 12, radiance_played_this_turn == 2)
	s = _state([100])
	s = _play_leo(s)
	var rad := Catalog.create_radiance_card(9001)
	s = _play(s, rad)
	assert(s["enemies"][0]["hp"] == 88 and int(s["radiance_played_this_turn"]) == 2)

	# 7. 레오 + 행운의 칼날: killing enemy 0 on cast 1 saves 12+ die for living enemy 1 on cast 2
	s = _state([5, 100])
	s["dice"] = [14]
	s = _play_leo(s)
	s = _play(s, _card("dice_lucky_punch"))
	assert(s["enemies"][0]["hp"] == 0 and s["enemies"][0]["weak"] == 0)
	assert(s["enemies"][1]["hp"] == 93 and s["enemies"][1]["weak"] == 1 and s["enemies"][1]["vulnerable"] == 1)
	assert(s["dice"].is_empty())

	# 8. 레오 + 승부수 (+10 bonus): 1 qualifying die -> cast 1 deals 20, cast 2 deals 10 = 30 total
	s = _state([100])
	s["dice"] = [10]
	s = _play_leo(s)
	s = _play(s, _card("dice_gamble_strike"))
	assert(s["enemies"][0]["hp"] == 70 and s["dice"].is_empty())

	# 9. Echo repeats the star gain, paying the energy cost only once.
	s = _state([100])
	s["energy"] = 1
	s["stars"] = 0
	s["next_card_echo_triggers"] = 3
	s = _play(s, _card("super_strategist"))
	assert(s.stars == 12 and s.energy == 0)

	# 10. 메아리 + 과감한 결단: discard 1 once, gain +2 energy x 3 = +6
	s = _state([100])
	s["energy"] = 0
	s["next_card_echo_triggers"] = 3
	var fodder := _card("defend")
	var pruning := _card("pruning")
	s["hand"] = [fodder, pruning]
	s = Rules.play_card(s, int(pruning["id"]))
	assert(s["energy"] == 6, "Echo + pruning must gain 6 energy, got %d" % int(s["energy"]))

	# 11. 메아리 + 평행 거울: 1 radiance -> 2 -> 4 -> 8
	s = _state([100])
	s["next_card_echo_triggers"] = 3
	s["hand"] = [Catalog.create_radiance_card(9002)]
	s = _play(s, _card("parallel_mirror"))
	assert(s["hand"].size() == 8, "Echo + parallel_mirror must double 3 times (1->8), got %d" % s["hand"].size())

	# 12. 레오 + 쳐내기: 2 attacks, 2 file-top discards, 2 draws
	s = _state([100])
	s = _play_leo(s)
	s = _play(s, _card("boomerang"))
	assert(s["enemies"][0]["hp"] == 82)
	assert(s["pending_pile_operation"] == "discardTop" and int(s["pending_pile_operation_count"]) == 2)
	assert(int(s["pending_draws"]) == 2)
	s = Rules.resolve_pile_operation(s, 0)
	assert(s["pending_pile_operation"] == "discardTop" and int(s["pending_pile_operation_count"]) == 1)
	s = Rules.resolve_pile_operation(s, 1)
	assert(s["pending_pile_operation"] == "" and int(s["pending_pile_operation_count"]) == 0)

	# 13. 메아리 + 뽑아내기: 3 full-file draws
	s = _state([100])
	s["next_card_echo_triggers"] = 3
	s = _play(s, _card("draw_entire_file"))
	assert(int(s["pending_entire_file_draws"]) == 3 and int(s["pending_pile_draw_count"]) > 0)
	s = Rules.draw_from_file(s, 0)
	assert(int(s["pending_entire_file_draws"]) == 2 and s["hand"].size() == 2)
	s = Rules.draw_from_file(s, 1)
	assert(int(s["pending_entire_file_draws"]) == 1 and s["hand"].size() == 4)
	s = Rules.draw_from_file(s, 2)
	assert(int(s["pending_entire_file_draws"]) == 0 and int(s["pending_pile_draw_count"]) == 0 and s["hand"].size() == 5)

	# 14. 메아리 + 연사 stacking -> next attack triggers 4 times (1 + 3)
	s = _state([200])
	s["next_card_echo_triggers"] = 3
	s = _play(s, _card("rapid_fire"))
	assert(Rules.rapid_fire_stacks(s) == 3)
	expected = _expected_dice(s, 4)
	s = _play(s, _card("dice_throw"))
	assert(s["enemies"][0]["hp"] == 200 - 48 and s["dice"] == expected)

	# 15. 레오 + 마무리 일격: killing enemy 0 & enemy 1 gives +6 energy and +4 pending draws
	s = _state([8, 8, 100])
	s["energy"] = 10
	s = _play_leo(s)
	s["energy"] = 1
	s["piles"] = [[_card("defend"), _card("defend"), _card("defend"), _card("defend"), _card("defend")]]
	# Ensure cast 2 hits enemy 1 by giving enemy 2 hp 8 too
	s["enemies"][2]["hp"] = 8
	s = _play(s, _card("breakthrough_finish"))
	assert(s["energy"] == 6 and int(s["pending_draws"]) == 4)

	# 16. 사서의 특권: draws 2 cards at turn start + old save value migration
	var lib := _card("librarians_privilege")
	assert(int(lib["value"]) == 2 and str(lib["description"]).contains("2장"))
	s = _state([100])
	s["piles"] = [[_card("defend"), _card("defend"), _card("defend")], [_card("defend")]]
	s = _play(s, lib)
	s = Rules.end_turn(s)
	assert(int(s["pending_draws"]) == 2, "Librarian's privilege must grant 2 draws, got %d" % int(s["pending_draws"]))
	var old_lib := {"name": "사서의 특권", "effect": "librarians_privilege", "value": 1, "description": "old"}
	RunSave._update_saved_cards({"deck": [old_lib]})
	assert(int(old_lib["value"]) == 2 and str(old_lib["description"]).contains("2장"))

	print("PASS: multi-cast (Leo/rapid_fire/echo), random retargeting, dice_gamble_strike +10, librarians_privilege 2 draws verified!")
	quit()
