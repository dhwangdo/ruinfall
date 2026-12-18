extends SceneTree

const Catalog = preload("res://scripts/card_catalog.gd")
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
	print("PASS: 14000 generated decks and fallback shape costs")
	quit()
