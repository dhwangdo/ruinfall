extends SceneTree

const Catalog = preload("res://scripts/blessing_catalog.gd")
const Run = preload("res://scripts/blessing_run.gd")
const View = preload("res://scripts/blessing_view.gd")
const Map = preload("res://scripts/map_rules.gd")
const Battle = preload("res://scripts/battle_rules.gd")
const Cards = preload("res://scripts/card_catalog.gd")
const Save = preload("res://scripts/run_save.gd")
const Storage = preload("res://scripts/deck_storage_service.gd")
const Dice = preload("res://scripts/battle_dice_rules.gd")
const CENTER := Vector2i(110, 95)


class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		_install_theme()

	func _show_deck() -> void:
		pass

	func _start_background_map_generation(_map_seed: int, _start_region: int) -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _state() -> Dictionary:
	var world := Map.create_empty_map(71)
	Map._add_gateway_chamber(world, 1, CENTER)
	var cards := Cards.create_region_one_starter_deck_a(1, RandomNumberGenerator.new())
	return {"map": world, "map_seed": 71, "position": world.safe_area_entries[1],
		"player_hp": 70, "max_hp": 70, "player_name": "probe", "gold": 0, "deck": cards,
		"owned_decks": [{"id": "starter", "name": "Test", "cards": cards, "capacity": 20, "editions": []}],
		"active_deck_id": "starter", "next_card_id": 30, "inventory_cards": [],
		"floor_cards": [], "floor_deck_drops": [], "defeated_enemies": []}


func _battle(ids: Array, damage := 0, deck: Array = []) -> Dictionary:
	var enemy := {"name": "target", "id": "dummy", "hp": 500, "max_hp": 500,
		"actions": [{"damage": damage, "hits": 1}]}
	if deck.is_empty():
		for i in 15:
			deck.append(Cards._make_card(Cards.BASIC_CARDS[1], i + 1))
	return Battle.start_battle(deck, 70, enemy, 70, [], 20, null, 17, false, null, [], {"blessings": ids})


func _distribution() -> bool:
	assert(Catalog.DATA.size() == 73)
	assert(Catalog.SPECIALIZED.size() > 0)
	var found := {}
	for seed_value in 120:
		var run := {"map_seed": seed_value, "blessing_seen": []}
		for region in range(1, 7):
			var ids := Catalog.offers(run, region)
			assert(ids.size() == 3 and ids == Catalog.offers(run, region))
			assert(ids.filter(func(id): return id in Catalog.COST).size() <= 1)
			assert(ids.filter(func(id): return id in Catalog.SPECIALIZED).size() <= 1)
			for id in ids:
				assert(id in Catalog.TIERS[(region - 1) >> 1] and not run.blessing_seen.has(id))
				assert(Catalog.DATA.has(id) and View.SIGILS.has(id))
				assert(id != "promise" or region % 2 == 1)
				found[id] = true
				run.blessing_seen.append(id)
	assert(found.size() == 73)
	assert(Catalog.offers({"blessings": ["fate"]}, 4).size() == 1)
	assert(Catalog.offers({}, 7).is_empty())
	for id in found:
		var run := _state()
		Run.grant(run, id, run.position)
		Run.grant(run, id, run.position)
		assert(run.blessings == [id])
		var b := _battle([id])
		assert(b.status == "playing", id)
	print("PASS 73 blessings and seeded draws")
	return true


func _combat() -> bool:
	var b := _battle(["frenzy", "alignment", "overload", "falling", "space", "void", "iron"])
	assert(b.energy == 8 and b.stars == 2 and b.temporary_solitaire_actions == 0)
	assert(b.player_block == 4 and b.pending_draws == 1 and b.hand.size() == 5)
	b = Battle.draw_from_file(b, 0)
	b = Battle.end_turn(b)
	assert(b.player_hp == 30 and b.energy == 8)
	b = _battle(["slow", "deadline"], 12)
	assert(b.energy == 20 and b.enemy_attack == 24)
	b.energy = 13
	b = Battle.end_turn(b)
	assert(b.player_hp == 70 and b.energy == 13 and b.turn == 2)
	b = Battle.end_turn(b)
	assert(b.player_hp == 46)
	b = _battle(["armor", "absolute"], 40)
	for turn in 3:
		b = Battle.end_turn(b)
		assert(b.player_hp == 70)
	b = Battle.end_turn(b)
	assert(b.player_hp == 63)
	b = _battle(["night", "dual", "white"])
	b = Battle.play_card(b, b.hand[0].id)
	assert(b.enemies[0].sleep == 4 and b.player_block == 12)
	b = Battle.end_turn(b)
	assert(b.enemies[0].sleep == 3 and b.hand.size() == 5)
	b = _battle(["ammo", "laplace", "extreme"])
	assert(b.dice[0] == 20 and b.enemies[0].hp == 500 - int(b.dice.reduce(func(a, x): return a+x, 0)))
	for i in 300:
		assert(Dice.roll_die_value(b) not in [8,9,10,11,12])
	b = _battle(["ammo", "lucky"])
	assert(b.enemies[0].hp == 500 - b.dice[1] - b.dice[2])
	b = _battle(["night"])
	b.enemies[0].actions = [{"soil_count": 1}]
	b.enemies[0].seals_pile = true
	Battle._prepare_enemy_pile_seals(b)
	var count: int = b.piles[0].size()
	Battle._add_enemy_intent_tokens_to_files(b)
	assert(b.piles[0].size() == count and Battle.sealed_file_indexes(b).is_empty())
	b.pending_extra_turns = 1
	b = Battle.end_turn(b)
	assert(b.enemies[0].sleep == 4)
	b = _battle(["knowledge", "prepared", "eye", "compact"])
	assert(b.pending_draws == 4)
	var blueprint: Dictionary = Cards.RARE_CARDS.filter(func(c): return c.get("rule", false))[0]
	var rules := []
	for i in 6:
		rules.append(Cards._make_card(blueprint, i + 1))
	b = _battle(["pioneer", "tome", "auto_rule", "auto_rare"], 0, rules)
	assert(b.active_rule_cards.size() == 4 and b.hand.size() == 4 and b.hand[0].battle_cost_discount == 1)
	b = _battle(["jackpot"])
	b.piles[0] = []
	for i in 6:
		b.piles[0].append(Cards._make_card(Cards.BASIC_CARDS[1], 200 + i))
	b = Battle.move_hand_card_to_file(b, b.hand[0].id, 0)
	assert(b.piles[0].is_empty() and b.energy == 3 and b.player_block == 42 and b.cards_played_this_turn == 7)
	b = _battle(["jackpot", "exchange"])
	b.opening_draw_pending = true
	b.piles[0] = []
	for i in 6:
		b.piles[0].append(Cards._make_card(Cards.BASIC_CARDS[1], 300 + i))
	b = Battle.move_hand_card_to_file(b, b.hand[0].id, 0)
	assert(b.jackpot_queue.size() == 7 and b.pending_draws == 0)
	b = Battle.draw_opening_hand(b)
	assert(b.pending_draws == 1 and not Battle.has_pending_hand_draw(b))
	b = Battle.draw_from_file(b, 1)
	assert(not b.has("jackpot_queue") and b.cards_played_this_turn == 7)
	b = _battle(["meteor", "release", "curse"])
	assert(b.enemies[0].hp == 450 and b.enemies[0].strength == -3 and b.enemies[0].weak == 7)
	b = _battle(["spirit", "awaken", "rush", "haste", "reserve", "holy", "nebula", "cradle"])
	assert(b.energy == 5 and b.magic_resistance == 1 and b.strength == 1 and b.stars == 9)
	b = Battle.end_turn(Battle.end_turn(b))
	assert(b.strength == 4 and b.agility == 4 and b.energy == 13)
	print("PASS turn hooks, sleep, dice, draw, rules and jackpot")
	return true


func _map() -> bool:
	var state := _state()
	Run.enter_gateway(state)
	var tiles: Array = state.map.blessing_altars.keys()
	assert(tiles.size() == 3)
	state.position = tiles[1] + Vector2i.LEFT
	state.promise_region = 1
	for i in 3:
		state.map.blessing_altars[tiles[i]] = ["growth", "defy", "smuggle"][i]
	assert(Run.take(state, tiles[1]) and not Run.take(state, tiles[1]))
	assert(state.max_hp == 35 and state.floor_cards.size() == 1)
	assert(state.owned_decks[0].blessing_slots == 1)
	state.position = Map.START + Vector2i.DOWN * Map.REGION_STRIDE * 2
	state.map.walkable[state.position] = true
	var pit: Vector2i = state.position + Vector2i.RIGHT
	state.map.chasms[pit] = true
	Run.grant(state, "wax", state.position)
	Run.enter_region(state)
	Run.enter_region(state)
	assert(Map.is_walkable(state.map, pit) and state.max_hp == 42)
	Save.normalize_loaded_run(state, func(): return "Test")
	assert(state.max_hp == 42 and state.player_hp == 35)
	var gifts := _state()
	for id in ["vigor", "keys", "legacy", "future", "mature", "crown", "smuggle", "ascend"]:
		Run.grant(gifts, id, gifts.position)
	assert(gifts.max_hp == 90 and gifts.player_hp == 70)
	assert(gifts.floor_cards.size() == 7 and gifts.inventory_cards.is_empty())
	assert(gifts.floor_deck_drops.size() == 1 and gifts.floor_deck_drops[0].deck.blessing_slots == 3)
	for region in range(2, 5):
		gifts.position = Map.START + Vector2i.DOWN * Map.REGION_STRIDE * region
		Run.enter_region(gifts)
		Run.enter_region(gifts)
	assert(gifts.crown_level == 3 and gifts.floor_cards.size() == 8)
	assert(gifts.floor_cards.back().card.rarity == "legendary" and not gifts.has("mature_region"))
	print("PASS promised rewards, region change, flight and HP normalization")
	return true


func _storage(game: Game) -> bool:
	var state := _state()
	game.run_state = state
	state.position = Map.REGION_ONE_START
	state.blessings = ["ink", "excerpt", "compact", "bag"]
	var cards := []
	for i in 4:
		cards.append(Cards._make_card(Cards.BASIC_CARDS[0], 50 + i))
	state.owned_decks.append({"id": "other", "cards": cards, "capacity": 20, "editions": []})
	assert(Storage.inventory_limit(game) == game.INVENTORY_CAPACITY - 6)
	Storage.move_deck_card_to_inventory(game, 50, "other")
	assert(state.player_hp == 70 and state.inventory_cards.size() == 1)
	Storage.move_deck_card_to_inventory(game, 51, "other")
	assert(state.player_hp == 67 and state.inventory_cards.size() == 2)
	state.player_hp = 3
	Storage.move_deck_card_to_inventory(game, 52, "other")
	assert(state.player_hp == 3 and state.inventory_cards.size() == 2)
	Run.grant(state, "freedom", state.position)
	Storage.move_deck_card_to_inventory(game, 52, "other")
	assert(state.player_hp == 3 and state.inventory_cards.size() == 3)
	Storage.finish_session(game)
	print("PASS excerpt, ink, compact and freedom")
	return true


func _generated_region(game: Game) -> bool:
	var state := _state()
	var world: Dictionary = state.map
	Map.generate_region(world, 2, 71)
	state.position = Map.REGION_ONE_START + Vector2i.DOWN * Map.REGION_STRIDE
	state.blessings = ["wax", "pilgrim", "growth"]
	Run.enter_region(state)
	assert(not world.flyable.is_empty() and world.wax_flight)
	var start: Vector2i = world.safe_area_entries[2]
	assert(not Map.is_walkable(world, start + Vector2i.UP))
	var crossed := false
	game.run_state = state
	for tile: Vector2i in world.flyable:
		var origin := tile + Vector2i.LEFT
		if world.walkable.has(origin):
			state.position = origin
			game._try_move(tile)
			assert(state.position == tile and state.player_hp == 69)
			crossed = true
			break
	assert(crossed)
	state.position = start
	Run.enter_gateway(state)
	var middle: Vector2i = world.safe_portals[2] + Vector2i.LEFT * 2
	assert(Map.room_type_at(world, middle + Vector2i.UP * 2) == "bossWell")
	assert(world.blessing_altars.size() == 3)
	for dx in range(-1, 2):
		assert(Map.is_walkable(world, middle + Vector2i(dx, 2)))
	print("PASS generated chasms, paid movement and boss island bypass")
	return true


func _run() -> void:
	create_timer(30).timeout.connect(func(): quit(2))
	assert(_distribution())
	assert(_combat())
	assert(_map())
	var game := Game.new()
	game.run_save_path = "user://blessing-test-%d.save" % OS.get_process_id()
	root.add_child(game)
	game.size = Vector2(1280, 720)
	assert(_storage(game))
	assert(_generated_region(game))
	game.run_state = _state()
	game._enter_portal("portal")
	var world: Dictionary = game.run_state.map
	var positions: Array = world.blessing_altars.keys()
	var offered: Dictionary = world.blessing_altars.duplicate()
	var target: Vector2i = positions[1]
	game.run_state.position = target + Vector2i.LEFT
	game._finish_map_tile_interaction()
	await process_frame
	await process_frame
	var panel: Control = game.active_map_surface.get_node("BlessingChoices")
	assert(panel.get_child_count() == 3)
	var surface: Rect2 = game.active_map_surface.get_global_rect()
	print("Choice rect ", panel.get_global_rect(), " on ", surface)
	assert(surface.encloses(panel.get_global_rect()) and panel.get_global_rect().end.x < surface.get_center().x)
	game._bump_terrain(target, KEY_RIGHT)
	game._tick_portal_hold(game._portal_hold_started_ms + 999)
	assert(world.blessing_altars.size() == 3)
	game._cancel_portal_hold()
	game._load_saved_run(false)
	assert(game.run_state.map.blessing_altars == offered)
	game._on_portal_pointer_changed(true, target)
	game._tick_portal_hold(game._portal_hold_started_ms + 1000)
	assert(game.run_state.blessings == [offered[target]])
	game._load_saved_run(false)
	assert(not game.run_state.map.has("blessing_altars"))
	assert(game.run_state.blessings == [offered[target]])
	Save.clear_run_save(game.run_save_path)
	game.queue_free()
	await process_frame
	print("PASS altar display, hold cancellation, acquisition and reload")
	quit()
