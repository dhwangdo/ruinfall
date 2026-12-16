extends SceneTree

const Catalog = preload("res://scripts/card_catalog.gd")
const Stickers = preload("res://scripts/stickers.gd")
const Services = preload("res://scripts/sticker_services.gd")
const N := 2000


func _initialize() -> void:
	var random := RandomNumberGenerator.new()
	for region in range(1, 8):
		random.seed = 2026120100 + region
		for sample in range(N):
			var deck: Dictionary = Catalog.create_region_deck(region, 100, random).deck
			assert(deck.generation.w == 0 and not deck.editions.has("prism"))
			for card in deck.cards:
				assert(card.rarity != "basic" and card.effect != "diy")
				assert(not card.has("sticker") and not card.has("stickers"))
	var fallback := Catalog.roll_region_shape(11, random)
	assert(fallback.w == 0 and fallback.spent == 12 * fallback.x + 8 * fallback.y1 + 5 * fallback.y2 + 15 * fallback.z)
	var card: Dictionary = Catalog.BASIC_CARDS[0].duplicate(true)
	card.id = 1
	assert(Stickers.compatible_stickers(card).is_empty())
	assert(not Services.resolve("tinkerer", [card], 1, -1, "kite", 0, random).ok)
	assert(Stickers.with_random_sticker(card, 1.0, random) == card)
	print("PASS: 14000 decks without stickers, DIY or Prism, no sticker attachments")
	quit()
