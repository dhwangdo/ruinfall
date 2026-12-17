extends SceneTree

const Battle = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Model = preload("res://scripts/deck_generation_model.gd")
const Map = preload("res://scripts/map_rules.gd")
const FloorDecks = preload("res://scripts/floor_deck_generation.gd")
const Save = preload("res://scripts/run_save.gd")
const Stickers = preload("res://scripts/stickers.gd")
const Keywords = preload("res://scripts/card_keywords.gd")
const DescriptionText = preload("res://scripts/card_description_text.gd")
const Formatter = preload("res://scripts/card_description_formatter.gd")
const Preview = preload("res://scripts/battle_card_preview.gd")
const Presentation = preload("res://scripts/battle_card_presentation.gd")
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
	var bookmarked := legal.duplicate(true)
	bookmarked.stickers = ["bookmark"]
	assert(Formatter.format_markup(bookmarked) == Formatter.format_markup(legal))
	assert(Keywords.tooltip_sections(bookmarked).all(func(section): return section.kind != "sticker"))
	assert(Keywords.tooltip_sections(bookmarked).all(func(section): return section.title != "보존"))
	for pool in [Catalog.BASIC_CARDS, Catalog.SPECIAL_CARDS, Catalog.RARE_CARDS,
			Catalog.LEGENDARY_CARDS, Catalog.PERMANENT_CARDS]:
		for card in pool:
			var marked := Formatter.format_markup(card)
			assert(not Keywords.plain_text(marked).contains("{"), "Malformed keyword marker on %s" % card.name)
			if card.get("rule", false):
				assert(marked.contains("{rule}룰"), "Missing 룰 marker on %s" % card.name)

	var solar := _card("solar_fragment", 190)
	assert(not Battle.CardUse.requires_target(solar) and not Battle.CardUse.is_attack(solar))
	assert(Formatter.format(solar) == "모든 적에게 약화와 취약을 4 부여합니다.\n영구 소멸.")
	var old_solar := solar.duplicate(true)
	old_solar.merge({"kind": "strike", "use_mode": "targeted", "value": 32, "description": "{damage}피해를 32 줍니다.", "stickers": ["hook"]}, true)
	Save._update_saved_cards({"deck": [old_solar]})
	assert(old_solar.value == 4 and not Battle.CardUse.requires_target(old_solar) and not Battle.CardUse.is_attack(old_solar))
	assert(Formatter.format(old_solar) == Formatter.format(solar))
	assert(old_solar.permanent_origin_id == 190 and old_solar.stickers == ["hook"] and not Stickers.has_sticker(old_solar, "hook"))
	var single := _battle()
	single.hand = [solar]
	single.strength = 7
	single.double_next_attack_damage = true
	assert(Preview.describe(solar, solar.description, single, 0) == solar.description)
	var single_view := {}
	single = Battle.play_card(single, solar.id, single_view)
	assert(single.enemies[0].hp == 50 and single.enemies[0].physical_block == 20 and single.enemies[1].hp == 100)
	assert(single.enemies.all(func(enemy): return enemy.weak == 4 and enemy.vulnerable == 4))
	assert(single_view.get("hits", []).is_empty() and single.double_next_attack_damage)
	var copy := solar.duplicate(true)
	copy.id = -40
	var another_copy := copy.duplicate(true)
	another_copy.id = -41
	var before := _battle()
	before.hand = [solar, copy, another_copy]
	before.next_card_echo_triggers = 3
	var echo_view := {}
	var after := Battle.play_card(Battle.select_enemy_target(before, 1), -40, echo_view)
	assert(echo_view.get("hits", []).is_empty())
	assert(after.enemies[0].hp == 50 and after.enemies[1].hp == 100)
	assert(after.enemies.all(func(enemy): return enemy.weak == 12 and enemy.vulnerable == 12))
	assert(after.permanent_consumed == {190: true})
	assert(after.hand.size() == 2 and after.exhausted.size() == 1)
	var saved := {"deck": [solar], "owned_decks": [{"cards": [solar]}]}
	Save.consume_permanent_cards(saved, after.permanent_consumed, {})
	assert(saved.deck.is_empty() and saved.owned_decks[0].cards.is_empty())
	assert(Battle.play_card(after, -41).enemies[0].weak == 16)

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
	assert(not old_star_chart.has("comet") and old_star_chart.stickers == ["moonstone"])
	assert(old_star_chart.effect == "meteor" and old_star_chart.value == 9 and old_star_chart.kind == "strike")
	assert(old_star_chart.meteor_star_gain == 2)
	assert(old_star_chart.permanent_origin_id == 194 and old_star_chart.description.ends_with("{permanent}영구 소멸."))
	assert(manually_stickered.stickers == ["comet"] and not Stickers.has_sticker(manually_stickered, "comet"))


func _check_new_permanent_effects() -> void:
	var dagger := _card("hornet_swarm_dagger", 200)
	var before := _battle()
	before.hand = [dagger]
	var view := {}
	var after := Battle.play_card(Battle.select_enemy_target(before, 1), dagger.id, view)
	assert(view.hits.size() == 15 and view.hits.all(func(hit): return hit.damage == 1 and hit.enemy_index == 1))
	assert(Presentation.hit_gap_ms(5) == 220)
	assert(Presentation.hit_gap_ms(9) == 110)
	assert(Presentation.hit_gap_ms(view.hits.size()) == 63)
	assert(Presentation.hit_gap_ms(30) == 60)
	assert(after.enemies[1].hp == 85 and after.permanent_consumed.has(dagger.id) and after.energy == before.energy)

	var chart := _card("meteor", 201)
	before = _battle()
	before.enemies[0].physical_block = 0
	before.enemies[0].hp = 100
	before.hand = [chart]
	before.stars = 3
	before.temporary_solitaire_actions = 1
	after = Battle.play_card(before, chart.id, view)
	assert(view.hits.size() == 6 and view.hits.all(func(hit): return hit.damage == 9))
	assert(after.stars == 0 and after.temporary_solitaire_actions == 0 and after.permanent_consumed.has(chart.id))

	var clover := _card("dice_twenty_leaf_clover", 202)
	var draw_pile: Array[Dictionary] = []
	for index in range(3):
		draw_pile.append(Catalog._make_card(Catalog.BASIC_CARDS[index], 204 + index))
	before = _battle()
	before.hand = [clover]
	before.piles = [draw_pile]
	after = Battle.play_card(before, clover.id)
	assert(clover.tier == 1 and after.energy == before.energy and after.permanent_consumed.has(clover.id))
	assert(after.dice == [20] and after.pending_draws == 2)
	after = Battle.draw_from_file(Battle.draw_from_file(after, 0), 0)
	assert(after.hand.size() == 2 and after.pending_draws == 0)

	var blank_check := _card("blank_contract", 203)
	blank_check.draw = 1
	Save._update_saved_cards({"deck": [blank_check]})
	assert(blank_check.draw == 3 and Formatter.format(blank_check).contains("카드를 3장 뽑습니다."))
	before = _battle()
	before.hand = [blank_check]
	before.piles = [draw_pile]
	after = Battle.play_card(before, blank_check.id)
	assert(after.pending_draws == 3)
	for _draw in range(3):
		after = Battle.draw_from_file(after, 0)
	assert(after.hand.size() == 3 and after.pending_draws == 0)
	assert(Battle.effective_card_cost(after, after.hand[0]) == 0)


func _check_region_one_count_table() -> void:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Model.PERMANENT_TABLE_PATH))
	var cdf := 0.0
	var mean := 0.0
	var second_moment := 0.0
	var tail := 0.0
	for row: Array in table.rows[0]:
		var probability := float(row[3]) - cdf
		cdf = float(row[3])
		var count := int(row[0])
		assert(probability > 0.0 and row[1] == 0 and row[2] == 0)
		mean += count * probability
		second_moment += count * count * probability
		if count >= 4:
			tail += probability
	assert(cdf == 1.0)
	var sigma := sqrt(second_moment - mean * mean)
	assert(absf(mean - 0.4) < 1e-8 and absf(second_moment - 0.52) < 1e-8)
	assert(absf(sigma - 0.6) < 1e-8 and absf(tail - 0.001) < 1e-8)
	print("Region 1 count table: mean=%.9f sigma=%.9f P(4+)=%.9f" % [mean, sigma, tail])


func _check_decks() -> void:
	var fits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Model.TABLE_PATH))
	var samples := 5000
	for region in range(1, 8):
		var position := Vector2i(Map.START.x, Map.REGION_STRIDE * region + 18)
		var fit: Dictionary = fits.regions[region - 1]
		var counts := [0.0, 0.0, 0.0]
		var score_sums := [0.0, 0.0]
		var deck_counts := [0, 0]
		var filled_sum := 0.0
		var empty_sum := 0.0
		var rare_squared_sum := 0.0
		for sample in range(samples):
			var deck: Dictionary = FloorDecks.generate({"seed": 42971 + sample}, position, 100).deck
			var shape: Dictionary = deck.generation
			assert(shape.k == region)
			filled_sum += shape.y1
			empty_sum += shape.y2
			var rare_count: int = shape.y1 + shape.y2
			rare_squared_sum += rare_count * rare_count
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
			assert(shape.spent <= int(fit.score_cap))
			var group := int(points > 0)
			score_sums[group] += shape.spent
			deck_counts[group] += 1
		var mean := counts.map(func(count): return count / float(samples))
		for i in range(3):
			assert(absf(mean[i] - TARGETS[region - 1][i]) < .04)
		assert(absf(mean[0] + mean[1] + mean[2] - .40) < .04)
		print("Region %d tier means %s, ordinary/with-card scores %.2f / %.2f" % [
			region, str(mean), score_sums[0] / deck_counts[0], score_sums[1] / deck_counts[1]])
		var rare_mean := (filled_sum + empty_sum) / samples
		var rare_sigma := sqrt(rare_squared_sum / samples - rare_mean * rare_mean)
		assert(absf(filled_sum / samples - float(fit.mean[1])) < 0.05)
		assert(absf(empty_sum / samples - float(fit.mean[2])) < 0.05)
		assert(absf(rare_sigma - float(fit.total_rare_sigma)) < 0.06 * float(fit.total_rare_sigma))
		print("Region %d floor deck rare slots: filled %.4f, empty %.4f, total %.4f +/- %.4f" % [
			region, filled_sum / samples, empty_sum / samples, rare_mean, rare_sigma])


func _check_floor() -> void:
	for region in range(1, 8):
		var map := Map.create_empty_map(1901)
		Map.generate_region(map, region, 1901)
		var tiers: Array[int] = []
		var spawns := []
		for spawn in map.floor_card_spawns:
			var tier := int(spawn.get("permanent_tier", 0))
			if spawn.get("altar_tier") == "lake" and tier > 0:
				assert(tier == 3)
				continue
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
	_check_region_one_count_table()
	_check_battle()
	_check_new_permanent_effects()
	_check_decks()
	_check_floor()
	print("PASS: permanent card combat, lineage, tier counts, exact spent points, and regional floor spawns")
	quit()
