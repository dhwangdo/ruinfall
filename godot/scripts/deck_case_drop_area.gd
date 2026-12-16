extends Control

const TRANSFER_HOLD_MS := 600
var deck_drop_target: Dictionary = {}
var deck_drop_callback: Callable
var drag_hover_valid := false
var _hover_source := ""
var _hover_started := 0
var _progress := 0.0


func _ready() -> void:
	set_process(false)
	queue_redraw()


func _draw() -> void:
	if _progress > 0:
		var tint := Color("#8ddac5") if _progress >= 1.0 else Color("#ffe4a6")
		var width := size.x * _progress
		draw_rect(Rect2(0, 0, width, 2), tint)
		draw_rect(Rect2(0, size.y - 2, width, 2), tint)
		if _progress >= 1.0:
			draw_rect(Rect2(Vector2.ZERO, size), tint, false, 4)
	if str(deck_drop_target.get("area", "")) != "emptyOwned":
		return
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(1.0, 1.0, 1.0, 0.04), true)
	if size.x <= 10.0 or size.y <= 10.0:
		return
	var edge := Color(1.0, 1.0, 1.0, 0.3)
	var radius := 5.0
	draw_dashed_line(Vector2(radius, 0.5), Vector2(size.x - radius, 0.5), edge, 1.0, 5.0, true)
	draw_dashed_line(Vector2(size.x - 0.5, radius), Vector2(size.x - 0.5, size.y - radius), edge, 1.0, 5.0, true)
	draw_dashed_line(Vector2(size.x - radius, size.y - 0.5), Vector2(radius, size.y - 0.5), edge, 1.0, 5.0, true)
	draw_dashed_line(Vector2(0.5, size.y - radius), Vector2(0.5, radius), edge, 1.0, 5.0, true)
	draw_arc(Vector2(radius, radius), radius, PI, PI * 1.5, 8, edge, 1.0, true)
	draw_arc(Vector2(size.x - radius, radius), radius, -PI * 0.5, 0.0, 8, edge, 1.0, true)
	draw_arc(Vector2(size.x - radius, size.y - radius), radius, 0.0, PI * 0.5, 8, edge, 1.0, true)
	draw_arc(Vector2(radius, size.y - radius), radius, PI * 0.5, PI, 8, edge, 1.0, true)


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY or str(data.get("kind", "")) != "deck-case":
		_set_drag_highlight(false)
		return false
	var source_area := str(data.get("source_area", ""))
	var target_area := str(deck_drop_target.get("area", ""))
	var valid := false
	if target_area == "owned":
		valid = source_area == "owned" and str(data.get("deck_id", "")) != str(deck_drop_target.get("deck_id", ""))
	elif target_area == "emptyOwned":
		valid = source_area == "floor"
	elif target_area == "floor":
		valid = source_area == "owned"
	_set_drag_highlight(valid)
	if valid and target_area == "owned" and _hover_source != str(data.deck_id):
		_hover_source = str(data.deck_id)
		_hover_started = Time.get_ticks_msec()
		_progress = 0.0
		set_process(true)
	return valid


func _process(_delta: float) -> void:
	var hovered := get_viewport().gui_get_hovered_control()
	if not get_viewport().gui_is_dragging() or not hovered or (hovered != self and not is_ancestor_of(hovered)):
		_reset_drag_highlight()
		return
	if _progress < 1.0:
		_progress = minf(1.0, float(Time.get_ticks_msec() - _hover_started) / TRANSFER_HOLD_MS)
		queue_redraw()


func _drop_data(at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(at_position, data) or not deck_drop_callback.is_valid():
		_reset_drag_highlight()
		return
	var target := deck_drop_target.duplicate(true)
	if not _hover_source.is_empty() and Time.get_ticks_msec() - _hover_started >= TRANSFER_HOLD_MS:
		target["transfer_cards"] = true
	_reset_drag_highlight()
	deck_drop_callback.call(target, data.duplicate(true))


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		_reset_drag_highlight()
	elif what == NOTIFICATION_RESIZED:
		queue_redraw()


func _set_drag_highlight(enabled: bool) -> void:
	if not enabled:
		set_process(false)
		_hover_source = ""
		_progress = 0.0
		queue_redraw()
	if drag_hover_valid == enabled:
		return
	drag_hover_valid = enabled
	self_modulate = Color("#fff0c2") if enabled else Color.WHITE


func _reset_drag_highlight() -> void:
	_set_drag_highlight(false)
