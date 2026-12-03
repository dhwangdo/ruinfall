extends SceneTree

const Catalog = preload("res://scripts/card_catalog.gd")
const Stickers = preload("res://scripts/stickers.gd")
const Services = preload("res://scripts/sticker_services.gd")
const N := 2000


func _initialize() -> void:
	for region in range(1, 8):
		var random := RandomNumberGenerator.new()
		random.seed = 2026120100 + region
		var total := 0.0
		var squares := 0.0
		var ordinary_count := 0
		for sample in range(N):
			var deck: Dictionary = Catalog.create_region_deck(region, 100, random).deck
			var attached := 0
			var basics := 0
			for card in deck.cards:
				var ids := Stickers.card_sticker_ids(card)
				assert(ids.size() <= 1)
				if card.rarity == "permanent":
					assert(ids.size() == int(bool(card.get("comet", false))))
					continue
				if card.rarity == "basic":
					basics += 1
					assert(ids.is_empty())
				if not ids.is_empty():
					assert(card.rarity in ["special", "rare", "legendary"])
				attached += ids.size()
			assert(attached == int(deck.generation.w))
			assert(basics == 0 or basics >= 2)
			if not deck.generation.has("permanent_counts"):
				ordinary_count += 1
				total += attached
				squares += attached * attached
		var mean := total / ordinary_count
		var variance := (squares - total * total / ordinary_count) / (ordinary_count - 1)
		var target := 0.25 + region / 4.0
		assert(absf(mean - target) < 6.0 * sqrt(maxf(0.01, variance) / ordinary_count))
		print("region %d: attached stickers %.4f (target %.2f), basic hosts 0" % [region, mean, target])
	# The restriction belongs to generation, not manual attachment services.
	var card: Dictionary = Catalog.BASIC_CARDS[0].duplicate(true)
	card.id = 1
	var random := RandomNumberGenerator.new()
	random.seed = 42
	var result := Services.resolve("tinkerer", [card], 1, -1, "kite", 0, random)
	assert(result.ok and Stickers.card_sticker_ids(result.after) == ["kite"])
	print("PASS: 14000 generated decks, halved sticker means, exact budgets, special-or-higher hosts, manual basic attachment unchanged")
	quit()
