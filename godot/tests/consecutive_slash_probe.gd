extends SceneTree

const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")

const Rules = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Preview = preload("res://scripts/battle_card_preview.gd")

func _initialize() -> void:
	var slash: Dictionary = Catalog.BASIC_CARDS.filter(func(c): return c.name == "연속 베기")[0].duplicate(true)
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

	var opener: Dictionary = Catalog.BASIC_CARDS.filter(func(c): return c.name == "선제 베기")[0].duplicate(true)
	opener.id = 101
	var second_opener := opener.duplicate(true)
	second_opener.id = 102
	state = Rules.start_battle([], 70, encounter, 70)
	state.hand = [opener, second_opener, slash]
	state.strength = 1
	after = Rules.play_card(state, opener.id, view)
	assert(view.hits.size() == 1 and view.hits[0].damage == 7)
	assert(after.strength == 3 and after.pending_strength_loss == 2)
	after = Rules.play_card(after, second_opener.id, view)
	assert(view.hits.size() == 1 and view.hits[0].damage == 9)
	assert(after.strength == 5 and after.pending_strength_loss == 4)
	assert(Preview.describe(slash, slash.description, after).contains("피해를 9씩 2번"))
	after = Rules.play_card(after, slash.id, view)
	assert(after.energy == 0 and after.enemies[0].hp == 66)
	assert(view.hits.size() == 2 and view.hits[0].damage == 9 and view.hits[1].damage == 9)
	after = Rules.end_turn(after)
	assert(after.strength == 1 and after.pending_strength_loss == 0)
	print("PASS: consecutive slash hits twice without forge, opener grants stacking temporary strength after damage, preview and expiry agree")
	quit()
