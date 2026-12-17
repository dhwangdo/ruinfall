extends SceneTree

class Game extends "res://scripts/main.gd":
	var moves: Array[Vector2i] = []
	func _ready() -> void:
		set_process(false)
		screen_name = "map"
		run_state = {"position": Vector2i(40, 40), "map": {"walkable": {}}}
	func _try_move(position: Vector2i, _confirm_gate: bool = false, _key: Key = KEY_NONE) -> void:
		moves.append(position)

class WallGame extends "res://scripts/main.gd":
	func _ready() -> void:
		set_process(false)
		screen_name = "map"
		run_state = {"position": Vector2i(40, 40), "map": MapRules.create_empty_map(42),
			"defeated_enemies": [], "map_turn": 0}
	func _save_run() -> bool:
		return true
	func _refresh_map_after_turn() -> void:
		pass
	func _focus_map_on_player() -> void:
		pass

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var game := Game.new()
	root.add_child(game)
	var cases := {
		KEY_1: Vector2i(-1, 1), KEY_2: Vector2i(0, 1), KEY_3: Vector2i(1, 1),
		KEY_4: Vector2i(-1, 0), KEY_6: Vector2i(1, 0),
		KEY_7: Vector2i(-1, -1), KEY_8: Vector2i(0, -1), KEY_9: Vector2i(1, -1),
		KEY_KP_1: Vector2i(-1, 1), KEY_KP_2: Vector2i(0, 1), KEY_KP_3: Vector2i(1, 1),
		KEY_KP_4: Vector2i(-1, 0), KEY_KP_6: Vector2i(1, 0),
		KEY_KP_7: Vector2i(-1, -1), KEY_KP_8: Vector2i(0, -1), KEY_KP_9: Vector2i(1, -1),
	}
	for code in cases:
		game.run_state.map.walkable[game.run_state.position + cases[code]] = true
		for echo in [false, true]:
			var before := game.moves.size()
			var event := InputEventKey.new()
			event.keycode = code
			event.pressed = true
			event.echo = echo
			root.push_input(event, true)
			assert(game.moves.size() == before + 1, "move missing for " + str(code))
			assert(game.moves.back() == Vector2i(40, 40) + Vector2i(cases[code]))
	print("PASS: all eight directions for digit/numpad keys and OS repeats (32 input cases)")
	game.queue_free()
	await process_frame
	var wall_game := WallGame.new()
	root.add_child(wall_game)
	var right := InputEventKey.new()
	right.keycode = KEY_RIGHT
	right.pressed = true
	for debug in [false, true]:
		wall_game.map_debug_controller.session.active = debug
		for step in range(3):
			right.echo = step > 0
			root.push_input(right, true)
			assert(wall_game.run_state.position == Vector2i(41 + step if debug else 40, 40))
	print("PASS: arrow press and repeats cross walls only in debug mode")
	wall_game.queue_free()
	await process_frame
	quit()
