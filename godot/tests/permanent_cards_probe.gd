extends SceneTree

const Battle = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Model = preload("res://scripts/deck_generation_model.gd")
const Map = preload("res://scripts/map_rules.gd")
const Save = preload("res://scripts/run_save.gd")
const Stickers = preload("res://scripts/stickers.gd")
const Keywords = preload("res://scripts/card_keywords.gd")
const DescriptionText = preload("res://scripts/card_description_text.gd")
const Formatter = preload("res://scripts/card_description_formatter.gd")
const Preview = preload("res://scripts/battle_card_preview.gd")
const TARGETS := [[.40, 0, 0], [.35, .05, 0], [.26, .14, 0], [.20, .17, .03], [.13, .18, .09], [.09, .17, .14], [.06, .14, .20]]


func _card(effect: String, card_id: int) -> Dictionary:
	for blueprint in Catalog.PERMANENT_CARDS:
		if blueprint.effect == effect:
			return Catalog._make_permanent_card(blueprint, card_id)
	assert(false, "Missing card: " + effect)
	return {}


func _battle() -> Dictionary:
	return Battle.start_battle([], 70, {"enemies": [
		{"name": "Boss", "hp": 50, "max_hp": 100, "physical_block": 20, "is_boss": true, "actions": [{"damage": 0}]},
		{"name": "Other", "hp": 100, "max_hp": 100, "actions": [{"damage": 0}]},
	]}, 70, [], 20, null, 12)


func _check_battle() -> void:
	var legal: Dictionary = Catalog.RARE_CARDS.filter(func(card): return card.effect == "legal_interpretation")[0]
	var liberation := _card("legal_interpretation", 189)
	for card in [legal, liberation]:
		assert(not card.get("rule", false))
		assert(DescriptionText.to_bbcode(card.description).contains("[b]룰[/b]"))
		assert(Keywords.tooltip_sections(card).any(func(section): return section.title == "룰"))
	assert(not DescriptionText.to_bbcode("룰렛을 돌립니다.").contains("[b]룰[/b]"))
	assert(Keywords.tooltip_sections({"description": "{rule}룰을 확인합니다. {rule}룰 카드입니다.", "playable": true}).size() == 1)
	assert(Keywords.tooltip_sections({"description": "룰 카드와 보존.", "playable": true}).is_empty())
	assert(not DescriptionText.to_bbcode("룰 카드와 보존.").contains("[b]"))
	assert(Keywords.tooltip_sections(liberation).all(func(section): return section.title != "소멸"))
	var stance: Dictionary = Catalog.RARE_CARDS.filter(func(card): return card.effect == "sturdy_stance")[0]
	assert(Formatter.format(stance).contains("방어도를 15까지 보존합니다."))
	assert(Keywords.tooltip_sections(stance).all(func(section): return section.title != "보존"))
	var bookmarked := Stickers.with_card_stickers(legal, ["bookmark"])
	assert(Formatter.format_markup(bookmarked) == Formatter.format_markup(legal))
	assert(Keywords.tooltip_sections(bookmarked).any(func(section): return section.title == "책갈피 스티커"))
	assert(Keywords.tooltip_sections(bookmarked).all(func(section): return section.title != "보존"))
	for pool in [Catalog.BASIC_CARDS, Catalog.SPECIAL_CARDS, Catalog.RARE_CARDS,
			Catalog.LEGENDARY_CARDS, Catalog.PERMANENT_CARDS]:
		for card in pool:
			var marked := Formatter.format_markup(card)
			assert(not Keywords.plain_text(marked).contains("{"), "Malformed keyword marker on %s" % card.name)
			if card.get("rule", false):
				assert(marked.contains("{rule}룰"), "Missing 룰 marker on %s" % card.name)

	var solar := _card("solar_fragment", 190)
	assert(Battle.CardUse.requires_target(solar) and Battle.CardUse.is_attack(solar))
	assert(Formatter.format(solar) == "피해를 24 줍니다.\n취약을 3 부여합니다.\n영구 소멸.")
	var old_solar := solar.duplicate(true)
	old_solar.merge({"kind": "skill", "use_mode": "untargeted", "value": 32, "description": "{damage}피해를 32 줍니다.", "stickers": ["hook"]}, true)
	Save._update_saved_cards({"deck": [old_solar]})
	assert(old_solar.value == 24 and Battle.CardUse.requires_target(old_solar) and Battle.CardUse.is_attack(old_solar))
	assert(Formatter.format(old_solar) == Formatter.format(solar))
	assert(old_solar.permanent_origin_id == 190 and Stickers.has_sticker(old_solar, "hook"))
	var single := _battle()
	single.hand = [solar]
	assert(Preview.describe(solar, solar.description, single, 0).contains("피해를 4 줍니다."))
	var single_view := {}
	single = Battle.play_card(Battle.select_enemy_target(single, 1), solar.id, single_view)
	assert(single.enemies[0].hp == 50 and single.enemies[1].hp == 76)
	assert(single.enemies[0].get("vulnerable", 0) == 0 and single.enemies[1].vulnerable == 3)
	assert(single_view.hits.size() == 1 and single_view.hits[0].enemy_index == 1)
	var copy := solar.duplicate(true)
	copy.id = -40
	var another_copy := copy.duplicate(true)
	another_copy.id = -41
	var before := _battle()
	before.hand = [solar, copy, another_copy]
	before.next_card_echo_triggers = 3
	var echo_view := {}
	var after := Battle.play_card(Battle.select_enemy_target(before, 1), -40, echo_view)
	assert(echo_view.hits.map(func(hit): return hit.damage) == [24, 36, 36])
	assert(after.enemies[0].hp == 50 and after.enemies[1].hp == 4)
	assert(after.enemies[1].vulnerable == 9)
	assert(after.permanent_consumed == {190: true})
	assert(after.hand.size() == 2 and after.exhausted.size() == 1)
	var saved := {"deck": [solar], "owned_decks": [{"cards": [solar]}]}
	Save.consume_permanent_cards(saved, after.permanent_consumed, {})
	assert(saved.deck.is_empty() and saved.owned_decks[0].cards.is_empty())
	assert(Battle.play_card(Battle.select_enemy_target(after, 0), -41).enemies[0].hp == 46)

	var decree := _card("death_sentence", 191)
	before = _battle()
	before.hand = [decree]
	var invalid := Battle.play_card(Battle.select_enemy_target(before, 1), decree.id)
	assert(invalid.hand.size() == 1 and invalid.energy == before.energy and not invalid.has("permanent_consumed"))
	after = Battle.play_card(before, decree.id)
	assert(after.enemies[0].hp == 0 and after.enemies[1].hp == 100 and after.permanent_consumed.has(191))
	assert(after.energy == before.energy and decree.cost == 0)
	var old_decree := decree.duplicate(true)
	old_decree.cost = 2
	Save._update_saved_cards({"deck": [old_decree]})
	assert(old_decree.cost == 0 and old_decree.permanent_origin_id == decree.id)

	var contract := _card("blank_contract", 192)
	var contract_target := Catalog._make_card(Catalog.BASIC_CARDS[0], 199)
	before = _battle()
	before.hand = [contract]
	after = Battle.play_card(before, contract.id)
	assert(Battle.effective_card_cost(after, contract_target) == 0)
	after = Battle.end_turn(after)
	assert(Battle.effective_card_cost(after, contract_target) == 0)
	after = Battle.end_turn(after)
	assert(Battle.effective_card_cost(after, contract_target) == contract_target.cost)

	var hourglass := _card("last_hourglass", 193)
	before = _battle()
	before.hand = [hourglass]
	after = Battle.end_turn(Battle.play_card(before, hourglass.id))
	assert(after.turn == before.turn + 1 and after.pending_extra_turns == 0)
	for effect in ["meteor", "large_prism", "legal_interpretation"]:
		assert(not Stickers.has_sticker(_card(effect, 194), "comet"))
	var old_star_chart := _card("meteor", 194)
	old_star_chart.merge({"effect": "star_flood", "kind": "skill", "value": 5}, true)
	old_star_chart["comet"] = true
	old_star_chart["stickers"] = ["comet", "moonstone"]
	var manually_stickered := _card("large_prism", 195)
	manually_stickered["stickers"] = ["comet"]
	Save._update_saved_cards({"deck": [old_star_chart, manually_stickered]})
	assert(not old_star_chart.has("comet") and Stickers.card_sticker_ids(old_star_chart) == ["moonstone"])
	assert(old_star_chart.effect == "meteor" and old_star_chart.value == 9 and old_star_chart.kind == "strike")
	assert(old_star_chart.permanent_origin_id == 194 and old_star_chart.description.ends_with("{permanent}영구 소멸."))
	assert(Stickers.has_sticker(manually_stickered, "comet"))


func _check_new_permanent_effects() -> void:
	var dagger := _card("hornet_swarm_dagger", 200)
	var before := _battle()
	before.hand = [dagger]
	var view := {}
	var after := Battle.play_card(Battle.select_enemy_target(before, 1), dagger.id, view)
	assert(view.hits.size() == 15 and view.hits.all(func(hit): return hit.damage == 1 and hit.enemy_index == 1))
	assert(after.enemies[1].hp == 85 and after.permanent_consumed.has(dagger.id) and after.energy == before.energy)

	var chart := _card("meteor", 201)
	before = _battle()
	before.enemies[0].physical_block = 0
	before.hand = [chart]
	before.stars = 3
	before.temporary_solitaire_actions = 1
	after = Battle.play_card(before, chart.id, view)
	assert(view.hits.size() == 4 and view.hits.all(func(hit): return hit.damage == 9))
	assert(after.stars == 0 and after.temporary_solitaire_actions == 0 and after.permanent_consumed.has(chart.id))

	var quill := _card("sulfur_quill", 202)
	var evade: Dictionary = Catalog.SPECIAL_CARDS.filter(func(card): return card.name == "과감한 회피")[0]
	evade = Catalog._make_card(evade, 203)
	var discarded_a := Catalog._make_card(Catalog.BASIC_CARDS[0], 204)
	var discarded_b := Catalog._make_card(Catalog.BASIC_CARDS[1], 205)
	before = _battle()
	before.enemies[0].physical_block = 0
	before.hand = [quill, evade, discarded_a, discarded_b]
	after = Battle.play_card(before, quill.id)
	assert(after.permanent_consumed.has(quill.id) and after.enemies[0].hp == 50)
	after = Battle.play_card(after, evade.id, view)
	assert(after.enemies[0].hp == 0 and after.enemies[1].hp == 50 and view.hits.size() == 4)
	assert(after.enemy_hp == 50 and after.target_enemy_index == 1)

	before = _battle()
	before.hand = [quill]
	before.piles = [[discarded_a.duplicate(true)]]
	after = Battle.play_card(before, quill.id)
	after.pending_pile_operation = "discardTop"
	var file_discard_view := {}
	after = Battle.resolve_pile_operation(after, 0, file_discard_view)
	assert(file_discard_view.hits.size() == 2 and after.enemies[0].hp == 45 and after.enemies[1].hp == 75)

	before = _battle()
	before.hand = [quill, discarded_b]
	before.piles = [[discarded_a.duplicate(true)]]
	after = Battle.play_card(before, quill.id)
	after.enemies[0].discard_pile_index = 0
	Battle._discard_targeted_file_top(after, 0, 1)
	assert(after.enemies[0].hp == 50 and after.enemies[1].hp == 100)
	after = Battle.end_turn(after)
	assert(not after.has("sulfur_quill_damage") and after.enemies[1].hp == 100)

	before = _battle()
	before.enemies[0].hp = 5
	before.enemies[0].physical_block = 0
	before.enemies[1].hp = 5
	before.hand = [quill, evade, discarded_a, discarded_b]
	after = Battle.play_card(before, quill.id)
	after = Battle.play_card(after, evade.id, view)
	assert(after.status == "won" and after.pending_play_card_id == -1 and after.player_block == 0)
	assert(view.hits.size() == 2 and after.hand.any(func(card): return card.id == evade.id))


func _check_decks() -> void:
	for region in range(1, 8):
		var random := RandomNumberGenerator.new()
		random.seed = 9074 + region
		var counts := [0.0, 0.0, 0.0]
		var score_sums := [0.0, 0.0]
		var deck_counts := [0, 0]
		for sample in range(4500):
			var deck: Dictionary = Catalog.create_region_deck(region, 100, random).deck
			var shape: Dictionary = deck.generation
			var actual := [0, 0, 0]
			for card in deck.cards:
				if card.rarity == "permanent":
					actual[int(card.tier) - 1] += 1
					assert(card.id == card.permanent_origin_id)
			assert(actual == shape.get("permanent_counts", [0, 0, 0]))
			assert(deck.cards.size() <= deck.capacity)
			var points := 0
			for i in range(3):
				points += actual[i] * Model.PERMANENT_POINTS[i]
				counts[i] += actual[i]
			assert(shape.spent == Model.score([shape.x, shape.y1, shape.y2, shape.z, shape.w]) + points)
			var group := int(points > 0)
			score_sums[group] += shape.spent
			deck_counts[group] += 1
		var mean := counts.map(func(count): return count / 4500.0)
		for i in range(3):
			assert(absf(mean[i] - TARGETS[region - 1][i]) < .04)
		assert(absf(mean[0] + mean[1] + mean[2] - .40) < .04)
		print("Region %d tier means %s, ordinary/with-card scores %.2f / %.2f" % [
			region, str(mean), score_sums[0] / deck_counts[0], score_sums[1] / deck_counts[1]])


func _check_floor() -> void:
	for region in range(1, 8):
		var map := Map.create_empty_map(1901)
		Map.generate_region(map, region, 1901)
		var tiers: Array[int] = []
		var spawns := []
		for spawn in map.floor_card_spawns:
			var tier := int(spawn.get("permanent_tier", 0))
			if tier > 0:
				tiers.append(tier)
				spawns.append(spawn)
		assert(tiers == Map.REGION_PERMANENT_CARD_TIERS[region - 1])
		var random := RandomNumberGenerator.new()
		var result := Catalog.materialize_field_card_spawns(spawns, 200, random)
		for index in range(tiers.size()):
			var card: Dictionary = result.drops[index].card
			assert(card.rarity == "permanent" and card.tier == tiers[index])


func _initialize() -> void:
	_check_battle()
	_check_new_permanent_effects()
	_check_decks()
	_check_floor()
	print("PASS: permanent card combat, lineage, tier counts, exact spent points, and regional floor spawns")
	quit()
