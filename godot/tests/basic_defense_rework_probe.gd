extends SceneTree

const Catalog = preload("res://scripts/card_catalog.gd")
const Rules = preload("res://scripts/battle_rules.gd")
const Formatter = preload("res://scripts/card_description_formatter.gd")
const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")
const RunSave = preload("res://scripts/run_save.gd")


func _initialize() -> void:
	for name in ["몸 사리기", "기회 창출", Catalog.TRAILBLAZING_SLASH_NAME]:
		var card: Dictionary = Catalog.BASIC_CARDS.filter(func(c): return c.name == name)[0].duplicate(true)
		card.merge({"id": 100, "revealed": true}, true)
		var bottom: Dictionary = PlainCards.CARDS[0].duplicate(true)
		bottom.merge({"id": 101, "revealed": false}, true)
		var top: Dictionary = PlainCards.CARDS[1].duplicate(true)
		top.merge({"id": 102, "revealed": true}, true)
		var other := top.duplicate(true)
		other.id = 103
		var before := Rules.start_battle([], 70,
			{"name": "target", "hp": 1000, "max_hp": 1000, "actions": [{"damage": 0}]}, 70)
		before.hand = [card]
		before.piles = [[bottom, top], [other]]
		before.discard = []
		before.energy = 3
		var text := Formatter.format(card)
		if name == "몸 사리기":
			var after := Rules.play_card(before, 100)
			assert(card.cost == 1 and not card.has("discard_cost"))
			assert(after.energy == 2 and after.hand.is_empty() and after.player_block == 6)
			assert(text.contains("방어를 6 얻습니다.") and not text.contains("버리기"))
			assert(after.piles == before.piles)
		else:
			assert(text.contains("카드를 무작위로 1장 뽑습니다."))
			var saved_card := card.duplicate(true)
			saved_card.erase("draw_randomly")
			RunSave._update_saved_cards({"deck": [saved_card]})
			assert(saved_card.draw_randomly and Formatter.format(saved_card) == text)
			var drew := {}
			for seed_value in range(12):
				before.battle_seed = seed_value
				var after := Rules.play_card(before, 100)
				assert(after.energy == 2 and after.hand.size() == 1)
				assert(after.pending_draws == 0 and after.pending_pile_draw_count == 0)
				assert(after.player_block == (4 if name == "기회 창출" else 0))
				assert(after.enemies[0].hp == (1000 if name == "기회 창출" else 994))
				drew[after.hand[0].id] = true
			assert(drew == {102: true, 103: true})
			before.enemies[0].merge({"seals_pile": true, "sealed_pile_index": 0, "sealed_turn": before.turn}, true)
			var sealed_draw := Rules.play_card(before, 100)
			assert(sealed_draw.hand.size() == 1 and sealed_draw.hand[0].id == 103)
			assert(sealed_draw.piles[0].size() == 2 and sealed_draw.pending_draws == 0)
	_check_counter_strike()
	var curtain: Dictionary = Catalog.BASIC_CARDS.filter(func(c): return c.name == "별의 장막")[0].duplicate(true)
	curtain.id = 200
	var state := Rules.start_battle([], 70, {"name": "target", "hp": 1000, "actions": [{"damage": 0}]}, 70)
	state.hand = [curtain]
	state.energy = 1
	assert(curtain.cost == 2 and not Rules.can_pay_card_cost(state, curtain))
	state.energy = 3
	var stars := int(state.stars)
	assert(Formatter.format(curtain) == "방어를 9 얻습니다.\n★을 얻습니다.")
	state = Rules.play_card(state, 200)
	assert(state.energy == 1 and state.player_block == 9 and state.stars == stars + 1)
	print("PASS: automatic basic draws, sealed files, saved cards, block and star defenses, counter strike and previews")
	quit()


func _check_counter_strike() -> void:
	var card: Dictionary = Catalog.BASIC_CARDS.filter(func(c): return c.name == "맞받아치기")[0].duplicate(true)
	card.id = 300
	assert(card.basic_role == "defense" and card.use_mode == "targeted" and card.cost == 1)
	for boosted in [false, true]:
		var state := Rules.start_battle([], 70, {"name": "target", "hp": 100, "max_hp": 100, "actions": [{"damage": 0}]}, 70)
		state.hand = [card]
		state.energy = 3
		state.strength = 2 if boosted else 0
		state.agility = 3 if boosted else 0
		var preview := Formatter.format(card, state, true)
		assert(preview.contains("방어를 %d" % (7 if boosted else 4)))
		assert(preview.contains("피해를 %d" % (6 if boosted else 4)))
		var after := Rules.play_card(state, 300)
		assert(after.energy == 2 and after.player_block == (7 if boosted else 4))
		assert(after.enemies[0].hp == (94 if boosted else 96))
