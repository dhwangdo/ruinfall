extends SceneTree

const Catalog = preload("res://scripts/card_catalog.gd")
const Sampling = preload("res://scripts/deck_card_sampling.gd")
const HALF_WEIGHT_NAMES := ["버림수", "융합", "운명 뒤집기"]
const DOUBLE_WEIGHT_NAMES := ["용맹한 일격", "약점 보완", "가호", "서프라이즈", "붕괴 광선", "안전책", "승부수"]


func _initialize() -> void:
	_check_kind_weights()
	_check_generated_decks()
	_check_field_cards()
	print("PASS: card weights, unique draws, and region-independent weighting")
	quit()


func _check_kind_weights() -> void:
	for card in Catalog.SPECIAL_CARDS:
		if card.name in DOUBLE_WEIGHT_NAMES:
			assert(card.get("spawn_weight") == 2.0)
		if card.name in ["질주", "퀵스텝"]:
			assert(card.get("spawn_weight", 1.0) == 1.0)
		if card.get("rule", false):
			assert(card.get("spawn_weight") == 0.5)
	for card in Catalog.RARE_CARDS + Catalog.LEGENDARY_CARDS:
		if card.get("rule", false):
			assert(card.get("spawn_weight", 1.0) == 1.0)
	var names := HALF_WEIGHT_NAMES + ["백스텝", "운 시험", "파국", "가호", "수레바퀴", "용맹한 일격"]
	var pool := Catalog.SPECIAL_CARDS.filter(func(card): return card.name in names)
	assert(pool.size() == names.size())
	# Role is sampled first. Spawn weights compete only within that role.
	var weights := {}
	var role_totals := [0.0, 0.0, 0.0, 0.0]
	for card in pool:
		var weight := 0.5 if card.name in HALF_WEIGHT_NAMES or card.name == "수레바퀴" else (2.0 if card.name in DOUBLE_WEIGHT_NAMES else 1.0)
		weights[card.name] = weight
		role_totals[Sampling.CardUse.role(card)] += weight
	var random := RandomNumberGenerator.new()
	random.seed = 314159
	var counts := {}
	for _sample in range(12000):
		var card_name: String = Sampling.special_cards(pool, 1, 25, random)[0].name
		counts[card_name] = int(counts.get(card_name, 0)) + 1
	for card in pool:
		var role := Sampling.CardUse.role(card)
		var expected: float = [0.3, 0.3, 0.3, 0.1][role] * weights[card.name] / role_totals[role]
		assert(absf(float(counts[card.name]) / 12000.0 - expected) < 0.015, card.name)
	var small_pool := pool.slice(0, 3)
	var complete_pool := Sampling.special_cards(small_pool, 3, 80, random)
	for card in small_pool:
		assert(complete_pool.filter(func(result): return result.name == card.name).size() == 1)


func _check_generated_decks() -> void:
	for region in [1, 7]:
		var random := RandomNumberGenerator.new()
		random.seed = 20261203
		var weighted_count := 0
		var special_kinds := 0
		for _sample in range(2400):
			var deck: Dictionary = Catalog.create_region_deck(region, 100, random).deck
			var names := {}
			for card in deck.cards:
				if card.rarity == "special":
					names[card.name] = true
			for card_name in HALF_WEIGHT_NAMES:
				weighted_count += int(names.has(card_name))
			special_kinds += names.size()
		_check_relative_weight(weighted_count, special_kinds)


func _check_field_cards() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 10800
	var weighted_count := 0
	var total_count := 0
	var spawns := []
	for index in range(16):
		spawns.append({"pos": Vector2i(index, 0), "rarity": "special"})
	for _sample in range(450):
		var names := {}
		var drops: Array = Catalog.materialize_field_card_spawns(spawns, 1, random).drops
		for drop in drops:
			var card_name: String = drop.card.name
			assert(not names.has(card_name))
			names[card_name] = true
			weighted_count += int(card_name in HALF_WEIGHT_NAMES)
		total_count += drops.size()
	_check_relative_weight(weighted_count, total_count)


func _check_relative_weight(weighted_count: int, total_count: int) -> void:
	var other_kinds := Catalog.SPECIAL_CARDS.size() - HALF_WEIGHT_NAMES.size()
	var relative_weight := (float(weighted_count) / HALF_WEIGHT_NAMES.size()) \
		/ (float(total_count - weighted_count) / other_kinds)
	assert(relative_weight > 0.3 and relative_weight < 0.75, "Expected half-weight cards to be less common")
