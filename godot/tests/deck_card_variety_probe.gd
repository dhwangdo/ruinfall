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
	var starter_signatures := {}
	var saw_copy_imbalance := false
	for sample in range(1000):
		var starter := Catalog.create_region_one_starter_deck_a(100, random)
		assert(starter.size() == 17)
		var names := _check_basics(starter)
		assert(names.size() == 4)
		starter_signatures[str(names.keys())] = true
		for index in range(starter.size()):
			assert(starter[index].rarity == "basic" and starter[index].id == 100 + index)
	for capacity in [12, 20, 25, 27, 30, 40, 80]:
		for count in [2, 3, 7, 17, 40]:
			for sample in range(80):
				var basics := Sampling.basic_cards(Catalog.BASIC_CARDS, count, capacity, random)
				assert(basics.size() == count)
				var names := _check_basics(basics)
				var attacks := 0
				for card in basics:
					attacks += int(card.basic_role == "attack")
				if names.size() == 3 and count >= 17 and absi(2 * attacks - count) > 4:
					saw_copy_imbalance = true
				var specials := Sampling.special_cards(Catalog.SPECIAL_CARDS, count, capacity, random)
				assert(specials.size() == count)
	assert(starter_signatures.size() > 10 and saw_copy_imbalance)
	_check_copy_distribution(random)
	_check_role_curve()
	_check_minority_role_bias(random)
	_check_generated_decks(random)
	for preset in [0, 1]:
		var zero: Dictionary = Catalog.create_region_zero_deck(preset, 1000, random).deck
		_check_basics(zero.cards.filter(func(c): return c.rarity == "basic"))
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 91
	b.seed = 91
	assert(Catalog.create_region_one_starter_deck_a(12, a) == Catalog.create_region_one_starter_deck_a(12, b))
	print("PASS: removed cards, 3/3 special manual, gray basic bands, 17-card starter, soft capacity distributions, balanced basic kinds, stochastic copy counts, free editing, generated deck invariants")
	quit()


func _check_catalogue() -> void:
	assert(Catalog.BASIC_CARDS.size() == 9)
	var all: Array = Catalog.BASIC_CARDS + Catalog.SPECIAL_CARDS + Catalog.RARE_CARDS + Catalog.LEGENDARY_CARDS
	for card in all:
		assert(card.name not in ["타격", "수비", "빈틈 메우기", "날 세우기"])
	var manual: Dictionary = Catalog.SPECIAL_CARDS.filter(func(c): return c.effect == "combat_manual")[0]
	assert(manual.rarity == "special" and manual.value == 3)
	assert(Formatter.format(manual).contains("힘과 강인함을 3"))
	assert(Compact.rarity_band_color("basic") == Color("#555b60"))
	for card in DebugDecks.create_all_cards_deck(1).deck.cards:
		assert(card.name not in ["타격", "수비", "빈틈 메우기", "날 세우기"])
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
	return names


func _check_kind_distribution(random: RandomNumberGenerator) -> void:
	for spec in [
		[20, true, {2: 0.5, 3: 0.5}, 2.5],
		[25, true, {2: 0.25, 3: 0.5, 4: 0.25}, 3.0],
		[30, true, {3: 0.5, 4: 0.5}, 3.5],
		[40, true, {4: 0.5, 5: 0.5}, 4.5],
		[20, false, {1: 0.2, 2: 0.6, 3: 0.2}, 2.0],
		[25, false, {1: 0.1, 2: 0.4, 3: 0.4, 4: 0.1}, 2.5],
		[30, false, {2: 0.2, 3: 0.6, 4: 0.2}, 3.0],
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
	assert(Sampling.special_cards(Catalog.SPECIAL_CARDS, 0, 25, random).is_empty())
	assert(Sampling.special_cards(Catalog.SPECIAL_CARDS, 1, 25, random).size() == 1)


func _check_copy_distribution(random: RandomNumberGenerator) -> void:
	var selected: Array = Catalog.SPECIAL_CARDS.slice(0, 3)
	var patterns := {}
	for sample in range(6000):
		var counts := {}
		for card in Sampling.distribute(selected, 6, random):
			counts[card.name] = int(counts.get(card.name, 0)) + 1
		var pattern: Array = counts.values()
		pattern.sort()
		var key := str(pattern)
		patterns[key] = int(patterns.get(key, 0)) + 1
	# Soft inverse-count weights favor equal copies, yet permit all compositions.
	assert(patterns.size() == 3 and int(patterns.get("[1, 1, 4]", 0)) > 0)
	var equal_frequency := float(patterns.get("[2, 2, 2]", 0)) / 6000.0
	assert(equal_frequency > 0.36 and equal_frequency < 0.44)
	print("Six copies / three kinds: ", patterns)


func _check_generated_decks(random: RandomNumberGenerator) -> void:
	var ordinary := 0
	var single := 0
	for region in range(1, 11):
		for sample in range(100):
			var deck: Dictionary = Catalog.create_region_deck(region, 500, random).deck
			var basics: Array = deck.cards.filter(func(c): return c.rarity == "basic")
			if basics.is_empty():
				single += 1
				var filler: Array = deck.cards.filter(func(c): return not Editor.is_high_rarity(c) or deck.editions.has("royal"))
				assert(not filler.is_empty())
				var expected_names: Array = Catalog.ROYAL_SINGLE_CARD_DECK_NAMES if deck.editions.has("royal") else Catalog.SINGLE_CARD_DECK_NAMES
				for card in filler:
					assert(card.name == filler[0].name and expected_names.has(card.name))
			else:
				ordinary += 1
				_check_basics(basics)
	assert(ordinary > 950 and single > 0)


func _check_minority_role_bias(random: RandomNumberGenerator) -> void:
	for minority in ["attack", "defense"]:
		var pool: Array = []
		for card in Catalog.BASIC_CARDS:
			var wanted := 1 if card.basic_role == minority else 2
			if pool.filter(func(c): return c.basic_role == card.basic_role).size() < wanted:
				pool.append(card)
		var biased_total := 0.0
		var biased_squares := 0.0
		var plain_total := 0.0
		var far_count := 0
		var seen_counts := {}
		for sample in range(6000):
			var biased := Sampling.basic_cards(pool, 17, 20, random, 3)
			var minority_count := biased.filter(func(c): return c.basic_role == minority).size()
			biased_total += minority_count
			biased_squares += minority_count * minority_count
			far_count += int(minority_count <= 4 or minority_count >= 12)
			seen_counts[minority_count] = true
			plain_total += Sampling.distribute(pool, 17, random).filter(func(c): return c.basic_role == minority).size()
		var biased_share := biased_total / (6000.0 * 17.0)
		var plain_share := plain_total / (6000.0 * 17.0)
		# E[p] stays .5, so the old conditional mean remains unchanged. The shared
		# per-deck p adds n(n-1)Var(p) to the old n/4 binomial variance.
		assert(absf(biased_share - 8.0 / 17.0) < 0.015 and biased_share > plain_share + 0.1)
		var variance := (biased_squares - biased_total * biased_total / 6000.0) / 5999.0
		var remaining := 14.0
		var old_variance := remaining / 4.0
		# Truncation at 0/1 removes less than .1% of the normal samples; its
		# slight variance reduction is covered by the statistical tolerance.
		var expected_variance := old_variance + remaining * (remaining - 1.0) * pow(Sampling.BASIC_ROLE_STDDEV, 2)
		assert(absf(variance - expected_variance) < expected_variance * 0.1)
		assert(variance > old_variance * 1.8)
		assert(seen_counts.size() > 3)
		print("Minority ", minority, " mean: ", biased_total / 6000.0, "; count stddev ", sqrt(old_variance), " -> ", sqrt(variance), "; wide split frequency ", far_count / 6000.0)


func _check_role_curve() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 2026120101
	var total := 0.0
	var squares := 0.0
	var center := 0
	var left_shoulder := 0
	var right_shoulder := 0
	var within_one_sigma := 0
	var beyond_old_range := 0
	for sample in range(60000):
		var p := Sampling._roll_basic_attack_share(random)
		assert(p >= 0.0 and p <= 1.0)
		total += p
		squares += p * p
		center += int(p >= 0.45 and p < 0.55)
		left_shoulder += int(p >= 0.25 and p < 0.35)
		right_shoulder += int(p >= 0.65 and p < 0.75)
		within_one_sigma += int(p >= 0.35 and p <= 0.65)
		beyond_old_range += int(p < 0.25 or p > 0.75)
	var mean := total / 60000.0
	var variance := (squares - total * total / 60000.0) / 59999.0
	assert(absf(mean - 0.5) < 0.003)
	assert(absf(sqrt(variance) - 0.15) < 0.005)
	assert(center > 2 * left_shoulder and center > 2 * right_shoulder)
	assert(within_one_sigma / 60000.0 > 0.67 and within_one_sigma / 60000.0 < 0.70)
	assert(beyond_old_range / 60000.0 > 0.085 and beyond_old_range / 60000.0 < 0.105)
	print("Role probability bell curve: mean ", mean, " stddev ", sqrt(variance), "; 35-65% mass ", within_one_sigma / 60000.0)
