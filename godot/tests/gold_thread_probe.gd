extends SceneTree

const Map = preload("res://scripts/map_rules.gd")
const Rules = preload("res://scripts/gold_thread.gd")
const Travel = preload("res://scripts/map_travel.gd")
const Save = preload("res://scripts/run_save.gd")
const SPOOL := Vector2i(26, Map.REGION_STRIDE + 22)
const DOOR := SPOOL + Vector2i.DOWN

class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		_install_theme()
		set_process(false)

	func _save_run() -> bool:
		return true


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_regions()
	_test_loops()
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280, 820)
	var game := Game.new()
	game.size = Vector2(root.size)
	root.add_child(game)
	game.run_state = _state()
	game.map_camera_center = Vector2(DOOR) + Vector2(0.5, 0.5)
	game._show_map()
	await process_frame
	var state := game.run_state
	var room := Rules.room_at(state.map, SPOOL)
	var progress := Travel.create_auto_explore_progress()
	assert(not Travel.is_safe_known_tile(state.map, SPOOL, DOOR, [], progress))
	game._try_move(SPOOL + Vector2i.RIGHT)
	assert(state.position == DOOR)
	game._try_move(SPOOL)
	assert(state.position == SPOOL)
	assert(Travel.find_safe_path(state.map, SPOOL, [], progress).is_empty())
	assert(state.map.visible_now.has(SPOOL + Vector2i(-3, -6)))
	# Engravings cannot be collected by tapping, walking, or the pickup shortcut.
	for mark: Vector2i in room.items:
		game._on_map_tile_pressed(mark)
		assert(not game.map_travel_active and state.position == SPOOL)
		assert(game._floor_card_count_at(mark) == 0)
	game._quick_pick_up_floor_items()
	assert(state.inventory_cards.is_empty() and state.floor_cards.is_empty() and state.next_card_id == 1)
	game._try_move(SPOOL + Vector2i.UP)
	game._try_move(SPOOL + Vector2i(-1, -1))
	assert(state.position == SPOOL and room.path.size() == 1)
	# A straight tap covers the segment. Tapping across a knot cannot jump over it.
	_tap(game, -3, 0)
	_tap(game, -3, -3)
	_tap(game, 3, -3)
	assert(state.position == SPOOL + Vector2i(-3, -3))
	_tap(game, -3, -6)
	_tap(game, 3, -6)
	_tap(game, 3, 0)
	assert(not Rules.closed(room) and Rules.cost(room) == 5)
	_check_bar(game, 5)
	_tap(game, 0, 0)
	assert(Rules.closed(room) and Rules.cost(room) == 16)
	game._quick_pick_up_floor_items()
	assert(state.inventory_cards.is_empty() and state.floor_cards.is_empty() and state.next_card_id == 1)
	_check_bar(game, 16)
	var key := InputEventKey.new()
	key.keycode = KEY_BACKSPACE
	key.pressed = true
	game._unhandled_key_input(key)
	assert(not Rules.closed(room) and Rules.cost(room) == 7)
	_check_bar(game, 7)
	key.keycode = KEY_LEFT
	game._unhandled_key_input(key)
	key.echo = true
	game._unhandled_key_input(key)
	assert(Rules.closed(room) and state.position == SPOOL)
	var restored: Dictionary = bytes_to_var(var_to_bytes(state))
	Save.normalize_loaded_run(restored, func(): return "탐험가")
	game.run_state = restored
	game._show_map()
	for frame in 3:
		await process_frame
	_check_bar(game, 16)
	var view := game.active_map_view as PortMapView
	var point := view._cell_rect(SPOOL).get_center()
	assert(view._is_portal_press(point))
	var finger := InputEventScreenTouch.new()
	finger.position = point
	finger.pressed = true
	view._gui_input(finger)
	assert(game._portal_hold_started_ms >= 0)
	game._tick_portal_hold(game._portal_hold_started_ms + 999)
	finger.pressed = false
	view._gui_input(finger)
	assert(game._portal_hold_started_ms < 0 and restored.floor_cards.is_empty())
	_check_bar(game, 16)
	game._use_current_map_tile(KEY_E)
	assert(game._portal_hold_started_ms >= 0)
	game._tick_portal_hold(game._portal_hold_started_ms + 1000)
	assert(not Rules.pull(restored) and restored.player_hp == 26)
	assert(not game._map_hud.thread_loss.visible and game._map_hud.hp_text.text == "26 / 70")
	assert(restored.floor_cards.size() == 4 and restored.next_card_id == 5)
	for i in 4:
		var drop: Dictionary = restored.floor_cards[i]
		assert(Vector2i(drop.x, drop.y) == SPOOL and drop.card.id == i + 1)
		if i < 3:
			assert(drop.card.effect == "gate_key" and drop.card.permanent_origin_id == drop.card.id)
		else:
			assert(drop.card.rarity == "rare")
	var spent: Dictionary = bytes_to_var(var_to_bytes(restored))
	Save.normalize_loaded_run(spent, func(): return "탐험가")
	assert(spent.map.gold_thread_rooms.is_empty() and not Rules.pull(spent))
	assert(spent.floor_cards.size() == 4 and Map.is_walkable(spent.map, SPOOL + Vector2i.UP))
	game._quick_pick_up_floor_items()
	assert(restored.inventory_cards.size() == 4 and restored.floor_cards.is_empty())
	game.queue_free()
	await process_frame
	print("PASS: gold thread generation, entry, paths, rewinding, HP preview, cancelled hold, rewards and reload")
	quit()


func _state() -> Dictionary:
	var data := Map.create_empty_map(1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	Rules.add_room(data, DOOR, Vector2i.UP, Vector2i.RIGHT, rng)
	Map.ensure_enemy_states(data, [])
	Map.reveal_visible(data, DOOR, 1)
	var deck := {"id": "test", "name": "시작 덱", "capacity": 20, "cards": []}
	return {"map": data, "map_seed": 1, "position": DOOR, "deck": [], "owned_decks": [deck],
		"active_deck_id": deck.id, "defeated_enemies": [], "floor_cards": [], "floor_deck_drops": [],
		"inventory_cards": [], "next_card_id": 1, "player_hp": 42, "max_hp": 70, "gate_vision_penalty": 5}


func _tap(game: Game, x: int, y: int) -> void:
	game._on_map_tile_pressed(SPOOL + Vector2i(x, y))
	game._process_map_travel(0.0)


func _check_bar(game: Game, loss: int) -> void:
	var gold: ColorRect = game._map_hud.thread_loss
	assert(game.run_state.player_hp == 42 and game._map_hud.hp_text.text == "42 / 70")
	assert(gold.visible and is_equal_approx(gold.anchor_right, 42.0 / 70))
	assert(is_equal_approx(gold.anchor_left, float(42 - loss) / 70))


func _test_loops() -> void:
	for example in [
		[[42, 14, 16, 30, 32, 46, 45], 0, 2],
		[[42, 14, 18, 46, 45], 8, 2],
		[[42, 14, 16, 30, 32, 4, 6, 48, 45], 12, 4],
		[[42, 0, 6, 48, 45], 16, 4],
	]:
		var state := _state()
		state.position = SPOOL
		var room := Rules.room_at(state.map, SPOOL)
		for n: int in example[0]:
			var target := SPOOL + Vector2i(n % 7 - 3, n / 7 - 6)
			var route := Rules.straight_route(room, target)
			assert(route.size() >= 2)
			for tile in route.slice(1):
				assert(Rules.step_path(room, room.path, tile))
		assert(Rules.closed(room) and Rules.cost(room) == example[1])
		var abandoned: Dictionary = state.map.duplicate(true)
		assert(Rules.move(abandoned, SPOOL, DOOR) and Rules.room_at(abandoned, SPOOL).path == [SPOOL])
		if example[1] > 0:
			state.player_hp = example[1]
			assert(not Rules.pull(state) and state.floor_cards.is_empty() and state.player_hp == example[1])
		state.player_hp = 42
		assert(Rules.pull(state) and state.player_hp == 42 - example[1] and state.floor_cards.size() == example[2])
	var data: Dictionary = _state().map
	var active := Rules.room_at(data, SPOOL)
	for offset in [Vector2i.LEFT, Vector2i(-2, 0), Vector2i(-2, -1), Vector2i(-1, -1)]:
		assert(Rules.step_path(active, active.path, SPOOL + offset))
	assert(not Rules.step_path(active, active.path, SPOOL + Vector2i.LEFT))
	while active.path.size() > 1:
		assert(Rules.step_path(active, active.path, active.path[-2]))
	assert(Rules.move(data, SPOOL, DOOR) and active.path == [SPOOL])


func _test_regions() -> void:
	var combined := Map.create_empty_map(1901)
	combined.erase("gold_thread_rooms")
	for region in range(1, 8):
		var chunk := Map.create_empty_map(1901)
		Map.generate_region(chunk, region, 1901)
		assert(chunk.gold_thread_rooms.size() == 1)
		Map.merge_region_chunk(combined, chunk, region)
		var room: Dictionary = chunk.gold_thread_rooms.values()[0]
		assert(Rules.room_at(combined, room.spool) == room)
		assert(Map.is_walkable(combined, room.door) and Map.is_walkable(combined, room.spool))
		assert(room.items.values().count("key") == 3 and room.items.values().has("rare") and room.items.values().has(Rules.SIGIL))
		for tile in room.items:
			assert(not Map.is_walkable(combined, tile))
		for item in chunk.floor_card_spawns:
			assert(Rules.room_at(combined, item.pos).is_empty())
	assert(combined.gold_thread_rooms.size() == 7)
