extends SceneTree

const Battle = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const DebugActions = preload("res://scripts/map_debug_actions.gd")
const DebugDecks = preload("res://scripts/debug_decks.gd")
const Formatter = preload("res://scripts/card_description_formatter.gd")
const Map = preload("res://scripts/map_rules.gd")
const Save = preload("res://scripts/run_save.gd")
const Storage = preload("res://scripts/deck_storage_service.gd")

class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		set_process(false)

	func _show_battle_result() -> void:
		screen_name = "reward"

	func _show_map() -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _fight(hand: Array) -> Dictionary:
	var foe := {"name": "Dummy", "hp": 6, "max_hp": 6, "actions": [{"damage": 0}]}
	var state := Battle.start_battle([], 70, foe, 70, [], 10, null, 42)
	state.hand = hand.duplicate(true)
	return state


func _run() -> void:
	var event := Catalog.create_true_discard(1)
	assert(event.name == "진짜 버리기" and event.cost == 0 and event.free_edit and event.exhaust)
	assert(Formatter.format(event) == "버리기 1?\n소멸. 자유 편집.")
	assert(not Catalog.SPECIAL_CARDS.has(Catalog.TRUE_DISCARD))
	var choice := DebugDecks.card_choices().filter(func(c): return c.label == event.name)
	assert(choice.size() == 1)
	var spawned := DebugActions.apply({"position": Map.REGION_ONE_START}, "spawn_item", {"selection": choice[0].value})
	assert(spawned.floor_cards[0].card == event)
	var basic := Catalog._make_card(Catalog.BASIC_CARDS[1], 2)
	var twin := Catalog._make_card(Catalog.BASIC_CARDS[1], 3)
	var attack := Catalog._make_card(Catalog.BASIC_CARDS[2], 4)
	var deck := [event, basic, twin, attack]

	var alone := Battle.play_card(_fight([event]), event.id)
	assert(alone.hand.size() == 1 and alone.exhausted.is_empty())
	var fight := _fight(deck)
	fight.hand[2].cost = 0
	fight.hand[2].forged = true
	fight.active_rule_cards = [{"effect": "recycling", "value": 1}, {"effect": "requiem", "value": 6}]
	var pending := Battle.play_card(fight, event.id)
	assert(pending.pending_discard_count == 1)
	var cancelled := Battle.cancel_pending_play(pending)
	assert(cancelled.hand == fight.hand and not cancelled.has("extracted_card_ids"))
	var played := Battle.discard_hand_card_for_pending_play(pending, twin.id)
	assert(played.energy == fight.energy and played.discard_count == 1 and played.strength == 1)
	assert(played.extracted_card_ids == {twin.id: true} and played.discard.is_empty())
	assert(played.exhausted == [event] and played.player_block == 6)
	assert(played.hand == [basic, attack])
	var shuffled := Battle.end_turn(played)
	assert(shuffled.reshuffle_count > 0)
	for zone in [shuffled.hand, shuffled.discard, shuffled.exhausted] + shuffled.piles:
		assert(not zone.any(func(c): return c.id == twin.id))

	# A reserved file play still pays the discard cost, including its normal triggers.
	var keepsake: Dictionary = Catalog.SPECIAL_CARDS.filter(func(c): return c.effect == "dice_keepsake")[0]
	var from_file := _fight([Catalog._make_card(keepsake, 5)])
	from_file.active_rule_cards = [{"effect": "eridanus", "value": 3}]
	from_file.piles[0].append(event.merged({"revealed": true}, true))
	from_file = Battle.play_card(from_file, event.id)
	assert(from_file.dice.size() == 3 and from_file.file_plays == 1 and from_file.hand.is_empty())
	assert(from_file.extracted_card_ids == {5: true} and from_file.discard.is_empty())

	var key := Catalog.create_gate_key(6)
	var bound := basic.merged({"edition_bound": true}, true)
	var token := Catalog.create_radiance_card(2000000000)
	var multiple := _fight([event, Catalog.create_true_discard(7), Catalog.create_true_discard(8), key, bound, token])
	multiple = Battle.discard_hand_card_for_pending_play(Battle.play_card(multiple, 1), key.id)
	multiple = Battle.discard_hand_card_for_pending_play(Battle.play_card(multiple, 7), bound.id)
	multiple = Battle.play_card(multiple, 8)
	assert(multiple.hand.is_empty() and multiple.discard.is_empty() and not multiple.has("permanent_consumed"))
	var run := {"deck": [key, bound], "floor_cards": []}
	Storage.drop_extracted_cards(run, multiple.extracted_card_ids, Map.REGION_ONE_START)
	assert(run.deck == [bound] and run.floor_cards.size() == 1 and run.floor_cards[0].card == key)

	var game := Game.new()
	game.run_save_path = "user://true-discard-probe-%d.save" % OS.get_process_id()
	root.add_child(game)
	var tile := Map.REGION_ONE_START + Vector2i.DOWN
	game.run_state = {"map": Map.create_empty_map(42), "position": tile, "encounter_position": tile,
		"defeated_enemies": [], "deck": deck.duplicate(true), "active_deck_id": "test",
		"owned_decks": [{"id": "test", "cards": deck.duplicate(true), "capacity": 20}],
		"floor_cards": [], "inventory_cards": [], "player_hp": 70, "next_card_id": 6}
	game.screen_name = "battle"
	assert(Storage.can_transfer_deck_card(game, event, false, "test"))
	assert(game._write_run_checkpoint())
	game.battle_state = played
	var before := Save.read_saved_run(game.run_save_path)
	assert(before.state.deck == deck and before.state.floor_cards.is_empty())
	game.battle_state = Battle.play_card(played, attack.id)
	assert(game.battle_state.status == "won")
	game._finish_battle_win()
	game._finish_battle_win()
	var saved := Save.read_saved_run(game.run_save_path)
	Save.clear_run_save(game.run_save_path)
	assert(saved.ok)
	Save.normalize_loaded_run(saved.state, func(): return "탐험가")
	game.run_state = saved.state
	assert(game.run_state.deck == [event, basic, attack] and game.run_state.owned_decks[0].cards == game.run_state.deck)
	assert(game.run_state.floor_cards == [{"x": tile.x, "y": tile.y, "card": twin}])
	Storage.collect_floor_cards(game)
	assert(game.run_state.inventory_cards == [twin] and game.run_state.floor_cards.is_empty())
	game.free()
	print("PASS: true discard, cancel, reshuffle, file play, victory, save and pickup")
	quit()
