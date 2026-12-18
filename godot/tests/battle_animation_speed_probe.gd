extends SceneTree
const Speed = preload("res://scripts/battle_animation_speed.gd")
const Flights = preload("res://scripts/battle_card_flights.gd")
const Rules = preload("res://scripts/battle_rules.gd")
const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")
const Keyboard = preload("res://scripts/battle_keyboard_drag.gd")
class AudioLog extends "res://scripts/game_audio.gd":
	var played := []
	func effect(sound: String) -> void:
		played.append(sound)

class Game extends "res://scripts/main.gd":
	var settings := ConfigFile.new()
	var order := []
	func _ready() -> void:
		_install_theme()
	func _process(_delta: float) -> void:
		battle_play_queue.tick(self)
	func _save_settings() -> void:
		BattleSpeed.save_settings(settings)
		MotionSettings.save_settings(settings)
	func _save_run() -> bool:
		return true
	func _execute_card_play(card_id: int, origin: Dictionary = {}) -> void:
		order.append(card_id)
		await super._execute_card_play(card_id, origin)
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	root.size = Vector2i(1280, 820)
	Speed.load_settings(ConfigFile.new())
	assert(Speed.preset == "normal" and Speed.multiplier() == 1.0)
	assert(Keyboard.KEY_CLICK_GRACE_MS == 300 and Engine.time_scale == 1.0)
	var options_game := Game.new()
	options_game.screen_name = "map"
	root.add_child(options_game)
	options_game._open_map_settings()
	var speed_label: Label = options_game.map_settings_overlay.find_child("BattleAnimationSpeed", true, false)
	var next: Button = options_game.map_settings_overlay.find_child("NextSpeed", true, false)
	assert(speed_label.text == "x1.0")
	for index in [1, 2, 0, 1, 2]:
		next.pressed.emit()
		assert(speed_label.text == ["x1.0", "x1.5", "x2.0"][index])
		assert(Speed.preset == Speed.IDS[index])
		assert(options_game.settings.get_value("game", "battle_animation_speed") == Speed.IDS[index])
	var flash: Button = options_game.map_settings_overlay.find_child("HitFlash", true, false)
	flash.button_pressed = false
	assert(options_game.settings.get_value("game", "hit_flash") == false)
	options_game.battle_turn_presentation.player_hurt(options_game)
	assert(options_game.battle_turn_presentation.hit_flash == null)
	flash.button_pressed = true
	options_game.battle_turn_presentation.player_hurt(options_game)
	if not options_game.battle_draw_presentation._reduced_motion():
		assert(is_instance_valid(options_game.battle_turn_presentation.hit_flash))
	var path := "res://../work/battle-speed-settings-probe.cfg"
	assert(options_game.settings.save(path) == OK)
	var restored := ConfigFile.new()
	assert(restored.load(path) == OK)
	Speed.select("normal")
	Speed.load_settings(restored)
	assert(Speed.preset == "very_fast")
	options_game.queue_free()
	await process_frame
	var reference_pose := Vector2.ZERO
	var results := []
	for index in range(3):
		Speed.select(Speed.IDS[index])
		var rate: float = Speed.MULTIPLIERS[index]
		assert(is_equal_approx(Speed.seconds(0.3), 0.3 / rate))
		var target := Control.new()
		target.size = Vector2(100, 140)
		target.position = Vector2(400, 400)
		root.add_child(target)
		var layer := Flights.new()
		root.add_child(layer)
		layer.configure([{"card": {}, "target": target, "source_rect": Rect2(20, 20, 100, 140)}], func(_card): return Control.new())
		layer.play()
		layer.set_process(false)
		assert(layer._flights.size() == 1 and layer._flights[0].duration == 300.0)
		layer._process(0.1 / rate)
		var pose: Vector2 = layer._flights[0].ghost.global_position
		if index == 0:
			reference_pose = pose
		else:
			assert(pose.is_equal_approx(reference_pose), "Speed must change time, preserving the exact flight path")
		layer._process(0.19 / rate)
		assert(layer._running)
		layer._process(0.02 / rate)
		assert(not layer._running and is_equal_approx(target.modulate.a, 1.0))
		layer.queue_free()
		target.queue_free()
		var cards := []
		for c in range(3):
			var card: Dictionary = PlainCards.CARDS[1 if c == 0 else 0].duplicate(true)
			card.merge({"id": 100 + c, "revealed": true}, true)
			cards.append(card)
		var game := Game.new()
		root.add_child(game)
		game.size = Vector2(1280, 820)
		game.run_state = {"deck": cards, "max_hp": 50, "player_name": "probe"}
		game.battle_state = Rules.start_battle(cards, 50, {"name": "target", "hp": 100, "max_hp": 100, "actions": [{"damage": 0}]}, 50)
		game.battle_state.hand = cards.duplicate(true)
		game.battle_state.piles = [[], []]
		game.battle_state.energy = 3
		game._show_battle()
		await process_frame
		await process_frame
		var started := Time.get_ticks_msec()
		for c in range(3):
			game._on_battle_card_dropped({"kind": "battle-card", "source": "hand", "card_id": 100 + c}, "center" if c == 0 else "enemy", -1 if c == 0 else 0)
		for frame in range(600):
			await process_frame
			if not game.battle_play_queue.busy and game.battle_play_queue.entries.is_empty():
				break
		assert(not game.battle_play_queue.busy and game.battle_play_queue.entries.is_empty())
		assert(game.order == [100, 101, 102])
		var result := [game.battle_state.enemies[0].hp, game.battle_state.energy, game.battle_state.player_block]
		assert(result == [88, 0, 5], "Presentation speed must not change damage, energy or block")
		results.append(result)
		print("Battle speed ", Speed.IDS[index], ": queue completed in ", Time.get_ticks_msec() - started, "ms; state ", result)
		game.queue_free()
		await process_frame
	assert(results[0] == results[1] and results[1] == results[2])
	await _check_opening_enemy_effects()
	await _check_refill_draw()
	Speed.select("invalid")
	assert(Speed.preset == "normal")
	print("PASS: defaults, selector, settings roundtrip, 1x/1.5x/2x flight timing, FIFO combat results and unchanged input grace")
	quit()


func _check_opening_enemy_effects() -> void:
	var game := Game.new()
	root.add_child(game)
	game.size = Vector2(1280, 820)
	game.run_state = {"max_hp": 50, "player_name": "probe"}
	var rare := {"id": 777, "name": "희귀 카드", "rarity": "rare", "effect": "strike", "cost": 1, "value": 8}
	var filler: Dictionary = PlainCards.CARDS[0].duplicate(true)
	filler["id"] = 778
	var confiscations: Array = []
	game.battle_state = Rules.start_battle([rare, filler], 50, {"enemies": [
		{"name": "압수관", "hp": 100, "confiscates_rare": true, "actions": [{"damage": 0}]},
		{"name": "봉인 파수꾼", "hp": 100, "seals_pile": true, "actions": [{"damage": 0}]},
	]}, 50, [], 10, null, 123456, true, confiscations)
	assert(confiscations.size() == 1 and confiscations[0].card.id == 777)
	assert(game.battle_state.enemies[0].confiscated_cards[0].id == 777)
	assert(game.battle_state.piles[0].size() == 1 and Rules.sealed_file_indexes(game.battle_state) == [0])
	game.battle_draw_presentation.begin_confiscations(game, confiscations, 0.89)
	assert(game.battle_draw_presentation.active and not game._battle_drop_available())
	var saw_flight := false
	for _frame in range(180):
		await process_frame
		var layer = game.battle_draw_presentation.active_flights
		if is_instance_valid(layer) and not layer._flights.is_empty():
			var flight: Dictionary = layer._flights[0]
			var target: Control = game.battle_enemy_widgets[0]
			var center: Vector2 = layer.get_global_transform_with_canvas() * (flight.to * (flight.ghost.size * 0.5))
			assert(center.is_equal_approx(target.get_global_rect().get_center()))
			saw_flight = true
		if not game.battle_draw_presentation.active:
			break
	assert(saw_flight and not game.battle_draw_presentation.active)
	assert(game.battle_state.opening_draw_pending and game._battle_drop_available())
	var marker = game.battle_pile_widgets[0].get_node("BattleFileDiscardWarning")
	assert(marker.sealed and marker.discard_count == 0)
	_assert_no_draw_lights(game)
	game.battle_state.enemies[1].hp = 0
	game._show_battle()
	assert(not game.battle_pile_widgets[0].has_node("BattleFileDiscardWarning"))
	_assert_no_draw_lights(game)
	game._end_turn()
	await _check_draw_flight(game, filler.id)
	assert(game.battle_state.hand.size() == 1)
	game.queue_free()
	await process_frame


func _check_refill_draw() -> void:
	var game := Game.new()
	var audio := AudioLog.new()
	game.game_audio = audio
	root.add_child(game)
	game.size = Vector2(1280, 820)
	game.run_state = {"max_hp": 50, "player_name": "probe"}
	var first: Dictionary = PlainCards.CARDS[0].duplicate(true)
	first.merge({"id": 810, "revealed": true}, true)
	var refill: Dictionary = first.duplicate(true)
	refill["id"] = 811
	game.battle_state = Rules.start_battle([first, refill], 50,
		{"name": "target", "hp": 100, "actions": [{"damage": 0}]}, 50)
	game.battle_state.hand = []
	game.battle_state.piles = [[first], [], []]
	game.battle_state.discard = [refill]
	game._show_battle()
	game._end_turn()
	var saw_pause := false
	var saw_turn := false
	for frame in 600:
		await process_frame
		if game.has_node("BattleTurnBanner"):
			var banner := game.get_node("BattleTurnBanner") as ColorRect
			assert(banner.size.x == game.size.x and banner.size.y == 88)
			assert(banner.color == Color("#16171a", 0.84))
			var labels := banner.get_child(0)
			assert(labels.get_child(0).get_theme_font("font") == game.battle_card_cost_font)
			assert(labels.get_child(0).get_theme_color("font_color") == Color("#e7e6e2"))
			assert(labels.get_child(1).get_theme_color("font_color") == Color("#e5c76a"))
			assert(labels.get_combined_minimum_size().y <= banner.size.y)
			assert(banner.get_child(0).get_child(0).text == "내 턴")
			assert(banner.get_child(0).get_child(1).text == "2턴")
			saw_turn = true
		if game.has_node("BattlePileClearNotice"):
			assert(audio.played.count("pile_clear") == 1)
			var flight := game.get_node("BattleClearFlights")
			_assert_no_draw_lights(game)
			assert(flight.get_child_count() == 1 and not flight.get_child(0).has_node("DrawOpportunityLight"))
			assert(flight.get_child(0).get_global_rect().get_center().y > game.size.y * 0.55)
			assert(game.battle_state.hand.is_empty())
			saw_pause = true
		if not game.battle_turn_resolving and not game.battle_draw_presentation.active:
			break
	assert(saw_turn and saw_pause)
	assert(audio.played.count("pile_snap") == 1)
	assert(audio.played.find("pile_clear") < audio.played.find("pile_snap"))
	if DisplayServer.accessibility_should_reduce_animation() == 1:
		assert(not audio.played.has("pile_sweep"))
	else:
		assert(audio.played.count("pile_sweep") == 1)
		assert(audio.played.find("pile_clear") < audio.played.find("pile_sweep"))
		assert(audio.played.find("pile_sweep") < audio.played.find("pile_snap"))
	assert(audio.played.count("pile_clear") == 1 and not audio.played.has("victory"))
	assert(game.battle_state.refill_draw_files == [0, 1, 2] and game._battle_drop_available())
	assert(game.battle_state.piles[0].back().id == first.id and game.battle_state.hand.is_empty())
	_assert_no_draw_lights(game)
	assert(game.active_battle_end_button.text == "카드 뽑기")
	var draw_focus := game.get_node("BattleChoiceFocus") as Control
	assert(draw_focus.get_node("BattleChoiceDimmer").visible)
	assert(draw_focus.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	game._on_battle_card_dropped(Rules.SolitaireRules.file_payload(game.battle_state, 0, 1), "file", 1)
	assert(game.battle_state.piles[1].back().id == first.id)
	_assert_no_draw_lights(game)
	game._end_turn()
	await _check_draw_flight(game, first.id)
	assert(game.battle_state.hand.size() == 2 and game.active_battle_end_button.text == "2턴 종료")
	assert(not game.has_node("BattleChoiceFocus"))
	game.queue_free()
	await process_frame
	print("PASS: CLEAR preparation and card flights without draw lights")


func _assert_no_draw_lights(game: Game) -> void:
	for pile in game.battle_pile_widgets:
		assert(not pile.has_node("DrawOpportunityLight"))


func _check_draw_flight(game: Game, source_id: int) -> void:
	var saw_flight := false
	for _frame in range(480):
		await process_frame
		_assert_no_draw_lights(game)
		var layer = game.battle_draw_presentation.active_flights
		if is_instance_valid(layer) and layer.name == "BattleDrawFlights":
			for flight in layer._flights:
				assert(not flight.ghost.has_node("DrawOpportunityLight"))
				if flight.target == game.battle_hand_card_widgets.get(source_id):
					saw_flight = true
		if not game.battle_turn_resolving and not game.battle_draw_presentation.active:
			break
	assert(saw_flight)
