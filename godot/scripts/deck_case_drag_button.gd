extends Button

const CardDragPreviewLayer = preload("res://scripts/card_drag_preview_layer.gd")
const DeckCaseHeading = preload("res://scripts/deck_case_heading.gd")
const PREVIEW_SIZE := Vector2(190, 100)

var deck_drag_payload: Dictionary = {}
var deck_preview_data: Dictionary = {}
var deck_drop_host: Control
var deck_drop_zone := "swap"
var _is_active_drag_source := false


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if typeof(data) == TYPE_DICTIONARY and str(data.get("kind", "")) == "deck-case" \
			and is_instance_valid(deck_drop_host) and deck_drop_host.has_method("can_drop_deck_zone"):
		return bool(deck_drop_host.call("can_drop_deck_zone", deck_drop_zone, data))
	return false


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if typeof(data) == TYPE_DICTIONARY and str(data.get("kind", "")) == "deck-case" \
			and is_instance_valid(deck_drop_host) and deck_drop_host.has_method("drop_deck_zone"):
		deck_drop_host.call("drop_deck_zone", deck_drop_zone, data)


static func case_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#30291f")
	style.border_color = Color("#a68750")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	return style


func _get_drag_data(_at_position: Vector2) -> Variant:
	if deck_drag_payload.is_empty():
		return null
	_is_active_drag_source = true
	var preview := Panel.new()
	preview.size = PREVIEW_SIZE
	preview.add_theme_stylebox_override("panel", case_style())
	var heading := DeckCaseHeading.new()
	heading.configure(str(deck_preview_data.get("name", "덱")), deck_preview_data.get("editions", []),
		int(deck_preview_data.get("count", 0)), int(deck_preview_data.get("capacity", 0)), true,
		bool(deck_preview_data.get("show_icon", false)))
	preview.add_child(heading)
	set_drag_preview(CardDragPreviewLayer.create(preview, PREVIEW_SIZE, "DeckCaseDragPreview"))
	modulate.a = 0.0
	return deck_drag_payload.duplicate(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN and _is_active_drag_source:
		modulate.a = 0.0
	elif what == NOTIFICATION_DRAG_END and _is_active_drag_source:
		_is_active_drag_source = false
		modulate.a = 1.0
