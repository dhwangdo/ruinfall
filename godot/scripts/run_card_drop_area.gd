extends Control

var run_drop_target: Dictionary = {}
var run_drop_callback: Callable
var run_can_drop_callback: Callable
var run_will_remove_callback: Callable
var row_panel: Control
var deck_drop_host: Control
var deck_drop_zone := "transfer"
var drag_hover_valid := false


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if typeof(data) == TYPE_DICTIONARY and str(data.get("kind", "")) == "deck-case" \
			and is_instance_valid(deck_drop_host) and deck_drop_host.has_method("can_drop_deck_zone"):
		_set_drag_highlight(false)
		return bool(deck_drop_host.call("can_drop_deck_zone", deck_drop_zone, data))
	var can_accept := not run_drop_target.is_empty() and _can_drop_run_card(data)
	_set_drag_highlight(can_accept)
	return can_accept


func _drop_data(at_position: Vector2, data: Variant) -> void:
	if typeof(data) == TYPE_DICTIONARY and str(data.get("kind", "")) == "deck-case" \
			and is_instance_valid(deck_drop_host) and deck_drop_host.has_method("drop_deck_zone"):
		deck_drop_host.call("drop_deck_zone", deck_drop_zone, data)
		_reset_drag_highlight()
		return
	if _can_drop_data(at_position, data) and run_drop_callback.is_valid():
		run_drop_callback.call(run_drop_target.duplicate(true), data.duplicate(true))
	_reset_drag_highlight()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		var data: Variant = get_viewport().gui_get_drag_data()
		if typeof(data) == TYPE_DICTIONARY and str(data.get("kind", "")) == "run-card":
			var allowed := not run_can_drop_callback.is_valid() or bool(run_can_drop_callback.call(run_drop_target, data))
			_set_row_unavailable(not allowed)
			var will_remove := allowed and run_will_remove_callback.is_valid() \
				and bool(run_will_remove_callback.call(run_drop_target, data))
			_set_row_pending_removal(will_remove)
	elif what == NOTIFICATION_DRAG_END:
		_set_row_unavailable(false)
		_set_row_pending_removal(false)
		_reset_drag_highlight()


func _set_row_pending_removal(pending_removal: bool) -> void:
	if not is_instance_valid(row_panel):
		return
	var overlay := row_panel.get_node_or_null("RowRemovalOverlay") as Control
	if overlay != null:
		overlay.visible = pending_removal


func _set_row_unavailable(unavailable: bool) -> void:
	if not is_instance_valid(row_panel):
		return
	var filter := row_panel.get_node_or_null("RowUnavailableFilter") as Control
	if filter != null:
		filter.visible = unavailable
	var content := row_panel.get_node_or_null("RowContent") as Control
	if content != null:
		content.modulate = Color(0.45, 0.45, 0.45, 0.82) if unavailable else Color.WHITE


func _set_drag_highlight(enabled: bool) -> void:
	if drag_hover_valid == enabled:
		return
	drag_hover_valid = enabled


func _reset_drag_highlight() -> void:
	_set_drag_highlight(false)


func _can_drop_run_card(data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var source_area := str(data.get("source_area", ""))
	var target_area := str(run_drop_target.get("area", ""))
	if str(data.get("kind", "")) == "run-ticket":
		return (source_area == "floor" and target_area == "inventory") \
			or (source_area == "inventory" and target_area == "floor")
	if str(data.get("kind", "")) != "run-card":
		return false
	if run_can_drop_callback.is_valid() and not bool(run_can_drop_callback.call(run_drop_target, data)):
		return false
	if source_area == "pendingRemoval" and target_area == "deck":
		return str(data.get("source_deck_id", "")) == str(run_drop_target.get("deck_id", ""))
	if source_area == "deck" and target_area == "deck":
		return str(data.get("source_deck_id", "")) != str(run_drop_target.get("deck_id", ""))
	if source_area in ["inventory", "floor"] and target_area == "deck":
		return true
	if source_area in ["deck", "floor"] and target_area == "inventory":
		return true
	return source_area in ["inventory", "deck"] and target_area == "floor"
