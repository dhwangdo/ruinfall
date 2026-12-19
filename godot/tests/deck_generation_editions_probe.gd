extends SceneTree

const Catalog = preload("res://scripts/card_catalog.gd")
const Editions = preload("res://scripts/deck_editions.gd")
const Editor = preload("res://scripts/deck_editor_rules.gd")
const Services = preload("res://scripts/card_transmuter.gd")
const Model = preload("res://scripts/deck_generation_model.gd")


func _initialize() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 20261116
	var tiers := {1: 0, 2: 0, 3: 0}
	var families := {}
	for id in Editions.IDS:
		tiers[Editions.SCORES[id]] += 1
		families[Editions.label(id)] = true
		assert(not Editions.description(id).is_empty())
		assert(Editions.label(id) == Editions.label(Editions.family(id)))
	assert(tiers == {1: 7, 2: 7, 3: 8} and families.size() == 17)
	var observed := {}
	var single_card_count := 0
	for region in range(1, 11):
		for sample in range(150):
			var generated := Catalog.create_region_deck(region, 100, random)
			var deck: Dictionary = generated.deck
			var g: Dictionary = deck.generation
			assert(g.model == "maxent-v2")
			var gambit: bool = deck.editions.has("gambit") or deck.editions.has("gambit3")
			var capacity := 20 + 5 * int(g.x) - (20 if gambit else 0)
			if deck.editions.has("fantastic"):
				capacity = floori(capacity * 0.8)
			assert(deck.capacity == capacity and capacity > 0)
			var royal: bool = deck.editions.has("royal")
			var single_cards: Array = []
			for card in deck.cards:
				if royal or not Editor.is_high_rarity(card):
					single_cards.append(card)
			var single_card: bool = not single_cards.is_empty() and single_cards.size() == (capacity if royal else capacity - int(g.y1) - int(g.y2))
			var single_names: Array = Catalog.ROYAL_SINGLE_CARD_DECK_NAMES if deck.editions.has("royal") else Catalog.SINGLE_CARD_DECK_NAMES
			for card in single_cards:
				single_card = single_card and single_names.has(card.name) and card.name == single_cards[0].name
			if single_card:
				single_card_count += 1
			assert(deck.rare_slot_capacity == (capacity if deck.editions.has("royal") else g.y1 + g.y2))
			assert(deck.rare_slot_capacity <= capacity and deck.cards.size() <= capacity - (0 if single_card and royal else int(g.y2)))
			var rare := 0
			var id := 100
			for card in deck.cards:
				assert(card.id == id)
				id += 1
				rare += 1 if Editor.is_high_rarity(card) else 0
				assert(not card.has("stickers") and not card.has("sticker"))
				assert(card.rarity not in ["permanent", "legendary"] and not Editor.is_bound(card))
				assert(card.effect != "dice_serendipity")
			assert(generated.next_card_id == id)
			assert(rare == (capacity if single_card and royal else g.y1))
			assert(g.w == 0 and not deck.editions.has("prism"))
			assert(g.spent == 12 * g.x + 8 * g.y1 + 5 * g.y2 + 15 * g.z)
			var score := 0
			var seen := {}
			for edition in deck.editions:
				assert(not seen.has(Editions.label(edition)))
				seen[Editions.label(edition)] = true
				observed[edition] = true
				score += int(Editions.SCORES[edition])
			assert(score == g.z)
	assert(observed.size() == Editions.IDS.size())
	# Check even the high budgets where tier-first rolls can run out of families.
	for budget in range(int(Model._patterns.keys().max()) + 1):
		var shape := {"x": 8, "y1": 2, "y2": 1, "z": budget, "w": 0}
		var pack := Model.editions_for(shape, random)
		var names_in_pack := {}
		var total := 0
		for id in pack:
			assert(not names_in_pack.has(Editions.label(id)))
			names_in_pack[Editions.label(id)] = true
			total += int(Editions.SCORES[id])
		assert(total == budget)
	assert(Model.final_capacity([4], ["gambit3", "fantastic"]) == 16)
	for id in Editions.IDS:
		assert(id not in ["sunkenLegend", "metallurgy", "giant", "ace", "bigPocket", "arcana"] and not id.begins_with("legend"))
	assert(single_card_count > 0)
	var single_choices := {}
	for sample in range(100):
		for edition_list in [[], ["royal"]]:
			var blueprint := Catalog._single_card_deck_blueprint(edition_list, random)
			assert((blueprint.rarity == "rare") == edition_list.has("royal"))
			single_choices[blueprint.name] = true
	assert(single_choices == {"돌격!!": true, "소원": true})
	# First tier probability must be 1:2:3, independent of catalogue size in each tier.
	var counts := {1: 0, 2: 0, 3: 0}
	var names := {}
	for sample in range(18000):
		var first: String = Editions.roll(3, random)[0]
		var tier := int(Editions.SCORES[first])
		counts[tier] += 1
		names[first] = int(names.get(first, 0)) + 1
	assert(absi(int(counts[1]) - 3000) < 250)
	assert(absi(int(counts[2]) - 6000) < 300)
	assert(absi(int(counts[3]) - 9000) < 350)
	for edition in Editions.IDS:
		var tier := int(Editions.SCORES[edition])
		var tier_count := 0
		for candidate in Editions.IDS:
			tier_count += 1 if int(Editions.SCORES[candidate]) == tier else 0
		var expected := 3000 * tier / tier_count
		assert(absi(int(names.get(edition, 0)) - expected) < 250)
	var twos := 0
	for sample in range(9000):
		if int(Editions.SCORES[Editions.roll(2, random)[0]]) == 2:
			twos += 1
	assert(absi(twos - 6000) < 250)
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 42
	b.seed = 42
	assert(Catalog.create_region_deck(5, 10, a) == Catalog.create_region_deck(5, 10, b))
	var bound_card: Dictionary = Catalog.LEGENDARY_CARDS[0].duplicate(true)
	bound_card.edition_bound = true
	bound_card.id = 1
	assert(Services.transmuter_candidates(bound_card).is_empty())
	print("PASS: maximum-entropy decks, exact edition points/slots/IDs, tier weights and determinism")
	quit()
