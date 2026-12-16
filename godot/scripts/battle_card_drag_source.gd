extends PanelContainer

const CardDragPreviewLayer = preload("res://scripts/card_drag_preview_layer.gd")

var drag_payload: Dictionary = {}
var accepts_service_removal := false
var run_drag_payload: Dictionary = {}
var run_drop_target: Dictionary = {}
var run_drop_callback: Callable
var run_can_drop_callback: Callable
var ticket_drop_target: Dictionary = {}
var ticket_drop_callback: Callable
var ticket_can_drop_callback: Callable
var deck_drop_host: Control
var deck_drop_zone := "transfer"
var drag_hover_valid := false
var active_drag_preview: Control
var _is_active_drag_source := false

signal service_card_removed(card_id: int)

func _get_drag_data(_at_position: Vector2) -> Variant:
	var payload := run_drag_payload if not run_drag_payload.is_empty() else drag_payload
	if payload.is_empty():
		return null
	_is_active_drag_source = true
	set_drag_preview(_make_drag_preview(payload))
	_apply_drag_begin_source_state()
	return payload.duplicate(true)


func begin_keyboard_drag() -> void:
	if not drag_payload.is_empty():
		_is_active_drag_source = true
		var preview := _make_drag_preview(drag_payload)
		# Start from the hand pose instead of appearing at the cursor.
		preview.get_child(0).position = get_global_transform_with_canvas().origin - get_global_mouse_position()
		force_drag(drag_payload.duplicate(true), preview)


func _make_drag_preview(payload: Dictionary) -> Control:
	var preview := duplicate() as Control
	for extra_path in [
		"CompactCardStackBacks",
		"PendingRemovalCanvasGroup/CompactCardStackBacks",
		"CompactCardWrapper/InventoryCardCount",
		"PendingRemovalCanvasGroup/CompactCardWrapper/InventoryCardCount",
		"TicketContent/TicketCountBadge",
	]:
		var extra_node := preview.get_node_or_null(extra_path)
		if extra_node != null:
			extra_node.get_parent().remove_child(extra_node)
			extra_node.free()
	preview.size = size
	if str(payload.get("kind", "")) == "battle-card":
		preview.scale = Vector2.ONE
		preview.rotation = 0
		preview.pivot_offset = Vector2.ZERO
	var selected_card_size := size if not size.is_zero_approx() else custom_minimum_size
	if str(payload.get("kind", "")) == "battle-card" and str(payload.get("source", "")) == "hand":
		# Normalize a hovered card back to the shared full-card layout and scale.
		selected_card_size = Vector2(149.6, 210.1)
		preview.custom_minimum_size = selected_card_size
		preview.size = selected_card_size
		preload("res://scripts/card_visual_scale.gd").apply(preview, 1.0)
	active_drag_preview = CardDragPreviewLayer.create(preview, selected_card_size, "BattleCardDragPreview", true)
	if str(payload.get("kind", "")) == "battle-card" and str(payload.get("source", "")) == "hand":
		preview.set_deferred("size", selected_card_size)
	if str(payload.get("kind", "")) == "battle-card" and str(payload.get("source", "")) == "hand":
		# The source metadata is set by the hand builder, independently of cost.
		active_drag_preview.set_meta("drag_fixed_center", bool(get_meta("targeted_card", false)))
		active_drag_preview.set_meta("drag_start_global", get_global_transform_with_canvas().origin)
	return active_drag_preview


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if typeof(data) == TYPE_DICTIONARY and str(data.get("kind", "")) == "deck-case" \
			and is_instance_valid(deck_drop_host) and deck_drop_host.has_method("can_drop_deck_zone"):
		_set_drag_highlight(false)
		return bool(deck_drop_host.call("can_drop_deck_zone", deck_drop_zone, data))
	var can_accept_run_card := not run_drop_target.is_empty() and _can_drop_run_card(data)
	var can_accept_ticket := not ticket_drop_target.is_empty() and _can_drop_ticket(data)
	var can_remove_service_card := accepts_service_removal and typeof(data) == TYPE_DICTIONARY \
		and str(data.get("kind", "")) == "service-card" \
		and str(data.get("action", "")) == "remove"
	var can_accept := can_accept_run_card or can_accept_ticket or can_remove_service_card
	_set_drag_highlight(can_accept)
	return can_accept


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if typeof(data) == TYPE_DICTIONARY and str(data.get("kind", "")) == "deck-case" \
			and is_instance_valid(deck_drop_host) and deck_drop_host.has_method("drop_deck_zone"):
		deck_drop_host.call("drop_deck_zone", deck_drop_zone, data)
		_reset_drag_highlight()
		return
	if not run_drop_target.is_empty() and _can_drop_run_card(data):
		if run_drop_callback.is_valid():
			run_drop_callback.call(run_drop_target.duplicate(true), data.duplicate(true))
		_reset_drag_highlight()
		return
	if not ticket_drop_target.is_empty() and _can_drop_ticket(data):
		if ticket_drop_callback.is_valid():
			ticket_drop_callback.call(ticket_drop_target.duplicate(true), data.duplicate(true))
		_reset_drag_highlight()
		return
	if _can_drop_data(_at_position, data):
		service_card_removed.emit(int(data.get("card_id", -1)))
	_reset_drag_highlight()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		if not drag_payload.is_empty() and str(drag_payload.get("kind", "")) == "battle-card":
			var payload: Variant = get_viewport().gui_get_drag_data()
			if typeof(payload) == TYPE_DICTIONARY and str(payload.get("source", "")) == "hand" \
					and int(payload.get("card_id", -1)) == int(drag_payload.get("card_id", -2)):
				modulate.a = 0.16
		elif _is_active_drag_source:
			_apply_drag_begin_source_state()
	if what == NOTIFICATION_DRAG_END:
		if _is_active_drag_source:
			_is_active_drag_source = false
			var stack_count := int(get_meta("stack_count", 1))
			if stack_count > 1:
				_apply_visual_stack_count(stack_count)
		modulate.a = 0.0 if bool(get_meta("card_use_queued", false)) else 1.0
		_reset_drag_highlight()


func _apply_drag_begin_source_state() -> void:
	if not drag_payload.is_empty() and str(drag_payload.get("kind", "")) == "battle-card":
		return
	var stack_count := int(get_meta("stack_count", 1))
	if stack_count <= 1:
		modulate.a = 0.0
	else:
		_apply_visual_stack_count(stack_count - 1)


func _apply_visual_stack_count(display_count: int) -> void:
	if get_node_or_null("TicketContent") != null:
		preload("res://scripts/consumable_ticket_visual.gd").set_display_count(self, display_count)
	else:
		preload("res://scripts/compact_card_view.gd").set_display_count(self, display_count)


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


func _can_drop_ticket(data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY or str(data.get("kind", "")) != "run-ticket":
		return false
	if str(data.get("ticket_type", "")) != "extractTicket":
		return false
	if str(ticket_drop_target.get("action", "")) != "extract-deck-card":
		return false
	return ticket_can_drop_callback.is_valid() \
		and bool(ticket_can_drop_callback.call(ticket_drop_target, data))
