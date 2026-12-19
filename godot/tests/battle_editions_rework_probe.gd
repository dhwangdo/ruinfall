extends SceneTree

const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")

const Rules = preload("res://scripts/battle_rules.gd")
const Status = preload("res://scripts/battle_status_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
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

	var comet := card("dice_golden_die")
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
	assert(four.piles.map(func(pile): return pile.size()) == [5, 5, 5, 3])
	assert(four.piles[1].back().id == first.id and four.piles[2].back().id == second.id)
	for pile in four.piles:
		assert(pile.back().revealed and pile.filter(func(item): return item.revealed).size() == 1)
	var drawn := Rules.draw_refilled_hand(four)
	assert(drawn.hand.size() == 4 and drawn.hand[1].id == first.id and drawn.hand[2].id == second.id)
	assert(drawn.piles.map(func(pile): return pile.size()) == [4, 4, 4, 2])
	assert(drawn.piles[1].back().revealed and drawn.piles[2].back().revealed)
	before.piles = [[first], [], [], [second]]
	before.discard.resize(13)
	var uneven := Rules.end_turn(before)
	assert(uneven.piles.map(func(pile): return pile.size()) == [5, 5, 4, 1])
	before.cards_per_file = 4
	before.piles = [[first], [second]]
	before.discard.resize(7)
	var compressed := Rules.end_turn(before)
	assert(compressed.piles.map(func(pile): return pile.size()) == [4, 4, 1])
	assert(compressed.piles[0].back().id == first.id and compressed.piles[1].back().id == second.id)


func _check_edition_tiers() -> void:
	var enemy := {"hp": 100, "actions": [{}], "vulnerable": 2}
	var s := Rules.start_battle([], 70, {"enemies": [enemy, {"hp": 80, "actions": [{}]}]}, 70, ["ambush"])
	assert(s.enemy_vulnerable == 3 and s.enemies[1].vulnerable == 1 and enemy.vulnerable == 2)
	s = Rules.end_turn(s)
	assert(s.enemies[0].vulnerable == 2 and s.enemies[1].vulnerable == 0)
	var forge_deck := []
	for i in 6:
		forge_deck.append(card("beastification"))
	s = state(["quickHammer2", "firstSolitaire2"], forge_deck)
	assert(s.forge_count == 4 and s.temporary_solitaire_actions == 4)
	s = Rules.end_turn(s)
	assert(s.temporary_solitaire_actions == 4)
	s = state(["sharpLight2"])
	var light := Rules._create_battle_radiance(s)
	s.hand = [light]
	assert(Preview.describe(light, light.description, s).contains("피해를 10"))
	assert(Rules.play_card(s, light.id).enemy_hp == 9990)
	s = state(["cycle3"])
	s.piles = [[card("strike"), card("defend"), card("strike"), card("defend")]]
	Rules._discard_card(s, card("defend"), false, true, true)
	Rules._discard_card(s, card("defend"), false, true, true)
	assert(s.hand.size() == 3 and s.energy == 4)
	Status.begin_turn(s)
	Rules._discard_card(s, card("defend"), false, true, true)
	assert(s.hand.size() == 4 and s.energy == 5)


func _check_star_editions() -> void:
	var s := state(["reverse", "starBarrier"])
	var moved := card("dice_golden_die")
	moved.forge_any = true
	s.hand = [moved, card("defend")]
	s.piles = [[card("strike")], []]
	assert(Rules.move_hand_card_to_file(s, moved.id, 99).stars == 0)
	s = Rules.move_hand_card_to_file(s, moved.id, 0)
	assert(s.stars == 1 and s.temporary_solitaire_actions == 2 and s.forge_count == 1)
	s = Rules.move_top_between_files(s, 0, 1)
	assert(s.stars == 1 and s.temporary_solitaire_actions == 1)
	s = Rules.move_hand_card_to_file(s, s.hand[0].id, 0)
	assert(s.stars == 2 and s.temporary_solitaire_actions == 1)
	s.active_rule_cards = [card("steel_storm")]
	s.player_corrosion = 1
	var turn_view := {}
	s = Rules.end_turn(s, null, turn_view)
	assert(turn_view.citadel.player_block == 15 and turn_view.corrosion.player_block == 7)
	assert(s.enemy_hp == 9993 and s.stars == 0 and s.temporary_solitaire_actions == 2)
	s = state(["reverse"])
	s.temporary_solitaire_actions = 0
	s.hand = [card("defend")]
	s.piles = [[], []]
	s = Rules.move_hand_card_to_file(s, s.hand[0].id, 0)
	assert(s.stars == 1 and s.temporary_solitaire_actions == 0)
	s = Rules.move_top_between_files(s, 0, 1)
	assert(s.stars == 0)
	s = state(["starBarrier"])
	s.enemies[0].actions = [{"damage": 12}]
	assert(Rules.end_turn(s).player_hp == 998)


func _check_rebirth() -> void:
	var s := state(["rebirth", "recycle"])
	s.energy = 50
	var token := card("beastification")
	token.token = true
	var permanent := card("strike")
	permanent.rarity = "permanent"
	permanent.exhaust = true
	var first := card("beastification")
	var second := card("metalization")
	s.hand = [card("requiem"), token, permanent, first, second]
	for i in 3:
		s = Rules.play_card(s, s.hand[0].id)
	assert(s.recycle_used and not s.get("rebirth_used", false) and s.exhausted.size() == 3)
	var block_before := int(s.player_block)
	s = Rules.play_card(s, first.id)
	assert(s.rebirth_used and s.discard == [first] and s.player_block == block_before)
	s = Rules.play_card(s, second.id)
	assert(s.exhausted.back().id == second.id and s.player_block == block_before + 6)
	s = Rules.draw_refilled_hand(Rules.end_turn(s))
	assert(not s.rebirth_used and s.hand[0].id == first.id)
	s = Rules.play_card(s, first.id)
	assert(s.rebirth_used and s.discard[0].id == first.id)


func _check_eclipse() -> void:
	var deck := PlainCards.deck()
	var enemy := {"hp": 100, "actions": [{}]}
	var s := Rules.start_battle(deck, 70, enemy, 70, ["eclipse", "gambit3", "openingRoll"], 20, null, 17, true)
	assert(s.energy == 6 and s.hand.is_empty() and s.pending_draws == 0)
	var view := {}
	s = Rules.draw_opening_hand(s, view)
	assert(s.pending_draws == 4 and s.hand.is_empty() and view.has("before"))
	assert(Rules.end_turn(s).turn == 1)
	for i in 4:
		assert(s.pending_draws == 4 - i and s.hand.size() == i and s.dice.is_empty())
		var top: int = s.piles[0].back().id
		s = Rules.draw_from_file(s, 0, view)
		assert(s.hand[i].id == top)
	assert(s.hand.size() == 10 and s.pending_draws == 0 and view.dice_rolls.size() == 3)
	var extra_file: int = s.piles.find_custom(func(p): return not p.is_empty())
	assert(extra_file >= 0 and not Rules.can_draw_from_file(s, extra_file))
	assert(Rules.draw_from_file(s, extra_file).hand.size() == 10)
	s.pending_foresight_draws = 2
	s = Rules.end_turn(s)
	assert(s.pending_draws == 4 and s.energy == 3 and s.dice.size() == 2)
	for i in 4:
		s = Rules.draw_from_file(s, s.piles.find_custom(func(p): return not p.is_empty()))
	assert(s.pending_draws == 2 and s.hand.size() == 4 and not s.has("eclipse_opening"))
	s = Rules.start_battle(deck.slice(0, 7), 70, enemy, 70, ["eclipse"], 10, null, 17, true)
	s.enemies[0].merge({"seals_pile": true, "sealed_turn": 1, "sealed_pile_index": 0}, true)
	s = Rules.draw_opening_hand(s)
	assert(s.pending_draws == 2 and not Rules.can_draw_from_file(s, 0))
	assert(Rules.draw_from_file(s, 0).pending_draws == 2)
	s = Rules.draw_from_file(Rules.draw_from_file(s, 1), 1)
	assert(s.pending_draws == 0 and s.hand.size() == 2)
	s = Rules.start_battle(deck.slice(0, 5), 70, {"hp": 10, "actions": [{}], "seals_pile": true}, 70, ["eclipse"])
	assert(s.pending_draws == 4 and s.eclipse_opening and Rules.sealed_file_indexes(s).is_empty())
	s = state()
	s.enemies[0].seals_pile = true
	s.piles = [[card("strike"), card("strike"), card("strike")], []]
	for left in [2, 1]:
		s = Rules.end_turn(s)
		assert(s.hand.size() == 1 and s.piles[0].size() == left)
	s = Rules.end_turn(s)
	assert(s.has("refill_draw_files") and s.reshuffle_count == 1)
	for editions in [[], ["eclipse"]]:
		s = state(editions)
		s.enemies[0].seals_pile = true
		s.piles = [[card("strike"), card("strike"), card("strike")], [card("defend"), card("defend")]]
		s.discard = [card("defend")]
		s = Rules.end_turn(s)
		assert(Rules.sealed_file_indexes(s).size() == 1 and s.reshuffle_count == 0)
		s = state(editions)
		s.enemies[0].seals_pile = true
		s.piles = [[card("strike")], [card("defend")]]
		if editions.has("eclipse"):
			s.piles[0].append_array([card("strike"), card("strike")])
		s.discard = [card("defend")]
		s = Rules.end_turn(s)
		assert(Rules.sealed_file_indexes(s).is_empty() and s.has("refill_draw_files"))
		s = Rules.draw_refilled_hand(s)
		assert(s.reshuffle_count == 1)
		assert(s.pending_draws == 4 if editions.has("eclipse") else s.hand.size() == 2)
	# A partial file survives CLEAR in order, even when a full refill would overflow it.
	s = state(["eclipse"])
	var remaining := [card("strike"), card("defend"), card("strike")]
	s.piles = [remaining.duplicate(true), []]
	for i in 7:
		s.discard.append(card("defend"))
	s.pending_iron_song = [{"turns": 2, "amount": 5}]
	s = Rules.end_turn(s, view)
	assert(s.has("refill_draw_files") and view.has("cleared") and s.player_block == 0)
	s = Rules.draw_refilled_hand(s, view)
	assert(s.pending_draws == 4 and s.reshuffle_count == 1)
	for i in 4:
		s = Rules.draw_from_file(s, 0)
		if i < 3:
			assert(s.hand[i].id == remaining[2 - i].id)
	assert(s.hand.size() == 4 and s.pending_draws == 0 and s.player_block == 5)
	var ids := {}
	for group in s.piles + [s.hand]:
		assert(group.size() <= 7)
		for c in group:
			assert(not ids.has(c.id))
			ids[c.id] = true
	assert(ids.size() == 10)


func _initialize() -> void:
	_check_edition_tiers()
	_check_star_editions()
	_check_rebirth()
	_check_eclipse()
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
	after = state(["sunkenLegend", "legendLeo", "metallurgy"], deck)
	assert(after.deck_editions.is_empty() and after.piles.map(func(pile): return pile.size()) == [4, 4, 4, 4])
	# Automatic forging needs no matching substrate in the deck and chooses distinct cards.
	var forge_deck := [card("metalization"), card("beastification"), card("dice_golden_die")]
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
	var opening := Rules.start_battle([dagger], 1000, {"hp": 100, "actions": [{}]},
		1000, ["quickHammer", "metallurgy"], 2, null, 17, true)
	assert(opening.forge_count == 1 and opening.hand.is_empty() and opening.piles[0].size() == 1)
	opening = Rules.draw_opening_hand(opening)
	assert(opening.hand[0].id == dagger.id and opening.hand[0].forge_costs_completed == [1] and opening.hand[0].forged)
	assert(not dagger.has("forge_costs_completed") and not dagger.has("forged"))
	var trace := {}
	var stabbed := Rules.play_card(opening, dagger.id, trace)
	assert(trace.hits.size() == 2 and stabbed.enemies[0].hp == 80)
	var substrate := card("strike")
	opening.piles = [[substrate]]
	var forged_again := Rules.move_hand_card_to_file(opening, dagger.id, 0)
	assert(forged_again.forge_count == 2 and forged_again.hand.is_empty())
	assert(forged_again.piles[0][0].forge_costs_completed == [1, 2])
	assert(forged_again.exhausted.size() == 1 and forged_again.exhausted[0].id == substrate.id)
	before = state(["metallurgy"])
	var forge_card := card("dice_golden_die")
	forge_card.forge_any = true
	before.hand = [forge_card]
	before.piles = [[card("strike")]]
	after = Rules.move_hand_card_to_file(before, forge_card.id, 0)
	assert(after.hand.is_empty() and after.piles[0].back().id == forge_card.id and after.piles[0].back().forged)
	assert(after.piles[0].size() == 2 and after.forge_count == 1)
	# Retired editions in old decks must not refund energy.
	before = state(["giant"])
	var costly := {"id": 9101, "name": "고비용", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "cost": 3, "value": 5, "revealed": true}
	var moonstone_costly := {"id": 9102, "name": "할인됨", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "cost": 3, "value": 5, "stickers": ["moonstone"], "revealed": true}
	assert(Rules.effective_card_cost(before, costly) == 3)
	assert(Rules.effective_card_cost(before, moonstone_costly) == 3)
	before.energy = 2
	before.hand = [costly.duplicate(true)]
	after = Rules.play_card(before, 9101)
	assert(after.hand.size() == 1 and after.energy == 2)
	before.energy = 3
	before.hand = [moonstone_costly.duplicate(true)]
	after = Rules.play_card(before, 9102)
	assert(after.energy == 0 and after.hand.is_empty())
	before.hand[0].battle_cost_discount = 1
	after = Rules.play_card(before, 9102)
	assert(after.energy == 1 and after.hand.is_empty())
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
	assert(before.hand.size() == 2 and before.cycle_used)
	Rules._discard_card(before, card("strike"), true, true, true)
	assert(before.hand.size() == 2)
	Status.begin_turn(before)
	Rules._discard_card(before, card("strike"), false, true, true)
	assert(before.hand.size() == 3)
	before = state(["cycle"])
	before.player_confusion = 1
	moving = card("defend")
	before.hand = [moving, card("strike")]
	before.piles = [[card("strike"), card("defend")]]
	after = Rules.play_card(before, moving.id)
	assert(after.cycle_used and after.hand.size() == 2 and after.confusion_sequence == 1)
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
	for effect in ["light_cluster", "large_prism"]:
		before = state(["prism"])
		before.energy = 99
		moving = card(effect)
		before.hand = [moving]
		after = Rules.play_card(before, moving.id)
		for value in after.hand:
			assert(value.effect == "radiance" and not value.has("stickers"))
	before = state(["prism"])
	before.active_rule_cards = [card("optics_research")]
	before.pending_radiance = [{"turns": 1, "count": 2}]
	after = Rules.end_turn(before)
	assert(after.hand.size() == 3)
	for value in after.hand:
		assert(not value.has("stickers"))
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
	print("PASS: edition tiers, Eclipse, Rebirth, star interactions, cycle, Prism, Charge resistance")
	quit()
