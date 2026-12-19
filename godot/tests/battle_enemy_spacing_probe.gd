extends SceneTree

const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")

const Catalog = preload("res://scripts/card_catalog.gd")
const Rules = preload("res://scripts/battle_rules.gd")
const Area = preload("res://scripts/battle_enemy_target_area.gd")
const FreeDrop = preload("res://scripts/battle_free_play_drop.gd")
const Badge = preload("res://scripts/battle_indicator_badge.gd")
const EnemyView = preload("res://scripts/battle_enemy_view.gd")

class Game extends "res://scripts/main.gd":
	var selected_events := 0
	func _ready() -> void:
		_install_theme()
	func _process(_delta: float) -> void:
		pass
	func _select_enemy_target(_index: int) -> void:
		selected_events += 1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var game := Game.new()
	root.add_child(game)
	var cards: Array = []
	for index in 64:
		var card: Dictionary = PlainCards.CARDS[index % 2].duplicate(true)
		card.merge({"id": 100 + index, "revealed": true}, true)
		cards.append(card)
	# Viewport, enemies, files and encounter region.
	for variant in [[Vector2i(1280, 850), 1, 4, 1], [Vector2i(1280, 850), 2, 4, 2], [Vector2i(1280, 850), 3, 8, 3],
		[Vector2i(1280, 850), 4, 4, 4], [Vector2i(1920, 1080), 6, 8, 5], [Vector2i(800, 600), 2, 4, 6],
		[Vector2i(2400, 1080), 2, 4, 7], [Vector2i(1280, 820), 2, 4, 0], [Vector2i(1280, 820), 2, 4, -1],
		[Vector2i(800, 600), 4, 4, 4], [Vector2i(1280, 820), 3, 4, 4],
		[Vector2i(1280, 820), 1, 7, 4], [Vector2i(800, 600), 1, 8, 4]]:
		root.size = variant[0]
		game.size = Vector2(variant[0])
		var enemies := []
		for index in variant[1]:
			enemies.append({"name": "쥐", "hp": 12, "max_hp": 12, "actions": [{"damage": 4, "player_weak_gain": 1}]})
		game.run_state = {"deck": cards, "max_hp": 50, "player_name": "배치 확인"}
		var region: int = variant[3]
		game.run_state.position = Vector2i(10, 10)
		game.run_state.encounter_position = Vector2i(10, region * game.MapRules.REGION_STRIDE + 10)
		game.battle_state = Rules.start_battle(cards, 50, {"enemies": enemies}, 50)
		if variant[1] >= 3:
			for index in variant[1]:
				var enemy: Dictionary = game.battle_state.enemies[index]
				enemy.name = "알집 바퀴" if index == 0 else "새끼 바퀴"
				enemy.weak = 4
				enemy.vulnerable = 4
				if variant[1] == 4 and index >= 2:
					enemy.actions = [{"damage": 6, "strength_gain": 2, "block_gain": 4, "player_vulnerable_gain": 2}]
		game.battle_state.hand = cards.slice(0, 4)
		var piles := []
		for index in variant[2]:
			piles.append(cards.slice(4 + index * 3, 7 + index * 3))
		game.battle_state.piles = piles
		game._show_battle()
		for frame in 8:
			await process_frame
		var background := game.get_node("BattleBackground") as TextureRect
		assert(background.size == game.size and background.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		assert(background.texture.resource_path == "res://assets/battle/region_%d.png" % maxi(region, 1))
		assert(background.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED)
		var board: Control = game.active_battle_play_area
		var files: Rect2 = board.files.get_global_rect()
		var rail: Rect2 = board.enemies.get_global_rect()
		var row_visual: Control = game.battle_pile_widgets[0].get_parent()
		var stars := game.active_battle_stars_container.get_global_rect()
		var energy := game.active_battle_energy_orb.get_global_rect()
		var end_turn := game.active_battle_end_button.get_global_rect()
		assert(game.active_battle_stars_container.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		assert(game.get_global_rect().encloses(stars) and not stars.intersects(row_visual.get_global_rect()))
		assert(is_equal_approx(energy.get_center().x, end_turn.get_center().x) and energy.end.y < end_turn.position.y)
		assert(stars.end.x < row_visual.global_position.x and stars.get_center().y > row_visual.global_position.y,
			"Stars must stay beside the first file, including seven- and eight-file battles")
		if variant[0].x == 800 and variant[2] == 8:
			game.battle_piles_scroll.scroll_horizontal = 80
			await process_frame
			assert(game.battle_piles_scroll.scroll_horizontal > 0)
			assert(stars == game.active_battle_stars_container.get_global_rect())
			assert(stars.end.x <= game.battle_piles_scroll.global_position.x)
			game.battle_piles_scroll.scroll_horizontal = 0
			await process_frame
		var visible_file_end := minf(files.end.x, row_visual.get_global_rect().end.x)
		assert(visible_file_end + 12.0 <= rail.position.x, "Visible files and enemy field must be horizontally separate")
		assert(is_equal_approx(files.position.x, board.global_position.x), "Files can extend left independently of the hand center")
		assert(files.get_center().x < board.get_global_rect().get_center().x)
		if variant[0].x == 1280 and variant[2] == 4:
			var row: Control = game.battle_pile_widgets[0].get_parent()
			assert(absf(row.get_global_rect().get_center().x - board.hand.get_global_rect().get_center().x) < 1.0,
				"When four files fit, center them with the hand instead of pinning them left")
		var squares: Array[Rect2] = []
		if variant[1] >= 3:
			_check_enemy_rows(game)
			var statuses := []
			for text in ["취약 4", "약화 14", "방어 55", "성장 1"]:
				statuses.append(Badge.status(text, text, true))
			EnemyView.refresh_statuses(game.battle_enemy_widgets[0], statuses)
			for frame in 8:
				await process_frame
			var badges: HFlowContainer = game.battle_enemy_widgets[0].get_meta("status_badges")
			assert(badges.get_line_count() == 1, "Four statuses should fit under one HP bar")
			for badge in badges.get_children():
				var icon: Control = badge.get_child(0)
				var count: Label = badge.get_child(1)
				assert(count.get_rect().end.is_equal_approx(badge.size))
				assert(count.position.x >= 0 and count.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT)
				assert(count.position.y > icon.get_rect().get_center().y and count.position.y < icon.get_rect().end.y)
			_check_enemy_rows(game)
			statuses.append(Badge.status("힘 12", "", true))
			EnemyView.refresh_statuses(game.battle_enemy_widgets[0], statuses)
			for frame in 8:
				await process_frame
			assert(badges.get_line_count() == 2, "The fifth status should wrap to a second row")
			_check_enemy_rows(game)
		for target in game.battle_enemy_widgets.values():
			var portrait: Control = target.get_meta("enemy_portrait")
			var intent_row: Control = portrait.get_node("EnemyIntentRow")
			var intent_description: Control = intent_row.get_node("EnemyIntentDescription")
			assert(intent_description.get_global_rect().end.y < portrait.get_global_rect().position.y,
				"Intent description must sit above the portrait, apart from current status icons")
			var attack := (intent_row.get_child(0) as Control).get_global_rect()
			var effects := intent_description.get_global_rect()
			if intent_row.vertical:
				assert(attack.end.y <= effects.position.y and absf(attack.get_center().x - effects.get_center().x) < 1.0)
			else:
				assert(attack.end.x <= effects.position.x and absf(attack.get_center().y - effects.get_center().y) < 1.0)
			var local := Area.local_rect(target)
			var square := Area.global_rect(target)
			assert(is_equal_approx(square.size.x, square.size.y))
			assert(square.position.x >= visible_file_end + 12.0)
			assert(target._has_point(local.get_center() + Vector2(Area.SIDE * 0.5 - 1, Area.SIDE * 0.5 - 1)))
			assert(not target._has_point(local.get_center() + Vector2(Area.SIDE * 0.5 + 1, 0)))
			var hp: Control = target.get_meta("enemy_hp_bar")
			var name_rect := (target.find_child("EnemyName", true, false) as Label).get_global_rect()
			var value_rect := (target.get_meta("enemy_hp_text") as Label).get_global_rect()
			assert(name_rect.end.y < hp.get_global_rect().position.y, "Enemy name should sit above HP")
			assert(value_rect.is_equal_approx(hp.get_global_rect()), "HP text should fill the bar")
			assert(not FreeDrop.contains_point(target, hp.get_global_rect().get_center()), "HP/labels cannot enlarge the targeting square")
			for other in squares:
				assert(not other.intersects(square), "Neighbor target squares must not overlap")
			squares.append(square)
		if variant[1] == 1:
			assert(absf(squares[0].get_center().x - rail.get_center().x) < 1.0,
				"A single enemy should sit in the center of the available field")
		if variant[1] == 1 and variant[2] == 4:
			var old_rail_center := board.global_position.x + board.size.x - clampf(board.size.x * 0.25, 200.0, 320.0) * 0.5 - 12.0
			assert(squares[0].get_center().x < old_rail_center - 20.0,
				"Spare file space should move the enemy away from the right edge")
		var first_target: Control = game.battle_enemy_widgets[0]
		var point := Area.global_rect(first_target).get_center()
		var motion := InputEventMouseMotion.new()
		motion.position = point
		root.push_input(motion, true)
		await process_frame
		var enemy_name := first_target.find_child("EnemyName", true, false) as Label
		assert(enemy_name.modulate.a == 1.0, "Enemy name should appear on portrait hover")
		var before := game.selected_events
		for down in [true, false]:
			var click := InputEventMouseButton.new()
			click.position = point
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			root.push_input(click, true)
		assert(game.selected_events == before + 1, "The portrait square must receive real clicks")
		point = first_target.get_meta("enemy_hp_bar").get_global_rect().get_center()
		motion.position = point
		root.push_input(motion, true)
		await process_frame
		assert(enemy_name.modulate.a == 1.0, "Enemy name should remain visible without hover")
		for down in [true, false]:
			var click := InputEventMouseButton.new()
			click.position = point
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			root.push_input(click, true)
		assert(game.selected_events == before + 1, "HP clicks must not select an enemy")
		if "--preview" in OS.get_cmdline_user_args() and variant[1] == 2 and variant[0].x == 1280:
			motion.position = Area.global_rect(first_target).get_center()
			root.push_input(motion, true)
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../work/battle-enemy-spacing.png"))
	game.queue_free()
	await process_frame
	print("PASS: regions 0-7, full-screen backgrounds, file/enemy spacing and precise nonoverlapping square targets")
	quit()


func _check_enemy_rows(game: Game) -> void:
	var resource_top := game.active_battle_energy_orb.get_global_rect().position.y
	for index in game.battle_enemy_widgets.size():
		var target: Control = game.battle_enemy_widgets[index]
		var badges: Control = target.get_meta("status_badges")
		var bottom := badges.get_global_rect().end.y
		assert(bottom < resource_top, "Status counts must clear the energy/star display")
		var intent: Control = target.get_meta("enemy_portrait").get_node("EnemyIntentRow")
		assert(intent.get_global_rect().position.y >= 60, "Enemy intent must clear the give-up button")
		if index >= 2:
			var above: Control = game.battle_enemy_widgets[index - 2]
			var previous: Control = above.get_meta("status_badges")
			var previous_bottom := previous.get_global_rect().end.y
			assert(previous_bottom + 4.0 <= intent.get_global_rect().position.y,
				"Status counts above must leave a gap before the next enemy's intent")
