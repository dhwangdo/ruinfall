extends SceneTree

const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")

class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		_install_theme()
		set_process(false)

func _init() -> void:
	call_deferred("run")

func move_pointer(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	root.push_input(event, true)

func click(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = point
	root.push_input(event, true)

func run() -> void:
	create_timer(10.0).timeout.connect(func() -> void: quit(2))
	root.size = Vector2i(1280, 820)
	var game := Game.new()
	root.add_child(game)
	game.size = Vector2(1280, 820)
	var catalog = load("res://scripts/card_catalog.gd")
	var rules = load("res://scripts/battle_rules.gd")
	var deck: Array = PlainCards.deck()
	game.run_state = {"deck": deck, "max_hp": 50, "player_name": "probe"}
	var base: Dictionary = rules.start_battle(deck, 50,
		{"name": "적", "hp": 100, "max_hp": 100, "actions": [{"damage": 0}]}, 50)
	var first: Dictionary = PlainCards.CARDS[0].duplicate(true)
	first.merge({"id": 501, "revealed": true}, true)
	var top: Dictionary = PlainCards.CARDS[1].duplicate(true)
	top.merge({"id": 502, "revealed": true}, true)
	base["piles"] = [[first, top], [], [], []]
	base["hand"] = []
	base["pending_pile_operation"] = "discardTop"
	# Cost/header, effect body, bottom-right border, exposed lower-card strip.
	for local in [Vector2(8, 8), Vector2(68, 100), Vector2(135, 190), Vector2(16, -12)]:
		game.battle_state = base.duplicate(true)
		game._show_battle()
		await process_frame
		await process_frame
		var file: Control = game.battle_pile_widgets[0]
		var preview: Control = file.drag_preview_widget
		var point: Vector2 = preview.get_global_transform_with_canvas() * Vector2(local)
		assert(file.contains_choice_point(point), "visible card point excluded: " + str(local))
		move_pointer(point)
		await process_frame
		assert(file._drop_guide_layers["hover_outline"].visible, "yellow hover missing: " + str(local))
		var focus: Control = game.get_node("BattleChoiceFocus")
		assert(focus.prompt_text == "버릴 파일을 선택하세요. (1회 남음)")
		assert(not focus._has_point(focus.get_global_transform_with_canvas().affine_inverse() * point), "dimmer blocks visible card")
		move_pointer(Vector2(10, 10))
		await process_frame
		assert(not file._drop_guide_layers["hover_outline"].visible, "hover remained after pointer left")
		move_pointer(point)
		click(point, true)
		await process_frame
		assert(game.battle_state["piles"][0].size() == 1, "card click did not discard file top: " + str(local))
		assert(game.battle_state["pending_pile_operation"] == "")
		click(point, false)
		await process_frame
		assert(game.battle_state["piles"][0].size() == 1, "release fired a second action")
	game.battle_state = rules.start_battle(deck, 50, {"hp": 100, "actions": [{}]}, 50,
		["eclipse", "gambit3", "firstSolitaire2"], 20, null, 17, true)
	game._show_battle()
	await process_frame
	game._end_turn()
	for draw in 4:
		while game.battle_draw_presentation.active:
			await process_frame
		await process_frame
		assert(game.has_node("BattleChoiceFocus") and game.active_battle_end_button.disabled)
		assert(game.battle_state.pending_draws == 4 - draw)
		var file: Control = game.battle_pile_widgets[0]
		var point: Vector2 = file.drag_preview_widget.get_global_rect().get_center()
		var top_id: int = game.battle_state.piles[0].back().id
		move_pointer(point)
		click(point, true)
		await process_frame
		click(point, false)
		await process_frame
		assert(game.battle_state.hand[draw].id == top_id)
	while game.battle_draw_presentation.active:
		await process_frame
	assert(not game.has_node("BattleChoiceFocus") and not game.active_battle_end_button.disabled)
	assert(game.battle_state.hand.size() == 10 and game.battle_state.temporary_solitaire_actions == 4)
	print("PASS: file-choice clicks, hover, dimmer pass-through, four Eclipse picks and Gambit bonus")
	game.queue_free()
	await process_frame
	quit()
