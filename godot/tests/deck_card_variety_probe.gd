extends SceneTree

const Catalog = preload("res://scripts/card_catalog.gd")
const Sampling = preload("res://scripts/deck_card_sampling.gd")
const Editor = preload("res://scripts/deck_editor_rules.gd")
const Compact = preload("res://scripts/compact_card_view.gd")
const Formatter = preload("res://scripts/card_description_formatter.gd")
const DebugDecks = preload("res://scripts/debug_decks.gd")


func _initialize() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 20261201
	_check_catalogue()
	_check_kind_distribution(random)
	for sample in range(1000):
		var starter := Catalog.create_region_one_starter_deck_a(100, random)
		assert(starter.size() == 12)
		var basics := starter.filter(func(card): return card.rarity == "basic")
		assert(basics.size() == 10 and starter.filter(func(card): return card.effect == "solar_fragment").size() == 2)
		var names := _check_basics(basics)
		assert(names == {"몸 사리기": 3, "연속 베기": 3, "길 트기": 2, "자세 정비": 2})
		assert(basics.all(func(card): return card.cost == 1))
		for index in range(starter.size()):
			assert(starter[index].id == 100 + index)
	for capacity in [12, 20, 25, 27, 30, 40, 80]:
		for count in [2, 3, 7, 17, 40]:
			for sample in range(80):
				var basics := Sampling.basic_cards(Catalog.field_basics(), count, capacity, random)
				assert(basics.size() == count)
				_check_basics(basics)
				var specials := Sampling.special_cards(Catalog.SPECIAL_CARDS, count, capacity, random)
				assert(specials.size() == count)
	_check_copy_distribution(random)
	_check_basic_bag(random)
	_check_generated_decks(random)
	for preset in [0, 1]:
		var zero: Dictionary = Catalog.create_region_zero_deck(preset, 1000, random).deck
		assert(zero.cards.size() == (13 if preset == 0 else 16))
		assert(zero.cards.all(func(card): return card.rarity == "special"))
		assert(zero.cards.all(func(card): return not Catalog.STARTER_COPIES.has(card.name)))
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 91
	b.seed = 91
	assert(Catalog.create_region_one_starter_deck_a(12, a) == Catalog.create_region_one_starter_deck_a(12, b))
	print("PASS: card pool, 12-card starter, capacity distributions, basic roles, 1.33x copy bags, editing and generated deck invariants")
	quit()


func _check_catalogue() -> void:
	assert(Catalog.field_basics().size() == 8)
	assert(Catalog.field_basics().all(func(card): return not Catalog.STARTER_COPIES.has(card.name)))
	assert(Catalog.BASIC_CARDS.all(func(c): return c.cost == (2 if c.name == "별의 장막" else 1) and c.name != "잽"))
	var all: Array = Catalog.BASIC_CARDS + Catalog.SPECIAL_CARDS + Catalog.RARE_CARDS + Catalog.LEGENDARY_CARDS
	for card in all:
		assert(card.name not in ["타격", "수비", "날 세우기"])
		if card.name == "빈틈 메우기":
			assert(card.rarity == "special" and card.effect == "last_card_guard")
	var manual: Dictionary = Catalog.SPECIAL_CARDS.filter(func(c): return c.effect == "combat_manual")[0]
	assert(manual.rarity == "special" and manual.value == 3)
	assert(Formatter.format(manual).contains("힘과 강인함을 3"))
	assert(Compact.rarity_band_color("basic") == Compact.rarity_band_color("special"))
	var radiance := Catalog.create_radiance_card(1)
	assert(Compact.rarity_frame_color(radiance) == Compact.NATIVE_TOKEN_COLOR)
	var rare_token := Catalog.create_random_rare_token(2, RandomNumberGenerator.new())
	assert(not Compact.is_native_token(rare_token) and Compact.rarity_frame_color(rare_token) == Color("#d5a928"))
	for card in DebugDecks.create_all_cards_deck(1).deck.cards:
		assert(card.name not in ["타격", "수비", "날 세우기"])
	# A hand-edited deck may contain more kinds than a generated one.
	var edited: Array = []
	for card in Catalog.BASIC_CARDS:
		assert(Editor.add_card_error(edited, card, 20, 0).is_empty())
		edited.append(card)


func _check_basics(cards: Array) -> Dictionary:
	var names := {}
	var attacks := {}
	var defenses := {}
	for card in cards:
		names[card.name] = int(names.get(card.name, 0)) + 1
		if card.basic_role == "attack":
			attacks[card.name] = true
		else:
			assert(card.basic_role == "defense")
			defenses[card.name] = true
	assert(names.size() >= 2 and not attacks.is_empty() and not defenses.is_empty())
	assert(absi(attacks.size() - defenses.size()) <= 1)
	var attack_count := cards.filter(func(c): return c.basic_role == "attack").size()
	var max_role_copies := ceili(roundi(cards.size() * 1.33) / 2.0)
	assert(attack_count <= max_role_copies and cards.size() - attack_count <= max_role_copies)
	return names


func _check_kind_distribution(random: RandomNumberGenerator) -> void:
	for spec in [
		[20, true, {2: 0.5, 3: 0.5}, 2.5],
		[25, true, {2: 0.25, 3: 0.5, 4: 0.25}, 3.0],
		[30, true, {3: 0.5, 4: 0.5}, 3.5],
		[40, true, {4: 0.5, 5: 0.5}, 4.5],
		[10, false, {2: 1.0}, 2.0],
		[20, false, {4: 1.0}, 4.0],
		[24, false, {4: 0.2, 5: 0.8}, 4.8],
		[25, false, {5: 1.0}, 5.0],
		[28, false, {5: 0.4, 6: 0.6}, 5.6],
		[30, false, {6: 1.0}, 6.0],
		[35, false, {7: 1.0}, 7.0],
		[40, false, {8: 1.0}, 8.0],
	]:
		var counts := {}
		var sum := 0.0
		for sample in range(20000):
			var k := Sampling.roll_kind_count(int(spec[0]), 2 if spec[1] else 1, 100, random, bool(spec[1]))
			counts[k] = int(counts.get(k, 0)) + 1
			sum += k
		var expected: Dictionary = spec[2]
		assert(counts.size() == expected.size())
		for k in expected:
			assert(absf(float(counts.get(k, 0)) / 20000.0 - float(expected[k])) < 0.015)
		assert(absf(sum / 20000.0 - float(spec[3])) < 0.025)
		print("Kinds at capacity ", spec[0], " basic=", spec[1], ": ", counts)
	for sample in range(100):
		assert(Sampling.roll_kind_count(20, 1, 5, random) == 4)
		assert(Sampling.roll_kind_count(25, 1, 4, random) == 4)
		assert(Sampling.roll_kind_count(4, 1, 3, random) == 1)
	assert(Sampling.special_cards(Catalog.SPECIAL_CARDS, 0, 25, random).is_empty())
	assert(Sampling.special_cards(Catalog.SPECIAL_CARDS, 1, 25, random).size() == 1)


func _check_copy_distribution(random: RandomNumberGenerator) -> void:
	var selected: Array = Catalog.SPECIAL_CARDS.slice(0, 3)
	var patterns := {}
	for sample in range(6000):
		var counts := {}
		for card in Sampling.special_cards(selected, 6, 100, random):
			counts[card.name] = int(counts.get(card.name, 0)) + 1
		var pattern: Array = counts.values()
		pattern.sort()
		var key := str(pattern)
		patterns[key] = int(patterns.get(key, 0)) + 1
	# The 3/3/2 bag leaves 2/2/1 after reserving one of each. Drawing three
	# extras gives 2/2/2 in four of ten combinations and 1/2/3 otherwise.
	assert(patterns.size() == 2 and patterns.has("[1, 2, 3]"))
	var equal_frequency := float(patterns.get("[2, 2, 2]", 0)) / 6000.0
	assert(equal_frequency > 0.36 and equal_frequency < 0.44)
	print("Six copies / three kinds: ", patterns)


func _check_generated_decks(random: RandomNumberGenerator) -> void:
	var ordinary := 0
	var single := 0
	for region in range(1, 11):
		for sample in range(100):
			var deck: Dictionary = Catalog.create_region_deck(region, 500, random).deck
			assert(not deck.cards.is_empty())
			assert(deck.cards.all(func(c): return c.rarity != "basic"))
			var royal: bool = deck.editions.has("royal")
			var filler: Array = deck.cards.filter(func(c): return royal or not Editor.is_high_rarity(c))
			var slots: int = deck.capacity if royal else deck.capacity - deck.rare_slot_capacity
			# Permanent cards can fill the remaining slots even on a normal roll.
			if filler.size() == slots and not filler.any(func(c): return c.rarity == "permanent"):
				single += 1
				assert(not filler.is_empty())
				var expected_names: Array = Catalog.ROYAL_SINGLE_CARD_DECK_NAMES if royal else Catalog.SINGLE_CARD_DECK_NAMES
				for card in filler:
					assert(card.name == filler[0].name and expected_names.has(card.name))
			else:
				ordinary += 1
	assert(ordinary > 950 and single > 0)


func _check_basic_bag(random: RandomNumberGenerator) -> void:
	for minority in ["attack", "defense"]:
		var pool: Array = []
		for card in Catalog.BASIC_CARDS:
			var wanted := 1 if card.basic_role == minority else 2
			if pool.filter(func(c): return c.basic_role == card.basic_role).size() < wanted:
				pool.append(card)
		for count: int in [12, 17]:
			var total := 0
			var seen_counts := {}
			var bag_size := roundi(count * 1.33)
			var majority_kind_limit := ceili(bag_size / 4.0)
			for sample in range(6000):
				var cards := Sampling.basic_cards(pool, count, 20, random, 3)
				var copies := _check_basics(cards)
				assert(copies.size() == 3)
				var minority_count := 0
				for card in pool:
					if card.basic_role == minority:
						minority_count = copies[card.name]
					else:
						assert(copies[card.name] <= majority_kind_limit)
				total += minority_count
				seen_counts[minority_count] = true
			# The minority gets half the bag on average. One of its copies and
			# two of the other role's copies are guaranteed before drawing extras.
			var expected := 1.0 + (count - 3) * (bag_size / 2.0 - 1.0) / (bag_size - 3)
			var mean := total / 6000.0
			assert(absf(mean - expected) < 0.06 and seen_counts.size() > 3)
			print("One-kind role ", minority, ", ", count, " basics: mean ", mean, " (expected ", expected, ")")
