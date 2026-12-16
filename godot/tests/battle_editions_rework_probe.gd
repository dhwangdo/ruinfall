extends SceneTree

const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")

const Rules = preload("res://scripts/battle_rules.gd")
const Status = preload("res://scripts/battle_status_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Stickers = preload("res://scripts/stickers.gd")
const Solitaire = preload("res://scripts/solitaire_rules.gd")
const Preview = preload("res://scripts/battle_card_preview.gd")
var serial := 1000


func card(effect: String) -> Dictionary:
	for pool in [PlainCards.CARDS, Catalog.BASIC_CARDS, Catalog.SPECIAL_CARDS, Catalog.RARE_CARDS]:
		for blueprint in pool:
			if blueprint.effect == effect:
				var result: Dictionary = blueprint.duplicate(true)
				serial += 1
				result.merge({"id": serial, "revealed": true}, true)
				return result
	assert(false, effect)
	return {}


func state(editions: Array = [], deck: Array = []) -> Dictionary:
	return Rules.start_battle(deck, 1000, {"name": "probe", "hp": 10000, "actions": [{}]}, 1000, editions)


func _check_opening_preparation() -> void:
	var deck: Array = []
	for _index in range(7):
		deck.append(card("strike"))
	var enemy := {"name": "probe", "hp": 10000, "actions": [{}]}
	var before := Rules.start_battle(deck, 1000, enemy, 1000, [], 35, null, 17, true)
	assert(before.opening_draw_pending and before.hand.is_empty())
	assert(before.piles.map(func(pile): return pile.size()) == [5, 2, 0, 0, 0, 0, 0])
	assert(Rules.end_turn(before).turn == 1)
	var moved := Rules.move_top_between_files(before, 0, 2)
	assert(moved.piles[2].size() == 1 and moved.temporary_solitaire_actions == 1)
	var drawn := Rules.draw_opening_hand(moved)
	assert(not drawn.opening_draw_pending and drawn.turn == 1 and drawn.hand.size() == 3)
	assert(drawn.stars == 0 and drawn.temporary_solitaire_actions == 1
		and Rules.draw_opening_hand(drawn).hand.size() == 3)

	var comet := card("dash")
	comet["stickers"] = ["comet"]
	comet["forge_any"] = true
	deck.append(comet)
	before = Rules.start_battle(deck, 1000, enemy, 1000, ["fantastic", "gambit"], 17, null, 17, true)
	assert(before.piles.size() == 5 and before.piles.back().is_empty())
	assert(before.energy == 5 and before.hand.is_empty(), "Saved Comet must not change opening placement")
	drawn = Rules.draw_opening_hand(before)
	assert(drawn.hand.size() == 6)

	before["hand"] = []
	before["piles"] = [[], [], [], [], [], []]
	before["discard"] = deck.duplicate(true)
	var random := RandomNumberGenerator.new()
	random.seed = 17
	Rules._reshuffle_discard_into_files(before, random)
	assert(before.piles.map(func(pile): return pile.size()) == [4, 4, 0, 0, 0, 0])


func _check_refill_preparation() -> void:
	var first := card("strike")
	var refill := card("strike")
	var before := state([], [first, refill])
	before["hand"] = []
	before["piles"] = [[first], [], []]
	before["discard"] = [refill]
	before["pending_iron_song"] = [{"turns": 2, "amount": 5}]
	var view: Dictionary = {}
	var prepared := Rules.end_turn(before, view)
	assert(view.file_indexes == [0, 1, 2] and view.has("cleared"))
	assert(prepared.refill_draw_files == [0, 1, 2] and prepared.turn == 2)
	assert(prepared.hand.is_empty() and prepared.piles[0].back().id == first.id)
	assert(prepared.piles[0].back().revealed and not prepared.piles[0][0].revealed)
	assert(Rules.end_turn(prepared).turn == 2 and Rules.play_card(prepared, first.id).hand.is_empty())
	assert(prepared.temporary_solitaire_actions == 2)
	var moved := Rules.move_top_between_files(prepared, 0, 1)
	assert(moved.temporary_solitaire_actions == 1 and moved.piles[1][0].id == first.id)
	assert(moved.piles[0][0].revealed)
	var refill_view: Dictionary = {}
	var after := Rules.draw_refilled_hand(moved, refill_view)
	assert(refill_view.file_indexes == [0, 1, 2])
	assert(not Rules.has_pending_hand_draw(after) and after.turn == 2)
	assert(after.hand.map(func(item): return item.id) == [refill.id, first.id])
	assert(after.temporary_solitaire_actions == 1)
	assert(after.player_block == 5 and after.pending_iron_song[0].turns == 1)
	assert(Rules.draw_refilled_hand(after) == after)

	var without_move := Rules.draw_refilled_hand(prepared)
	assert(without_move.hand == [first] and without_move.piles[0][0].id == refill.id)
	assert(without_move.piles[0][0].revealed)
	before["piles"] = [[first]]
	var reloaded := Rules.end_turn(before)
	assert(reloaded.reshuffle_count == 1 and reloaded.refill_draw_files == [0])
	var second := card("strike")
	before.piles = [[], [first], [second], []]
	before.discard = []
	for index in 16:
		before.discard.append(card("strike"))
	var four := Rules.end_turn(before, view)
	assert(four.hand.is_empty() and four.refill_draw_files == [0, 1, 2, 3])
	assert(four.piles[1].back().id == first.id and four.piles[2].back().id == second.id)
	for pile in four.piles:
		assert(pile.back().revealed and pile.filter(func(item): return item.revealed).size() == 1)
	var drawn := Rules.draw_refilled_hand(four)
	assert(drawn.hand.size() == 4 and drawn.hand[1].id == first.id and drawn.hand[2].id == second.id)
	assert(drawn.piles.map(func(pile): return pile.size()) == [4, 5, 5, 0])
	assert(drawn.piles[1].back().revealed and drawn.piles[2].back().revealed)


func _initialize() -> void:
	_check_opening_preparation()
	_check_refill_preparation()
	var deck := PlainCards.deck()
	assert(deck.size() == 16)
	var starter_strikes := 0
	var starter_defends := 0
	for starter_card in deck:
		if starter_card.name == "타격":
			starter_strikes += 1
		elif starter_card.name == "수비":
			starter_defends += 1
	assert(starter_strikes == 8 and starter_defends == 8)
	# Keep the edition layout fixture at its original 20 cards.
	while deck.size() < 20:
		deck.append(card("strike"))
	deck = deck.slice(0, 20)
	var before := state([], deck)
	var after := state(["gambit"], deck)
	assert(after.hand.size() == before.hand.size() + 4 and after.energy == 5 and after.max_energy == 3)
	after = Rules.end_turn(after)
	assert(after.energy == 3)
	after = state(["fantastic"], deck)
	assert(after.piles.size() == 5 and after.hand.size() == 5 and after.cards_per_file == 4)
	for pile in after.piles:
		assert(pile.size() == 3)
	after = state(["sunkenLegend"], deck)
	assert(after.piles[0][0].effect in ["leo", "horologium"] and after.piles[0][0].token)
	assert(after.piles[0].size() == 5 and deck.size() == 20)
	# Automatic forging needs no matching substrate in the deck and chooses distinct cards.
	var forge_deck := [card("metalization"), card("beastification"), card("dash")]
	after = state(["quickHammer"], forge_deck)
	var forged := 0
	for value in after.hand:
		forged += 1 if value.get("forged", false) else 0
	for pile in after.piles:
		for value in pile:
			forged += 1 if value.get("forged", false) else 0
	assert(forged == 2 and after.forge_count == 2)
	for value in forge_deck:
		assert(not value.get("forged", false), "battle forging must not mutate saved deck")
	var dagger := card("obsidian_dagger")
	var substrate := card("strike")
	var opening := Rules.start_battle([dagger, substrate], 1000, {"hp": 100, "actions": [{}]},
		1000, ["quickHammer", "metallurgy"], 2, null, 17, true)
	assert(opening.forge_count == 1 and opening.hand.size() == 1 and opening.hand[0].id == dagger.id)
	assert(opening.hand[0].forge_costs_completed == [1] and opening.hand[0].forged)
	assert(opening.piles[0].size() == 1 and opening.piles[0][0].id == substrate.id and opening.exhausted.is_empty())
	assert(not dagger.has("forge_costs_completed") and not dagger.has("forged"))
	var trace := {}
	var stabbed := Rules.play_card(Rules.draw_opening_hand(opening), dagger.id, trace)
	assert(trace.hits.size() == 2 and stabbed.enemies[0].hp == 80)
	var forged_again := Rules.move_hand_card_to_file(opening, dagger.id, 0)
	assert(forged_again.forge_count == 2 and forged_again.hand[0].forge_costs_completed == [1, 2])
	assert(forged_again.exhausted.size() == 1 and forged_again.exhausted[0].id == substrate.id)
	# Metallurgy retrieves both automatic forges and ordinary Solitaire forges.
	after = state(["quickHammer", "metallurgy"], forge_deck)
	forged = 0
	for value in after.hand:
		forged += 1 if value.get("forged", false) else 0
	assert(forged == 2)
	for pile in after.piles:
		for value in pile:
			assert(not value.get("forged", false))
	before = state(["metallurgy"])
	var forge_card := card("dash")
	forge_card.forge_any = true
	before.hand = [forge_card]
	before.piles = [[card("strike")]]
	after = Rules.move_hand_card_to_file(before, forge_card.id, 0)
	assert(after.hand.size() == 1 and after.hand[0].id == forge_card.id and after.hand[0].forged)
	assert(after.piles[0].size() == 1 and after.forge_count == 1)
	# Giant refunds 2 energy for the first play per turn that costs 3 or more effective energy.
	before = state(["giant"])
	var costly := {"id": 9101, "name": "고비용", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "cost": 3, "value": 5, "revealed": true}
	var moonstone_costly := {"id": 9102, "name": "할인됨", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "cost": 3, "value": 5, "stickers": ["moonstone"], "revealed": true}
	assert(Rules.effective_card_cost(before, costly) == 3)
	assert(Rules.effective_card_cost(before, moonstone_costly) == 3)
	before.energy = 2
	before.hand = [costly.duplicate(true)]
	after = Rules.play_card(before, 9101)
	assert(after.hand.size() == 1 and after.energy == 2, "Giant cannot discount card affordability below 3")
	assert(not after.get("giant_used", false))
	before.energy = 3
	before.hand = [moonstone_costly.duplicate(true)]
	after = Rules.play_card(before, 9102)
	assert(after.energy == 2 and after.giant_used, "Saved Moonstone must not change Giant eligibility")
	before.hand[0].battle_cost_discount = 1
	after = Rules.play_card(before, 9102)
	assert(after.energy == 1 and not after.get("giant_used", false), "A discounted 2-cost play does not consume Giant")
	var other_costly := costly.duplicate(true)
	other_costly.id = 9103
	after.energy = 6
	after.hand = [costly.duplicate(true), other_costly]
	after = Rules.play_card(after, 9101)
	assert(after.energy == 5 and after.giant_used, "The first 3+ cost play returns 2 energy")
	after = Rules.play_card(after, 9103)
	assert(after.energy == 2 and after.hand.is_empty(), "A second 3+ cost play in the same turn gets no refund")
	after = Rules.end_turn(after)
	assert(after.energy == 3 and not after.giant_used, "Giant resets at the next turn start")
	after = Rules.draw_refilled_hand(after)
	after.hand = [costly.duplicate(true)]
	after = Rules.play_card(after, 9101)
	assert(after.energy == 2 and after.giant_used)
	var odin := card("odin_spear")
	before.forge_count = 2
	assert(Rules.effective_card_cost(before, odin) == int(odin.cost) - 2)
	# Each turn grants two temporary actions; the edition grants one more.
	before = state(["firstSolitaire"])
	assert(before.stars == 0 and before.temporary_solitaire_actions == 3)
	var moving := card("defend")
	before.hand = [moving]
	before.piles = [[], []]
	after = Rules.move_hand_card_to_file(before, moving.id, 99)
	assert(after.temporary_solitaire_actions == 3)
	after = Rules.move_hand_card_to_file(after, moving.id, 0)
	assert(after.temporary_solitaire_actions == 2 and after.stars == 0)
	assert(Solitaire.solitaire_star_cost(after, moving) == 0)
	var moved := Rules.move_top_between_files(after, 0, 1)
	assert(moved.temporary_solitaire_actions == 1 and moved.stars == 0)
	assert(Solitaire.solitaire_star_cost(moved, moving) == 0)
	after = Rules.end_turn(moved)
	assert(after.temporary_solitaire_actions == 3 and after.stars == 0)
	after = Rules.end_turn(after)
	assert(after.temporary_solitaire_actions == 3 and after.stars == 0)
	# Meteor counts and spends both permanent and temporary stars.
	before = state()
	var meteor := card("meteor")
	before.hand = [meteor]
	before.stars = 2
	assert(before.temporary_solitaire_actions == 2)
	after = Rules.play_card(before, meteor.id)
	assert(after.enemies[0].hp == 9964)
	assert(after.stars == 0 and after.temporary_solitaire_actions == 0)
	# Manuals in hand contribute to the displayed and applied strength/agility.
	before = state()
	var manual := card("combat_manual")
	var strategy := card("strategy_book")
	var strike := card("strike")
	before.hand = [manual, strategy, strike]
	Rules.sync_hand_stats(before)
	assert(before.strength == 7 and before.agility == 7)
	after = Rules.play_card(before, strike.id)
	assert(after.enemies[0].hp == 9987)
	before.hand.erase(manual)
	Rules.sync_hand_stats(before)
	assert(before.strength == 4 and before.agility == 4)
	# Cycle only responds to real hand discards, once per turn, including confusion.
	before = state(["cycle"])
	before.piles = [[card("strike"), card("defend"), card("strike")]]
	Rules._discard_card(before, card("strike"), false, true, false)
	assert(before.hand.is_empty() and not before.get("cycle_used", false))
	Rules._discard_card(before, card("strike"), false, false, true)
	assert(before.hand.is_empty() and not before.get("cycle_used", false))
	Rules._discard_card(before, card("strike"), true, true, true)
	assert(before.hand.size() == 1 and before.cycle_used)
	Rules._discard_card(before, card("strike"), true, true, true)
	assert(before.hand.size() == 1)
	Status.begin_turn(before)
	Rules._discard_card(before, card("strike"), false, true, true)
	assert(before.hand.size() == 2)
	before = state(["cycle"])
	before.player_confusion = 1
	moving = card("defend")
	before.hand = [moving, card("strike")]
	before.piles = [[card("strike"), card("defend")]]
	after = Rules.play_card(before, moving.id)
	assert(after.cycle_used and after.hand.size() == 1 and after.confusion_sequence == 1)
	# A previously saved Prism must neither roll stickers nor disable Sharp Light.
	before = state(["prism", "sharpLight"])
	assert(before.deck_editions == ["sharpLight"])
	var ids := {}
	for use in range(10):
		var radiance := Rules._create_battle_radiance(before)
		assert(not radiance.has("stickers") and not before.has("prism_random_state"))
		assert(not ids.has(radiance.id))
		ids[radiance.id] = true
	var radiance := Rules._create_battle_radiance(before)
	before.hand = [radiance]
	assert(Preview.describe(radiance, radiance.description, before).contains("피해를 7"))
	after = Rules.play_card(before, radiance.id)
	assert(after.enemies[0].hp == 9993)
	# Creation effects, optical research, and delayed creation ignore Prism.
	for effect in ["light_cluster", "large_prism", "nebula"]:
		before = state(["prism"])
		before.energy = 99
		moving = card(effect)
		before.hand = [moving]
		after = Rules.play_card(before, moving.id)
		for value in after.hand:
			assert(value.effect == "radiance" and Stickers.card_sticker_ids(value).is_empty())
	before = state(["prism"])
	before.active_rule_cards = [card("optics_research")]
	before.pending_radiance = [{"turns": 1, "count": 2}]
	after = Rules.end_turn(before)
	assert(after.hand.size() == 3)
	for value in after.hand:
		assert(Stickers.card_sticker_ids(value).is_empty())
	# Self-vulnerability uses exactly the same resistance path as enemy effects.
	var charge: Dictionary = {}
	for blueprint in Catalog.SPECIAL_CARDS:
		if blueprint.name == "돌격!!":
			charge = blueprint.duplicate(true)
			break
	assert(charge.name == "돌격!!" and charge.cost == 0 and charge.rarity == "special")
	charge.id = 900
	for mode in ["none", "resistance"]:
		before = state()
		if mode == "resistance":
			before.magic_resistance = 1
		before.hand = [charge]
		after = Rules.play_card(before, charge.id)
		assert(after.enemies[0].hp == 9988)
		assert(after.player_vulnerable == (1 if mode == "none" else 0))
	print("PASS: editions, temporary Solitaire actions, Meteor stars, cycle, Prism, Charge resistance")
	quit()
