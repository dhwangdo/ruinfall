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
	assert(s.energy == 19)
	s = play(s, "기요틴")
	assert(s.enemy_hp == 2) # 24 then 48 at exactly half health.
	var guillotine := card("기요틴")
	var preview := Preview.describe(guillotine, guillotine.description, {"strength": 24})
	assert(preview.contains("피해를 48") and preview.contains("피해를 72"))
	s = battle()
	s.enemies.append(s.enemies[0].duplicate(true))
	s = play(s, "절대영도")
	assert(s.player_block == 12 and s.enemies.all(func(e): return e.weak == 2))
	s = play(s, "장송곡")
	assert(s.player_block == 12)
	var forging := s.duplicate(true)
	var dagger := card("흑요석 단검")
	forging.hand.append(dagger)
	forging.piles[0].append(card("기초 연격"))
	forging = Rules.move_hand_card_to_file(forging, dagger.id, 0)
	assert(forging.player_block == 18 and forging.exhausted.back().name == "기초 연격")
	s = play(s, "천벌")
	assert(s.player_block == 18 and s.enemies.all(func(e): return e.hp == 68))
	s = play(s, "중갑")
	assert(s.player_block == 49 and s.exhausted.back().name == "중갑")
	s = Rules.end_turn(s)
	assert(s.player_block == 25 and s.pending_iron_song.is_empty())
	s = Rules.end_turn(play(battle(12), "성채"))
	assert(s.player_hp == 66)
	s = play(battle(), "타우루스")
	assert(s.strength == 3 and s.agility == 3 and s.energy == 19 and s.discard.back().name == "타우루스")
	for kind in Rules.StatusRules.DEBUFFS:
		s["player_" + kind] = 8
	s = play(s, "비르고")
	for kind in Rules.StatusRules.DEBUFFS:
		assert(s["player_" + kind] == 0)
	assert(s.energy == 19 and s.pending_draws == 3 and s.discard.back().name == "비르고")
	assert(s.magic_resistance == 0)
	s = play(play(battle(100), "아리에스"), "크럭스")
	s = play(s, "벨라")
	assert(s.player_invulnerability_turns == 3 and s.exhausted.back().name == "벨라")
	for turn in 3:
		s = Rules.end_turn(s)
		assert(s.energy == 6 and s.stars == 5 * (turn + 1) and s.player_hp == 70)
	assert(s.player_invulnerability_turns == 0)
	assert(Rules.end_turn(s).status == "lost")
	check_file_plays()
	check_phoenix()
	print("PASS: new rare and legendary effects, Eridanus limits and Phoenix consumption")
	quit()


func check_file_plays() -> void:
	var s := play(battle(), "에리다누스")
	assert(s.energy == 18 and Rules.eridanus_remaining(s) == 3)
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


func check_phoenix() -> void:
	var phoenix := card("피닉스")
	var s := battle(80)
	s.hand.append(phoenix)
	var view := {}
	s = Rules.end_turn(s, null, view)
	assert(view.steps[0].hits[0].damage == 50 and not view.has("hits"))
	assert(s.status == "playing" and s.player_hp == 35 and s.enemy_hp == 50)
	assert(s.permanent_consumed.has(phoenix.id) and s.discard.is_empty())
	assert(Rules.end_turn(s).status == "lost")
	var deck := {"cards": [phoenix], "editions": ["legendPhoenix"]}
	var saved := {"deck": [phoenix], "owned_decks": [deck]}
	Save.consume_permanent_cards(saved, s.permanent_consumed, {})
	assert(saved.deck.is_empty() and deck.cards.is_empty() and deck.editions.is_empty())
	s = battle()
	s.piles[0].append(phoenix)
	s.player_hp = 1
	s.enemies.append(s.enemies[0].duplicate(true))
	s = play(s, "혈투")
	assert(s.player_hp == 35 and s.enemies[0].hp == 38 and s.enemies[1].hp == 50)
	assert(s.piles[0].back().revealed and s.permanent_consumed.has(phoenix.id))
	s = battle()
	s.player_hp = 1
	s.enemies[0].thorns = 5
	phoenix.token = true
	s.hand.append(phoenix)
	s = play(s, "기요틴")
	assert(s.player_hp == 35 and s.enemy_hp == 26 and not s.has("permanent_consumed"))
	s = battle(90)
	s.enemies[0].hp = 45
	s.discard.append(card("피닉스"))
	s = Rules.end_turn(s)
	assert(s.status == "won" and s.player_hp == 35)
	s = battle()
	s.player_hp = 5
	s.hand = [card("피닉스"), Catalog.create_toxic_slime_card(909)]
	s = Rules.end_turn(s, null, view)
	assert(s.player_hp == 35 and s.enemy_hp == 50 and view.toxic_slime.hits.size() == 1)
	s = battle()
	s.enemies[0].hp = 10
	s.enemies[0].powder = 100
	s.hand.append(card("피닉스"))
	s = play(s, "천벌")
	assert(s.status == "won" and s.player_hp == 35)
