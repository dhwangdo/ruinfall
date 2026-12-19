extends Control
class_name BattleCardFlights

const BattleSpeed = preload("res://scripts/battle_animation_speed.gd")

signal finished(cancelled: bool)
signal stop_cue_due(skip_seconds: float)
signal hand_cue_due(card_id: int)

const DRAW_DURATION_MS := 300.0
const DELIVERY_DURATION_MS := 820.0
const STAGGER_MS := 50.0
const DRAW_EASING := Vector4(0.2, 0.72, 0.25, 1.0)
const CLEAR_OVERSHOOT := 0.10
const CLEAR_RECOIL_MS := 70.0
const CLEAR_TILT := 1.5
const STOP_PEAK_SECONDS := 0.07885
const PLACE_PEAK_SECONDS := 0.059
const HAND_CUE_INTERVAL_SECONDS := 0.075

var _flight_items: Array[Dictionary] = []
var _card_builder: Callable
var _reduced_motion := false
var _flights: Array[Dictionary] = []
var _elapsed_ms := 0.0
var _running := false
var _completed := true
var _stop_at := 1.0
var _brake_at := 1.0
var _brake_ms := 0.0
var _last_brake_ms := -1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func configure(items: Array, card_builder: Callable, reduced_motion := false) -> void:
	if _running:
		cancel()
	_flight_items.clear()
	for item in items:
		if item is Dictionary:
			_flight_items.append(item.duplicate())
	_card_builder = card_builder
	_reduced_motion = reduced_motion


func play(stop_at := 1.0, instant := false) -> void:
	if _running:
		cancel()
	_stop_at = stop_at
	_last_brake_ms = -1.0
	if _stop_at < 1.0:
		_brake_at = minf(1.0, _stop_at + CLEAR_OVERSHOOT)
		# Invert the draw curve so recoil starts at the same distance at any frame rate.
		var inverse := Vector4(DRAW_EASING.y, DRAW_EASING.x, DRAW_EASING.w, DRAW_EASING.z)
		_brake_ms = DRAW_DURATION_MS * _bezier_ease(_brake_at, inverse)
	_flights.clear()
	_elapsed_ms = 0.0
	_completed = false
	_running = true
	if _reduced_motion or not _card_builder.is_valid():
		_finish(false)
		return

	for index in _flight_items.size():
		var item := _flight_items[index]
		var target := item.get("target") as Control
		var source_rect: Rect2 = item.get("source_rect", Rect2())
		if not is_instance_valid(target) or not target.is_inside_tree() or not target.is_visible_in_tree() \
				or target.get_global_rect().size.x <= 0.0 or target.get_global_rect().size.y <= 0.0 \
				or source_rect.size.x <= 0.0 or source_rect.size.y <= 0.0:
			continue

		var ghost := _card_builder.call(item.get("card")) as Control
		if not is_instance_valid(ghost):
			continue
		ghost.name = "BattleCardFlightGhost_%d" % index
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost.focus_mode = Control.FOCUS_NONE
		ghost.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		_add_child_ignore_mouse(ghost)
		ghost.size = target.size

		var parent_transform := get_global_transform_with_canvas()
		var parent_inverse := parent_transform.affine_inverse()
		var target_transform := parent_inverse * target.get_global_transform_with_canvas()
		var source_center_global := source_rect.position + source_rect.size * 0.5
		var source_center := parent_inverse * source_center_global
		# The source pose is absolute; only the final pose uses the hand fan transform.
		var start_basis_transform := Transform2D(deg_to_rad(-3.0), Vector2(0.94, 0.94), 0.0, Vector2.ZERO)
		var start_transform := Transform2D(
			start_basis_transform.x,
			start_basis_transform.y,
			source_center - start_basis_transform.basis_xform(target.size * 0.5)
		)
		_set_control_pose(ghost, start_transform)
		ghost.modulate.a = 0.8
		var original_visibility := target.visible
		var original_modulate := target.modulate
		var hidden_modulate := original_modulate
		hidden_modulate.a = 0.0
		target.modulate = hidden_modulate
		var delay := float(item.get("delay_ms", float(index) * STAGGER_MS))
		if _stop_at < 1.0 and not instant:
			_last_brake_ms = maxf(_last_brake_ms, delay + _brake_ms)
		_flights.append({
			"ghost": ghost,
			"hand_card_id": item.get("hand_card_id", null),
			"target": target,
			"original_visibility": original_visibility,
			"original_modulate": original_modulate,
			"from": start_transform,
			"arc": _arc_transform(start_transform, target_transform, target.size),
			"to": target_transform,
			"duration": DELIVERY_DURATION_MS if bool(item.get("enemy_delivery", false)) else DRAW_DURATION_MS,
			"delay": delay,
			"enemy_delivery": bool(item.get("enemy_delivery", false)),
		})

	if _flights.is_empty():
		_finish(false)
		return
	if _stop_at == 1.0:
		_schedule_hand_cues()
	if instant:
		_advance_flights(INF)
	else:
		_check_stop_cue()
		set_process(true)


func _schedule_hand_cues() -> void:
	var hand := _flights.filter(func(flight): return flight.hand_card_id != null)
	if hand.is_empty():
		return
	var last: Dictionary = hand.back()
	var peak_ms := BattleSpeed.advance(PLACE_PEAK_SECONDS) * 1000.0
	var last_start_ms := maxf(0.0, last.delay + last.duration - peak_ms)
	if hand.size() == 1:
		last.cue_ms = last_start_ms
		return
	# Start a batch immediately and fit its last tap inside the existing animation.
	var interval_ms := minf(BattleSpeed.advance(HAND_CUE_INTERVAL_SECONDS) * 1000.0,
			last_start_ms / (hand.size() - 1))
	hand_cue_due.emit(hand[0].hand_card_id)
	for i in range(1, hand.size()):
		hand[i].cue_ms = i * interval_ms


func cancel() -> void:
	if not _running:
		return
	for flight in _flights:
		_restore_flight(flight)
	_flights.clear()
	_finish(true)


func _process(delta: float) -> void:
	if not _running:
		return
	_advance_flights(BattleSpeed.advance(delta) * 1000.0)


func _check_stop_cue() -> void:
	if _last_brake_ms < 0.0:
		return
	# Audio runs at 1x. Seek past any lead-in that no longer fits before the impact.
	var remaining := BattleSpeed.seconds((_last_brake_ms - _elapsed_ms) / 1000.0)
	if remaining <= STOP_PEAK_SECONDS:
		_last_brake_ms = -1.0
		stop_cue_due.emit(STOP_PEAK_SECONDS - maxf(0.0, remaining))


func _advance_flights(milliseconds: float) -> void:
	_elapsed_ms += milliseconds
	_check_stop_cue()
	var all_paused := _stop_at < 1.0
	for index in range(_flights.size() - 1, -1, -1):
		var flight := _flights[index]
		if flight.has("cue_ms") and _elapsed_ms >= flight.cue_ms:
			flight.erase("cue_ms")
			hand_cue_due.emit(flight.hand_card_id)
		var local_elapsed := _elapsed_ms - float(flight["delay"])
		if local_elapsed < 0.0:
			all_paused = false
			continue
		var duration: float = flight["duration"]
		var progress := clampf(local_elapsed / duration, 0.0, 1.0)
		var eased_progress := _bezier_ease(progress)
		var tilt := 0.0
		if _stop_at < 1.0:
			var recoil := (local_elapsed - _brake_ms) / CLEAR_RECOIL_MS
			if recoil < 1.0:
				all_paused = false
			if recoil >= 0.0:
				eased_progress = lerpf(_brake_at, _stop_at, smoothstep(0.0, 1.0, recoil))
				if recoil < 1.0:
					var direction := -1.0 if flight.to.origin.x < flight.from.origin.x else 1.0
					tilt = direction * deg_to_rad(CLEAR_TILT) * sin(PI * recoil)
		var eased_transform: Transform2D
		if bool(flight["enemy_delivery"]):
			eased_transform = _delivery_transform(flight, eased_progress)
		else:
			eased_transform = _interpolate_pose(flight["from"], flight["to"], eased_progress)
		var ghost := flight["ghost"] as Control
		if is_instance_valid(ghost):
			if tilt != 0.0:
				var half := ghost.size * 0.5
				eased_transform = eased_transform.translated_local(half).rotated_local(tilt).translated_local(-half)
			_set_control_pose(ghost, eased_transform)
			ghost.modulate.a = _delivery_opacity(eased_progress) if bool(flight["enemy_delivery"]) \
				else lerpf(0.8, 1.0, eased_progress)
		if progress >= 1.0 and _stop_at == 1.0:
			_restore_flight(flight)
			_flights.remove_at(index)
	if all_paused:
		# CLEAR keeps the ghosts in this layer for the return flight.
		_flights.clear()
	if _flights.is_empty():
		_finish(false)


func _delivery_transform(flight: Dictionary, eased_progress: float) -> Transform2D:
	if eased_progress <= 0.18:
		return flight["from"]
	if eased_progress <= 0.64:
		var segment := (eased_progress - 0.18) / 0.46
		return _interpolate_pose(flight["from"], flight["arc"], segment)
	var final_segment := (eased_progress - 0.64) / 0.36
	return _interpolate_pose(flight["arc"], flight["to"], final_segment)


func _delivery_opacity(eased_progress: float) -> float:
	if eased_progress <= 0.18:
		return lerpf(0.8, 0.92, eased_progress / 0.18)
	if eased_progress <= 0.64:
		return lerpf(0.92, 1.0, (eased_progress - 0.18) / 0.46)
	return 1.0


func _arc_transform(from_pose: Transform2D, to_pose: Transform2D, card_size: Vector2) -> Transform2D:
	var from_center := from_pose * (card_size * 0.5)
	var to_center := to_pose * (card_size * 0.5)
	var center := from_center.lerp(to_center, 0.58) + Vector2.UP * 90.0
	var basis := Transform2D(deg_to_rad(7.0), Vector2.ONE, 0.0, Vector2.ZERO)
	return Transform2D(basis.x, basis.y, center - basis.basis_xform(card_size * 0.5))


func _interpolate_pose(from_pose: Transform2D, to_pose: Transform2D, amount: float) -> Transform2D:
	return Transform2D(
		from_pose.x.lerp(to_pose.x, amount),
		from_pose.y.lerp(to_pose.y, amount),
		from_pose.origin.lerp(to_pose.origin, amount)
	)


func _set_control_pose(control: Control, pose: Transform2D) -> void:
	control.position = pose.origin
	control.rotation = pose.x.angle()
	var y_sign := -1.0 if pose.determinant() < 0.0 else 1.0
	control.scale = Vector2(pose.x.length(), pose.y.length() * y_sign)


func _bezier_ease(progress: float, curve := DRAW_EASING) -> float:
	var x := clampf(progress, 0.0, 1.0)
	var low := 0.0
	var high := 1.0
	for _iteration in 14:
		var t := (low + high) * 0.5
		if _cubic(0.0, curve.x, curve.z, 1.0, t) < x:
			low = t
		else:
			high = t
	return _cubic(0.0, curve.y, curve.w, 1.0, (low + high) * 0.5)


func _cubic(a: float, b: float, c: float, d: float, t: float) -> float:
	var inverse := 1.0 - t
	return inverse * inverse * inverse * a + 3.0 * inverse * inverse * t * b \
		+ 3.0 * inverse * t * t * c + t * t * t * d


func _add_child_ignore_mouse(ghost: Control) -> void:
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_descendant_mouse_ignore(ghost)
	add_child(ghost)


func _set_descendant_mouse_ignore(root: Control) -> void:
	for child in root.get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_set_descendant_mouse_ignore(child)


func _restore_flight(flight: Dictionary) -> void:
	var target := flight.get("target") as Control
	if is_instance_valid(target):
		target.visible = bool(flight["original_visibility"])
		target.modulate = flight["original_modulate"]
	var ghost := flight.get("ghost") as Control
	if is_instance_valid(ghost):
		if ghost.get_parent() == self:
			remove_child(ghost)
		ghost.queue_free()


func _finish(cancelled: bool) -> void:
	if _completed:
		return
	_completed = true
	_running = false
	set_process(false)
	finished.emit(cancelled)


func _exit_tree() -> void:
	if _running:
		for flight in _flights:
			_restore_flight(flight)
		_flights.clear()
		_finish(true)
