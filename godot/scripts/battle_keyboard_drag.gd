extends RefCounted

const CardUse = preload("res://scripts/card_use.gd")
const LIFT_HOLD_DISTANCE := 12.0
const KEY_CLICK_GRACE_MS := 300

# Keep keyboard selection on the same payload and validators as pointer dragging.
var card_id := -1
var suppress_left_release := false
var held_key := 0
var click_candidate := -1
var click_start := Vector2.ZERO
var returning: Dictionary = {}
var pointer_drag := false
var lift_hold_armed := false
var keyboard_grace_until_ms := 0
var grace_release_pending := false
var _grace_ticket := 0


func handle_input(event: InputEvent, game: Control) -> bool:
	var viewport := game.get_viewport()
	if not viewport.gui_is_dragging():
		_clear_keyboard_grace()
		card_id = -1
		held_key = 0
		pointer_drag = false
		lift_hold_armed = false
	elif card_id < 0:
		var native_payload: Variant = viewport.gui_get_drag_data()
		if native_payload is Dictionary and str(native_payload.get("kind", "")) == "battle-card" \
				and str(native_payload.get("source", "")) == "hand":
			card_id = int(native_payload.get("card_id", -1))
			pointer_drag = true
		elif native_payload is Dictionary and native_payload.get("source") == "file" \
				and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed \
				and game.BattleRules.eridanus_remaining(game._battle_state_for_card_play()) > 0:
			var destination := drop_destination(game, event.position, native_payload)
			if destination.get("kind") in ["enemy", "center"]:
				_commit_or_cancel(game, event.position)
				return true
	if grace_release_pending and Time.get_ticks_msec() >= keyboard_grace_until_ms:
		_cancel(game)
	var active := card_id >= 0
	if active and event is InputEventMouseMotion:
		if pointer_drag and _crossed_lift_height(game, event.position):
			lift_hold_armed = true
		if game.BattleFreePlayDrop.in_cancel_band(game.active_battle_hand_area, event.position):
			_cancel(game)
			return true
	if event is InputEventKey and not event.pressed and active and event.keycode == held_key:
		held_key = 0
		var remaining := keyboard_grace_until_ms - Time.get_ticks_msec()
		if remaining > 0:
			grace_release_pending = true
			_grace_ticket += 1
			_expire_keyboard_grace(weakref(game), _grace_ticket, card_id, remaining)
		else:
			_cancel(game)
		return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and not event.pressed and suppress_left_release:
		suppress_left_release = false
		return true
	if event is InputEventMouseButton and active:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				_cancel(game)
			return true
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			suppress_left_release = true
			_commit_or_cancel(game, event.position)
			return true
		if event.button_index == MOUSE_BUTTON_LEFT:
			if not event.pressed and pointer_drag:
				if _can_latch_lift(game, event.position):
					# Consume this release so native drag cleanup cannot use/cancel it.
					pointer_drag = false
					held_key = 0
					click_candidate = -1
					return true
				_commit_or_cancel(game, event.position)
			return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			click_candidate = _hand_card_at(event.position, game.battle_hand_card_widgets) if game._battle_drop_available() else -1
			if click_candidate >= 0 and CardUse.mode(game._battle_hand_card(click_candidate)) == CardUse.UNTARGETED:
				click_candidate = -1
			click_start = event.position
		elif click_candidate >= 0:
			var chosen := click_candidate
			click_candidate = -1
			if not viewport.gui_is_dragging() and click_start.distance_to(event.position) < 6.0:
				_select.call_deferred(game, chosen)
				return true
	if not event is InputEventKey or not event.pressed or event.echo \
			or event.alt_pressed or event.ctrl_pressed or event.meta_pressed:
		return false
	if viewport.gui_is_dragging() and event.keycode == KEY_ESCAPE:
		_cancel(game)
		return true
	if viewport.gui_is_dragging() and event.keycode == KEY_SPACE:
		return true
	if event.keycode < KEY_1 or event.keycode > KEY_9:
		return false
	if int(game.battle_state.get("pending_smuggle", 0)) > 0:
		var slot: int = event.keycode - KEY_1
		var choices: Array = game.battle_state.smuggle_pool
		if slot < choices.size():
			game._take_smuggled_card(choices[slot].id)
		return true
	var pending_play_id := int(game.battle_state.get("pending_play_card_id", -1))
	var pending_discard_count := int(game.battle_state.get("pending_discard_count", 0))
	var forced_discard_active: bool = pending_play_id >= 0 and pending_discard_count > 0 \
		and str(game.battle_state.get("status", "")) == "playing" and not game.battle_turn_resolving
	if not game._battle_drop_available() and not forced_discard_active:
		return false
	var index: int = event.keycode - KEY_1
	if viewport.gui_is_dragging() and not active:
		return false
	var visible_card_ids: Array[int] = []
	for card in game.battle_state.get("hand", []):
		var widget: Control = game.battle_hand_card_widgets.get(int(card.get("id", -1)))
		if is_instance_valid(widget) and widget.visible:
			visible_card_ids.append(int(card.get("id", -1)))
	if index >= visible_card_ids.size():
		return false
	var chosen_id := visible_card_ids[index]
	if active:
		if chosen_id != card_id:
			_select(game, chosen_id)
		_arm_keyboard_grace(event.keycode)
		return true
	if forced_discard_active:
		game._discard_for_pending_play(chosen_id)
		return true
	else:
		_select(game, chosen_id)
		_arm_keyboard_grace(event.keycode)
	return true


func _arm_keyboard_grace(key: int) -> void:
	held_key = key
	keyboard_grace_until_ms = Time.get_ticks_msec() + KEY_CLICK_GRACE_MS
	grace_release_pending = false
	_grace_ticket += 1


func _clear_keyboard_grace() -> void:
	keyboard_grace_until_ms = 0
	grace_release_pending = false
	_grace_ticket += 1


func _expire_keyboard_grace(game_ref: WeakRef, ticket: int, selected_id: int, remaining_ms: int) -> void:
	var game = game_ref.get_ref()
	if not is_instance_valid(game) or not game.is_inside_tree():
		return
	await game.get_tree().create_timer(float(remaining_ms) / 1000.0, true, false, true).timeout
	game = game_ref.get_ref()
	if not is_instance_valid(game) or not game.is_inside_tree():
		return
	if ticket == _grace_ticket and grace_release_pending and card_id == selected_id \
			and game.screen_name == "battle" and game.get_viewport().gui_is_dragging():
		_cancel(game)


func _crossed_lift_height(game: Control, point: Vector2) -> bool:
	return CardUse.requires_target(game._battle_hand_card(card_id)) \
		and click_start.y - point.y >= LIFT_HOLD_DISTANCE \
		and game.BattleFreePlayDrop.in_play_band(game.active_battle_hand_area, point)


func _can_latch_lift(game: Control, point: Vector2) -> bool:
	if not CardUse.requires_target(game._battle_hand_card(card_id)) \
			or game.BattleFreePlayDrop.in_cancel_band(game.active_battle_hand_area, point) \
			or not (lift_hold_armed or _crossed_lift_height(game, point)):
		return false
	var payload: Dictionary = game.get_viewport().gui_get_drag_data()
	var destination := drop_destination(game, point, payload)
	# An enemy release uses the card immediately; only empty space latches aim.
	# A valid file still takes priority as a solitaire action.
	if destination.is_empty():
		return not _over_enemy(game, point)
	return str(destination["kind"]) not in ["file", "enemy"]


func _over_enemy(game: Control, point: Vector2) -> bool:
	for enemy in game._battle_enemy_drop_controls():
		if game.BattleFreePlayDrop.contains_point(enemy, point):
			return true
	return false


func _select(game: Control, chosen_id: int) -> void:
	if not is_instance_valid(game) or game.screen_name != "battle" or not game._battle_drop_available():
		return
	if game.get_viewport().gui_is_dragging():
		_cancel(game)
	if game.selected_battle_hand_card_id >= 0:
		game.selected_battle_hand_card_id = -1
		game._show_battle()
	var widget: Control = game.battle_hand_card_widgets.get(chosen_id)
	if not is_instance_valid(widget):
		return
	if returning.has(chosen_id):
		var previous: Dictionary = returning[chosen_id]
		previous["tween"].kill()
		if is_instance_valid(previous["ghost"]):
			previous["ghost"].queue_free()
		returning.erase(chosen_id)
		widget.modulate.a = 1.0
	widget.begin_keyboard_drag()
	_clear_keyboard_grace()
	card_id = chosen_id
	held_key = 0
	pointer_drag = false
	lift_hold_armed = false
	click_candidate = -1


func _commit_or_cancel(game: Control, point: Vector2) -> void:
	var viewport := game.get_viewport()
	var payload: Dictionary = viewport.gui_get_drag_data().duplicate(true)
	var destination := drop_destination(game, point, payload)
	var card: Dictionary = game.BattleRules.play_source_card(game._battle_state_for_card_play(), int(payload.get("card_id", -1)))
	var play_attempt := not destination.is_empty() and str(destination["kind"]) != "file"
	if destination.is_empty() and game.BattleFreePlayDrop.in_play_band(game.active_battle_hand_area, point):
		play_attempt = _over_enemy(game, point) or not CardUse.requires_target(card)
	if play_attempt and (not game._can_begin_card_play(card) or (destination.is_empty() and card.get("effect") in CardUse.EXECUTION_EFFECTS)):
		game._reject_card_play(card)
		_cancel(game)
		return
	if not destination.is_empty():
		payload["held_origin"] = capture_origin(game)
		var target_control: Control = destination["control"]
		var target_local: Vector2 = destination["local"]
		var was_file_armed := str(destination.get("kind", "")) == "file" \
			and bool(target_control.get("_file_drag_armed"))
		_clear_keyboard_grace()
		viewport.gui_cancel_drag()
		card_id = -1
		held_key = 0
		pointer_drag = false
		lift_hold_armed = false
		if was_file_armed:
			target_control.set("_file_drag_armed", true)
		target_control.call("_drop_data", target_local, payload)
		return
	_cancel(game)


func hand_preview(game: Control) -> Control:
	var data: Variant = game.get_viewport().gui_get_drag_data()
	if not data is Dictionary or data.get("kind") != "battle-card" or data.get("source") != "hand":
		return null
	var widget: Control = game.battle_hand_card_widgets.get(int(data.get("card_id", -1)))
	if not is_instance_valid(widget) or not is_instance_valid(widget.active_drag_preview):
		return null
	return widget.active_drag_preview


func capture_origin(game: Control) -> Dictionary:
	var preview := hand_preview(game)
	if preview == null:
		return {}
	var visual: Control = preview.get_child(0)
	return {"pose": visual.get_global_transform_with_canvas(), "size": visual.size}


func drop_destination(game: Control, point: Vector2, payload: Dictionary) -> Dictionary:
	var viewport := game.get_viewport()
	var target: Control = viewport.gui_get_hovered_control()
	var hovered_dest: Dictionary = {}
	while is_instance_valid(target):
		var local := target.get_global_transform_with_canvas().affine_inverse() * point
		if target.has_method("_can_drop_data") and bool(target.call("_can_drop_data", local, payload)):
			hovered_dest = {"control": target, "local": local,
				"kind": "center" if target == game else str(target.get("target_kind"))}
			break
		target = target.get_parent() as Control
	if not hovered_dest.is_empty() and str(hovered_dest.get("kind", "")) in ["file", "enemy"]:
		return hovered_dest
	if str(payload.get("source", "")) in ["hand", "file"]:
		var enemy_dest := _enemy_drop_at(game, point, payload)
		if not enemy_dest.is_empty():
			return enemy_dest
	return hovered_dest


func _enemy_drop_at(game: Control, point: Vector2, payload: Dictionary) -> Dictionary:
	var widgets: Variant = game.get("battle_enemy_widgets")
	if not (widgets is Dictionary):
		return {}
	for enemy_widget in (widgets as Dictionary).values():
		if not (enemy_widget is Control) or not is_instance_valid(enemy_widget) \
				or not (enemy_widget as Control).is_visible_in_tree() \
				or bool(enemy_widget.get("disabled")):
			continue
		var local: Vector2 = (enemy_widget as Control).get_global_transform_with_canvas().affine_inverse() * point
		if enemy_widget.has_method("_has_point") and not bool(enemy_widget.call("_has_point", local)):
			continue
		if enemy_widget.has_method("_can_drop_data") and bool(enemy_widget.call("_can_drop_data", local, payload)):
			return {"control": enemy_widget, "local": local, "kind": "enemy"}
	return {}


func _cancel(game: Control) -> void:
	_clear_keyboard_grace()
	var widget: Control = game.battle_hand_card_widgets.get(card_id)
	var ghost: Control
	if is_instance_valid(widget) and is_instance_valid(widget.active_drag_preview):
		var visual: Control = widget.active_drag_preview.get_child(0)
		ghost = visual.duplicate() as Control
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		game._set_child_controls_mouse_ignored(ghost)
		var pose := game.get_global_transform_with_canvas().affine_inverse() * visual.get_global_transform_with_canvas()
		game.add_child(ghost)
		ghost.position = pose.origin
		ghost.rotation = pose.get_rotation()
		ghost.scale = pose.get_scale()
		ghost.z_as_relative = false
		ghost.z_index = 4095
	game.get_viewport().gui_cancel_drag()
	var returning_id := card_id
	card_id = -1
	held_key = 0
	pointer_drag = false
	lift_hold_armed = false
	click_candidate = -1
	if not is_instance_valid(ghost):
		return
	widget.modulate.a = 0.0
	var destination := game.get_global_transform_with_canvas().affine_inverse() * widget.get_global_transform_with_canvas()
	var tween := game.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(ghost, "position", destination.origin, 0.22)
	tween.tween_property(ghost, "rotation", destination.get_rotation(), 0.22)
	tween.tween_property(ghost, "scale", destination.get_scale(), 0.22)
	returning[returning_id] = {"ghost": ghost, "tween": tween}
	tween.finished.connect(func() -> void:
		if is_instance_valid(widget):
			widget.modulate.a = 1.0
		if is_instance_valid(ghost):
			ghost.queue_free()
		returning.erase(returning_id)
	)


func _hand_card_at(point: Vector2, widgets: Dictionary) -> int:
	var chosen := -1
	var highest_z := -1
	for id in widgets:
		var widget: Control = widgets[id]
		if not is_instance_valid(widget) or not widget.visible:
			continue
		var local_point := widget.get_global_transform_with_canvas().affine_inverse() * point
		if Rect2(Vector2.ZERO, widget.size).has_point(local_point) and widget.z_index >= highest_z:
			chosen = int(id)
			highest_z = widget.z_index
	return chosen
