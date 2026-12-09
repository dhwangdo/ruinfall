extends RefCounted
class_name PortTooltipBindings

const CardKeywords = preload("res://scripts/card_keywords.gd")

const BINDING_META := "port_tooltip_binding_installed"
const KIND_META := "port_tooltip_kind"
const PAYLOAD_META := "port_tooltip_payload"


static func bind_card(control: Control, card: Dictionary, display_description: String = "") -> void:
	var payload := card
	if not display_description.is_empty():
		payload = card.duplicate()
		payload["tooltip_display_description"] = display_description
	_bind(control, "keyword", payload)


static func bind_effects(control: Control, effects: Array) -> void:
	_bind(control, "effects", effects)


static func collect_effects(control: Control) -> Array[Dictionary]:
	var effects: Array[Dictionary] = []
	var kind := str(control.get_meta(KIND_META, ""))
	if kind in ["status", "debuff", "edition", "rule"]:
		var payload: Variant = control.get_meta(PAYLOAD_META)
		if payload is Dictionary:
			payload = payload.duplicate(true)
			var number := str(control.get_meta("tooltip_effect_number", ""))
			if not number.is_empty():
				payload["name"] = str(payload.get("name", "")) + " " + number
		effects.append({"kind": kind, "payload": payload})
	for child in control.get_children():
		if child is Control:
			effects.append_array(collect_effects(child))
	return effects


static func bind_sticker(control: Control, sticker_id: String) -> void:
	_bind(control, "sticker", sticker_id)


static func bind_edition(control: Control, edition_id: String) -> void:
	_bind(control, "edition", edition_id)


static func bind_status(control: Control, title: String, description: String, icon_id := "") -> void:
	_bind(control, "status", {"name": title, "description": description, "icon_id": icon_id})


static func bind_debuff(control: Control, title: String, description: String, icon_id := "") -> void:
	_bind(control, "debuff", {"name": title, "description": description, "icon_id": icon_id})


static func bind_rule(control: Control, card: Dictionary, icon_id := "rule") -> void:
	_bind(control, "rule", {"name": str(card.get("name", "룰")),
		"description": CardKeywords.plain_text(str(card.get("description", ""))), "icon_id": icon_id})


static func bind_enemy(control: Control, title: String, description: String, icon_id := "") -> void:
	_bind(control, "enemy", {"name": title, "description": description, "icon_id": icon_id})


static func _bind(control: Control, kind: String, payload: Variant) -> void:
	if not is_instance_valid(control):
		return
	control.set_meta(KIND_META, kind)
	control.set_meta(PAYLOAD_META, payload.duplicate(true) if payload is Dictionary or payload is Array else payload)
	if control.has_meta(BINDING_META):
		return
	control.set_meta(BINDING_META, true)
	var control_ref: WeakRef = weakref(control)
	var binding_script := load("res://scripts/tooltip_bindings.gd") as GDScript
	control.mouse_entered.connect(Callable(binding_script, "_on_mouse_entered").bind(control_ref))
	control.mouse_exited.connect(Callable(binding_script, "_on_mouse_exited").bind(control_ref))
	control.tree_exiting.connect(Callable(binding_script, "_on_mouse_exited").bind(control_ref))
	control.gui_input.connect(Callable(binding_script, "_on_touch_input").bind(control_ref))


static func _on_touch_input(event: InputEvent, control_ref: WeakRef) -> void:
	if not event is InputEventScreenTouch or not event.pressed:
		return
	var control := control_ref.get_ref() as Control
	if not is_instance_valid(control):
		return
	var bridge := _find_bridge(control)
	if bridge and bridge.has_method("_queue_touch_inspection") and bridge.has_method("_show_touch_tooltip"):
		bridge.call("_queue_touch_inspection", event.index, Callable(bridge, "_show_touch_tooltip").bind(control_ref))


static func _on_mouse_entered(control_ref: WeakRef) -> void:
	var control := control_ref.get_ref() as Control if control_ref else null
	if not is_instance_valid(control) or _pointer_input_blocked(control):
		return
	var bridge := _find_bridge(control)
	if bridge:
		bridge.call("_request_info_tooltip", str(control.get_meta(KIND_META, "")),
			control.get_meta(PAYLOAD_META), control)


static func _on_mouse_exited(control_ref: WeakRef) -> void:
	var control := control_ref.get_ref() as Control if control_ref else null
	if not is_instance_valid(control):
		return
	var bridge := _find_bridge(control)
	if bridge:
		bridge.call("_clear_info_tooltip", control)


static func _find_bridge(control: Control) -> Node:
	var current: Node = control
	while is_instance_valid(current):
		if current.has_method("_request_info_tooltip") and current.has_method("_clear_info_tooltip"):
			return current
		current = current.get_parent()
	return null


static func _pointer_input_blocked(control: Control) -> bool:
	for button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		if Input.is_mouse_button_pressed(button):
			return true
	var viewport := control.get_viewport()
	return viewport != null and viewport.has_method("gui_is_dragging") \
		and bool(viewport.call("gui_is_dragging"))
