extends RefCounted

const BattleSpeed = preload("res://scripts/battle_animation_speed.gd")

const CardFlights = preload("res://scripts/battle_card_flights.gd")
const CardDepartures = preload("res://scripts/battle_card_departures.gd")
const CardVisualScale = preload("res://scripts/card_visual_scale.gd")
const HoldGuide = preload("res://scripts/battle_hold_guide.gd")
const TURN_BANNER_SECONDS := 0.56
const HIDDEN_MODULATE_META := &"draw_original_modulate"

var active := false
var generation := 0
var pending_final_state: Dictionary = {}
var hidden_card_ids: Dictionary = {}
var active_flights: Control
var active_clear_notice: Control


func prepare_rebuild(game, keep_draw_phase: bool) -> void:
	if keep_draw_phase:
		return
	_clear_notice()
	# A resize or another view rebuild must not discard an already computed draw.
	if not pending_final_state.is_empty():
		game.battle_state = pending_final_state
		game.battle_card_presentation.commit_queued(game)
		game.battle_turn_resolving = game.battle_card_presentation.has_pending_victory()
	pending_final_state = {}
	hidden_card_ids.clear()
	active = false


func on_view_cleared(game) -> void:
	generation += 1
	_clear_notice()
	_cancel_flights()
	if game.screen_name != "battle":
		active = false
		pending_final_state = {}
		hidden_card_ids.clear()


func invalidate() -> void:
	generation += 1
	_clear_notice()
	active = false
	pending_final_state = {}
	hidden_card_ids.clear()
	_cancel_flights()


func begin_hand_draw(game, draw_view: Dictionary, final_state: Dictionary) -> void:
	begin_prepared(game, draw_view, final_state, not game.battle_state.has("refill_draw_files"))


func begin_confiscations(game, confiscations: Array, card_scale: float) -> void:
	active = true
	pending_final_state = game.battle_state
	game._show_battle(true)
	var ticket := generation
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	if not _is_current(game, ticket):
		return
	var items: Array = []
	for event in confiscations:
		var enemy: Control = game.battle_enemy_widgets.get(event.enemy_index)
		if not is_instance_valid(enemy) or not is_instance_valid(game.battle_pile_widgets[event.pile_index]):
			continue
		var pile = game.battle_pile_widgets[event.pile_index]
		var offset := Vector2(0, float(event.card_index) * pile.file_stack_offset)
		var pose: Transform2D = pile.get_global_transform_with_canvas() * Transform2D(0.0, Vector2.ONE * card_scale, 0.0, offset)
		var size := CardVisualScale.BASE_SIZE * 0.28
		items.append({"card": event.card, "origin": {"pose": pose, "size": CardVisualScale.BASE_SIZE},
			"destination_rect": Rect2(enemy.get_global_rect().get_center() - size * 0.5, size)})
	if await play_departures(game, items, pending_final_state, "place") >= 0:
		game._show_battle()


func turn_banner(game, player_turn: bool, turn: int) -> bool:
	var ticket := generation
	var caption := "내 턴" if player_turn else "적 턴"
	game.game_audio.effect("turn_player" if player_turn else "turn_enemy")
	var band := ColorRect.new()
	band.name = "BattleTurnBanner"
	band.color = Color("#16171a", 0.84)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.z_index = 118
	game.add_child(band)
	band.anchor_top = 0.5
	band.anchor_bottom = 0.5
	band.anchor_right = 1.0
	band.offset_right = 0.0
	band.offset_top = -44
	band.offset_bottom = 44
	var lines := VBoxContainer.new()
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(lines)
	for label in [game._label(caption, 34, Color("#e7e6e2")), game._label("%d턴" % turn, 20, Color("#e5c76a"))]:
		label.add_theme_font_override("font", game.battle_card_cost_font)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_child(label)
	var duration := BattleSpeed.seconds(TURN_BANNER_SECONDS)
	if not _reduced_motion():
		band.modulate.a = 0.0
		var tween := band.create_tween()
		tween.tween_property(band, "modulate:a", 1.0, duration * 0.12)
		tween.tween_interval(duration * 0.70)
		tween.tween_property(band, "modulate:a", 0.0, duration * 0.18)
	await game.get_tree().create_timer(duration).timeout
	if is_instance_valid(band):
		band.queue_free()
	return _is_current(game, ticket)


func begin_prepared(game, draw_view: Dictionary, final_state: Dictionary,
		announce_turn := true) -> void:
	if final_state.get("status") != "playing":
		game.battle_state = final_state
		game._show_battle()
		return
	active = true
	pending_final_state = final_state
	game.battle_state = draw_view["before"]
	game._show_battle(true)
	var file_indexes: Array = draw_view.get("file_indexes", [])
	show_file_lights(game, file_indexes)
	var ticket := generation
	if announce_turn:
		if not await turn_banner(game, true, int(final_state["turn"])):
			return
	else:
		await game.get_tree().create_timer(BattleSpeed.seconds(0.18)).timeout
	if not _is_current(game, ticket):
		return
	var origins := capture_origins(game)
	if final_state.has("refill_draw_files"):
		await _present_clear(game, draw_view, final_state, origins)
		return
	await apply_state(game, final_state, origins, file_indexes)


func _present_clear(game, draw_view: Dictionary, prepared: Dictionary, origins: Dictionary) -> void:
	var returning: Dictionary = draw_view["returning"]
	game.battle_state = draw_view["cleared"]
	game._show_battle(true)
	var ticket := generation
	var empty_files: Array = draw_view["file_indexes"].filter(func(i): return not returning.has(i))
	show_file_lights(game, empty_files)
	var layer := Control.new()
	layer.name = "BattleClearFlights"
	layer.z_index = 110
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.add_child(layer)
	var ghosts := {}
	var duration := 0.04 if _reduced_motion() else 0.30
	for index in returning:
		var card: Dictionary = returning[index]
		if not origins.has(card.id):
			continue
		var origin: Rect2 = origins[card.id]
		var ghost: Control = game._card_widget(card, false, false, false)
		layer.add_child(ghost)
		ghost.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		CardVisualScale.apply(ghost, origin.size.x / CardVisualScale.BASE_SIZE.x)
		ghost.global_position = origin.position
		_add_draw_light(ghost)
		ghosts[index] = ghost
		var toward_hand := Vector2(game.size.x * 0.5 - origin.size.x * 0.5, game.size.y - origin.size.y)
		# Travel most of the way down while keeping the source files distinguishable.
		var pause_at := Vector2(lerpf(origin.position.x, toward_hand.x, 0.24),
			lerpf(origin.position.y, toward_hand.y, 0.64))
		ghost.create_tween().tween_property(ghost, "global_position", pause_at, BattleSpeed.seconds(duration)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await game.get_tree().create_timer(BattleSpeed.seconds(duration)).timeout
	if not _is_current(game, ticket):
		return
	_show_clear_notice(game)
	await game.get_tree().create_timer(BattleSpeed.seconds(0.52)).timeout
	if not _is_current(game, ticket):
		return
	# Keep the lifted cards in place while rebuilding the reshuffled piles underneath.
	game.remove_child(layer)
	game.battle_state = prepared
	game._show_battle(true)
	game.add_child(layer)
	ticket = generation
	for index in ghosts:
		var button = game.battle_pile_widgets[index]
		var top: Control = button.file_drag_previews.get(prepared.piles[index].size() - 1)
		if is_instance_valid(top):
			top.modulate.a = 0.0
		var light: Control = button.get_node_or_null("DrawOpportunityLight")
		if light:
			light.hide()
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	if not _is_current(game, ticket):
		return
	var destinations := capture_origins(game)
	for index in ghosts:
		var ghost: Control = ghosts[index]
		var target: Rect2 = destinations.get(returning[index].id, origins[returning[index].id])
		ghost.create_tween().tween_property(ghost, "global_position", target.position, BattleSpeed.seconds(duration)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await game.get_tree().create_timer(BattleSpeed.seconds(duration)).timeout
	if _is_current(game, ticket):
		game._show_battle()


func capture_origins(game) -> Dictionary:
	var origins: Dictionary = {}
	var piles: Array = game.battle_state.get("piles", [])
	for index in mini(piles.size(), game.battle_pile_widgets.size()):
		var pile: Array = piles[index]
		var button = game.battle_pile_widgets[index]
		if pile.is_empty() or not is_instance_valid(button):
			continue
		var top: Control = button.file_drag_previews.get(pile.size() - 1)
		if not is_instance_valid(top) or not top.is_visible_in_tree():
			continue
		origins[int(pile.back().get("id", -1))] = top.get_global_rect()
	return origins


func apply_state(game, next_state: Dictionary, origins: Dictionary,
		file_indexes: Array = [], keep_active := false) -> bool:
	if not keep_active:
		pending_final_state = {}
	# Card costs, thorns and on-death damage can lower HP during the player's turn.
	if int(next_state.get("player_hp", 0)) < int(game.battle_state.get("player_hp", 0)):
		game.battle_turn_presentation.player_hurt(game)
	var previous_ids: Dictionary = {}
	for card in game.battle_state.get("hand", []):
		previous_ids[int(card.get("id", -1))] = true
	hidden_card_ids.clear()
	for card in next_state.get("hand", []):
		var card_id := int(card.get("id", -1))
		if not previous_ids.has(card_id) and origins.has(card_id):
			hidden_card_ids[card_id] = true
	var source_files: Dictionary = {}
	for file_index in file_indexes:
		var pile: Array = game.battle_state["piles"][file_index]
		if not pile.is_empty():
			source_files[int(pile.back().get("id", -1))] = file_index
	game.battle_state = next_state
	if next_state.get("status") != "playing" or hidden_card_ids.is_empty():
		if not keep_active:
			active = false
			pending_final_state = {}
		game._show_battle(keep_active)
		return true
	active = true
	game._show_battle(true)
	var file_lights := show_file_lights(game, file_indexes)
	var ticket := generation
	# The actual fan must finish layout before its target poses are captured.
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	if not _is_current(game, ticket):
		return false
	var items: Array = []
	var visible_index := 0
	for card in next_state.get("hand", []):
		var card_id := int(card.get("id", -1))
		var target: Control = game.battle_hand_card_widgets.get(card_id)
		if not is_instance_valid(target) or not target.is_visible_in_tree():
			continue
		if hidden_card_ids.has(card_id):
			_restore_pre_hidden(target)
			# These origins are file tops, even when the card was made by an enemy.
			items.append({"card": card, "target": target, "source_rect": origins[card_id],
				"enemy_delivery": false, "delay_ms": visible_index * 50.0})
		visible_index += 1
	var layer := CardFlights.new()
	layer.name = "BattleDrawFlights"
	layer.z_index = 110
	active_flights = layer
	game.add_child(layer)
	layer.configure(items, Callable(game, "_card_widget").bind(false, false, false), _reduced_motion())
	if not file_lights.is_empty():
		layer.flight_started.connect(func(ghost: Control, card_id: int) -> void:
			var light := file_lights.get(source_files.get(card_id, -1)) as Control
			if is_instance_valid(light):
				light.hide()
				light.queue_free()
				_add_draw_light(ghost)
		)
	var completion: Array[bool] = []
	var accepted_completion: Array[bool] = []
	layer.finished.connect(func(cancelled: bool) -> void:
		completion.append(cancelled)
		if not _is_current(game, ticket):
			return
		if cancelled:
			return
		accepted_completion.append(true)
		active_flights = null
		hidden_card_ids.clear()
		if not keep_active:
			active = false
			pending_final_state = {}
		game._show_battle(keep_active)
	, CONNECT_ONE_SHOT)
	layer.play()
	if completion.is_empty():
		await layer.finished
	if accepted_completion.is_empty():
		if not completion.is_empty() and completion[0] and _is_current(game, ticket) \
				and not pending_final_state.is_empty():
			game.battle_state = pending_final_state
			pending_final_state = {}
			active = false
			hidden_card_ids.clear()
			_clear_notice()
			game._show_battle()
		return false
	active_flights = null
	if is_instance_valid(layer):
		layer.queue_free()
	return true


func show_file_lights(game, file_indexes: Array) -> Dictionary:
	var lights: Dictionary = {}
	for file_index in file_indexes:
		if file_index < game.battle_pile_widgets.size():
			var file = game.battle_pile_widgets[file_index]
			var light := _add_draw_light(file)
			file.track_file_frame(light)
			lights[file_index] = light
	return lights


func _add_draw_light(target: Control) -> Panel:
	var light := HoldGuide.create_use_glow()
	light.name = "DrawOpportunityLight"
	var glow := light.get_theme_stylebox("panel") as StyleBoxFlat
	glow.bg_color = Color.TRANSPARENT
	glow.border_color = Color("#99d9f2")
	glow.set_border_width_all(3)
	glow.shadow_color = Color(0.42, 0.72, 0.84, 0.67)
	glow.shadow_size = 8
	target.add_child(light)
	light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return light


func _show_clear_notice(game) -> void:
	_clear_notice()
	var overlay := Control.new()
	overlay.name = "BattlePileClearNotice"
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 115
	game.add_child(overlay)
	var label := Label.new()
	label.text = "CLEAR!"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.focus_mode = Control.FOCUS_NONE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Color("#f2c94c"))
	label.add_theme_color_override("font_outline_color", Color("#17120b"))
	label.add_theme_constant_override("outline_size", 4)
	label.size = Vector2(220, 64)
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.position = Vector2(-110.0, -32.0)
	overlay.add_child(label)
	active_clear_notice = overlay


func _clear_notice() -> void:
	if is_instance_valid(active_clear_notice):
		active_clear_notice.queue_free()
	active_clear_notice = null


func play_departures(game, items: Array, final_state: Dictionary, mode: String,
		destination_rect: Rect2 = Rect2()) -> int:
	active = true
	pending_final_state = final_state
	var ticket := generation
	# The flight uses a captured pose; no source card needs to flash back in hand.
	for item in items:
		var source := item.get("source") as Control
		if item.get("origin", {}).has("pose") and is_instance_valid(source):
			source.modulate.a = 0.0
	lock_hand_input(game.active_battle_hand_area, game.battle_play_queue.accepting(game))
	if is_instance_valid(game.active_battle_end_button):
		game.active_battle_end_button.disabled = true
	# A native drag finishes after its drop callback. Start the flight with that
	# cleanup complete, so it cannot restore mouse filters over this input lock.
	await game.get_tree().process_frame
	if not _is_current(game, ticket):
		return -1
	lock_hand_input(game.active_battle_hand_area, game.battle_play_queue.accepting(game))
	var layer := CardDepartures.new()
	layer.name = "BattleCardDepartures"
	if mode == "discard" and not items.is_empty():
		game.game_audio.effect("discard")
	layer.z_index = 110
	active_flights = layer
	game.add_child(layer)
	layer.configure(items, Callable(game, "_card_widget").bind(false, false, false), destination_rect, mode, _reduced_motion())
	var completion: Array[bool] = []
	layer.finished.connect(func(cancelled: bool) -> void: completion.append(cancelled), CONNECT_ONE_SHOT)
	layer.play()
	# Empty/hidden/reduced-motion batches can finish synchronously in play().
	if completion.is_empty():
		await layer.finished
	if not _is_current(game, ticket):
		return -1
	active_flights = null
	if completion[0]:
		_resume_cancelled_action.call_deferred(game, ticket)
		return -1
	return ticket


func _resume_cancelled_action(game, ticket: int) -> void:
	if _is_current(game, ticket):
		game._show_battle()


func prepare_hand_widget(card_id: int, widget: Control) -> void:
	if hidden_card_ids.has(card_id):
		widget.set_meta(HIDDEN_MODULATE_META, widget.modulate)
		widget.modulate.a = 0.0


func lock_hand_input(node: Node, allow_queue := false) -> void:
	if allow_queue:
		return
	if not active or not is_instance_valid(node):
		return
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		lock_hand_input(child)


func _restore_pre_hidden(widget: Control) -> void:
	if widget.has_meta(HIDDEN_MODULATE_META):
		widget.modulate = widget.get_meta(HIDDEN_MODULATE_META)
		widget.remove_meta(HIDDEN_MODULATE_META)


func _reduced_motion() -> bool:
	return DisplayServer.accessibility_should_reduce_animation() == 1


func _is_current(game, ticket: int) -> bool:
	return is_instance_valid(game) and game.is_inside_tree() and not game.is_queued_for_deletion() \
		and game.screen_name == "battle" and ticket == generation and active


func _cancel_flights() -> void:
	var layer := active_flights
	active_flights = null
	if is_instance_valid(layer):
		layer.cancel()
