extends SceneTree

const Catalog = preload("res://scripts/card_catalog.gd")
const Rules = preload("res://scripts/battle_rules.gd")
const Formatter = preload("res://scripts/card_description_formatter.gd")
const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")


func _initialize() -> void:
	for name in ["몸 사리기", "기회 창출"]:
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
		before.hand = [card] # Neither defense requires another hand card as payment.
		before.piles = [[bottom, top], [other]]
		before.discard = []
		before.energy = 3
		var after := Rules.play_card(before, 100)
		assert(after.energy == 2 and after.hand.is_empty())
		assert(int(after.get("pending_discard_count", 0)) == 0)
		assert(not card.has("discard_cost"))
		var text := Formatter.format(card)
		if name == "몸 사리기":
			assert(after.player_block == 8)
			assert(after.pending_pile_operation == "discardTop")
			assert(int(after.get("pending_draws", 0)) == 0)
			assert(text.contains("파일에서 카드를 1장 버립니다.") and not text.contains("버리기 1."))
			after = Rules.resolve_pile_operation(after, 0)
			assert(after.piles[0].size() == 1 and after.piles[0][0].id == 101)
			assert(after.discard.filter(func(c): return c.id == 102).size() == 1)
			# With one eligible file the existing forced-choice shortcut still applies.
			before.piles.pop_back()
			var forced := Rules.play_card(before, 100)
			assert(forced.pending_pile_operation == "" and forced.piles[0].size() == 1)
			assert(forced.discard.filter(func(c): return c.id == 102).size() == 1)
		else:
			assert(after.player_block == 5)
			assert(after.pending_pile_operation == "" and after.pending_draws == 1)
			assert(text.contains("카드를 1장 뽑습니다.") and not text.contains("버립니다"))
			after = Rules.draw_from_file(after, 0)
			assert(after.hand.size() == 1 and after.hand[0].id == 102)
			assert(after.piles[0].size() == 1 and after.pending_draws == 0)
	_check_counter_strike()
	var curtain: Dictionary = Catalog.BASIC_CARDS.filter(func(c): return c.name == "별의 장막")[0].duplicate(true)
	curtain.id = 200
	var state := Rules.start_battle([], 70, {"name": "target", "hp": 1000, "actions": [{"damage": 0}]}, 70)
	state.hand = [curtain]
	state.energy = 3
	var stars := int(state.stars)
	state = Rules.play_card(state, 200)
	assert(state.energy == 1 and state.player_block == 13 and state.stars == stars + 1)
	print("PASS: file discard and draw defenses, 13-block star curtain, targeted 7-block/3-damage counter strike, independent strength/agility and previews")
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
		assert(preview.contains("방어를 %d" % (10 if boosted else 7)))
		assert(preview.contains("피해를 %d" % (5 if boosted else 3)))
		var after := Rules.play_card(state, 300)
		assert(after.energy == 2 and after.player_block == (10 if boosted else 7))
		assert(after.enemies[0].hp == (95 if boosted else 97))
