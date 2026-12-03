extends SceneTree

const Catalog = preload("res://scripts/card_catalog.gd")
const Sampling = preload("res://scripts/deck_card_sampling.gd")


func _initialize() -> void:
	_check_kind_weights()
	_check_generated_decks()
	print("PASS: regional special weights, unique choices, and generated deck variety")
	quit()


func _check_kind_weights() -> void:
	var names := ["백스텝", "운 시험", "파국"]
	var pool := Catalog.SPECIAL_CARDS.filter(func(card): return card.name in names)
	assert(pool.size() == names.size())
	var random := RandomNumberGenerator.new()
	random.seed = 314159
	for region in [1, 4, 7]:
		var counts := {}
		for _sample in range(12000):
			var cards := Sampling.special_cards(pool, 1, 25, random, region)
			var card_name: String = cards[0].name
			counts[card_name] = int(counts.get(card_name, 0)) + 1
		var offset: int = region - 4
		var weights := [4.0 - 0.5 * offset, 4.0, 4.0 + 0.75 * offset]
		var total_weight: float = weights[0] + weights[1] + weights[2]
		for index in range(names.size()):
			assert(absf(float(counts[names[index]]) / 12000.0 - weights[index] / total_weight) < 0.02)
		var complete_pool := Sampling.special_cards(pool, 3, 80, random, region)
		for card_name in names:
			assert(complete_pool.filter(func(card): return card.name == card_name).size() == 1)
		print("Region %d fixed-pool counts: %s" % [region, counts])


func _check_generated_decks() -> void:
	var means: Array[float] = []
	for region in [1, 7]:
		var random := RandomNumberGenerator.new()
		random.seed = 20261203
		var slope_sum := 0.0
		var special_kinds := 0
		for _sample in range(1800):
			var deck: Dictionary = Catalog.create_region_deck(region, 100, random).deck
			var names := {}
			for card in deck.cards:
				if card.rarity == "special":
					names[card.name] = true
			for card_name in names:
				slope_sum += float(Sampling.SPECIAL_DECK_SLOPES.get(card_name, 0.0))
			special_kinds += names.size()
		assert(special_kinds > 0)
		means.append(slope_sum / special_kinds)
	assert(means[1] - means[0] > 0.10)
	print("Mean slope of selected kinds, region 1 / 7: %.3f / %.3f" % [means[0], means[1]])
