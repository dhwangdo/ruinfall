extends SceneTree
const Rules = preload("res://scripts/map_rules.gd")
const Gate = preload("res://scripts/map_gate_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const RunSave = preload("res://scripts/run_save.gd")
const Terrain = preload("res://scripts/special_terrain_controller.gd")
class Host extends Node:
	var run_state := {}
class GateAudio extends "res://scripts/game_audio.gd":
	var unlocks := 0
	func effect(sound: String) -> void:
		if sound == "gate_unlock":
			unlocks += 1
class View extends "res://scripts/map_view.gd":
	func _ready() -> void:
		_terrain_sprite_layer = Node2D.new()
		add_child(_terrain_sprite_layer)
		mouse_exited.connect(_clear_deck_hover)
		set_process(false)
	func _draw() -> void:
		pass
class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		_install_theme()
		set_process(false)
	func _save_run() -> bool:
		return true
	func _save_settings() -> void:
		pass
	func _show_map() -> void:
		pass
func _initialize() -> void:
	run.call_deferred()
func _check_keyword_proof() -> void:
	var option := {"category": "condition", "kind": "proof_deck_keyword", "keyword": "dice", "keyword_label": "주사위", "threshold": 2}
	var first_card := {"id": 1, "name": "투척 도끼", "effect": "dice_throw", "cost": 1}
	var modified_copy := {"id": 2, "name": "투척 도끼", "effect": "dice_throw", "cost": 0, "forged": true, "stickers": ["moonstone"]}
	var second_card := {"id": 3, "name": "운 시험", "effect": "dice_luck_test"}
	var first_deck := {"name": "첫 덱", "cards": [first_card, modified_copy]}
	var state := {"owned_decks": [first_deck, {"name": "둘째 덱", "cards": [second_card]}]}
	var result := Gate.evaluate_option(state, option)
	assert(not result.ok and result.status == "최대 1종 / 기준 2종", "Copies and cards in other decks cannot satisfy a type count")
	assert(not Gate.apply_option(state, option))
	first_deck.cards.append(second_card)
	result = Gate.evaluate_option(state, option)
	assert(result.ok and result.matched_deck_name == "첫 덱")
	assert(Gate.option_display_parts(option, result).before == "주사위 관련 카드가 2종 이상 든 덱 (덱 첫 덱)")
	assert(Gate.apply_option(state, option))

func _check_legacy_gate_costs() -> void:
	var kill := {"kind": "proof_kill_enemy", "enemy_name": "쥐", "threshold": 2}
	var old_options := [{"kind": "gold", "amount": 200}, {"kind": "hp", "amount": 25}, kill]
	assert(not Gate.apply_option({"gold": 250}, old_options[0]))
	var saved := {"map": Rules.create_empty_map(1), "overworld_map": Rules.create_empty_map(2), "deck": [], "position": Rules.START}
	for map_key in ["map", "overworld_map"]:
		saved[map_key].gates[Vector2i(8, 8)] = {"opened": false, "options": old_options.duplicate(true)}
		saved[map_key].gates[Vector2i(9, 8)] = {"opened": true, "options": old_options.duplicate(true)}
	RunSave.normalize_loaded_run(saved, func() -> String: return "탐험가")
	for map_key in ["map", "overworld_map"]:
		var options: Array = saved[map_key].gates[Vector2i(8, 8)].options
		assert(options.size() == 3 and options[0].kind == "hp" and options[0].amount == 20)
		assert(options[1] == kill and options[2].kind not in ["gold", "hp", kill.kind])
		assert(saved[map_key].gates[Vector2i(9, 8)].options == old_options)

func _check_key_costs() -> void:
	var option: Dictionary = Gate.create_gate(Vector2i(80, 100), 1).options[0]
	assert(Gate.option_title(option) == "열쇠 1장 소모")
	var active := {"id": "active", "cards": [Catalog.create_gate_key(2), Catalog.create_god_heart(3)]}
	var reserve := {"id": "reserve", "cards": [Catalog.create_gate_key(4)]}
	var state := {"inventory_cards": [Catalog.create_gate_key(1)], "owned_decks": [active, reserve],
		"active_deck_id": active.id, "deck": active.cards.duplicate(true),
		"floor_cards": [{"card": Catalog.create_gate_key(5)}], "defeated_enemy_counts": {"쥐": 999}}
	assert(Gate.evaluate_option(state, option).ok and state.inventory_cards.size() == 1)
	assert(Gate.apply_option(state, option))
	assert(state.inventory_cards.is_empty() and state.deck.size() == 2 and active.cards.size() == 2)
	assert(Gate.apply_option(state, option))
	assert(active.cards.size() == 1 and active.cards[0].id == 3 and state.deck == active.cards)
	RunSave.sync_active_deck(state)
	assert(state.owned_decks[0].cards.size() == 1 and reserve.cards.size() == 1)
	assert(Gate.apply_option(state, option) and reserve.cards.is_empty() and state.deck.size() == 1)
	assert(not Gate.evaluate_option(state, option).ok and not Gate.apply_option(state, option))
	assert(state.floor_cards[0].card.id == 5 and state.deck[0].id == 3)

func _check_exit_room_leap() -> void:
	var exit_room := Rect2i(105, Rules.REGION_STRIDE + 17, 3, 3)
	var boss := Rules.region_exit_room_entrance(exit_room)
	var origin := boss + Vector2i.UP
	var landing := boss + Vector2i.DOWN
	var map := Rules.create_empty_map(1)
	map.region_exit_rooms[1] = exit_room
	map.walkable = {origin: true, boss: true, landing: true}
	map.room_types = {origin: "leapOfFaith", boss: "boss"}
	map.enemy_positions = [boss]
	var state := {"map": map, "position": origin, "defeated_enemies": []}
	for xom3 in [false, true]:
		assert(Terrain.pick_leap_of_faith_destination(state, origin, null, xom3).x < 0)
	state.defeated_enemies.append(boss)
	assert(Terrain.pick_leap_of_faith_destination(state, origin) == landing)


func _check_leap_components() -> void:
	_check_exit_room_leap()
	var region := 1
	var y := region * Rules.REGION_STRIDE + 20
	var origin := Vector2i(100, y)
	var gate := Vector2i(113, y)
	var map := Rules.create_empty_map(1)
	var state := {"map": map, "position": origin, "floor_deck_drops": []}
	for x in range(90, 122):
		var tile := Vector2i(x, y)
		map.walkable[tile] = true
		map.seen[tile] = true
	map.seen.erase(Vector2i(101, y))
	var altar := origin + Vector2i.UP
	map.walkable[altar] = true
	map.room_types[altar] = "leapOfFaith"
	map.enemy_positions = [Vector2i(97, y), Vector2i(103, y), Vector2i(115, y)]
	map.gates[gate] = {"opened": false}
	# Keep the corridor connected with each blocking facility beside it.
	for x in [94, 108]:
		var facility := Vector2i(x, y - 1)
		map.walkable[facility] = true
		map.room_types[facility] = "cardTransmuter"
		map.service_slot_tiles[Vector2i(x, y)] = {"terrain_pos": facility}
	map.room_types[Vector2i(109, y)] = "choiceRoomEntrance"
	map.gold_piles = {Vector2i(95, y): 100, Vector2i(110, y): 15, Vector2i(111, y): 10}
	for x in [91, 92, 105, 116, 117, 118]:
		state.floor_deck_drops.append({"x": x, "y": y, "deck": {"id": "found-%d" % x}})

	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	var left_rolls := 0
	for _trial in range(256):
		var target := Terrain.pick_leap_of_faith_destination(state, origin, rng)
		assert(target.x in [90, 93, 95, 96, 104, 106, 107, 110, 111, 112], "Revealed landings beyond enemies take priority over unseen landings in the origin component")
		if target.x < 97:
			left_rolls += 1
	assert(left_rolls >= 100 and left_rolls <= 156, "Ordinary leaps sample both components with similar frequency")
	for _trial in range(16):
		assert(Terrain.pick_leap_of_faith_destination(state, origin, rng, true).x in [90, 93, 95, 96], "Deck count takes priority over terrain")

	state.floor_deck_drops[0].player_dropped = true
	assert(Terrain.pick_leap_of_faith_destination(state, origin, rng, true).x > 103, "Usable terrain breaks ties in unclaimed decks; player drops do not help")
	map.consumed_choice_altars[Rules.choice_room_group_id(region)] = true
	var tied_sides := {}
	for _trial in range(32):
		var target := Terrain.pick_leap_of_faith_destination(state, origin, rng, true)
		tied_sides[target.x < 97] = true
	assert(tied_sides.size() == 2, "Retired gold and spent choice rooms do not break ties")

	Rules.open_gate_at(map, gate)
	assert(Terrain.pick_leap_of_faith_destination(state, origin, rng, true).x > 118, "Opening the gate adds the richer component behind it")
	for x in range(119, 122):
		map.choice_altar_tiles[Vector2i(x, y)] = {"group_id": "test"}
	assert(Terrain.pick_leap_of_faith_destination(state, origin, rng, true).x < 115, "A richer component without a legal landing is ignored")
	map.choice_altar_tiles.clear()

	var game := Game.new()
	root.add_child(game)
	game.screen_name = "map"
	game.run_state = state.duplicate(true)
	game.map_leap_altar_appearances[altar] = {"face": 3, "on_screen": true}
	game._try_move(altar, true, KEY_UP)
	game._tick_portal_hold(game._portal_hold_started_ms + 1000)
	assert(game.run_state.position.x > 118 and game.run_state.map.room_types[altar] == "empty")
	assert(game.run_state.leap_of_faith_uses_by_region[region] == 1)
	game.queue_free()

	map.gates[gate].opened = false
	map.walkable[Vector2i(97, y + 1)] = true
	map.seen[Vector2i(97, y + 1)] = true
	assert(Terrain.pick_leap_of_faith_destination(state, origin, rng).x > 103, "A diagonal path around a live enemy joins the origin component")
	state.defeated_enemies = map.enemy_positions.duplicate()
	for xom3_active in [false, true]:
		assert(Terrain.pick_leap_of_faith_destination(state, origin, rng, xom3_active) == Vector2i(101, y), "Defeated enemies join the components and restore unseen-first fallback")


func run() -> void:
	root.size = Vector2i(1280, 800)
	_check_keyword_proof()
	_check_legacy_gate_costs()
	_check_key_costs()
	_check_leap_components()
	var option := {"category": "condition", "kind": "proof_leap_of_faith", "threshold": 1}
	assert(Gate.option_display_parts(option).before == "이번 지역에서 ")
	var host := Host.new()
	host.run_state = {"map": {"walkable": {}, "room_types": {}, "seen": {}, "enemy_positions": [], "gates": {}}, "leap_of_faith_uses": 999}
	var controller := Terrain.new()
	for region in [1, 2]:
		var origin := Vector2i(100, region * Rules.REGION_STRIDE + 20)
		for x in range(100, 105):
			host.run_state.map.walkable[Vector2i(x, origin.y)] = true
		host.run_state.position = origin
		host.run_state.map.room_types[origin] = "leapOfFaith"
		assert(not Gate.evaluate_option(host.run_state, option, region).ok, "Other regions and old global count must not satisfy the condition")
		var destination := controller.use_leap_of_faith(host, origin)
		assert(destination.x >= 0 and destination != origin)
		assert(host.run_state.leap_of_faith_uses_by_region[region] == 1)
		assert(Gate.evaluate_option(host.run_state, option, region).ok)
		assert(Gate.apply_option(host.run_state, option, region))
	assert(not Gate.evaluate_option(host.run_state, option, 3).ok)
	var failed_origin := Vector2i(100, 3 * Rules.REGION_STRIDE + 20)
	host.run_state.map.walkable[failed_origin] = true
	host.run_state.position = failed_origin
	host.run_state.map.room_types[failed_origin] = "leapOfFaith"
	assert(controller.use_leap_of_faith(host, failed_origin).x < 0)
	assert(not Gate.evaluate_option(host.run_state, option, 3).ok, "Failed jumps must not count")
	var restored: Dictionary = bytes_to_var(var_to_bytes(host.run_state))
	assert(Gate.evaluate_option(restored, option, 1).ok and Gate.evaluate_option(restored, option, 2).ok)
	var game := Game.new()
	var audio := GateAudio.new()
	game.game_audio = audio
	game.size = Vector2(root.size)
	root.add_child(game)
	game.screen_name = "map"
	game.run_state = restored
	game.run_state.position = Vector2i(100, Rules.REGION_STRIDE + 20)
	game.run_state.player_hp = 70
	game.run_state.max_hp = 70
	game.run_state.map.gold_piles = {}
	game.run_state.region_battle_wins = 3
	game.run_state.defeated_enemy_counts = {"압수관": 2, "수색견": 5}
	var position := Vector2i(102, 2 * Rules.REGION_STRIDE + 20)
	var kill_proof := {"category": "condition", "kind": "proof_kill_enemy", "enemy_name": "압수관", "threshold": 3}
	var win_proof := {"category": "condition", "kind": "proof_region_wins", "threshold": 4}
	var trial := {"category": "debt", "kind": "debt_enemy_strength", "amount": 2}
	var toll := {"category": "cost", "kind": "hp", "amount": 15}
	var gate := {"region": 2, "position": position, "opened": false, "options": [toll, option, trial, kill_proof, win_proof]}
	game.run_state.map.gates[position] = gate
	assert(Gate.ordered_options(gate) == [option, kill_proof, win_proof, trial, toll])
	assert(Gate.option_title(trial) == "다음 전투 적 힘 +2" and Gate.option_title(toll) == "체력 15 소모")
	var view := View.new()
	game.add_child(view)
	game.active_map_view = view
	view.map_data = game.run_state.map
	view.camera_center = Vector2(position) + Vector2(0.5, 0.5)
	view.size = Vector2(640.0, 480.0)
	view.gate_hover_requested.connect(game._show_map_gate_hover_tooltip)
	view.gate_hover_clear_requested.connect(game._request_gate_hover_clear)
	view.tile_pressed.connect(game._on_map_tile_pressed)
	var pointer := view.size * 0.5
	view._update_deck_hover(pointer)
	assert(game.active_gate_hover_tooltip == null, "Undiscovered gates must remain hidden")
	game.run_state.map.seen[position] = true
	view._update_deck_hover(pointer)
	var tooltip: Control = game.active_gate_hover_tooltip
	assert(is_instance_valid(tooltip) and tooltip.mouse_filter == Control.MOUSE_FILTER_STOP)
	var buttons := _check_gate_panel_order(tooltip)
	assert(not buttons[0].disabled and buttons[1].disabled and buttons[2].disabled and not buttons[4].disabled)
	view._update_deck_hover(pointer + Vector2.ONE)
	assert(game.active_gate_hover_tooltip == tooltip, "Motion inside one gate must reuse its tooltip")
	var outside := pointer + Vector2(0.0, -view.tile_size)
	game.pointer_position = outside
	view._update_deck_hover(outside)
	await process_frame
	assert(game.active_gate_hover_tooltip == null)
	game.run_state.position = position + Vector2i.LEFT
	game._on_map_tile_pressed(position)
	assert(is_instance_valid(game.active_gate_hover_tooltip))
	assert(not gate.opened and game.run_state.player_hp == 70, "Clicking the gate itself only shows the same small panel")
	game._hide_gate_hover_tooltip()

	var approach_start := position + Vector2i.LEFT * 8
	for x in range(approach_start.x - 1, position.x + 1):
		var tile := Vector2i(x, position.y)
		game.run_state.map.walkable[tile] = true
		game.run_state.map.seen[tile] = true
	game.run_state.position = approach_start
	var blocker := position + Vector2i.LEFT * 4
	game.run_state.map.enemy_positions = [blocker]
	game._on_gate_option_selected(position, toll)
	assert(not game.map_travel_active and not gate.opened and game.run_state.player_hp == 70)
	assert(game.run_state.position == approach_start, "A live enemy blocks the only path even before it has been seen")
	game.run_state.map.enemy_positions.clear()
	game._on_gate_option_selected(position, toll)
	assert(game.map_travel_active)
	game.run_state.map.gates[blocker] = {"opened": false}
	game._process_map_travel(1.0)
	assert(not game.map_travel_active and not gate.opened and game.run_state.player_hp == 70)
	game.run_state.map.gates.erase(blocker)
	game._on_gate_option_selected(position, toll)
	assert(game.map_travel_active)
	game._try_move(approach_start + Vector2i.LEFT)
	assert(game.map_travel_gate_request.is_empty() and not gate.opened and game.run_state.player_hp == 70)
	await process_frame
	view.camera_center = Vector2(position) + Vector2(0.5, 0.5)
	view._clear_gate_hover()
	_move_pointer(pointer)
	await process_frame
	await process_frame
	tooltip = game.active_gate_hover_tooltip
	assert(is_instance_valid(tooltip))
	buttons = _check_gate_panel_order(tooltip)
	assert(not buttons[4].disabled)
	var entry := Vector2(tooltip.get_global_rect().position.x + 2.0, pointer.y)
	_move_pointer(entry)
	await process_frame
	assert(game.active_gate_hover_tooltip == tooltip, "Crossing from the map into the panel must keep it open")
	var payment: Vector2 = buttons[4].get_global_rect().get_center()
	_click_at(payment)
	assert(game.map_travel_active and game.map_travel_target == position + Vector2i.LEFT)
	assert(not gate.opened and game.run_state.player_hp == 70, "Payment happens on arrival")
	for _frame in range(20):
		game._process_map_travel(1.0)
	assert(game.run_state.position == position + Vector2i.LEFT and not game.map_travel_active)
	assert(gate.opened and game.run_state.player_hp == 55 and game.active_gate_hover_tooltip == null)
	assert(audio.unlocks == 1)
	game._resolve_gate_option(position, toll)
	assert(game.run_state.player_hp == 55, "An already-open gate must not charge again")
	view._update_deck_hover(pointer)
	assert(game.active_gate_hover_tooltip == null, "Opened gates must have no tooltip")

	await process_frame
	var key_gate_pos: Vector2i = game.run_state.position + Vector2i.UP
	var key_gate := Gate.create_gate(key_gate_pos, 2)
	game.run_state.map.gates[key_gate_pos] = key_gate
	game.run_state.map.walkable[key_gate_pos] = true
	game.run_state.map.seen[key_gate_pos] = true
	game.run_state.inventory_cards = []
	var before_gate: Vector2i = game.run_state.position
	var steps_before_gate := int(game.run_state.get("steps_taken", 0))
	var impacts: Array[bool] = []
	view.wall_bumped.connect(func(mirror: bool, statue_hits: int) -> void:
		assert(statue_hits == 0)
		impacts.append(mirror)
	)
	game._on_map_tile_pressed(key_gate_pos)
	await create_timer(0.2).timeout
	assert(impacts == [false], "Direct contact without a key should trigger a wall impact")
	assert(game.active_gate_hover_tooltip == null)
	assert(view._focused_gate == key_gate_pos and not view._gate_can_open)
	assert(view.TileAppearance.GATE_TEXTURE == preload("res://assets/terrain/dcss/runed_door.png"))
	assert(not key_gate.opened and game.run_state.position == before_gate)
	_press_map_key(KEY_UP)
	_press_map_key(KEY_UP, true)
	await create_timer(0.2).timeout
	assert(impacts == [false, false], "Pressing into a focused locked gate bumps once")
	assert(audio.unlocks == 1, "Neither an opened gate nor a locked door plays the unlock sound")
	assert(int(game.run_state.get("steps_taken", 0)) == steps_before_gate)
	assert(not key_gate.opened and game.run_state.position == before_gate)
	game._hide_gate_hover_tooltip()
	game.run_state.inventory_cards.append(Catalog.create_gate_key(10))
	_press_map_key(KEY_UP)
	assert(not key_gate.opened and game.run_state.position == before_gate)
	assert(game.gate_hover_position == key_gate_pos and game.active_gate_hover_tooltip == null)
	assert(view._focused_gate == key_gate_pos and view._gate_can_open)
	_press_map_key(KEY_UP, true)
	assert(not key_gate.opened and game.run_state.position == before_gate)
	_press_map_key(KEY_UP)
	assert(key_gate.opened and game.run_state.position == before_gate and game.run_state.player_hp == 55)
	var animate := DisplayServer.accessibility_should_reduce_animation() != 1
	assert(view._gate_openings.has(key_gate_pos) == animate and game.run_state.inventory_cards.is_empty())
	assert(audio.unlocks == 2)
	assert(view._focused_gate == Vector2i(-1, -1))
	view._process(view.GATE_OPENING_DURATION)
	assert(not view._gate_openings.has(key_gate_pos))
	game._try_move(key_gate_pos)
	assert(game.run_state.position == key_gate_pos and view._gate_openings.is_empty())

	var corridor_start := Vector2i(200, key_gate_pos.y)
	var corridor_gate := corridor_start + Vector2i.RIGHT * 2
	var corridor_end := corridor_start + Vector2i.RIGHT * 4
	for x in range(corridor_start.x, corridor_end.x + 1):
		var tile := Vector2i(x, corridor_start.y)
		game.run_state.map.walkable[tile] = true
		game.run_state.map.seen[tile] = true
	var travel_gate := Gate.create_gate(corridor_gate, 2)
	game.run_state.map.gates[corridor_gate] = travel_gate
	game.run_state.position = corridor_start
	var auto_progress := game.MapTravel.create_auto_explore_progress()
	assert(not game.MapTravel.is_safe_known_tile(game.run_state.map, corridor_gate, corridor_start, [], auto_progress))
	game._on_map_tile_pressed(corridor_end)
	assert(not game.map_travel_active and not travel_gate.opened)
	game._on_map_tile_pressed(corridor_gate)
	game._on_map_tile_pressed(corridor_gate)
	await create_timer(0.2).timeout
	assert(impacts.size() == 2 and not game.map_travel_active, "A distant gate cannot cause an impact")
	game._hide_gate_hover_tooltip()
	game.run_state.inventory_cards.append(Catalog.create_gate_key(11))
	game._on_map_tile_pressed(corridor_end)
	assert(not game.map_travel_active and not travel_gate.opened)
	assert(not game.MapTravel.is_safe_known_tile(game.run_state.map, corridor_gate, corridor_start, [], auto_progress))
	view.camera_center = Vector2(corridor_gate) + Vector2(0.5, 0.5)
	game._on_map_tile_pressed(corridor_gate)
	assert(not game.map_travel_active and not travel_gate.opened and game.gate_hover_position == corridor_gate)
	_click_at(view.gate_anchor_global_rect(corridor_gate).get_center())
	assert(game.run_state.inventory_cards.size() == 1)
	assert(game.map_travel_active and not travel_gate.opened and view._gate_openings.is_empty(),
		"A real click on the focused door must start the approach")
	game._finish_map_travel(false, false)
	assert(not travel_gate.opened and game.run_state.inventory_cards.size() == 1)
	assert(audio.unlocks == 2)
	game._on_gate_option_selected(corridor_gate, travel_gate.options[0])
	for _frame in range(8):
		game._process_map_travel(1.0)
	assert(not game.map_travel_active and travel_gate.opened and game.run_state.position == corridor_gate + Vector2i.LEFT)
	assert(view._gate_openings.has(corridor_gate) == animate and game.run_state.inventory_cards.is_empty())
	assert(audio.unlocks == 3)
	assert(game.MapTravel.is_safe_known_tile(game.run_state.map, corridor_gate, game.run_state.position, [], auto_progress))
	game._on_map_tile_pressed(corridor_end)
	for _frame in range(8):
		game._process_map_travel(1.0)
	assert(not game.map_travel_active and travel_gate.opened and game.run_state.position == corridor_end)
	game.queue_free()
	host.free()
	await process_frame
	print("PASS: gate confirmation by map click or movement key, separate traversal, path blocking, and legacy gate options")
	quit()


func _check_gate_panel_order(panel: Control) -> Array[Node]:
	var buttons := panel.find_children("*", "Button", true, false)
	assert(buttons.size() == 5)
	assert(panel.find_children("*", "Label", true, false).is_empty())
	assert(buttons.all(func(button): return button.text.is_empty() and button.tooltip_text.is_empty()))
	assert(buttons[1].find_children("LitVictoryMark*", "Control", true, false).size() == 2)
	assert(buttons[1].find_children("UnlitVictoryMark*", "Control", true, false).size() == 1)
	assert(buttons[2].find_children("LitVictoryMark*", "Control", true, false).size() == 3)
	assert(buttons[2].find_children("UnlitVictoryMark*", "Control", true, false).size() == 1)
	return buttons


func _move_pointer(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)


func _press_map_key(keycode: Key, echo: bool = false) -> void:
	var press := InputEventKey.new()
	press.keycode = keycode
	press.pressed = true
	press.echo = echo
	root.push_input(press, true)


func _click_at(point: Vector2) -> void:
	_move_pointer(point)
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = point
		root.push_input(click, true)
