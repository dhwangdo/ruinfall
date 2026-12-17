extends SceneTree

const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")

const Catalog = preload("res://scripts/card_catalog.gd")
const Rules = preload("res://scripts/battle_rules.gd")

class Game extends "res://scripts/main.gd":
	var order: Array[int] = []
	func _ready() -> void:
		_install_theme()
	func _process(_delta: float) -> void:
		battle_play_queue.tick(self)
	func _execute_card_play(card_id: int, origin: Dictionary = {}) -> void:
		order.append(card_id)
		await super._execute_card_play(card_id, origin)


func _init() -> void:
	run.call_deferred()


func setup(cards: Array, energy: int) -> Game:
	var game := Game.new()
	root.add_child(game)
	game.size = Vector2(1280, 820)
	game.run_state = {"deck": cards, "max_hp": 50, "player_name": "probe"}
	game.battle_state = Rules.start_battle(cards, 50,
		{"name": "target", "hp": 100, "max_hp": 100, "actions": [{"damage": 0}]}, 50)
	game.battle_state["enemies"].append(game.battle_state["enemies"][0].duplicate(true))
	game.battle_state["hand"] = cards.duplicate(true)
	game.battle_state["piles"] = [[], []]
	game.battle_state["energy"] = energy
	game._show_battle()
	return game


func card(template: Dictionary, id: int) -> Dictionary:
	var result := template.duplicate(true)
	result.merge({"id": id, "revealed": true}, true)
	return result


func enqueue(game: Game, id: int, target: int) -> void:
	game._on_battle_card_dropped({"kind": "battle-card", "source": "hand", "card_id": id},
		"enemy" if target >= 0 else "center", target)


func settled(game: Game) -> void:
	for frame in 600:
		await process_frame
		if not game.battle_play_queue.busy and game.battle_play_queue.entries.is_empty():
			return
	assert(false, "queue failed to settle")


func run() -> void:
	create_timer(25.0).timeout.connect(func() -> void: quit(2))
	root.size = Vector2i(1280, 820)
	var cards := [card(PlainCards.CARDS[1], 100), card(PlainCards.CARDS[0], 101),
		card(PlainCards.CARDS[0], 102)]
	var game := setup(cards, 3)
	await process_frame
	await process_frame
	enqueue(game, 100, -1)
	await process_frame
	assert(game.battle_play_queue.busy and game.battle_draw_presentation.active)
	assert(game._battle_drop_available(), "presentation must accept next input")
	enqueue(game, 101, 0)
	enqueue(game, 101, 0)
	assert(game.battle_play_queue.entries.size() == 1, "duplicate or lost queued input")
	assert(game.battle_state["enemies"][0]["hp"] == 100, "queued card resolved early")
	var next_card: Control = game.battle_hand_card_widgets[102]
	assert(next_card.mouse_filter != Control.MOUSE_FILTER_IGNORE, "hand is locked")
	assert(not next_card.drag_payload.is_empty(), "next card cannot start drag")
	assert(game._can_begin_card_play(game._battle_hand_card(102)))
	game.battle_keyboard_drag._select(game, 102)
	assert(root.gui_is_dragging(), "keyboard could not hold next card during use")
	var preview: Control = next_card.active_drag_preview
	await settled(game)
	await process_frame
	await process_frame
	assert(game.order == [100, 101] and game.battle_state.player_block == 5)
	assert(game.battle_card_presentation.view_hp(0, game.battle_state.enemies[0].hp) == 94, "hit stalled while aiming")
	assert(root.gui_is_dragging() and is_instance_valid(preview), "view rebuild destroyed held card")
	assert(game.battle_hand_card_widgets[102].active_drag_preview == preview)
	assert(not game.battle_keyboard_drag.capture_origin(game).is_empty())
	await create_timer(preload("res://scripts/battle_drop_button.gd").HAND_FILE_DROP_LOCK_SEC + 0.1).timeout
	var file: Control = game.battle_pile_widgets[0]
	assert(file._can_drop_data(file.size * 0.5, root.gui_get_drag_data()), "file did not rearm after the queue drained")
	var target := preload("res://scripts/battle_enemy_target_area.gd").global_rect(game.battle_enemy_widgets[1])
	game.battle_keyboard_drag._commit_or_cancel(game, target.get_center())
	await settled(game)
	assert(game.order == [100, 101, 102], "not FIFO")
	assert(game.battle_state["enemies"][0]["hp"] == 94)
	assert(game.battle_state["enemies"][1]["hp"] == 94, "target was not stored per request")
	assert(game.battle_state["energy"] == 0)
	assert(game.battle_state["player_block"] == 5)
	game.queue_free()
	await process_frame
	print("PASS: live input during presentation, FIFO, duplicate rejection, independent targets")

	game = setup(cards, 2)
	await process_frame
	await process_frame
	enqueue(game, 100, -1)
	enqueue(game, 101, 0)
	enqueue(game, 102, 1)
	await settled(game)
	assert(game.order == [100, 101], "unaffordable card executed")
	assert(game.battle_state["energy"] == 0)
	assert(not game._battle_hand_card(102).is_empty(), "cancelled card left hand")
	assert(not game.battle_hand_card_widgets[102].drag_payload.is_empty())
	await process_frame
	assert(not game.active_battle_end_button.disabled, "empty queue left end-turn locked")
	game.queue_free()
	await process_frame
	print("PASS: execution-time energy revalidation and cancelled-card input restoration")

	game = setup(cards, 3)
	await process_frame
	await process_frame
	enqueue(game, 100, -1)
	enqueue(game, 101, 0)
	enqueue(game, 102, 1)
	# The first action's final state is authoritative when the next intent runs.
	game.battle_draw_presentation.pending_final_state["enemies"][0]["hp"] = 0
	await settled(game)
	assert(game.order == [100, 102], "queued attack retargeted a dead enemy")
	assert(not game._battle_hand_card(101).is_empty())
	assert(game.battle_state["enemies"][1]["hp"] == 94)
	game.queue_free()
	await process_frame
	print("PASS: dead targets cancel without silently choosing another enemy")

	var choice_cards := [card(PlainCards.CARDS[1], 200), card(PlainCards.HAND_DISCARD_BLOCK, 201),
		card(PlainCards.CARDS[0], 202), card(PlainCards.CARDS[1], 203)]
	game = setup(choice_cards, 4)
	await process_frame
	await process_frame
	enqueue(game, 200, -1)
	enqueue(game, 201, -1)
	enqueue(game, 202, 0)
	game.battle_keyboard_drag._select(game, 203)
	assert(root.gui_is_dragging())
	for frame in 300:
		await process_frame
		if not game.battle_play_queue.busy and int(game.battle_state.get("pending_discard_count", 0)) > 0:
			break
	assert(game.order == [200, 201], "queue skipped mandatory discard selection")
	assert(game.battle_state.get("pending_discard_count", 0) == 1)
	assert(game.battle_play_queue.entries.size() == 1)
	assert(not root.gui_is_dragging(), "held card blocked mandatory discard")
	game._discard_for_pending_play(203)
	await settled(game)
	assert(game.order == [200, 201, 202], "queue did not resume after selection")
	assert(game.battle_state["player_block"] == 13)
	game.queue_free()
	await process_frame
	print("PASS: mandatory discard pauses FIFO and resumes after player selection")
	await _check_dice_use_and_queue()
	quit()


func _check_dice_use_and_queue() -> void:
	var critical := Catalog.SPECIAL_CARDS.filter(func(blueprint): return blueprint.effect == "dice_critical")[0] as Dictionary
	var collapse := Catalog.SPECIAL_CARDS.filter(func(blueprint): return blueprint.effect == "dice_collapse_ray")[0] as Dictionary
	var game := setup([card(PlainCards.CARDS[1], 300), card(critical, 301), card(collapse, 302)], 3)
	await process_frame
	await process_frame
	var untargeted := {"kind": "battle-card", "source": "hand", "card_id": 301}
	var targeted := {"kind": "battle-card", "source": "hand", "card_id": 302}
	assert(not game._is_valid_battle_drop(untargeted, "center", -1))
	assert(not game._is_valid_battle_drop(targeted, "enemy", 0))
	assert(game._is_valid_battle_drop(targeted, "file", 0))
	enqueue(game, 301, -1)
	assert(game.order.is_empty() and game.battle_play_queue.entries.is_empty())

	game.battle_state.dice = [17]
	assert(game._is_valid_battle_drop(untargeted, "center", -1))
	assert(game._is_valid_battle_drop(targeted, "enemy", 0))
	enqueue(game, 300, -1)
	enqueue(game, 301, -1)
	enqueue(game, 302, 0)
	assert(game.battle_play_queue.entries.size() == 2)
	await settled(game)
	assert(game.order == [300, 301], "The second card cannot spend the die used by the first")
	assert(game.battle_state.dice.is_empty() and game.battle_state.double_next_attack_damage)
	assert(game.battle_state.enemies[0].hp == 100 and not game._battle_hand_card(302).is_empty())
	assert(not game.battle_hand_card_widgets[302].drag_payload.is_empty())
	game.queue_free()
	await process_frame
	print("PASS: dice requirements block play drops and revalidate queued cards")
