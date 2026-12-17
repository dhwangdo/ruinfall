extends SceneTree

const Battle = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Events = preload("res://scripts/event_card_rules.gd")
const DebugDecks = preload("res://scripts/debug_decks.gd")
const DebugActions = preload("res://scripts/map_debug_actions.gd")
const Keywords = preload("res://scripts/card_keywords.gd")
const Formatter = preload("res://scripts/card_description_formatter.gd")
const Save = preload("res://scripts/run_save.gd")
const Storage = preload("res://scripts/deck_storage_service.gd")


func card(blueprint: Dictionary, id: int) -> Dictionary:
	return Catalog._make_card(blueprint, id)


func fight(hand: Array, inventory: Array = []) -> Dictionary:
	var enemy := {"name": "하수구 쥐", "hp": 100, "max_hp": 100, "actions": [
		{"damage": 10, "player_weak_gain": 2, "cycle": true}, {"damage": 6}]}
	var state := Battle.start_battle(hand, 70, enemy, 70, [], 20, null, 427, false, null, inventory)
	state.hand = hand.duplicate(true)
	state.piles = [[], [], [], []]
	return state


func _initialize() -> void:
	for bp in Catalog.DEBUG_EVENT_CARDS:
		var choices := DebugDecks.card_choices().filter(func(c): return c.label == bp.name)
		assert(choices.size() == 1 and not Catalog.SPECIAL_CARDS.has(bp))
		var debug := DebugActions.apply({"position": Vector2i.ZERO}, "spawn_item", {"selection": choices[0].value})
		assert(debug.floor_cards[0].card.effect == bp.effect)
	var journal := card(Catalog.HUNTING_JOURNAL, 1)
	var run := {"deck": [journal]}
	for i in 2:
		var state := fight([journal])
		state.enemies[0].hp = 8 + i * 5
		var won := Battle.play_card(state, 1)
		assert(won.status == "won" and won.exhausted[0].value == 13 + i * 5)
		assert(journal.kill_log.size() == i)
		Events.commit_victory(run, won)
	assert(journal.value == 18 and journal.kill_log == ["하수구 쥐", "하수구 쥐"])
	assert(Formatter.format(journal).contains("피해를 18"))
	assert(Keywords.tooltip_text(journal).contains("1. 하수구 쥐\n2. 하수구 쥐"))
	var miss := Battle.play_card(fight([journal]), 1)
	assert(not miss.has("journal_updates") and miss.enemy_hp == 82)
	var echo := fight([journal])
	echo.enemies[0].hp = 18
	echo.enemies.append(echo.enemies[0].merged({"name": "수색견", "hp": 23}, true))
	echo.next_card_echo_triggers = 2
	echo = Battle.play_card(echo, 1)
	assert(echo.status == "won" and echo.exhausted[0].value == 28)
	assert(echo.journal_updates[1].slice(2) == ["하수구 쥐", "수색견"])
	var long_log := journal.duplicate(true)
	for i in 20:
		long_log.kill_log.append("수색견")
	assert(Keywords.tooltip_sections(long_log)[2].description.ends_with("22. 수색견"))

	var s := fight([card(Catalog.PLAY_SCRIPT, 2)])
	s = Battle.play_card(s, 2)
	assert(s.enemy_attack == 0 and s.enemies[0].actions[0].strength_gain == 5)
	s = Battle.end_turn(s)
	assert(s.player_hp == 70 and s.player_weak == 0 and s.enemy_strength == 5)
	assert(s.enemy_action_index == 1 and s.enemy_attack == 11 and s.enemy_actions[0].damage == 10)
	s = Battle.end_turn(s)
	assert(s.player_hp == 59 and s.enemy_attack == 15)

	var invention := card(Catalog.GENIUS_INVENTION, 3)
	var alloy := card(Catalog.SPECIAL_CARDS.filter(func(c): return c.effect == "exchange")[0], 4)
	s = fight([invention, alloy])
	assert(not Battle.can_pay_card_cost(s, invention))
	s = Battle.move_hand_card_to_file(s, 3, 0)
	s = Battle.move_hand_card_to_file(s, 4, 0)
	assert(s.piles[0][0].cost == 3 and s.piles[0][1].cost == 9)
	s.hand.append(s.piles[0].pop_front())
	s.piles[1] = [card(Catalog.BASIC_CARDS[0], 9), card(Catalog.BASIC_CARDS[0], 10)]
	s = Battle.play_card(s, 3)
	assert(s.energy == 3 and s.pending_draws == 3 and s.discard[0].id == 3)

	var item := card(Catalog.SMUGGLE, 5)
	var key := Catalog.create_gate_key(6)
	var inventory := [key, journal]
	s = fight([item], inventory)
	s = Battle.play_card(s, 5)
	assert(s.pending_smuggle == 1 and s.exhausted[0].id == 5)
	assert(Battle.end_turn(s).turn == 1 and Battle.choose_smuggled_card(s, 999) == s)
	s = Battle.choose_smuggled_card(s, 6)
	assert(s.hand.size() == 1 and s.hand[0].id == 6 and s.smuggle_pool.size() == 1)
	s.enemies[0].hp = 30
	s = Battle.play_card(s, 6)
	assert(s.status == "won")
	run = {"deck": [item], "inventory_cards": inventory}
	Save.consume_permanent_cards(run, s.permanent_consumed, {})
	assert(run.inventory_cards == [journal])
	assert(Battle.play_card(fight([item]), 5).hand.size() == 1)
	s = Battle.choose_smuggled_card(Battle.play_card(fight([item], [journal]), 5), 1)
	s.enemies[0].hp = 18
	s = Battle.play_card(s, 1)
	assert(journal.value == 18 and s.status == "won")
	Events.commit_victory(run, s)
	assert(run.inventory_cards[0].kill_log.size() == 3 and run.inventory_cards[0].value == 23)
	var egg := Catalog.create_egg(12)
	egg.value = Catalog.EGG_HATCH_TURNS - 1
	run.inventory_cards = [egg]
	s = fight([item, card(Catalog.BASIC_CARDS[0], 13)], run.inventory_cards)
	s = Battle.choose_smuggled_card(Battle.play_card(s, 5), 12)
	s = Battle.move_hand_card_to_file(s, 12, 0)
	s = Battle.move_hand_card_to_file(s, 13, 0)
	s = Battle.end_turn(s)
	Save.apply_egg_updates(run, s)
	assert(run.inventory_cards[0] == Catalog.hatch_egg(12, s.battle_seed))

	var scope := card(Catalog.KALEIDOSCOPE, 7)
	assert(scope.facets.size() == 5)
	Events.set_facets(scope, ["strength", "vulnerable", "hit", "sweep", "block"])
	var attack := Battle.play_card(fight([scope]), 7)
	assert(attack.enemy_hp == 85 and attack.player_block == 5 and attack.energy == 2)
	Events.set_facets(scope, ["agility", "block", "star", "die", "invincible"])
	s = Battle.play_card(fight([scope]), 7)
	assert(s.player_block == 6 and s.stars == 1 and s.dice.size() == 1 and s.player_invulnerability_turns == 1)
	Events.set_facets(scope, ["draw", "energy", "energy", "weak", "weak"])
	s = fight([scope])
	s.piles[0].append(key)
	s = Battle.play_card(s, 7)
	assert(s.energy == 4 and s.pending_draws == 1 and s.enemy_weak == 2)
	s = Battle.move_hand_card_to_file(fight([scope]), 7, 0)
	assert(not s.has("facet_updates") and s.piles[0][0].facets == scope.facets)
	var moved := Battle.move_top_between_files(s, 0, 1)
	var result: Dictionary = moved.piles[1][0]
	assert(result.facets.size() == 5 and result.facets != scope.facets)
	assert(result.facets == Battle.move_top_between_files(s, 0, 1).piles[1][0].facets)
	assert(Storage.group_cards([result, scope]).size() == 2)
	run = {"deck": [scope, journal]}
	Events.commit_victory(run, moved)
	var saved: Dictionary = bytes_to_var(var_to_bytes(run))
	Save._update_saved_cards(saved)
	assert(saved.deck[0].facets == result.facets and saved.deck[0].description == result.description)
	assert(saved.deck[1].kill_log == journal.kill_log and saved.deck[1].value == 23)
	print("PASS: five event cards, repeat kills, action restoration, alloy, borrowing, rolls and saved effects")
	quit()
