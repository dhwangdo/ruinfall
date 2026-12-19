extends "res://tests/battle_reload_probe.gd"

const Catalog = preload("res://scripts/enemy_catalog.gd")
const Rules = preload("res://scripts/battle_rules.gd")
const Travel = preload("res://scripts/map_travel.gd")
const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")


func _strike(state: Dictionary, index: int, damage: int) -> Dictionary:
	var card: Dictionary = PlainCards.CARDS[0].duplicate()
	card.merge({"value": damage, "id": 2001 + state.get("cards_played", 0), "revealed": true,
		"token": true, "exhaust": true}, true)
	state.hand.append(card)
	return Rules.play_card(Rules.select_enemy_target(state, index), card.id)


func _check_boss_resistance() -> void:
	for resistance in 3:
		var one := maxi(0, 1 - resistance)
		var two := 2 - resistance
		var executioner := Rules.start_battle([], 500, Catalog.create_encounter(172, null, 2), 500)
		executioner = Rules.end_turn(executioner)
		executioner.magic_resistance = resistance
		executioner = Rules.end_turn(executioner)
		assert(executioner.player_hp == 485)
		assert(executioner.player_vulnerable == one and executioner.player_paralysis == two)
		var dragon := Rules.start_battle([], 500, Catalog.create_encounter(173, null, 2), 500)
		dragon.magic_resistance = resistance
		dragon = Rules.end_turn(dragon)
		assert(dragon.player_hp == 500 and dragon.enemy_strength == 3)
		assert(dragon.player_corrosion == two and dragon.player_weak == one)
		var tyrant := Rules.start_battle([], 500, Catalog.create_encounter(174, null, 2), 500)
		tyrant.magic_resistance = resistance
		tyrant = Rules.end_turn(tyrant)
		assert(tyrant.player_hp == 500 and tyrant.player_weak == two and tyrant.player_vulnerable == one)
		tyrant = Rules.end_turn(tyrant)
		tyrant.magic_resistance = resistance
		tyrant = Rules.end_turn(tyrant)
		assert(tyrant.player_corrosion == one and tyrant.player_confusion == one)
	print("PASS: region two boss debuffs at magic resistance 0, 1 and 2")


func _check_patterns() -> void:
	var fight := Rules.start_battle([], 500, Catalog.create_encounter(172, null, 2), 500)
	assert(fight.enemy_hp == 350 and fight.enemy_attack == 15)
	for turn in 6:
		assert(fight.enemy_action_index == turn % 3)
		assert(fight.enemy_actions[2].hits == 2 + floori(turn / 3.0))
		fight = Rules.end_turn(fight)
	assert(fight.enemy_actions[2].hits == 4)
	fight = Rules.start_battle([], 500, Catalog.create_encounter(173, null, 2), 500)
	assert(fight.enemy_hp == 360 and fight.enemy_action_index == 2)
	var burst := _strike(fight.duplicate(true), 0, 240)
	assert(burst.enemy_hp == 120 and burst.enemy_strength == 8 and burst.enemies[0].chain_skips == 2)
	burst = Rules.end_turn(burst)
	assert(burst.enemy_stunned and burst.player_hp == 500 and burst.enemy_strength == 8)
	burst = Rules.end_turn(burst)
	assert(not burst.enemy_stunned and burst.player_hp == 500 and burst.enemy_strength == 8)
	fight = Rules.end_turn(fight)
	assert(fight.player_corrosion == 2 and fight.player_weak == 1 and fight.enemy_strength == 3)
	fight = _strike(fight, 0, 180) # Weak reduces this hit to 120.
	assert(fight.enemy_hp == 240 and fight.enemy_strength == 7 and fight.enemy_stunned)
	var skipped: int = fight.enemy_action_index
	fight = Rules.end_turn(fight)
	assert(fight.enemy_action_index != skipped and not fight.enemy_stunned and fight.player_hp == 500)
	fight = _strike(fight, 0, 120)
	assert(fight.enemy_strength == 11 and fight.enemy_stunned)
	fight = Rules.start_battle([], 500, Catalog.create_encounter(174, null, 2), 500)
	assert(fight.enemies.size() == 3 and fight.enemies[1].hp == 300)
	assert(fight.target_enemy_index == 1 and fight.enemy_name == "폭군")
	assert(fight.enemies[0].hp == 85 and fight.enemies[2].hp == 85)
	var win := _strike(fight.duplicate(true), 1, 300)
	assert(win.status == "won" and win.enemies[0].hp == 85 and win.enemies[2].hp == 85)
	assert(_strike(fight.duplicate(true), 0, 85).status == "playing")
	fight = Rules.end_turn(fight)
	assert(fight.player_weak == 2 and fight.player_vulnerable == 1 and fight.player_hp == 500)
	assert(fight.enemies[1].strength == 4 and fight.enemies[1].physical_block == 15)
	assert(fight.enemies[0].action_index == 1 and fight.enemies[2].action_index == 1)
	fight = Rules.end_turn(fight)
	assert(fight.enemies[0].action_index == 2 and fight.enemies[2].action_index == 0)
	print("PASS: execution growth, both chains and optional statues")


func _run() -> void:
	_check_boss_resistance()
	_check_patterns()
	root.size = Vector2i(1280, 820)
	await _check_gateway(2)
	await _check_gateway(3)
	quit()


func _check_gateway(region: int) -> void:
	var game := _new_game()
	game.game_audio.setup(game)
	var map := MapRules.create_empty_map(MAP_SEED)
	MapRules.generate_region(map, region, MAP_SEED)
	var entry: Vector2i = map.safe_area_entries[region]
	var boss := entry + Vector2i(6, 0)
	var left := boss + Vector2i.LEFT
	var right := boss + Vector2i.RIGHT
	var well := entry + Vector2i(2, -2)
	var second := entry + Vector2i(10, -2)
	assert(map.room_types[boss] == "gatewayBoss" and not map.enemy_positions.has(boss))
	assert(map.room_types[well] == "heal" and map.room_types[second] == "bossWell")
	assert(map.safe_portals[region] == entry + Vector2i(12, 0))
	assert(MapRules.gateway_boss_encounter(map, boss) in Catalog.GATEWAY_BOSSES[region])
	var portal: Vector2i = map.portal_positions[0]
	MapRules.reveal_visible(map, portal + Vector2i.UP)
	assert(not map.seen.has(boss))
	var cards := game.CardCatalog.create_region_one_starter_deck_a(1, RandomNumberGenerator.new())
	game.run_state = {
		"position": portal + Vector2i.UP, "map": map, "map_seed": MAP_SEED, "region_number": region,
		"gate_vision_penalty": 2,
		"player_hp": 20, "max_hp": RunSave.PLAYER_MAX_HP, "gold": 7, "player_name": "Probe", "defeated_enemies": [],
		"deck": cards, "active_deck_id": "starter",
		"owned_decks": [{"id": "starter", "name": "Probe", "capacity": 20, "cards": cards}],
	}
	game._show_map()
	assert(game._map_enemy_hover_rows(boss).is_empty())
	game._use_current_map_tile(KEY_E)
	game._tick_portal_hold(game._portal_hold_started_ms + 1000)
	assert(game.run_state.position == entry and map.visible_now.has(boss))
	var preview := game._map_enemy_hover_rows(boss)
	assert(not preview.is_empty() and not map.visible_now.has(right))
	game.run_state.position = well + Vector2i.DOWN
	game._try_move(well)
	var healed_max := RunSave.PLAYER_MAX_HP + 4
	assert(game.run_state.max_hp == healed_max and game.run_state.player_hp == healed_max)
	game.run_state.position = left
	MapRules.reveal_visible(map, left)
	assert(map.seen.has(right) and Travel.find_enemy_avoiding_route(map, left, right, []).is_empty())
	assert(Travel.find_enemy_avoiding_route(map, left, boss, []).size() == 2)
	game._try_move(boss)
	assert(game.screen_name == "encounter")
	game._finish_map_encounter(boss, game.map_encounter_generation)
	assert(game.screen_name == "battle")
	assert(game.game_audio._track == "battle_magistar")
	assert(game.battle_state.enemies.size() == preview.size())
	for i in preview.size():
		var member: Dictionary = game.battle_state.enemies[i]
		assert(preview[i].texture != null)
		assert(preview[i].texture == game.EnemyTileArt.texture_for(member) and preview[i].hp == member.hp)
	var first: int = game.battle_state.battle_seed
	var identity: String = game.battle_state.enemies[0].name
	_press(KEY_F5)
	await process_frame
	assert(game.run_state.position == left and game._is_live_map_enemy(boss))
	game._try_move(boss)
	game._finish_map_encounter(boss, game.map_encounter_generation)
	assert(game.game_audio._track == "battle_magistar")
	assert(game.battle_state.battle_seed == first and game.battle_state.enemies[0].name == identity)
	game.battle_state.player_hp = 12
	game._finish_battle_win()
	assert(not game._is_live_map_enemy(boss))
	game._load_saved_run()
	assert(game._map_enemy_hover_rows(boss).is_empty())
	assert(game.run_state.position == boss and not game._is_live_map_enemy(boss))
	assert(Travel.find_enemy_avoiding_route(game.run_state.map, left, right, []).size() == 3)
	game.run_state.position = second + Vector2i.DOWN
	game._try_move(second)
	assert(game.run_state.max_hp == healed_max and game.run_state.player_hp == healed_max)
	assert(game.run_state.map.room_types[second] == "empty" and game.run_state.well_bonus_hp == 4)
	RunSave.clear_run_save(save_path)
	game.queue_free()
	await process_frame
	print("PASS: region %d gateway arrival preview, route, F5, victory checkpoint and both wells" % region)

