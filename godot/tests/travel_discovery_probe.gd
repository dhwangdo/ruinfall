extends SceneTree

const Rules = preload("res://scripts/map_rules.gd")
const ORIGIN := Vector2i(40, 20)
const GOAL := ORIGIN + Vector2i(28, 0)

class Game extends "res://scripts/main.gd":
	var saves := 0
	func _ready() -> void:
		pass
	func _process(_delta: float) -> void:
		pass
	func _save_run() -> bool:
		saves += 1
		return true
	func _refresh_map_after_turn() -> void:
		active_map_view.player_position = run_state.position
	func _finish_auto_explore_capture(_reason: String) -> void:
		pass


func _corridor(game: Game, known: bool) -> Dictionary:
	var map := {"walkable": {}, "room_types": {}, "seen": {}, "gates": {},
		"enemy_positions": [], "enemy_states": []}
	for x in range(ORIGIN.x, GOAL.x + 1):
		var tile := Vector2i(x, ORIGIN.y)
		map.walkable[tile] = true
		if known:
			map.seen[tile] = true
	Rules.reveal_visible(map, ORIGIN)
	game.screen_name = "map"
	game.run_state = {"map": map, "position": ORIGIN, "map_seed": 45, "map_turn": 0,
		"defeated_enemies": [], "floor_cards": [], "floor_deck_drops": [], "floor_consumable_drops": []}
	game.saves = 0
	return map


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := Game.new()
	var view := preload("res://scripts/map_view.gd").new()
	root.add_child(view)
	game.active_map_view = view
	var map := _corridor(game, true)
	game._try_move(GOAL)
	game._process_map_travel(0.0)
	assert(game.run_state.position == GOAL and game.run_state.map_turn == 28 and game.saves == 1)
	assert(game.travel_step_origins.size() == 4)
	if DisplayServer.accessibility_should_reduce_animation() != 1:
		assert(view._arrival_offset == Vector2(-4, 0))
		view._arrival_tween.custom_step(0.032)
		assert(view._arrival_offset.is_equal_approx(Vector2(-3, 0)))
		view._arrival_tween.custom_step(0.010)
		assert(view._arrival_offset.is_equal_approx(Vector2(-3, 0)))
		view._arrival_tween.custom_step(0.073)
		assert(view._arrival_offset.is_equal_approx(Vector2(-1.5, 0)))
		view._arrival_tween.custom_step(0.086)
		assert(view._arrival_offset.is_zero_approx())
		view.play_travel_arrival([GOAL + Vector2i(-1, -1), GOAL + Vector2i.UP])
		view._arrival_tween.custom_step(0.065)
		assert(view._arrival_offset.is_equal_approx(Vector2(0, -0.5)))
		view._arrival_tween.custom_step(0.041)
		assert(view._arrival_offset.is_zero_approx())
	map = _corridor(game, true)
	game._try_move(ORIGIN + Vector2i(2, 0))
	game._process_map_travel(0.0)
	assert(game.travel_step_origins == [ORIGIN, ORIGIN + Vector2i.RIGHT])
	for kind in ["floor_cards", "floor_consumable_drops", "floor_deck_drops", "enemy", "gate", "terrain"]:
		map = _corridor(game, true)
		var item := ORIGIN + Vector2i(12, 1)
		map.walkable[item] = true
		match kind:
			"enemy": map.enemy_positions.append(item)
			"gate": map.gates[item] = {"opened": false}
			"terrain": map.room_types[item] = "wayfinder"
			_:
				game.run_state[kind].append({"x": item.x, "y": item.y})
				if kind == "floor_deck_drops":
					map.seen[item] = true
		game._try_move(GOAL)
		game._process_map_travel(0.0)
		assert(not game.map_travel_active and map.visible_now.has(item), kind)
		assert(game.run_state.position == ORIGIN + Vector2i(6, 0) and game.saves == 1, kind)
		assert(game.travel_step_origins.front() == ORIGIN + Vector2i(2, 0))
		game._try_move(GOAL)
		game._process_map_travel(0.0)
		assert(game.run_state.position == GOAL and game.saves == 2, kind)
	map = _corridor(game, false)
	for offset in [11, 22]:
		game.run_state.floor_cards.append({"x": ORIGIN.x + offset, "y": ORIGIN.y})
	for offset in [11, 22]:
		game._start_auto_travel()
		for _iteration in 30:
			game._process_auto_travel()
			if not game.auto_travel_active:
				break
		assert(not game.auto_travel_active)
		assert(game.run_state.position == ORIGIN + Vector2i(offset - Rules.PLAYER_VISION_RADIUS, 0))
		assert(game.travel_step_origins.front() == game.run_state.position - Vector2i(4, 0))
	assert(game.saves == 2)
	game.free()
	view.free()
	print("PASS: arrival motion, first sight stops, resuming, sequential O discoveries and one save per trip")
	quit()
