extends Control

var deck_drop_target: Dictionary = {}
var deck_drop_callback: Callable
var swap_zone_control: Control
var drag_hover_valid := false
var _hover_zone := ""
var _zone_overlay: Control


func _ready() -> void:
	set_process(false)
	set_process_input(false)
	_ensure_zone_overlay()
	queue_redraw()


func _ensure_zone_overlay() -> void:
	if is_instance_valid(_zone_overlay):
		return
	var overlay := Control.new()
	overlay.name = "DeckDropZoneOverlay"
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 40
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(_draw_zone_overlay)
	add_child(overlay)
	_zone_overlay = overlay


func _split_x() -> float:
	if is_instance_valid(swap_zone_control):
		var local_right := swap_zone_control.get_global_rect().end.x - get_global_rect().position.x
		if local_right > 1.0:
			return clampf(local_right, 1.0, maxf(1.0, size.x))
	return minf(192.0, size.x * 0.3)


func _zone_for_local_position(at_position: Vector2) -> String:
	if str(deck_drop_target.get("area", "")) != "owned":
		return "full"
	return "swap" if at_position.x <= _split_x() else "transfer"


func _draw() -> void:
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


func _draw_zone_overlay() -> void:
	if not is_instance_valid(_zone_overlay) or not drag_hover_valid or _hover_zone.is_empty():
		return
	var overlay_size := _zone_overlay.size
	if overlay_size.x <= 2.0 or overlay_size.y <= 2.0:
		return
	var split := _split_x()
	if is_instance_valid(swap_zone_control):
		var overlay_split := swap_zone_control.get_global_rect().end.x - _zone_overlay.get_global_rect().position.x
		if overlay_split > 1.0:
			split = overlay_split
	if _hover_zone == "swap":
		var clamped_split := clampf(split, 2.0, overlay_size.x)
		var rect := Rect2(1.0, 1.0, maxf(0.0, clamped_split - 1.0), maxf(0.0, overlay_size.y - 2.0))
		_zone_overlay.draw_rect(rect, Color("#ffd27d", 0.14), true)
		_zone_overlay.draw_rect(rect, Color("#ffd27d", 0.95), false, 3.0)
	elif _hover_zone == "transfer":
		var clamped_split := clampf(split, 1.0, overlay_size.x - 2.0)
		var rect := Rect2(clamped_split, 1.0, maxf(0.0, overlay_size.x - clamped_split - 1.0), maxf(0.0, overlay_size.y - 2.0))
		_zone_overlay.draw_rect(rect, Color("#8ddac5", 0.14), true)
		_zone_overlay.draw_rect(rect, Color("#8ddac5", 0.95), false, 3.0)
	else:
		var rect := Rect2(1.0, 1.0, maxf(0.0, overlay_size.x - 2.0), maxf(0.0, overlay_size.y - 2.0))
		_zone_overlay.draw_rect(rect, Color("#fff0c2", 0.10), true)
		_zone_overlay.draw_rect(rect, Color("#fff0c2", 0.88), false, 2.5)


func can_drop_deck_zone(zone: String, data: Variant) -> bool:
	if not _is_valid_deck_case(data):
		_set_drag_highlight(false, "")
		return false
	var resolved := zone if (str(deck_drop_target.get("area", "")) == "owned" and zone in ["swap", "transfer"]) else "full"
	_set_drag_highlight(true, resolved)
	return true


func drop_deck_zone(zone: String, data: Variant) -> void:
	if not _is_valid_deck_case(data) or not deck_drop_callback.is_valid():
		_reset_drag_highlight()
		return
	var target := deck_drop_target.duplicate(true)
	if str(target.get("area", "")) == "owned" and zone == "transfer":
		target["transfer_cards"] = true
	_reset_drag_highlight()
	deck_drop_callback.call(target, data.duplicate(true))


func _is_valid_deck_case(data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY or str(data.get("kind", "")) != "deck-case":
		return false
	var source_area := str(data.get("source_area", ""))
	var target_area := str(deck_drop_target.get("area", ""))
	if target_area == "owned":
		return source_area == "owned" and str(data.get("deck_id", "")) != str(deck_drop_target.get("deck_id", ""))
	if target_area == "emptyOwned":
		return source_area == "floor"
	if target_area == "floor":
		return source_area == "owned"
	return false


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	return can_drop_deck_zone(_zone_for_local_position(at_position), data)


func _input(event: InputEvent) -> void:
	if not drag_hover_valid:
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		var local_motion := make_input_local(motion) as InputEventMouseMotion
		if local_motion == null or not Rect2(Vector2.ZERO, size).has_point(local_motion.position):
			_reset_drag_highlight()


func _process(_delta: float) -> void:
	var vp := get_viewport()
	if vp == null or not vp.gui_is_dragging():
		_reset_drag_highlight()


func _drop_data(at_position: Vector2, data: Variant) -> void:
	drop_deck_zone(_zone_for_local_position(at_position), data)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_WM_MOUSE_EXIT:
		_reset_drag_highlight()
	elif what == NOTIFICATION_RESIZED:
		queue_redraw()
		if is_instance_valid(_zone_overlay):
			_zone_overlay.queue_redraw()


func _set_drag_highlight(enabled: bool, zone: String = "") -> void:
	_ensure_zone_overlay()
	var next_zone := zone if enabled else ""
	var changed := drag_hover_valid != enabled or _hover_zone != next_zone
	drag_hover_valid = enabled
	_hover_zone = next_zone
	set_process(enabled)
	set_process_input(enabled)
	if changed:
		if is_instance_valid(_zone_overlay):
			_zone_overlay.queue_redraw()
		queue_redraw()


func _reset_drag_highlight() -> void:
	_set_drag_highlight(false, "")
