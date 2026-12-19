extends RefCounted

const BattleSpeed = preload("res://scripts/battle_animation_speed.gd")

const CardFlights = preload("res://scripts/battle_card_flights.gd")
const CardDepartures = preload("res://scripts/battle_card_departures.gd")
const CardVisualScale = preload("res://scripts/card_visual_scale.gd")
const TURN_BANNER_SECONDS := 0.56
const CLEAR_FONT = preload("res://assets/fonts/SourceHanSerifKR-Heavy.otf")
const CLEAR_HOLD := 0.52
const CLEAR_PAUSE_SECONDS := 0.19
const HIDDEN_MODULATE_META := &"draw_original_modulate"

var active := false
var generation := 0
var pending_final_state: Dictionary = {}
var hidden_card_ids: Dictionary = {}
var active_flights: Control
var active_clear_notice: Control
var _sounded_hand_ids := {}
var _last_hand_cue_frame := -1


func _hand_arrival(game, card_id: int) -> void:
	_sounded_hand_ids[card_id] = true
	# Simultaneous arrivals share one tap instead of stacking identical samples.
	var frame := Engine.get_process_frames()
	if frame != _last_hand_cue_frame:
		_last_hand_cue_frame = frame
		game.game_audio.effect("place")


func sync_hand_audio(game) -> void:
	if game.screen_name != "battle":
		_sounded_hand_ids.clear()
	if game.battle_state.get("status") != "playing":
		return
	# Use the real hand, not temporary selection widgets. Flying cards cue separately.
	var current := {}
	for card in game.battle_state.hand:
		var id := int(card.id)
		if not _sounded_hand_ids.has(id):
			if hidden_card_ids.has(id):
				continue
			_hand_arrival(game, id)
		current[id] = true
	_sounded_hand_ids = current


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


func begin_opening(game, confiscations: Array, card_scale: float) -> void:
	active = true
	pending_final_state = game.battle_state
	game._show_battle(true)
	var ticket := generation
	if not _reduced_motion():
		await _deal_files(game)
		if not _is_current(game, ticket):
			return
	if confiscations.is_empty():
		game._show_battle()
		return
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
	if draw_view.has("dice_rolls"):
		game._present_dice(draw_view, final_state)
	await apply_state(game, final_state, origins)


func _present_clear(game, draw_view: Dictionary, prepared: Dictionary, origins: Dictionary) -> void:
	var returning: Dictionary = draw_view["returning"]
	game.battle_state = draw_view["cleared"]
	game._show_battle(true)
	var ticket := generation
	var layer := CardFlights.new()
	layer.name = "BattleClearFlights"
	layer.z_index = 110
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.add_child(layer)
	var fan = game.active_battle_hand_area
	var slots: Array[Control] = fan.reserve_draw_slots(returning.size())
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	if not _is_current(game, ticket):
		return
	var items := []
	var indexes := []
	for index in returning:
		var card: Dictionary = returning[index]
		if not origins.has(card.id):
			continue
		var target := slots[items.size()]
		if not target.visible:
			# Cards beyond the visible hand window head toward its right edge.
			var edge: Control = fan.card_controls[fan.window_start + fan.layout_visible_count - 1]
			target.size = edge.size
			target.pivot_offset = edge.pivot_offset
			target.position = edge.position
			target.rotation = edge.rotation
			target.show()
		items.append({"card": card, "target": target, "source_rect": origins[card.id]})
		indexes.append(index)
	var ghosts := {}
	if not items.is_empty():
		layer.configure(items, Callable(game, "_card_widget").bind(false, false))
		layer.stop_cue_due.connect(func(skip_seconds: float):
			if _is_current(game, ticket):
				game.game_audio.play_pile_stop(skip_seconds)
		, CONNECT_ONE_SHOT)
		layer.play(0.60, _reduced_motion())
		for i in layer.get_child_count():
			ghosts[indexes[i]] = layer.get_child(i)
		if not ghosts.is_empty() and not _reduced_motion():
			await layer.finished
	if not _is_current(game, ticket):
		return
	if not ghosts.is_empty() and not _reduced_motion():
		await game.get_tree().create_timer(CLEAR_PAUSE_SECONDS).timeout
		if not _is_current(game, ticket):
			return
	_show_clear_notice(game)
	game.game_audio.effect("pile_clear")
	await game.get_tree().create_timer(BattleSpeed.seconds(CLEAR_HOLD)).timeout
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
	var reduced := _reduced_motion()
	if not reduced:
		await _deal_files(game, draw_view.cleared.discard)
		if not _is_current(game, ticket):
			return
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	if not _is_current(game, ticket):
		return
	var destinations := capture_origins(game)
	var delay := 0.0
	var impact := 0.04 if reduced else 0.22
	if not reduced and not ghosts.is_empty():
		game.game_audio.effect("pile_sweep")
	for index in ghosts:
		var ghost: Control = ghosts[index]
		var target: Rect2 = destinations.get(returning[index].id, origins[returning[index].id])
		if reduced:
			ghost.create_tween().tween_property(ghost, "global_position", target.position, BattleSpeed.seconds(impact))
			continue
		var center: Vector2 = ghost.get_global_transform() * (ghost.size * 0.5)
		var extent := ghost.size * ghost.scale
		var start := Rect2(center - extent * 0.5, extent)
		ghost.pivot_offset = ghost.size * 0.5
		ghost.global_position = start.get_center() - ghost.pivot_offset
		ghost.create_tween().tween_method(_return_card.bind(ghost, start, target, ghost.rotation), 0.0, impact,
			BattleSpeed.seconds(impact)).set_delay(BattleSpeed.seconds(delay))
		delay += 0.06 / maxi(1, ghosts.size() - 1)
	await game.get_tree().create_timer(BattleSpeed.seconds(impact)).timeout
	if not _is_current(game, ticket):
		return
	if not ghosts.is_empty():
		game.game_audio.effect("pile_snap")
	if not reduced and ghosts.size() > 1:
		await game.get_tree().create_timer(BattleSpeed.seconds(0.06)).timeout
	if _is_current(game, ticket):
		game._show_battle()


func _deal_order(game, discard: Variant = null) -> Array[Control]:
	# Deal every opening card, but only recycled cards during CLEAR.
	var recycled := {}
	if discard != null:
		for card in discard:
			recycled[card.id] = true
	var cards: Array[Control] = []
	var piles: Array = game.battle_state.piles
	# Fill each file from bottom to top before moving right.
	for index in game.battle_pile_widgets.size():
		var pile: Array = piles[index]
		var button = game.battle_pile_widgets[index]
		for depth in pile.size():
			if discard != null and not recycled.has(pile[depth].id):
				continue
			var widget: Control = button.file_drag_previews.get(depth)
			if is_instance_valid(widget):
				cards.append(widget)
	return cards


func _play_deal_sound(game, ticket: int) -> void:
	if _is_current(game, ticket):
		game.game_audio.effect("pile_deal")


func _deal_files(game, discard: Variant = null) -> void:
	var cards := _deal_order(game, discard)
	if cards.is_empty():
		return
	var ticket := generation
	var alphas: Array[float] = []
	for card in cards:
		alphas.append(card.modulate.a)
		card.modulate.a = 0.0
	# Wait for the row to fit the viewport before sharing one origin across files.
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	if not _is_current(game, ticket):
		return
	var row: Control = game.battle_pile_widgets[0]
	var origin := row.get_global_transform() * Vector2(-72, -90)
	var duration := BattleSpeed.seconds(0.135)
	var deal := row.create_tween()
	var stagger := BattleSpeed.seconds(0.08)
	for i in cards.size():
		# Both deals overlap flights and wait for every landing and flip.
		var tween := row.create_tween()
		deal.parallel().tween_subtween(tween).set_delay(i * stagger)
		var card := cards[i]
		var face: Control
		if card == card.get_parent().get("drag_preview_widget"):
			face = card
			card = _reveal_back(game, face)
			card.modulate.a = 0.0
		var target := card.position
		card.global_position = origin
		card.rotation_degrees = -1.0
		tween.tween_property(card, "modulate:a", alphas[i], duration * 0.28)
		tween.parallel().tween_property(card, "rotation_degrees", 0.0, duration * 0.78)
		tween.parallel().tween_property(card, "position", target + Vector2(1, 1),
			duration * 0.78).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		# P1's tap peaks 59 ms into the sample, regardless of animation speed.
		tween.parallel().tween_callback(_play_deal_sound.bind(game, ticket)).set_delay(maxf(0.0, duration - CardFlights.PLACE_PEAK_SECONDS))
		tween.tween_property(card, "position", target, duration * 0.22)
		if face != null:
			_append_flip(tween, card, face, alphas[i])
	await deal.finished


func flip_top(game, button) -> void:
	if _reduced_motion():
		return
	var face: Control = button.drag_preview_widget
	if not is_instance_valid(face):
		return
	var back := _reveal_back(game, face)
	var alpha := face.modulate.a
	face.modulate.a = 0.0
	_append_flip(face.create_tween(), back, face, alpha)


func _reveal_back(game, face: Control) -> Control:
	var button := face.get_parent()
	var back: Control = game._battle_card_back(button.get("file_drag_cards").back())
	back.name = "RevealBack"
	button.add_child(back)
	button.move_child(back, face.get_index() + 1)
	back.size = Vector2(game.PILE_CARD_WIDTH, game.PILE_CARD_HEIGHT)
	back.position = face.position
	back.pivot_offset = back.size * 0.5
	return back


func _append_flip(tween: Tween, back: Control, face: Control, alpha: float) -> void:
	var width := face.scale.x
	var left := face.position.x
	var half := BattleSpeed.seconds(0.095)
	tween.tween_property(back, "scale:x", 0.01, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(back.queue_free)
	tween.tween_callback(func(): face.modulate.a = alpha)
	tween.tween_property(face, "scale:x", width, half).from(width * 0.01).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(face, "position:x", left, half).from(left + back.size.x * 0.495).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _return_card(time: float, ghost: Control, start: Rect2, target: Rect2, angle: float) -> void:
	var pull := smoothstep(0.0, 0.06, time)
	var flight := clampf((time - 0.06) / 0.16, 0.0, 1.0)
	var from := start.get_center()
	var to := target.get_center()
	var direction := (to - from).normalized()
	var lift := start.size.y * 0.08
	var center := (from - direction * lift * pull).lerp(to, flight * flight)
	ghost.global_position = center - ghost.pivot_offset
	ghost.rotation = angle * (1.0 - flight) + signf(to.x - from.x) * 0.12 * sin(PI * flight)
	var width := lerpf(start.size.x, target.size.x, flight)
	ghost.scale = Vector2.ONE * width / ghost.size.x * (1.0 + 0.08 * pull * (1.0 - flight))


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


func apply_state(game, next_state: Dictionary, origins: Dictionary, keep_active := false) -> bool:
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
	game.battle_state = next_state
	if next_state.get("status") != "playing" or hidden_card_ids.is_empty():
		if not keep_active:
			active = false
			pending_final_state = {}
		game._show_battle(keep_active)
		return true
	active = true
	game._show_battle(true)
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
				"hand_card_id": card_id, "delay_ms": visible_index * 50.0})
		visible_index += 1
	var layer := CardFlights.new()
	layer.name = "BattleDrawFlights"
	layer.z_index = 110
	active_flights = layer
	game.add_child(layer)
	layer.configure(items, Callable(game, "_card_widget").bind(false, false), _reduced_motion())
	layer.hand_cue_due.connect(func(card_id: int):
		if _is_current(game, ticket):
			_hand_arrival(game, card_id)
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


func _clear_notice_rect(game) -> Rect2:
	var viewport: Rect2 = game.battle_piles_scroll.get_global_rect()
	var row := Rect2()
	var empty := Rect2()
	var widest := Rect2()
	for index in game.battle_pile_widgets.size():
		var slot: Rect2 = game.battle_pile_widgets[index].get_global_rect().intersection(viewport)
		if not slot.has_area():
			continue
		row = row.merge(slot) if row.has_area() else slot
		# Eclipse can leave cards in some files. Prefer a contiguous empty span.
		if not game.battle_state.piles[index].is_empty():
			empty = Rect2()
			continue
		empty = empty.merge(slot) if empty.has_area() else slot
		if empty.size.x > widest.size.x:
			widest = empty
	if widest.has_area():
		return widest
	return row if row.has_area() else viewport


func _show_clear_notice(game) -> void:
	_clear_notice()
	var overlay := Control.new()
	overlay.name = "BattlePileClearNotice"
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 115
	game.add_child(overlay)
	var bounds := _clear_notice_rect(game)
	overlay.global_position = bounds.position
	overlay.size = bounds.size
	# Dim the slot borders and plus signs only in this temporary CLEAR view.
	for index in game.battle_pile_widgets.size():
		if game.battle_state.piles[index].is_empty():
			game.battle_pile_widgets[index].modulate.a = 0.36
	var label := Label.new()
	label.text = "CLEAR!"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", CLEAR_FONT)
	var font_size := clampi(int((bounds.size.x - 12.0) / 4.0), 18, 50)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#ffe19a"))
	label.add_theme_color_override("font_outline_color", Color("#100f0e"))
	label.add_theme_constant_override("outline_size", 6)
	overlay.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not _reduced_motion():
		label.modulate.a = 0.0
		var tween := label.create_tween()
		tween.tween_property(label, "modulate:a", 1.0, BattleSpeed.seconds(0.06))
		tween.tween_interval(BattleSpeed.seconds(CLEAR_HOLD - 0.16))
		tween.tween_property(label, "modulate:a", 0.0, BattleSpeed.seconds(0.10))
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
	layer.z_index = 110
	active_flights = layer
	game.add_child(layer)
	layer.configure(items, Callable(game, "_card_widget").bind(false, false), destination_rect, mode, _reduced_motion())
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
