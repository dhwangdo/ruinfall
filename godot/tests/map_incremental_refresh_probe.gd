extends SceneTree

class Game extends "res://scripts/main.gd":
	var full_builds := 0
	var encounters := 0
	var saves := 0
	func _ready() -> void:
		_install_theme()
	func _process(_delta: float) -> void:
		pass
	func _save_run() -> bool:
		saves += 1
		return true
	func _save_settings() -> void:
		pass
	func _finish_auto_explore_capture(_reason: String) -> void:
		pass
	func _show_map() -> void:
		full_builds += 1
		super._show_map()
	func _start_battle(_position: Vector2i) -> void:
		encounters += 1
		screen_name = "encounter"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 800)
	var game := Game.new()
	game.size = Vector2(1280, 800)
	root.add_child(game)
	var cells := {}
	for x in range(99, 112):
		cells[Vector2i(x, 20)] = true
	var start := Vector2i(100, 20)
	game.run_state = {"map_seed": 123, "map_turn": 0, "position": start, "player_hp": 50, "max_hp": 50,
		"gold": 0, "defeated_enemies": [], "deck": [], "active_deck_id": "a",
		"owned_decks": [{"id": "a", "name": "테스트", "cards": [], "capacity": 25}],
		"map": {"seed": 123, "walkable": cells, "seen": cells.duplicate(), "visible_now": cells.duplicate(),
			"enemy_positions": [], "enemy_states": [], "gold_piles": {start + Vector2i.RIGHT: 12}}}
	game.map_camera_center = Vector2(start) + Vector2(0.5, 0.5)
	game._show_map()
	await process_frame
	await process_frame
	assert_map_actions(game)
	var view_id := game.active_map_view.get_instance_id()
	assert(not is_instance_valid(game.active_map_wait_button))
	var selector_id := game.active_map_deck_selector.get_instance_id()
	game.run_state.player_hp = 42
	game._try_move(start + Vector2i.RIGHT)
	assert(game.run_state.position == start + Vector2i.RIGHT and game.run_state.gold == 12)
	assert(game._map_hud.hp_text.text == "42 / 50" and game._map_hud.gold.text == "12")
	var previous_saves := game.saves
	var f8 := InputEventKey.new()
	f8.keycode = KEY_F8
	f8.pressed = true
	game._input(f8)
	assert(game.saves == previous_saves, "F8 must no longer save")
	var tile_size: float = game.active_map_view.tile_size
	for keycode in [KEY_PLUS, KEY_MINUS, KEY_0, KEY_KP_ADD, KEY_KP_SUBTRACT, KEY_KP_0]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.pressed = true
		game._unhandled_key_input(event)
		assert(game.active_map_view.tile_size == tile_size, "Retired zoom keys must not change map scale")
	game._start_auto_travel()
	game.auto_travel_step_in_progress = true
	game._try_move(start + Vector2i.RIGHT * 2)
	game.auto_travel_step_in_progress = false
	game._stop_auto_travel("test")
	game._on_map_tile_pressed(start + Vector2i.RIGHT * 4)
	game._process_map_travel(1.0)
	game._process_map_travel(1.0)
	assert(game.run_state.position == start + Vector2i.RIGHT * 4)
	var turn: int = game.run_state.map_turn
	game._wait_on_map()
	assert(game.run_state.map_turn == turn + 1)
	game._try_move(game.run_state.position + Vector2i.DOWN) # Wall rejection.
	for frame in 4:
		await process_frame
		assert(game.active_map_view.get_instance_id() == view_id)
		assert(not is_instance_valid(game.active_map_wait_button))
		assert(game.active_map_deck_selector.get_instance_id() == selector_id)
	assert(game.full_builds == 1, "Walking, O start/stop, click travel and waiting must not rebuild the screen")
	# Battle collision keeps the existing transition and does not refresh the map.
	var enemy_pos: Vector2i = game.run_state.position + Vector2i.RIGHT
	game.run_state.map.enemy_positions = [enemy_pos]
	game._try_move(enemy_pos)
	assert(game.encounters == 1 and game.screen_name == "encounter" and game.full_builds == 1)
	# Returning from another screen still builds a fresh map, as before.
	game.run_state.map.enemy_positions.clear()
	game._show_map()
	assert(game.full_builds == 2 and game.active_map_view.get_instance_id() != view_id)
	assert_map_actions(game)
	game.queue_free()
	await process_frame
	print("PASS: stable map without legacy minimap/search; retired F8 and zoom keys inactive; walking, O, click travel, HUD and battle transitions preserved")
	quit()


func assert_map_actions(game: Game) -> void:
	var found := {}
	for control in game.active_map_top_hud.find_children("*", "Button", true, false):
		if control.text in ["인벤토리", "다시하기", "설정"]:
			assert(control.is_visible_in_tree() and control.size.x > 0)
			found[control.text] = control
	assert(found.size() == 3, "Inventory, restart and settings buttons must remain visible")
	var inventory_connections: Array = found["인벤토리"].pressed.get_connections()
	assert(inventory_connections.size() > 0)
	assert(inventory_connections[0].callable.get_method() == "_show_deck")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	found["다시하기"].gui_input.emit(press)
	assert(game.run_reset_hold.held_sources().has("pointer"))
	press.pressed = false
	found["다시하기"].gui_input.emit(press)
	assert(game.run_reset_hold.held_sources().is_empty())
