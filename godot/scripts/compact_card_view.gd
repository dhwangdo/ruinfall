extends RefCounted

const Quantity = preload("res://scripts/card_quantity.gd")
const CardUse = preload("res://scripts/card_use.gd")
const RoleMark = preload("res://scripts/card_role_mark.gd")
const LegendaryArt = preload("res://scripts/legendary_card_art.gd")
const EventArt = preload("res://scripts/event_card_art.gd")

const Face = preload("res://scripts/compact_card_face.gd")
const FullFace = preload("res://scripts/full_card_face.gd")
const TooltipBindings = preload("res://scripts/tooltip_bindings.gd")
const BattleCardDragSourceScript = preload("res://scripts/battle_card_drag_source.gd")
const DeckEditorCardStackScript = preload("res://scripts/deck_editor_card_stack.gd")

const CARD_SIZE := Face.SIZE
static var _map_frame_styles: Dictionary = {}


static func draw_map_preview(canvas: CanvasItem, card: Dictionary, rect: Rect2, simple := false) -> void:
	if not rect.has_area():
		return
	var frame_color := rarity_frame_color(card)
	var paper := paper_color_for(card)
	var key := Vector2i(frame_color.to_rgba32(), paper.to_rgba32())
	if not _map_frame_styles.has(key):
		_map_frame_styles[key] = _make_frame_style(card)
	var frame: StyleBoxFlat = _map_frame_styles[key]
	canvas.draw_set_transform(rect.position, 0.0, rect.size / CARD_SIZE)
	if simple:
		# The zoomed-out silhouette follows the same local transform as the face.
		var margin := 0.8 * CARD_SIZE.x / rect.size.x
		var backing := StyleBoxFlat.new()
		backing.bg_color = Color("#0b0c0e")
		backing.set_corner_radius_all(Face.RADIUS + roundi(margin))
		backing.anti_aliasing_size = CARD_SIZE.x / rect.size.x
		canvas.draw_style_box(backing, Rect2(Vector2.ZERO, CARD_SIZE).grow(margin))
	canvas.draw_style_box(frame, Rect2(Vector2.ZERO, CARD_SIZE))
	Face.draw_front(canvas, card, "" if simple else _compact_display_name(card), band_color_for(card), simple)
	canvas.draw_set_transform(Vector2.ZERO)


static func create(
	card: Dictionary,
	count: int,
	hover_enter: Callable,
	hover_exit: Callable,
	interactive: bool = true
) -> Control:
	var band_color := band_color_for(card)
	var frame_style := _make_frame_style(card)
	var card_copy := card.duplicate(true)

	var source: Control = BattleCardDragSourceScript.new()
	source.set_meta("stack_count", count)
	source.oversampling_with_scale = CanvasItem.OVERSAMPLING_WITH_SCALE_ENABLED
	source.custom_minimum_size = CARD_SIZE
	source.size = CARD_SIZE
	source.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	source.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	source.mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	source.add_theme_stylebox_override("panel", frame_style)
	if interactive and hover_enter.is_valid():
		source.mouse_entered.connect(hover_enter.bind(source, card_copy))
	if interactive and hover_exit.is_valid():
		source.mouse_exited.connect(hover_exit)
	if interactive:
		TooltipBindings.bind_card(source, card_copy)

	var layers := mini(5, maxi(0, count - 1))
	if layers > 0:
		var stack_backs: Control = DeckEditorCardStackScript.new()
		stack_backs.name = "CompactCardStackBacks"
		stack_backs.set("layers", layers)
		stack_backs.set("frame", frame_style)
		var edge_color := band_color
		if RoleMark.shows_on(card):
			edge_color = RoleMark.COST_COLORS[CardUse.role(card)]
		elif FullFace.is_bookmarked(card):
			edge_color = FullFace.RARE_BAND
		stack_backs.set("band_color", edge_color)
		stack_backs.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack_backs.show_behind_parent = true
		stack_backs.custom_minimum_size = Vector2.ZERO
		source.add_child(stack_backs)

	var wrapper := Control.new()
	wrapper.name = "CompactCardWrapper"
	wrapper.mouse_filter = Control.MOUSE_FILTER_PASS if interactive else Control.MOUSE_FILTER_IGNORE
	wrapper.custom_minimum_size = Vector2.ZERO
	wrapper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	source.add_child(wrapper)

	var visual := Face.new()
	visual.name = "CompactCardVisual"
	visual.card = card_copy
	visual.title = _compact_display_name(card)
	visual.band_color = band_color
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrapper.add_child(visual)
	if count > 1:
		var quantity := Quantity.new()
		quantity.name = "InventoryCardCount"
		quantity.set_stack_count(count, CARD_SIZE - Vector2(5, 5))
		wrapper.add_child(quantity)
	return source


static func is_native_token(card: Dictionary) -> bool:
	return RoleMark.is_native_token(card)


static func rarity_frame_color(card: Dictionary, role_frame := Color("#827e76")) -> Color:
	var ink := RoleMark.family_ink(card)
	if ink != Color.TRANSPARENT:
		return ink
	if RoleMark.shows_on(card):
		return role_frame
	if card.get("rarity") == "legendary":
		return LegendaryArt.FRAME
	match card.get("rarity"):
		"rare": return FullFace.RARE_FRAME
		"status": return Color("#95413b")
		_: return Color("#a19883")


static func band_color_for(card: Dictionary) -> Color:
	var ink := RoleMark.family_ink(card)
	return ink if ink != Color.TRANSPARENT else rarity_band_color(str(card.get("rarity", "starter")))


static func paper_color_for(card: Dictionary) -> Color:
	if EventArt.applies_to(card):
		return EventArt.PAPER
	if is_native_token(card):
		return Color("#e0f2e8")
	match card.get("rarity"):
		"legendary": return LegendaryArt.PAPER
		"rare": return FullFace.RARE_PAPER
		"permanent": return Color("#e1ded6")
		"status": return Color("#e8d9cc")
		_: return FullFace.PAPER


static func rarity_band_color(rarity: String, native_token: bool = false) -> Color:
	if native_token:
		return RoleMark.TOKEN
	match rarity:
		"starter", "basic", "special", "rare", "legendary": return Color.TRANSPARENT
		"status": return Color("#e34b58")
		"permanent": return RoleMark.PERMANENT
		_: return Color("#756a60")


static func _compact_display_name(card: Dictionary) -> String:
	var display_name := str(card.get("name", "카드"))
	var effect := str(card.get("effect", ""))
	var forged := bool(card.get("forged", false))
	if effect in ["obsidianDagger", "obsidian_dagger"]:
		var forge_count := 1 if forged else 0
		var completed_value: Variant = card.get("forgeCostsCompleted", card.get("forge_costs_completed"))
		if completed_value is Array:
			forge_count = completed_value.size()
		if forge_count > 0:
			display_name += " +%d" % forge_count
	elif forged and effect not in ["astronomyResearch", "necromancyResearch", "astronomy_research", "necromancy_research"]:
		display_name += "+"
	return display_name


static func _make_frame_style(card: Dictionary) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = paper_color_for(card)
	style.border_color = rarity_frame_color(card)
	style.set_border_width_all(FullFace.frame_width(card))
	style.set_corner_radius_all(Face.RADIUS)
	style.set_content_margin_all(0)
	return style


static func set_display_count(card_widget: Control, display_count: int) -> void:
	if not is_instance_valid(card_widget):
		return
	var total_count := int(card_widget.get_meta("stack_count", 1))
	var total_layers := mini(5, maxi(0, total_count - 1))
	var new_layers := mini(5, maxi(0, display_count - 1))
	var shift_left := maxi(0, total_layers - new_layers) * 7
	var parent_margin := card_widget.get_parent() as MarginContainer
	if parent_margin != null:
		parent_margin.add_theme_constant_override("margin_left", new_layers * 7)
		parent_margin.add_theme_constant_override("margin_right", shift_left)
	var stack_backs := card_widget.get_node_or_null("CompactCardStackBacks") as Control
	if stack_backs == null:
		stack_backs = card_widget.get_node_or_null("PendingRemovalCanvasGroup/CompactCardStackBacks") as Control
	if stack_backs != null:
		stack_backs.set("layers", new_layers)
		stack_backs.visible = new_layers > 0
		stack_backs.queue_redraw()
	var badge := card_widget.get_node_or_null("CompactCardWrapper/InventoryCardCount") as Quantity
	if badge == null:
		badge = card_widget.get_node_or_null("PendingRemovalCanvasGroup/CompactCardWrapper/InventoryCardCount") as Quantity
	if badge != null:
		badge.set_stack_count(display_count, CARD_SIZE - Vector2(5, 5))
