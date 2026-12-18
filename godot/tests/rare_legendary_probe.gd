extends SceneTree

const Rules = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Save = preload("res://scripts/run_save.gd")
const Preview = preload("res://scripts/battle_card_preview.gd")
var serial := 100


func card(title: String) -> Dictionary:
	for bp in Catalog.BASIC_CARDS + Catalog.SPECIAL_CARDS + Catalog.RARE_CARDS + Catalog.LEGENDARY_CARDS:
		if bp.name == title:
			serial += 1
			var result: Dictionary = bp.duplicate(true)
			result.merge({"id": serial, "revealed": true})
			return result
	assert(false, title)
	return {}


func battle(damage := 0) -> Dictionary:
	var enemy := {"name": "target", "hp": 100, "max_hp": 100, "actions": [{"damage": damage}]}
	var s := Rules.start_battle([], 70, enemy, 70)
	s.piles = [[card("수비"), card("수비"), card("수비"), card("수비")], [], []]
	s.energy = 20
	return s


func play(s: Dictionary, title: String) -> Dictionary:
	var c := card(title)
	s.hand.append(c)
	return Rules.play_card(s, c.id)


func _initialize() -> void:
	var s := battle()
	s.enemies[0].hp = 74
	s = play(s, "레오")
	assert(s.energy == 20 and s.pending_draws == 1 and s.discard.back().name == "레오")
	s = Rules.draw_from_file(s, 0)
	s = play(s, "기요틴")
	assert(s.enemy_hp == 2) # 24 then 48 at exactly half health.
	var guillotine := card("기요틴")
	var preview := Preview.describe(guillotine, guillotine.description, {"strength": 24})
	assert(preview.contains("피해를 48") and preview.contains("피해를 72"))
	var old_zero := card("절대영도")
	old_zero.erase("exhaust")
	old_zero.merge({"cost": 2, "block_value": 12, "description": "{defense}방어를 12 얻습니다.\n모든 적에게 {weak}약화를 2 부여합니다."}, true)
	var original := old_zero.duplicate(true)
	Save._update_saved_cards({"deck": [old_zero]})
	assert(old_zero == original)
	s = battle()
	s.enemies.append(s.enemies[0].duplicate(true))
	s = play(s, "절대영도")
	assert(s.energy == 19 and s.player_block == 8 and s.exhausted.back().name == "절대영도")
	assert(s.enemies.all(func(e): return e.weak == 2))
	s = play(s, "재의 갑옷")
	assert(s.player_block == 8)
	var forging := s.duplicate(true)
	var dagger := card("흑요석 단검")
	forging.hand.append(dagger)
	forging.piles[0].append(card("기초 연격"))
	forging = Rules.move_hand_card_to_file(forging, dagger.id, 0)
	assert(forging.player_block == 14 and forging.exhausted.back().name == "기초 연격")
	s = play(s, "천벌")
	assert(s.player_block == 14 and s.enemies.all(func(e): return e.hp == 68))
	s = play(s, "중갑")
	assert(s.player_block == 45 and s.exhausted.back().name == "중갑")
	s = Rules.end_turn(s)
	assert(s.player_block == 25 and s.pending_iron_song.is_empty())
	s = Rules.end_turn(play(battle(12), "성채"))
	assert(s.player_hp == 62)
	s = play(battle(), "타우루스")
	assert(s.strength == 3 and s.agility == 3 and s.energy == 19 and s.discard.back().name == "타우루스")
	for kind in Rules.StatusRules.DEBUFFS:
		s["player_" + kind] = 8
	s = play(s, "비르고")
	for kind in Rules.StatusRules.DEBUFFS:
		assert(s["player_" + kind] == 0)
	assert(s.energy == 19 and s.pending_draws == 0 and s.discard.back().name == "비르고")
	assert(s.magic_resistance == 2 and Rules.end_turn(s).magic_resistance == 0)
	s = play(battle(100), "크럭스")
	assert(s.energy == 28 and s.stars == 8 and s.exhausted.back().name == "크럭스")
	s = play(s, "벨라")
	assert(s.energy == 25)
	assert(s.player_invulnerability_turns == 3 and s.exhausted.back().name == "벨라")
	for turn in 3:
		s = Rules.end_turn(s)
		assert(s.energy == 3 and s.stars == 8 and s.player_hp == 70)
	assert(s.player_invulnerability_turns == 0)
	assert(Rules.end_turn(s).status == "lost")
	check_turn_priority()
	check_file_plays()
	check_leo()
	check_phoenix()
	check_legacy_effects()
	print("PASS: rare and legendary effects, Eridanus limits, Leo combos and Phoenix revival")
	quit()


func check_turn_priority() -> void:
	var split := battle()
	split.enemies.append(split.enemies[0].duplicate(true))
	split.player_block = 13
	split.active_rule_cards = [card("강철의 폭풍")]
	var outcomes := {}
	for battle_seed in range(12):
		split.battle_seed = battle_seed
		var result := Rules.end_turn(split)
		assert(result.enemies[0].hp + result.enemies[1].hp == 187)
		outcomes[result.enemies[0].hp] = true
	assert(outcomes.size() > 2)

	var stacked := battle()
	stacked.enemies.append(stacked.enemies[0].duplicate(true))
	stacked.enemies[0].hp = 1
	stacked.enemies[1].hp = 1
	stacked.player_block = 1
	stacked.active_rule_cards = [card("강철의 폭풍"), card("강철의 폭풍")]
	stacked = Rules.end_turn(stacked)
	assert(stacked.status == "won")

	for reverse in [false, true]:
		var s := battle(4)
		s.active_rule_cards = [card("성채"), card("강철의 폭풍"), card("견고한 태세")]
		if reverse:
			s.active_rule_cards.reverse()
		s.player_block = 20
		s.player_corrosion = 1
		var turn_view := {}
		s = Rules.end_turn(s, null, turn_view)
		assert(turn_view.citadel.player_block == 24 and turn_view.corrosion.player_block == 12)
		assert(s.enemy_hp == 88 and s.player_block == 8)

		s = battle()
		s.active_rule_cards = [card("진화의 나선"), card("별의 샘"), card("잔광")]
		if reverse:
			s.active_rule_cards.reverse()
		s.piles[0].append(card("전투 교본"))
		s = play(play(s, "철의 노래"), "중갑")
		var draw_view := {}
		s = Rules.end_turn(s, draw_view)
		assert(draw_view.before.agility == 1 and draw_view.before.strength == 1)
		assert(draw_view.before.energy == 3 and draw_view.before.stars == 1)
		assert(s.agility == 4 and s.player_block == (5 + 4) + (25 + 4))
		assert(s.pending_iron_song.is_empty())

	var refill := battle()
	refill.active_rule_cards = [card("진화의 나선")]
	refill.piles = [[card("수비")]]
	refill.pending_extra_turns = 1
	refill = Rules.end_turn(play(refill, "철의 노래"))
	assert(refill.has("refill_draw_files") and refill.agility == 1 and refill.stars == 0 and refill.energy == 3)
	assert(refill.player_block == 0)
	refill = Rules.draw_refilled_hand(refill)
	assert(refill.player_block == 6 and refill.agility == 1 and refill.stars == 0 and refill.energy == 3)

	var draws := battle()
	draws.active_rule_cards = [card("사서의 특권"), card("잔광"), card("등대지기")]
	draws.pending_random_turn_draws = 1
	draws.pending_foresight_draws = 1
	draws.piles[0].append(card("수비"))
	draws = Rules.end_turn(draws)
	assert(draws.hand.size() == 3 and draws.hand[1].effect == "radiance")
	assert(draws.player_block == 0 and draws.pending_draws == 3)


func check_file_plays() -> void:
	var s := play(battle(), "에리다누스")
	assert(s.energy == 20 and Rules.eridanus_remaining(s) == 3)
	s.piles[1] = [card("수비"), card("수비")]
	s.piles[0][-2].revealed = false
	assert(Rules.play_card(s, s.piles[0][-2].id).piles == s.piles)
	s.energy = 0
	assert(Rules.play_card(s, s.piles[0].back().id).piles == s.piles)
	s.energy = 5
	s.enemies[0].merge({"seals_pile": true, "sealed_turn": s.turn, "sealed_pile_index": 1}, true)
	assert(Rules.play_card(s, s.piles[1].back().id).piles == s.piles)
	s.enemies[0].seals_pile = false
	for file in [0, 1, 0]:
		s = Rules.play_card(s, s.piles[file].back().id)
	assert(s.energy == 2 and s.player_block == 18 and s.hand.is_empty())
	assert(Rules.eridanus_remaining(s) == 0)
	assert(Rules.play_card(s, s.piles[0].back().id).piles == s.piles)
	s = Rules.end_turn(s)
	assert(Rules.eridanus_remaining(s) == 3)
	var charge := card("과감한 돌진")
	s.piles[0].append(charge)
	var pending := Rules.play_card(s, charge.id)
	assert(pending.pending_discard_count == 1)
	var cancelled := Rules.cancel_pending_play(pending)
	assert(cancelled.piles == s.piles and Rules.eridanus_remaining(cancelled) == 3)
	s = Rules.discard_hand_card_for_pending_play(pending, pending.hand[0].id)
	assert(s.enemy_hp == 85 and s.energy == 2 and Rules.eridanus_remaining(s) == 2)


func check_legacy_effects() -> void:
	var old := [
		{"effect": "leo", "rule": true, "exhaust": true, "cost": 1, "value": 0},
		{"effect": "crux", "rule": true, "value": 5},
		{"effect": "phoenix", "playable": false, "use_mode": "unplayable", "value": 50},
		{"effect": "virgo", "draw": 3},
	]
	for c in old:
		c.id = 42
		c.edition_bound = true
	Save._update_saved_cards({"deck": old})
	assert(old[0].cost == 0 and old[0].draw == 1 and not old[0].has("rule") and not old[0].has("exhaust"))
	assert(old[1].value == 8 and not old[1].has("rule"))
	assert(old[2].playable and old[2].rule and old[2].cost == 2 and old[2].value == 5)
	assert(old[3].temporary_magic_resistance == 2 and not old[3].has("draw"))
	assert(old.all(func(c): return c.id == 42 and c.edition_bound))
	old[2].cost = 0
	Save._update_saved_cards({"deck": old})
	assert(old[2].cost == 0)


func with_leo(s: Dictionary) -> Dictionary:
	return Rules.draw_from_file(play(s, "레오"), 0)


func check_leo() -> void:
	var s := play(with_leo(battle()), "크럭스")
	assert(s.energy == 36 and s.stars == 16 and s.exhausted.size() == 1)
	s = play(s, "타우루스")
	assert(s.strength == 3 and s.agility == 3)
	s = play(with_leo(battle()), "벨라")
	assert(s.player_invulnerability_turns == 6 and s.energy == 17)
	s = play(with_leo(battle()), "호롤로지움")
	assert(s.pending_extra_turns == 2)
	s = Rules.end_turn(with_leo(battle()))
	s = play(s, "타우루스")
	assert(s.strength == 6 and s.agility == 6 and s.energy == 2)


func check_phoenix() -> void:
	var s := battle(80)
	s.hand.append(card("피닉스"))
	assert(Rules.end_turn(s).status == "lost")
	s.enemies[0].actions[0].hits = 3
	s.enemies.append(s.enemies[0].duplicate(true))
	for i in 4:
		s.piles[0].append(card("수비"))
	s = play(with_leo(s), "피닉스")
	assert(s.energy == 18 and s.active_rule_cards.size() == 2)
	var view := {}
	s = Rules.end_turn(s, null, view)
	assert(view.steps[0].player_hp == 0 and not view.steps[0].has("hits"))
	assert(s.turn == 2 and s.status == "playing" and s.player_hp == 5 and s.enemy_hp == 100)
	assert(s.player_invulnerability_turns == 1 and s.active_rule_cards.size() == 1)
	assert(s.get("permanent_consumed", {}).is_empty())
	s = Rules.end_turn(s)
	assert(s.player_hp == 5 and s.player_invulnerability_turns == 0)
	s = Rules.end_turn(s)
	assert(s.turn == 4 and s.player_hp == 5 and s.active_rule_cards.is_empty())
	assert(s.player_invulnerability_turns == 1)
	s = Rules.end_turn(s)
	assert(s.turn == 5 and s.player_invulnerability_turns == 0)
	assert(Rules.end_turn(s).status == "lost")

	s = play(battle(80), "피닉스")
	s.player_hp = 1
	s = play(s, "혈투")
	assert(s.turn == 2 and s.player_hp == 5 and s.enemy_hp == 88)
	s = play(battle(), "피닉스")
	s.player_hp = 1
	s.enemies[0].thorns = 5
	s = play(s, "기요틴")
	assert(s.turn == 2 and s.player_hp == 5 and s.enemy_hp == 76)
	s = play(battle(), "피닉스")
	s.player_hp = 5
	s.hand.append(Catalog.create_toxic_slime_card(909))
	s.pending_extra_turns = 1
	s = Rules.end_turn(s, null, view)
	assert(s.player_hp == 5 and s.player_invulnerability_turns == 1 and s.enemy_hp == 100)
	s = play(battle(), "피닉스")
	s.enemies[0].hp = 10
	s.enemies[0].powder = 100
	s = play(s, "천벌")
	assert(s.status == "won" and s.player_hp == 5)
