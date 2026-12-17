extends SceneTree

const Battle = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")

class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		_install_theme()
		set_process(false)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 820)
	var game := Game.new()
	root.add_child(game)
	game.size = root.size
	var smuggle := Catalog._make_card(Catalog.SMUGGLE, 1)
	var inventory := [Catalog.create_gate_key(10), Catalog.create_egg(11)]
	var deck := [smuggle]
	game.run_state = {"deck": deck, "max_hp": 70, "player_name": "probe", "inventory_cards": inventory}
	var enemy := {"name": "적", "hp": 100, "max_hp": 100, "actions": [{"damage": 0}]}
	for keyboard in [false, true]:
		game.battle_state = Battle.start_battle(deck, 70, enemy, 70, [], 20, null, 43, false, null, inventory)
		game.battle_state.hand.append(Catalog.create_god_heart(2))
		game._show_battle()
		await process_frame
		await process_frame
		await game._execute_card_play(1)
		await process_frame
		await process_frame
		assert(game.has_node("BattleChoiceFocus") and game.active_battle_end_button.disabled)
		assert(game.battle_hand_card_widgets.keys() == [10, 11])
		var chosen := 11 if keyboard else 10
		if keyboard:
			var key := InputEventKey.new()
			key.keycode = KEY_2
			key.pressed = true
			root.push_input(key, true)
		else:
			var widget: Control = game.battle_hand_card_widgets[chosen]
			var point := widget.get_global_transform_with_canvas() * (widget.size * 0.5)
			for pressed in [true, false]:
				var click := InputEventMouseButton.new()
				click.position = point
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = pressed
				root.push_input(click, true)
				await process_frame
		while game.battle_draw_presentation.active:
			await process_frame
		await process_frame
		assert(game.battle_state.pending_smuggle == 0 and not game.has_node("BattleChoiceFocus"))
		assert(game.battle_hand_card_widgets.keys() == [2, chosen] and not game.active_battle_end_button.disabled)
		assert(game.run_state.inventory_cards == inventory)
	game.free()
	print("PASS: smuggle in the hand fan, click and number selection, original hand restored")
	quit()
