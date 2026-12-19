extends SceneTree

const Plain = preload("res://tests/fixtures/plain_battle_cards.gd")
const Area = preload("res://scripts/battle_enemy_target_area.gd")
const Layout = preload("res://scripts/battle_board_layout.gd").Layout

class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		_install_theme()
	func _process(_delta: float) -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var game := Game.new()
	root.add_child(game)
	var cards := []
	for i in 48:
		var card := Plain.CARDS[i % 2].duplicate(true)
		card.merge({"id": i + 100, "revealed": i < 9}, true)
		cards.append(card)
	var key := InputEventKey.new()
	key.keycode = KEY_F6
	key.pressed = true
	for count in [2, 1, 4, 6]:
		root.size = Vector2i(1280, 820)
		game.size = root.size
		var foes := []
		for i in count:
			foes.append({"name": "쥐", "hp": 12, "max_hp": 12, "actions": [{"damage": 4}]})
		game.run_state = {"deck": cards, "max_hp": 50, "position": Vector2i(10, 10)}
		game.battle_state = game.BattleRules.start_battle(cards, 50, {"enemies": foes}, 50)
		game.battle_state.hand = cards.slice(0, 2 if count == 2 else 9)
		game.battle_state.piles = []
		for i in (4 if count <= 2 else 8):
			var pile := cards.slice(10 + i * 4, 14 + i * 4 - (i % 2))
			pile.back().revealed = true
			if count == 2 and i == 3:
				pile.clear()
			game.battle_state.piles.append(pile)
		game._show_battle()
		for frame in 10:
			await process_frame
		var board = game.active_battle_play_area
		var state := game.battle_state.duplicate(true)
		var original: Rect2 = board.hand.get_global_rect()
		for mode in [Layout.DEFAULT, Layout.LEFT, Layout.BOTTOM, Layout.DEFAULT]:
			if mode != game.battle_layout_preview:
				key.keycode = KEY_F6 if mode == Layout.LEFT else KEY_F7
				game._input(key)
				for frame in 10:
					await process_frame
			assert(board.preview == mode and game.battle_state == state)
			if mode == Layout.DEFAULT:
				assert(board.hand.get_global_rect() == original)
			else:
				if mode == Layout.LEFT:
					assert(board.hand.get_global_rect().end.x < board.player.global_position.x)
				else:
					assert(board.enemies.get_global_rect().end.y <= board.files.global_position.y)
				assert(board.files.get_global_rect().end.y < board.hand.global_position.y)
				assert(board.player.get_global_rect().end.y < game.active_battle_energy_orb.global_position.y)
			var source: Vector2 = game.battle_hand_card_widgets[100].get_global_rect().get_center()
			if mode and DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../work/battle-%s-%d.png" % [Layout.keys()[mode], count]))
			for target in game.battle_enemy_widgets.values():
				var rect := Area.global_rect(target)
				if mode:
					assert(board.enemies.get_global_rect().encloses(rect))
				var payload := {"source": "hand", "kind": "battle-card", "card_id": 100}
				var hit := game.battle_keyboard_drag._enemy_drop_at(game, rect.get_center(), payload)
				assert(hit.get("control") == target)
				target._set_drag_highlight(false)
				if count == 2:
					print("split=", mode, " enemy=", target.target_index, " distance=", roundi(source.distance_to(rect.get_center())))
	print("PASS: battle split preview")
	quit()
