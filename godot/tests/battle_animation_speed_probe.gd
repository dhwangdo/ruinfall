extends SceneTree
const Speed = preload("res://scripts/battle_animation_speed.gd")
const Flights = preload("res://scripts/battle_card_flights.gd")
const Rules = preload("res://scripts/battle_rules.gd")
const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")
const Keyboard = preload("res://scripts/battle_keyboard_drag.gd")
class AudioLog extends "res://scripts/game_audio.gd":
	var played := []
	func play_pile_stop(_skip_seconds: float) -> void:
		played.append("pile_stop")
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
	assert(Speed.preset == "normal" and Speed.multiplier() == 1.5)
	assert(Keyboard.KEY_CLICK_GRACE_MS == 300 and Engine.time_scale == 1.0)
	var options_game := Game.new()
	options_game.screen_name = "map"
	root.add_child(options_game)
	options_game._open_map_settings()
	var speed_label: Label = options_game.map_settings_overlay.find_child("BattleAnimationSpeed", true, false)
	var next: Button = options_game.map_settings_overlay.find_child("NextSpeed", true, false)
	assert(speed_label.text == "x1.0")
	for index in [3, 4, 5, 6, 0, 1, 2, 3, 4, 5, 6]:
		next.pressed.emit()
		assert(speed_label.text == ["x0.5", "x0.75", "x1.0", "x1.25", "x1.5", "x1.75", "x2.0"][index])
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
	for index in Speed.IDS.size():
		Speed.select(Speed.IDS[index])
		var rate := 1.5 * (0.5 + index * 0.25)
		assert(is_equal_approx(Speed.seconds(0.3), 0.3 / rate))
		var target := Control.new()
		target.size = Vector2(100, 140)
		target.position = Vector2(400, 400)
		root.add_child(target)
		var layer := Flights.new()
		root.add_child(layer)
		var arrivals := []
		layer.hand_cue_due.connect(func(id: int): arrivals.append(id))
		layer.configure([{"card": {}, "hand_card_id": 17, "target": target, "source_rect": Rect2(20, 20, 100, 140)}], func(_card): return Control.new())
		layer.play()
		layer.set_process(false)
		assert(layer._flights.size() == 1 and layer._flights[0].duration == 300.0)
		layer._process(0.05 / rate)
		var early_pose: Transform2D = layer._flights[0].ghost.get_transform()
		layer._process(0.05 / rate)
		var pose: Vector2 = layer._flights[0].ghost.global_position
		if index == 0:
			reference_pose = pose
		else:
			assert(pose.is_equal_approx(reference_pose), "Speed must change time, preserving the exact flight path")
		layer._process(0.20 / rate - 0.060)
		assert(arrivals.is_empty())
		layer._process(0.002)
		assert(arrivals == [17])
		layer._process(0.058 - 0.01 / rate)
		assert(layer._running)
		layer._process(0.02 / rate)
		assert(not layer._running and is_equal_approx(target.modulate.a, 1.0))
		assert(arrivals == [17])
		var right := Control.new()
		root.add_child(right)
		right.size = target.size
		right.position = target.position + Vector2(180, 0)
		arrivals.clear()
		layer.configure([
			{"card": {}, "hand_card_id": 18, "target": target, "source_rect": Rect2(20, 20, 100, 140)},
			{"card": {}, "hand_card_id": 19, "target": right, "source_rect": Rect2(200, 20, 100, 140)},
		], func(_card): return Control.new())
		layer.play()
		assert(arrivals == [18])
		var gap := minf(0.075, 0.350 / rate - 0.059)
		layer._process(gap - 0.001)
		assert(arrivals == [18])
		layer._process(0.002)
		assert(arrivals == [18, 19])
		layer._process(0.35 / rate)
		assert(not layer._running and arrivals == [18, 19])
		layer.configure([
			{"card": {}, "target": target, "source_rect": Rect2(20, 20, 100, 140)},
			{"card": {}, "target": right, "source_rect": Rect2(200, 20, 100, 140)},
		], func(_card): return Control.new())
		var peaks := []
		layer.stop_cue_due.connect(func(skip: float):
			assert(skip >= 0.0 and skip < 0.079)
			peaks.append(layer._elapsed_ms / rate + 78.85 - skip * 1000.0)
		)
		layer.play(0.60)
		var first: Control = layer.get_child(0)
		var second: Control = layer.get_child(1)
		var start := first.position
		layer._process(0.05 / rate)
		assert(first.get_transform().is_equal_approx(early_pose))
		layer._process((layer._brake_ms - 50.0) / (1000.0 * rate))
		assert(first.position.distance_to(start.lerp(target.position, 0.70)) < 0.1)
		layer._process(0.035 / rate)
		var middle := layer._interpolate_pose(layer._flights[0].from, layer._flights[0].to, 0.65)
		assert(absf(rad_to_deg(first.rotation - middle.x.angle()) - 1.5) < 0.01)
		assert((first.get_transform() * (first.size * 0.5)).distance_to(middle * (first.size * 0.5)) < 0.1)
		layer._process(0.014 / rate)
		assert(peaks.size() == 1 and absf(peaks[0] - (layer._brake_ms + 50.0) / rate) < 0.1)
		layer._process(0.002 / rate)
		assert(layer._running)
		assert(second.position.distance_to((start + Vector2(180, 0)).lerp(right.position, 0.70)) < 0.5)
		layer._process(0.020 / rate)
		assert(layer._running and first.position.is_equal_approx(start.lerp(target.position, 0.60)))
		layer._process(0.05 / rate)
		assert(peaks.size() == 1)
		assert(not layer._running and first.position.is_equal_approx(start.lerp(target.position, 0.60)))
		assert(second.position.is_equal_approx(first.position + Vector2(180, 0)))
		right.queue_free()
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
	assert(results.count(results[0]) == Speed.IDS.size())
	await _check_opening_enemy_effects()
	_check_deal_order()
	await _check_refill_draw()
	Speed.select("invalid")
	assert(Speed.preset == "normal")
	print("PASS: defaults, selector, settings roundtrip, flight timing at all seven speeds, FIFO combat results and unchanged input grace")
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
		{"name": "표시 테스트", "hp": 100, "seals_pile": true, "actions": [{"damage": 0}]},
	]}, 50, [], 10, null, 123456, true, confiscations)
	assert(confiscations.size() == 1 and confiscations[0].card.id == 777)
	assert(game.battle_state.enemies[0].confiscated_cards[0].id == 777)
	assert(game.battle_state.piles[0].size() == 1 and Rules.sealed_file_indexes(game.battle_state).is_empty())
	# Exercise the marker independently of the encounter roster.
	game.battle_state.enemies[1].merge({"sealed_turn": 1, "sealed_pile_index": 0}, true)
	game.battle_draw_presentation.begin_opening(game, confiscations, 0.89)
	if DisplayServer.accessibility_should_reduce_animation() != 1:
		var opening_file = game.battle_pile_widgets[0]
		assert(opening_file.file_drag_previews[0].modulate.a == 0.0)
		await process_frame
		await process_frame
		var back := opening_file.get_node("RevealBack") as Control
		var start := back.position
		assert(start.x < 0.0 and start.y < 0.0)
		assert(opening_file.drag_preview_widget.modulate.a == 0.0)
		for frame in 60:
			await process_frame
			if not is_instance_valid(back):
				break
			assert(opening_file.drag_preview_widget.modulate.a == 0.0)
			if back.scale.x < 1.0:
				assert(back.position.is_zero_approx())
		assert(not is_instance_valid(back) and opening_file.drag_preview_widget.modulate.a == 1.0)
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


func _check_deal_order() -> void:
	var game := Game.new()
	var draw = game.battle_draw_presentation
	var piles := [[{"id": 1}, {"id": 4}], [{"id": 2}], [], [{"id": 3}, {"id": 5}]]
	game.battle_state = {"piles": piles}
	for pile in piles:
		var button = preload("res://scripts/battle_drop_button.gd").new()
		game.add_child(button)
		game.battle_pile_widgets.append(button)
		for card in pile:
			var widget := Control.new()
			widget.set_meta("id", card.id)
			button.add_child(widget)
			button.file_drag_previews[button.file_drag_previews.size()] = widget
	var ids := func(widget): return widget.get_meta("id")
	assert(draw._deal_order(game).map(ids) == [1, 4, 2, 3, 5])
	assert(draw._deal_order(game, [piles[0][1], piles[3][0], piles[0][0]]).map(ids) == [1, 4, 3])
	assert(draw._deal_order(game, piles[3] + piles[1] + piles[0]).map(ids) == [1, 4, 2, 3, 5])
	game.free()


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
	var second_refill := refill.duplicate(true)
	second_refill.id = 812
	if DisplayServer.accessibility_should_reduce_animation() != 1:
		game.battle_state.piles = [[first], [refill], []]
		game.battle_draw_presentation.begin_opening(game, [], game.PILE_CARD_SCALE)
		var overlap := false
		for frame in 120:
			await process_frame
			if not game.battle_draw_presentation.active:
				break
			var left := game.battle_pile_widgets[0].get_node_or_null("RevealBack") as Control
			var right := game.battle_pile_widgets[1].get_node_or_null("RevealBack") as Control
			if left and right and not left.position.is_zero_approx() and right.modulate.a > 0.0:
				assert(left.modulate.a == 1.0)
				overlap = true
		assert(overlap and not game.battle_draw_presentation.active)
		assert(audio.played.count("pile_deal") == 2)
		audio.played.clear()
		game.battle_state.piles = [[first], [], []]
	game.battle_state.discard = [refill, second_refill]
	await game.battle_draw_presentation.begin_opening(game, [], game.PILE_CARD_SCALE)
	assert(not game.battle_draw_presentation.active and game._battle_drop_available())
	assert(audio.played.count("pile_deal") == (0 if DisplayServer.accessibility_should_reduce_animation() == 1 else 1))
	var opening = game.battle_pile_widgets[0]
	assert(is_zero_approx(opening.drag_preview_widget.position.x))
	if DisplayServer.accessibility_should_reduce_animation() != 1:
		await _check_refill_top(game, first)
	audio.played.clear()
	game._end_turn()
	var saw_pause := false
	var saw_stop := false
	var saw_refill := false
	var saw_overlap := false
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
		if audio.played.has("pile_stop") and not audio.played.has("pile_clear"):
			var stopped := game.get_node("BattleClearFlights") as Flights
			assert(not game.has_node("BattlePileClearNotice"))
			if stopped._running:
				saw_stop = true
		if game.has_node("BattlePileClearNotice"):
			assert(audio.played.count("pile_clear") == 1)
			var flight := game.get_node("BattleClearFlights")
			var notice := game.get_node("BattlePileClearNotice") as Control
			var files := game.battle_pile_widgets[0].get_global_rect().merge(game.battle_pile_widgets[-1].get_global_rect())
			assert(notice.get_global_rect().get_center().distance_to(files.get_center()) < 1.0)
			assert(notice.get_global_rect().end.y <= flight.get_child(0).global_position.y)
			_assert_no_draw_lights(game)
			assert(flight.get_child_count() == 1 and not flight.get_child(0).has_node("DrawOpportunityLight"))
			assert(flight.get_child(0).get_global_rect().get_center().y > game.size.y * 0.55)
			assert(game.battle_state.hand.is_empty())
			saw_pause = true
		if game.battle_state.has("refill_draw_files") and game.battle_draw_presentation.active:
			var button = game.battle_pile_widgets[0]
			var recycled: Control = button.file_drag_previews[0]
			var second: Control = button.file_drag_previews[1]
			if recycled.position.x < 0.0 and recycled.modulate.a == 0.0:
				assert(recycled.global_position.is_equal_approx(second.global_position))
			if not recycled.position.is_zero_approx() and recycled.modulate.a > 0.0:
				assert(absf(recycled.rotation_degrees) <= 1.01)
				assert(button.file_drag_previews[2].modulate.a == 0.0)
				if second.modulate.a == 0.0:
					saw_refill = true
				else:
					saw_overlap = true
			if second.modulate.a > 0.0:
				assert(saw_refill and recycled.modulate.a == 1.0)
		if not game.battle_turn_resolving and not game.battle_draw_presentation.active:
			break
	assert(saw_turn and saw_pause)
	assert(audio.played.count("pile_deal") == (0 if DisplayServer.accessibility_should_reduce_animation() == 1 else 2))
	assert(audio.played.count("pile_snap") == 1)
	assert(audio.played.find("pile_clear") < audio.played.find("pile_snap"))
	if DisplayServer.accessibility_should_reduce_animation() == 1:
		assert(not saw_refill)
		assert(not audio.played.has("pile_stop"))
		assert(not audio.played.has("pile_sweep"))
	else:
		assert(saw_stop and audio.played.count("pile_stop") == 1)
		assert(audio.played.find("pile_stop") < audio.played.find("pile_clear"))
		assert(saw_refill and saw_overlap)
		assert(audio.played.count("pile_sweep") == 1)
		assert(audio.played.find("pile_clear") < audio.played.find("pile_sweep"))
		assert(audio.played.find("pile_sweep") < audio.played.find("pile_snap"))
	assert(audio.played.count("pile_clear") == 1 and not audio.played.has("victory"))
	assert(not audio.played.has("place"))
	assert(game.battle_state.refill_draw_files == [0, 1, 2] and game._battle_drop_available())
	assert(game.battle_state.piles[0].back().id == first.id and game.battle_state.hand.is_empty())
	_assert_no_draw_lights(game)
	assert(game.active_battle_end_button.text == "카드 뽑기")
	var draw_focus := game.get_node("BattleChoiceFocus") as Control
	assert(draw_focus.get_node("BattleChoiceDimmer").visible)
	assert(draw_focus.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	game._on_battle_card_dropped(Rules.SolitaireRules.file_payload(game.battle_state, 0, 2), "file", 1)
	assert(game.battle_state.piles[1].back().id == first.id)
	var source = game.battle_pile_widgets[0]
	if DisplayServer.accessibility_should_reduce_animation() != 1:
		assert(source.has_node("RevealBack") and source.drag_preview_widget.modulate.a == 0.0)
		await create_timer(0.25).timeout
		assert(not source.has_node("RevealBack") and source.drag_preview_widget.modulate.a == 1.0)
		assert(is_zero_approx(source.drag_preview_widget.position.x))
		assert(is_equal_approx(source.drag_preview_widget.scale.x, game.PILE_CARD_SCALE))
	_assert_no_draw_lights(game)
	assert(audio.played.count("place") == 1) # File-to-file move above.
	audio.played.clear()
	game._end_turn()
	await _check_draw_flight(game, first.id)
	assert(game.battle_state.hand.size() == 2 and game.active_battle_end_button.text == "2턴 종료")
	var taps := audio.played.count("place")
	assert(taps >= 1 and taps <= 2, str(audio.played))
	game._show_battle()
	assert(audio.played.count("place") == taps)
	assert(not game.has_node("BattleChoiceFocus"))
	game.queue_free()
	await process_frame
	print("PASS: CLEAR preparation and card flights without draw lights")


func _check_refill_top(game: Game, card: Dictionary) -> void:
	var draw = game.battle_draw_presentation
	var button = game.battle_pile_widgets[0]
	var face: Control = button.drag_preview_widget
	draw.active = true
	draw._deal_files(game, [card])
	var saw_flight := false
	var saw_flip := false
	for frame in 120:
		await process_frame
		var back := button.get_node_or_null("RevealBack") as Control
		if back != null:
			assert(face.modulate.a == 0.0)
			if back.position.x < 0.0 and back.modulate.a > 0.0:
				assert(is_equal_approx(back.scale.x, 1.0))
				saw_flight = true
			if back.scale.x < 1.0:
				assert(back.position.is_zero_approx())
				saw_flip = true
		elif face.modulate.a == 1.0 and is_zero_approx(face.position.x):
			break
	assert(saw_flight and saw_flip and face.modulate.a == 1.0)
	assert(is_equal_approx(face.scale.x, game.PILE_CARD_SCALE))
	draw.active = false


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
