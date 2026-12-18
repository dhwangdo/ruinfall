extends SceneTree

const Battle = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const DebugDecks = preload("res://scripts/debug_decks.gd")
const Formatter = preload("res://scripts/card_description_formatter.gd")
const Map = preload("res://scripts/map_rules.gd")
const Save = preload("res://scripts/run_save.gd")

class Game extends "res://scripts/main.gd":
	var checkpoint: Dictionary

	func _ready() -> void:
		set_process(false)

	func _write_run_checkpoint() -> bool:
		_sync_active_deck()
		checkpoint = bytes_to_var(var_to_bytes(run_state))
		return true

	func _show_battle_result() -> void:
		screen_name = "reward"


func _fight(seed_value := 42, damage := 0) -> Dictionary:
	var enemy := {"name": "Dummy", "hp": 100, "max_hp": 100, "actions": [{"damage": damage}]}
	return Battle.start_battle([], 70, enemy, 70, [], 10, null, seed_value)


func _cover(card_id: int) -> Dictionary:
	var cover := Catalog._make_card(Catalog.BASIC_CARDS[1], card_id)
	cover.revealed = true
	return cover


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var egg := Catalog.create_egg(1)
	assert(not Catalog.SPECIAL_CARDS.has(Catalog.EGG))
	assert(DebugDecks.card_choices().any(func(c): return c.label == egg.name))
	assert(Formatter.format(egg).contains("0/10"))
	var fight := _fight()
	fight.piles = [[egg.duplicate(), _cover(2)], []]
	fight.hand = [Catalog.create_egg(3)]
	assert(Battle.play_card(fight, 3).hand.size() == 1)
	fight = Battle.end_turn(fight)
	assert(not fight.has("egg_updates") and fight.piles[0][0].revealed)
	assert(not Battle.end_turn(fight).has("egg_updates"))
	fight = Battle.move_hand_card_to_file(fight, 2, 0)
	fight.pending_draws = 1
	assert(not Battle.end_turn(fight).has("egg_updates"))
	fight.pending_draws = 0
	fight.pending_extra_turns = 1
	fight = Battle.end_turn(fight)
	assert(fight.egg_updates == {1: 1} and fight.piles[0][0].value == 1)
	for turn in range(2, 10):
		fight = Battle.move_hand_card_to_file(fight, 2, 0)
		fight = Battle.end_turn(fight)
		assert(fight.piles[0][0].effect == "egg" and fight.piles[0][0].value == turn)

	var game := Game.new()
	root.add_child(game)
	var tile := Map.REGION_ONE_START
	game.run_state = {"map": Map.create_empty_map(42), "position": tile, "encounter_position": tile,
		"defeated_enemies": [], "deck": [egg, Catalog.create_egg(3)], "active_deck_id": "test",
		"owned_decks": [{"id": "test", "cards": [], "capacity": 20, "rare_slot_capacity": 0}],
		"floor_cards": [], "inventory_cards": [], "player_hp": 70, "next_card_id": 4}
	assert(egg.value == 0)
	game.screen_name = "battle"
	game.battle_state = fight
	game._debug_kill_all_enemies()
	Save.normalize_loaded_run(game.checkpoint, func(): return "탐험가")
	var saved: Dictionary = game.checkpoint.deck[0]
	assert(saved.value == 9 and not saved.revealed and Formatter.format(saved).contains("9/10"))
	assert(game.checkpoint.owned_decks[0].cards == game.checkpoint.deck)
	assert(game.checkpoint.deck[1].value == 0)

	fight = _fight(93)
	fight.hand = [saved.duplicate(), _cover(2)]
	fight = Battle.move_hand_card_to_file(fight, 1, 0)
	fight = Battle.move_hand_card_to_file(fight, 2, 0)
	var hatched := Battle.end_turn(fight)
	var result: Dictionary = hatched.piles[0][0]
	assert(result.id == 1 and result.rarity == "legendary" and result.revealed)
	assert(result == Battle.end_turn(fight).piles[0][0])
	game.run_state = game.checkpoint
	game.run_state.encounter_position = tile + Vector2i.DOWN
	game.screen_name = "battle"
	game.battle_state = hatched
	game._debug_kill_all_enemies()
	Save.normalize_loaded_run(game.checkpoint, func(): return "탐험가")
	assert(game.checkpoint.deck[0] == Catalog.hatch_egg(1, 93))
	assert(game.checkpoint.owned_decks[0].cards == game.checkpoint.deck)
	assert(game.checkpoint.deck.size() == 2 and game.checkpoint.deck[1].effect == "egg")
	game.free()

	var outcomes := {}
	for seed_value in 256:
		outcomes[Catalog.hatch_egg(1, seed_value).effect] = seed_value
	assert(outcomes.size() == Catalog.LEGENDARY_CARDS.size())
	var revival := _fight(outcomes.phoenix, 40)
	revival.piles = [[saved.merged({"revealed": true}, true), _cover(2)], []]
	revival = Battle.end_turn(revival)
	assert(revival.player_hp == 30 and revival.piles[0][0].effect == "phoenix")
	revival.pending_draws = 1
	revival = Battle.draw_from_file(revival, 0)
	revival = Battle.play_card(revival, 1)
	revival = Battle.end_turn(revival)
	assert(revival.player_hp == 5 and revival.get("permanent_consumed", {}).is_empty())
	var run := {"deck": [saved]}
	Save.apply_egg_updates(run, revival)
	assert(run.deck[0].effect == "phoenix" and run.deck[0].cost == 2)
	print("PASS: egg visibility, covered turns, victory save, legendary hatch and Phoenix revival")
	quit()
