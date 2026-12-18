extends SceneTree

const Map = preload("res://scripts/map_rules.gd")
const Save = preload("res://scripts/run_save.gd")
const Battle = preload("res://scripts/battle_rules.gd")
const Storage = preload("res://scripts/deck_storage_service.gd")
const Art = preload("res://scripts/heart_statue_art.gd")
const Keywords = preload("res://scripts/card_keywords.gd")

class StatueAudio extends "res://scripts/game_audio.gd":
	var chips: Array[int] = []

	func play_statue_chip(hits: int) -> void:
		chips.append(hits)
		super.play_statue_chip(hits)


class Game extends "res://scripts/main.gd":
	func _load_settings() -> void:
		pass

	func _start_background_map_generation(_seed: int, _region: int) -> void:
		pass

	func _show_deck() -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := Game.new()
	var audio := StatueAudio.new()
	game.game_audio = audio
	game.run_save_path = "user://heart-probe-%d.save" % OS.get_process_id()
	game.size = Vector2(1280, 820)
	root.add_child(game)
	game._start_run()
	await process_frame
	var state := game.run_state
	var tile: Vector2i = state.map.room_types.find_key("heartStatue")
	assert(state.map.room_types[tile] == "heartStatue" and not Map.is_walkable(state.map, tile))
	assert((tile - Map.REGION_ONE_START).length_squared() >= 9)
	var route_map: Dictionary = state.map.duplicate()
	route_map.seen = state.map.walkable
	var route := Game.MapTravel.find_enemy_avoiding_route(route_map, state.position, tile, [], true)
	assert(not route.is_empty() and route.front() == state.position)
	for step in route.slice(1):
		game._try_move(step)
	var approach: Vector2i = state.position
	var turns: int = state.map_turn
	var previous := Art.texture(0)
	for hits in [1, 5, 10, 15, 20, 25, 30]:
		var stage := Art.texture(hits)
		assert(stage.get_image().get_data() != previous.get_image().get_data())
		previous = stage
	var initial_drops: int = state.floor_cards.size()
	var key := InputEventKey.new()
	var direction := tile - approach
	key.keycode = KEY_5 + direction.x - direction.y * 3
	key.pressed = true
	game._unhandled_key_input(key)
	key.echo = true
	game._unhandled_key_input(key)
	assert(state.map.heart_statue_hits == 1)
	await create_timer(0.25).timeout
	assert(audio.chips == [1], "Expected one chip on key contact, got %s" % [audio.chips])
	assert(audio._sounds.has("wall_bump") and audio._sounds.has("statue_chip"))
	for i in range(31):
		game._on_map_tile_pressed(tile)
	await create_timer(0.25).timeout
	assert(state.map.heart_statue_hits == 32 and state.floor_cards.size() == initial_drops)
	assert(audio.chips.back() == 32)
	audio.chips.clear()
	assert(not game.game_audio._sounds.has("statue_break"))
	game._load_saved_run(false)
	state = game.run_state
	assert(state.map.heart_statue_hits == 32)
	game._on_map_tile_pressed(tile)
	assert(state.position == approach and state.map_turn == turns)
	assert(game.game_audio._sounds.statue_break.get_length() > 0.0)
	assert(game.active_map_view._statue_break.cell == tile)
	await create_timer(Art.BREAK_DURATION + 0.1).timeout
	assert(audio.chips.is_empty(), "The last impact must not layer another chip over the break")
	assert(game.active_map_view._statue_break.is_empty())
	assert(Map.is_walkable(state.map, tile) and state.floor_cards.size() == initial_drops + 1)
	var saved := Save.read_saved_run(game.run_save_path)
	assert(saved.ok and not Map.is_bump_tile(saved.state.map, tile))
	var drop: Dictionary = saved.state.floor_cards.back()
	assert(Vector2i(drop.x, drop.y) == tile and drop.card.name == "신의 심장")
	assert(drop.card.id == state.next_card_id - 1)
	var titles := Keywords.tooltip_sections(drop.card).map(func(section): return section.title)
	for keyword in ["소멸", "자유 편집", "선천성"]:
		assert(titles.count(keyword) == 1 and not Keywords.DESCRIPTIONS[keyword].is_empty())
		assert(Keywords.marked_spans(drop.card.description).any(func(span): return span.title == keyword))
	game._on_map_tile_pressed(tile)
	assert(state.position == tile)
	game._on_map_tile_pressed(tile)
	assert(state.floor_cards.size() == initial_drops and state.inventory_cards.back().id == drop.card.id)
	var battle_ok := _check_battle(state.deck, drop.card)
	var edit_ok := _check_edit(game, drop.card)
	Save.clear_run_save(game.run_save_path)
	game.queue_free()
	await create_timer(0.45).timeout
	if not battle_ok or not edit_ok:
		quit(1)
		return
	print("PASS: statue, checkpoint, free edit, innate hand, delayed play, defense, stars, draw and exhaust")
	quit()


func _check_battle(deck: Array, heart: Dictionary) -> bool:
	var normal := Battle.start_battle(deck, 70, {}, 70, [], 20, null, 42)
	var with_heart := deck.duplicate()
	with_heart.append(heart)
	var state := Battle.start_battle(with_heart, 70, {}, 70, [], 20, null, 42, true)
	assert(state.hand[0].id == heart.id)
	state = Battle.draw_opening_hand(state)
	assert(state.piles == normal.piles and state.hand.slice(1) == normal.hand)
	state = Battle.move_hand_card_to_file(state, heart.id, 0)
	assert(state.piles[0].back().id == heart.id and state.temporary_solitaire_actions == 1)
	state = Battle.end_turn(state)
	assert(state.hand.any(func(c): return c.id == heart.id))
	var before: int = state.hand.size()
	var energy: int = state.energy
	state = Battle.play_card(state, heart.id)
	assert(state.player_block == 20 and state.energy == energy and state.stars == 2)
	assert(state.pending_draws == 2 and state.exhausted.size() == 1 and state.exhausted[0].id == heart.id)
	for i in 2:
		state = Battle.draw_from_file(state, 0)
	assert(state.hand.size() == before + 1 and state.pending_draws == 0)
	return true


func _check_edit(game: Game, heart: Dictionary) -> bool:
	var state := game.run_state
	var deck: Dictionary = state.owned_decks[0]
	deck.capacity = state.deck.size()
	state.position = Map.REGION_ONE_START
	Storage.move_external_card_to_deck(game, heart.id, "inventory", deck.id)
	assert(state.deck.size() == deck.capacity + 1)
	Storage.finish_session(game)
	Storage.begin_session(game)
	assert(Storage.can_transfer_deck_card(game, heart, false, deck.id))
	assert(not Storage.can_transfer_deck_card(game, state.deck[0], false, deck.id))
	game._move_deck_card_to_inventory(heart.id, deck.id)
	assert(state.inventory_cards == [heart] and state.deck.size() == deck.capacity)
	Storage.move_external_card_to_deck(game, heart.id, "inventory", deck.id)
	Storage.move_deck_card_to_floor(game, heart.id, deck.id)
	assert(state.floor_cards.back().card.id == heart.id and game.deck_editor_pending_removals.is_empty())
	return true
