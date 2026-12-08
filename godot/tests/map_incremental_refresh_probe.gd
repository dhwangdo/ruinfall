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
	func _write_run_checkpoint() -> bool:
		return true
	func _show_battle(_reuse: bool = false) -> void:
		screen_name = "battle"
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
	assert(game.run_state.position == start + Vector2i.RIGHT and game.run_state.gold == 0)
	assert(game.run_state.map.gold_piles[start + Vector2i.RIGHT] == 12 and game.active_map_view.gold_popup_remaining == 0.0)
	assert(game._map_hud.hp_text.text == "42 / 50" and not game._map_hud.has("gold"))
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
	var unexpected_enemy: Vector2i = game.run_state.position + Vector2i.RIGHT * 2
	game._on_map_tile_pressed(unexpected_enemy)
	assert(game.map_travel_active and game.map_travel_target == unexpected_enemy)
	game.run_state.map.enemy_positions = [unexpected_enemy]
	for _frame in range(4):
		game._process_map_travel(1.0)
	assert(game.run_state.position == unexpected_enemy + Vector2i.LEFT and not game.map_travel_active)
	assert(game.encounters == 0)

	var enemy_pos: Vector2i = game.run_state.position + Vector2i.RIGHT * 4
	game.run_state.map.enemy_positions = [enemy_pos]
	game._on_map_tile_pressed(enemy_pos)
	assert(game.map_travel_active and game.map_travel_target == enemy_pos + Vector2i.LEFT)
	for _frame in range(8):
		game._process_map_travel(1.0)
	assert(game.run_state.position == enemy_pos + Vector2i.LEFT and not game.map_travel_active)
	assert(game.encounters == 0 and game.screen_name == "map")
	game._on_map_tile_pressed(enemy_pos)
	assert(game.encounters == 1 and game.screen_name == "encounter" and game.full_builds == 1)
	# Returning from another screen still builds a fresh map, as before.
	game.run_state.map.enemy_positions.clear()
	game._show_map()
	assert(game.full_builds == 2 and game.active_map_view.get_instance_id() != view_id)
	assert_map_actions(game)
	await _check_enemy_hover(game, enemy_pos)
	game.queue_free()
	await process_frame
	print("PASS: stable map and HUD; enemy travel, per-enemy hover rows and matching battle HP")
	quit()


func _check_enemy_hover(game: Game, enemy_pos: Vector2i) -> void:
	var map: Dictionary = game.run_state.map
	map.enemy_positions = [enemy_pos]
	map.enemy_encounters = {enemy_pos: 92}
	map.enemy_states = [{"encounter_index": 92}]
	map.visible_now[enemy_pos] = true
	game.map_zoom = game.active_map_view.MAP_TILE_SIZE_MIN
	game._refresh_map_after_turn()
	await process_frame
	await process_frame
	var view := game.active_map_view
	assert(view._enemy_hover_targets.size() == 1)
	var art: Rect2 = view._enemy_hover_targets[0]["rect"]
	var point := Vector2(art.position.x + 2.0, art.get_center().y)
	assert(view._world_position(point) != enemy_pos, "Use the enlarged sprite outside its tile")
	game._schedule_map_deck_preview(enemy_pos, art)
	assert(is_equal_approx(game.map_deck_preview_hover_remaining, 0.05))
	game._cancel_pending_map_deck_preview()
	view._update_deck_hover(point)
	assert(view._enemy_hover_rows.is_empty() and not view._enemy_hover_timer.is_stopped())
	assert(is_equal_approx(view._enemy_hover_timer.wait_time, 0.05))
	await create_timer(0.12).timeout
	var rows: Array[Dictionary] = view._enemy_hover_rows.duplicate(true)
	assert(rows.size() == 3)
	assert(rows.all(func(row): return row.texture != null and row.hp > 0 and row.hp == row.max_hp))
	view._update_deck_hover(Vector2.ZERO)
	assert(view._enemy_hover_rows.is_empty())

	map.visible_now.erase(enemy_pos)
	map.seen[enemy_pos] = true
	map.enemy_memory = {"0": enemy_pos}
	game._refresh_map_after_turn()
	await process_frame
	await process_frame
	assert(view._enemy_hover_targets.size() == 1 and view._enemy_sprite_draws[0].color != Color.WHITE)
	var remembered_art: Rect2 = view._enemy_hover_targets[0]["rect"]
	view._update_deck_hover(remembered_art.get_center())
	await create_timer(0.12).timeout
	assert(view._enemy_hover_rows == rows)

	map.enemy_memory.clear()
	game._refresh_map_after_turn()
	await process_frame
	await process_frame
	assert(view._enemy_hover_targets.is_empty() and game._map_enemy_hover_rows(enemy_pos).is_empty())
	map.visible_now[enemy_pos] = true
	map.enemy_encounters[enemy_pos] = 66
	map.enemy_states[0].encounter_index = 66
	game._refresh_map_after_turn()
	await process_frame
	await process_frame
	var mixed_art: Rect2 = view._enemy_hover_targets[0]["rect"]
	view._update_deck_hover(mixed_art.get_center())
	await create_timer(0.12).timeout
	var mixed: Array[Dictionary] = view._enemy_hover_rows
	assert(mixed.size() == 2)
	assert(mixed.all(func(row): return row.texture != null and row.hp > 0 and row.hp == row.max_hp))
	assert(mixed[0].texture != mixed[1].texture)
	map.enemy_encounters[enemy_pos] = 92
	game._start_battle_now(enemy_pos)
	assert(game.battle_state.enemies.size() == rows.size())
	for index in range(rows.size()):
		assert(game.battle_state.enemies[index].hp == rows[index].hp)
		assert(game.battle_state.enemies[index].max_hp == rows[index].max_hp)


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
