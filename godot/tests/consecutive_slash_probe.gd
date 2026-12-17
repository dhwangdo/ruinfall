extends SceneTree

const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")

const Rules = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Preview = preload("res://scripts/battle_card_preview.gd")

func _initialize() -> void:
	var slash: Dictionary = Catalog.BASIC_CARDS.filter(func(c): return c.name == "기초 연격")[0].duplicate(true)
	slash.id = 100
	assert(slash.cost == 1 and slash.rarity == "basic")
	var encounter := {"enemies": [{"hp": 100, "actions": [{"damage": 0}]}]}
	var state := Rules.start_battle([], 70, encounter, 70)
	assert(not Rules._resolve_forge_placement(state, slash, PlainCards.CARDS[0]).applied)
	state.hand = [slash]
	var view := {}
	var after := Rules.play_card(state, slash.id, view)
	assert(after.energy == 2 and after.enemies[0].hp == 92)
	assert(view.hits.size() == 2 and view.hits[0].damage == 4 and view.hits[1].damage == 4)

	state = Rules.start_battle([], 70, encounter, 70)
	state.hand = [slash]
	state.strength = 1
	after = Rules.play_card(state, slash.id, view)
	assert(view.hits.size() == 2 and view.hits[0].damage == 5 and view.hits[1].damage == 5)
	assert(Preview.describe(slash, slash.description, after).contains("피해를 5씩 2번"))
	assert(after.energy == 2 and after.enemies[0].hp == 90)
	print("PASS: starter double slash hits twice, receives strength and matches its preview")
	quit()
