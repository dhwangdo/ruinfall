extends SceneTree

const Catalog = preload("res://scripts/card_catalog.gd")
const Sampling = preload("res://scripts/deck_card_sampling.gd")
func _initialize() -> void:
	_check_kind_weights()
	_check_rule_copies()
	_check_generated_decks()
	_check_field_cards()
	print("PASS: role weights, uniform card selection, and unique draws")
	quit()


func _check_kind_weights() -> void:
	var names := ["쌍성계", "전략가", "운명 뒤집기", "백스텝", "운 시험", "파국", "액막이", "수레바퀴", "용맹한 일격"]
	var pool := Catalog.SPECIAL_CARDS.filter(func(card): return card.name in names)
	assert(pool.size() == names.size())
	var role_totals := [0, 0, 0, 0]
	for card in pool:
		role_totals[Sampling.CardUse.role(card)] += 1
	var random := RandomNumberGenerator.new()
	random.seed = 314159
	var counts := {}
	for _sample in range(12000):
		var card_name: String = Sampling.special_cards(pool, 1, 25, random)[0].name
		counts[card_name] = int(counts.get(card_name, 0)) + 1
	for card in pool:
		var role := Sampling.CardUse.role(card)
		var expected: float = [0.3, 0.3, 0.3, 0.1][role] / role_totals[role]
		assert(absf(float(counts[card.name]) / 12000.0 - expected) < 0.015, card.name)
	var small_pool := pool.slice(0, 3)
	var complete_pool := Sampling.special_cards(small_pool, 3, 80, random)
	for card in small_pool:
		assert(complete_pool.filter(func(result): return result.name == card.name).size() == 1)


func _check_rule_copies() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 42
	var rules := Catalog.SPECIAL_CARDS.filter(func(card): return card.get("rule", false)).slice(0, 2)
	var pool := rules + Catalog.SPECIAL_CARDS.filter(func(card): return not card.get("rule", false)).slice(0, 1)
	assert(Sampling.special_cards(rules, 2, 10, random).size() == 2)
	for sample in 100:
		var cards := Sampling.special_cards(pool, 8, 15, random)
		assert(cards.size() == 8)
		for rule in rules:
			assert(cards.count(rule) == 1)
		var single := Sampling.special_cards(pool, 3, 5, random)
		assert(single.size() == 3 and single.count(pool.back()) == 3)


func _check_generated_decks() -> void:
	for region in [1, 7]:
		var random := RandomNumberGenerator.new()
		random.seed = 20261203
		var counts := {}
		var role_counts := [0, 0, 0, 0]
		for _sample in range(2400):
			var deck: Dictionary = Catalog.create_region_deck(region, 100, random).deck
			var names := {}
			var rules := {}
			for card in deck.cards:
				if card.get("rule", false):
					assert(not rules.has(card.name))
					rules[card.name] = true
				if card.rarity == "special":
					names[card.name] = true
			for card_name in names:
				counts[card_name] = int(counts.get(card_name, 0)) + 1
		var role_sizes := [0, 0, 0, 0]
		for card in Catalog.SPECIAL_CARDS:
			var role := Sampling.CardUse.role(card)
			role_counts[role] += int(counts.get(card.name, 0))
			role_sizes[role] += 1
		for card in Catalog.SPECIAL_CARDS:
			var role := Sampling.CardUse.role(card)
			var expected := float(role_counts[role]) / float(role_sizes[role])
			assert(absf(float(counts.get(card.name, 0)) - expected) < expected * 0.35, card.name)


func _check_field_cards() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 10800
	var counts := {}
	var total_count := 0
	var spawns := []
	for index in range(16):
		spawns.append({"pos": Vector2i(index, 0), "rarity": "special"})
	# Keep at least 200 expected drops per card as the special pool grows.
	for _sample in range(ceili(200.0 * Catalog.SPECIAL_CARDS.size() / spawns.size())):
		var names := {}
		var drops: Array = Catalog.materialize_field_card_spawns(spawns, 1, random).drops
		for drop in drops:
			var card_name: String = drop.card.name
			assert(not names.has(card_name))
			names[card_name] = true
			counts[card_name] = int(counts.get(card_name, 0)) + 1
		total_count += drops.size()
	var expected := float(total_count) / Catalog.SPECIAL_CARDS.size()
	for card in Catalog.SPECIAL_CARDS:
		assert(absf(float(counts.get(card.name, 0)) - expected) < expected * 0.35, card.name)
