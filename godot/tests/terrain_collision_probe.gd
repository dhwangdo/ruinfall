extends SceneTree

const Rules = preload("res://scripts/map_rules.gd")
const Save = preload("res://scripts/run_save.gd")
const MapView = preload("res://scripts/map_view.gd")
const ORIGIN := Vector2i(40, 80)
const TILE := ORIGIN + Vector2i.UP


class Game extends "res://scripts/main.gd":
	var saved_hp := -1
	var cleared := false
	var defeat_reason := ""

	func _ready() -> void:
		set_process(false)

	func _save_run() -> bool:
		saved_hp = run_state.player_hp
		return true

	func _clear_run_save() -> void:
		cleared = true

	func _show_defeat(reason: String) -> void:
		defeat_reason = reason
		screen_name = "defeat"

	func _show_map() -> void:
		pass

	func _refresh_map_after_turn() -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _game(kind: String) -> Game:
	var game := Game.new()
	root.add_child(game)
	var map := Rules.create_empty_map(42)
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			map.walkable[ORIGIN + Vector2i(dx, dy)] = true
	map.room_types[TILE] = kind
	map.region_exit_progress[1] = 3
	game.screen_name = "map"
	game.run_state = {"map": map, "position": ORIGIN, "map_turn": 19, "player_hp": 6, "max_hp": 70,
		"deck": [], "defeated_enemies": [], "floor_cards": [], "floor_deck_drops": []}
	var view := MapView.new()
	game.add_child(view)
	view.size = Vector2(640, 480)
	view.configure(map, ORIGIN, [], Vector2(ORIGIN) + Vector2(0.5, 0.5), 72.0)
	view.portal_pointer_changed.connect(game._on_portal_pointer_changed)
	game.active_map_view = view
	return game


func _check_leap() -> void:
	var game := _game("leapOfFaith")
	var state := game.run_state
	var key := InputEventKey.new()
	key.keycode = KEY_UP
	key.pressed = true
	key.echo = true
	game._unhandled_key_input(key)
	assert(game._portal_hold_started_ms < 0 and state.position == ORIGIN)
	game.auto_travel_step_in_progress = true
	game._try_move(TILE)
	game.auto_travel_step_in_progress = false
	assert(state.map.room_types[TILE] == "leapOfFaith" and game._portal_hold_started_ms < 0)
	var map_origin := game.active_map_view.position
	key.echo = false
	game._unhandled_key_input(key)
	var start := game._portal_hold_started_ms
	assert(start >= 0 and game.active_map_view._portal_target == TILE)
	assert(not game.active_map_view._charging_portal)
	await create_timer(0.16).timeout
	if not game.active_map_view._portal_reduced_motion:
		assert(game.active_map_view._arrival_offset.y < 0.0)
		game._tick_portal_hold(start + 650)
		assert(game.active_map_view.position == map_origin + Vector2.RIGHT)
	game._tick_portal_hold(start + 999)
	assert(game.active_map_view.position == map_origin)
	key.pressed = false
	game._input(key)
	game._tick_portal_hold(start + 1000)
	await create_timer(0.16).timeout
	assert(game.active_map_view._arrival_offset == Vector2.ZERO)
	assert(state.position == ORIGIN and state.map.room_types[TILE] == "leapOfFaith")
	key.pressed = true
	game._unhandled_key_input(key)
	game._tick_portal_hold(game._portal_hold_started_ms + 1000)
	var landing: Vector2i = state.position
	assert(landing != ORIGIN and landing != TILE and Rules.is_walkable(state.map, TILE))
	assert(state.leap_of_faith_uses_by_region[1] == 1 and state.map_turn == 19)
	key.echo = true
	game._unhandled_key_input(key)
	assert(state.position == landing and state.map_turn == 19)
	game.free()


func _check_lightning(hp: int, offset: Vector2i) -> void:
	var game := _game("demolitionSite")
	var state := game.run_state
	state.player_hp = hp
	var deck_pos := ORIGIN + offset
	var card := {"id": 1, "name": "검증", "rarity": "basic", "cost": 1}
	state.floor_deck_drops.append({"x": deck_pos.x, "y": deck_pos.y, "deck": {"id": "test", "cards": [card]}})
	game._on_map_tile_pressed(TILE)
	assert(state.position == ORIGIN and state.map_turn == 19)
	assert(state.floor_deck_drops.is_empty() and state.floor_cards.size() == 1)
	assert(game.active_map_view._destruction_strikes.has(deck_pos) and Rules.is_walkable(state.map, TILE))
	var expected := maxi(0, hp - 5) if offset == Vector2i.ZERO else hp
	assert(state.player_hp == expected)
	if expected == 0:
		assert(game.cleared and game.saved_hp < 0)
		await create_timer(MapView.DESTRUCTION_STRIKE_DURATION + 0.1).timeout
		assert(game.screen_name == "defeat" and game.defeat_reason.contains("번개"))
	else:
		assert(game.screen_name == "map" and game.saved_hp == expected and not game.cleared)
	game.free()


func _check_transmuter(hp: int, player: Vector2i) -> void:
	var game := _game("cardTransmuter")
	var state := game.run_state
	state.position = player
	state.player_hp = hp
	var card := {"id": 1, "name": "잽", "rarity": "basic", "type": "attack", "cost": 1, "value": 6}
	# Re-drop a valid card until the 50% break roll triggers.
	for trial in 64:
		state.floor_cards = [{"x": ORIGIN.x, "y": ORIGIN.y, "card": card}]
		game._on_map_tile_pressed(TILE)
		assert(state.floor_cards.size() == 1 and state.floor_cards[0].service_latched)
		if Rules.is_walkable(state.map, TILE):
			break
		assert(state.player_hp == hp and game.active_map_view._destruction_strikes.is_empty())
	var strikes: Dictionary = game.active_map_view._destruction_strikes
	assert(strikes.has(ORIGIN) and strikes[ORIGIN].terrain_pos == TILE and not strikes.has(TILE))
	assert(state.player_hp == (maxi(0, hp - 5) if player == ORIGIN else hp))
	if state.player_hp == 0:
		await create_timer(MapView.DESTRUCTION_STRIKE_DURATION + 0.1).timeout
		assert(game.cleared and game.screen_name == "defeat" and game.defeat_reason.contains("번개"))
	else:
		assert(not game.cleared and game.saved_hp == state.player_hp)
	game.free()


func _check_access() -> void:
	var map := Rules.create_empty_map(42)
	map.erase("legacy_floor_terrain")
	map.room_types[TILE] = "demolitionSite"
	for p in [TILE, ORIGIN, TILE + Vector2i.RIGHT]:
		map.walkable[p] = true
	assert(not Rules.can_block_floor(map.walkable, TILE))
	Save._keep_legacy_access({"map": map}, "map", "")
	assert(Rules.is_walkable(map, TILE))
	map.walkable[ORIGIN + Vector2i.RIGHT] = true
	assert(Rules.can_block_floor(map.walkable, TILE))


func _run() -> void:
	_check_access()
	await _check_leap()
	await _check_lightning(5, Vector2i.LEFT)
	await _check_lightning(6, Vector2i.ZERO)
	await _check_lightning(5, Vector2i.ZERO)
	await _check_lightning(1, Vector2i.ZERO)
	await _check_transmuter(5, ORIGIN + Vector2i.LEFT)
	await _check_transmuter(6, ORIGIN)
	await _check_transmuter(5, ORIGIN)
	print("PASS: collision, leap cancellation, repeat protection, old corridors and lethal lightning")
	quit()
