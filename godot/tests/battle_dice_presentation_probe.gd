extends SceneTree

const Rules = preload("res://scripts/battle_rules.gd")
const Speed = preload("res://scripts/battle_animation_speed.gd")
const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")
const Catalog = preload("res://scripts/card_catalog.gd")

class AudioLog extends "res://scripts/game_audio.gd":
	var rolls := []
	func effect(sound: String) -> void:
		if sound.begins_with("dice_roll_"):
			rolls.append(sound)

class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		_install_theme()
	func _process(_delta: float) -> void:
		battle_play_queue.tick(self)
	func _save_run() -> bool:
		return true


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var full := {"dice": [5, 6, 7, 8, 9, 10], "deck_editions": ["ace"]}
	var trace := {}
	Rules.DiceRules.gain_die(full, 1, trace)
	assert(trace.is_empty())
	full.deck_editions.append("arcana")
	Rules.DiceRules.gain_die(full, 1, trace)
	assert(trace.dice_rolls == [20] and full.dice == [6, 7, 8, 9, 10, 1])
	root.size = Vector2i(1280, 820)
	var game := Game.new()
	var audio := AudioLog.new()
	game.game_audio = audio
	root.add_child(game)
	game.size = Vector2(1280, 820)
	var cards := []
	for template in Catalog.BASIC_CARDS + Catalog.SPECIAL_CARDS + Catalog.RARE_CARDS + PlainCards.CARDS:
		if template.get("effect") == "dice_bold_strike":
			var card: Dictionary = template.duplicate(true)
			card.merge({"id": 123, "revealed": true}, true)
			cards.append(card)
			break
	assert(cards.size() == 1)
	game.run_state = {"deck": cards, "max_hp": 50, "player_name": "probe"}
	var enemy := {"name": "target", "hp": 100, "max_hp": 100, "actions": [{"damage": 0}]}
	game.battle_state = Rules.start_battle(cards, 50, enemy, 50, ["openingRoll"], 10, null, 12345, true)
	var reference := {}
	var opened := Rules.draw_opening_hand(game.battle_state, reference)
	assert(reference.dice_rolls.size() == 3 and opened.dice.size() == 2)
	game._show_battle()
	await process_frame
	game._end_turn()
	for frame in 300:
		await process_frame
		if is_instance_valid(game.battle_dice_presentation):
			break
	var layer := game.battle_dice_presentation
	assert(is_instance_valid(layer) and layer.pending.size() == 3)
	layer.set_process(false)
	var kept := 0
	for index in 3:
		assert(layer.pending[index].face == reference.dice_rolls[index])
		if is_instance_valid(layer.pending[index].target):
			kept += 1
	assert(kept == 2)
	while game.battle_draw_presentation.active:
		await process_frame
	assert(game.battle_state.dice == opened.dice and game.battle_state.dice_random_state == opened.dice_random_state)
	assert(layer.skip_button.get_global_rect().get_center().is_equal_approx(game.size * 0.5 + Vector2(0, 86)))
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = layer.skip_button.get_global_rect().get_center()
		click.pressed = pressed
		root.push_input(click, true)
	assert(layer.pending.is_empty() and not layer.visible and game.battle_state.dice == opened.dice)
	assert(audio.rolls == ["dice_roll_1"])

	game.battle_state.dice = [10]
	game.battle_state.strength = 2
	game.battle_state.hand = cards.duplicate(true)
	game.battle_state.energy = 10
	game._show_battle()
	await process_frame
	await process_frame
	game.battle_play_queue.submit(game, 123, 0, {})
	assert(layer.visible and layer.pending.size() == 3 and game.battle_play_queue.busy)
	assert(game._battle_state_for_card_play().dice == [10, 8, 10, 15])
	layer.set_process(false)
	assert((layer.die.position + layer.die.pivot_offset).is_equal_approx(game.size * 0.5))
	while game.battle_play_queue.busy:
		await process_frame
	await process_frame
	await process_frame
	assert(game._battle_drop_available())
	var flow := game.find_child("BattlePlayerIndicators", true, false)
	assert(flow.get_child(0).size.y > 36)
	assert(flow.get_child(2).modulate.a == 1.0 and layer.pending[1].target == flow.get_child(3))
	for i in range(1, 5):
		var badge := flow.get_child(i)
		var icon: Control = badge.get_child(0)
		var label: Control = badge.get_child(1)
		assert(icon.get_global_rect().get_center().is_equal_approx(label.get_global_rect().get_center()))
	for face in [8, 10, 15]:
		var destination: Control = layer.pending[0].target
		layer._process(0.37)
		assert(layer.number.text == str(face) and is_zero_approx(layer.die.rotation))
		layer._process(0.329)
		var center := layer.die.get_global_transform() * layer.die.pivot_offset
		assert(center.distance_to(destination.get_global_rect().get_center()) < 1.0)
		layer._process(0.002)
		assert(destination.modulate.a == 1.0)
	assert(not layer.visible and game.battle_state.dice == [10, 8, 10, 15])
	assert(audio.rolls == ["dice_roll_1", "dice_roll_2", "dice_roll_3", "dice_roll_1"])
	for preset in Speed.IDS:
		Speed.select(preset)
		audio.rolls.clear()
		layer.enqueue([10])
		layer.enqueue([10])
		game._show_battle()
		assert(audio.rolls.size() == 1)
		assert(layer.pending[0].target != layer.pending[1].target)
		layer._process(Speed.seconds(0.71))
		assert(layer.pending.size() == 1)
		layer.skip()
		assert(audio.rolls.size() == 2)
	game.queue_free()
	await process_frame
	print("PASS: dice opening, skip, immediate feedback, alignment, duplicates, sequential flight and speed")
	quit()
