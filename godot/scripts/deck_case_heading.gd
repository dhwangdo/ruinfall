extends Control

const DeckEditions = preload("res://scripts/deck_editions.gd")
const TooltipBindings = preload("res://scripts/tooltip_bindings.gd")
const DeckIconArt = preload("res://scripts/deck_icon_art.gd")
const Typefaces = preload("res://scripts/card_typefaces.gd")
const Badge = preload("res://scripts/battle_indicator_badge.gd")
const EditionShader = preload("res://shaders/deck_edition_icon.gdshader")
var _compact_text_width := 0.0

const TINTS := [Color("#9eb3e0"), Color("#94ced4"), Color("#d0acd9"), Color("#e8c374")]
const ICON_ALIASES := {"ambush": "ambush", "royal": "tyrant", "giftFromFuture": "treasure"}
static var _edition_material: ShaderMaterial

const NAME_SIZE := 15
const EDITION_SIZE := 13
const COUNT_SIZE := 16
const COUNT_COLOR := Color("#f7f3ea")


class DeckTitle extends Label:
	func _init(deck_name: String) -> void:
		text = "덱 「%s」" % deck_name

	func _draw() -> void:
		var font := get_theme_font("font")
		var px := get_theme_font_size("font_size")
		var ink := Color(get_theme_color("font_color"), 0.8)
		for index in [2, text.length() - 1]:
			var bounds := get_character_bounds(index)
			if bounds.has_area() and bounds.end.x <= size.x:
				var origin := bounds.position + Vector2(0, font.get_ascent(px))
				origin.x += 1 if text[index] == "「" else -1
				draw_string(font, origin, text[index], HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


func configure(deck_name: String, editions: Array, card_count: int, capacity: int,
	centered := false, show_icon := true, selected := false) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	var content := VBoxContainer.new()
	content.name = "DeckCaseHeadingContent"
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 50.0 if show_icon else 12.0
	content.offset_right = -20.0 if centered and show_icon else -12.0
	content.add_theme_constant_override("separation", 6)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	if show_icon:
		var icon := deck_icon(editions, 44 if centered else 36)
		icon.anchor_top = 0.5
		icon.anchor_bottom = 0.5
		var icon_side := icon.custom_minimum_size.x
		icon.offset_left = 6.0 if centered else 10.0
		icon.offset_right = icon.offset_left + icon_side
		icon.offset_top = -icon_side * 0.5
		icon.offset_bottom = icon_side * 0.5
		add_child(icon)

	var name_label := DeckTitle.new(deck_name)
	name_label.name = "DeckCaseNameLabel"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	name_label.add_theme_font_override("font", Typefaces.CARD_BOLD)
	name_label.add_theme_font_size_override("font_size", NAME_SIZE)
	name_label.add_theme_color_override("font_color", Color("#ffe0a2") if selected else Color("#f1ece0"))
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS_FORCE
	name_label.clip_text = true
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(name_label)

	var count_label := Label.new()
	count_label.name = "DeckCaseCountLabel"
	count_label.text = "%d / %d" % [card_count, capacity]
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	count_label.add_theme_font_override("font", Typefaces.CARD_BOLD)
	count_label.add_theme_font_size_override("font_size", COUNT_SIZE)
	count_label.add_theme_color_override("font_color", Color("#ffe2a9") if selected else COUNT_COLOR)
	count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(count_label)
	if show_icon and centered:
		_compact_text_width = maxf(Typefaces.CARD_BOLD.get_string_size(name_label.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x,
			Typefaces.CARD_BOLD.get_string_size(count_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, COUNT_SIZE).x)
		_compact_text_width = ceilf(_compact_text_width)
		resized.connect(_layout_compact_heading)
		_layout_compact_heading.call_deferred()
	_add_editions(editions, content, centered)


static func deck_icon(editions: Array, side: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = "DeckCaseIcon"
	icon.texture = DeckIconArt.RARE
	if not editions.has("giftFromFuture"):
		icon.material = DeckIconArt.palette_material(Color("#d2a463"))
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(side, side)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


static func _edition_item(edition: String) -> HBoxContainer:
	var item := HBoxContainer.new()
	item.add_theme_constant_override("separation", 4)
	item.mouse_filter = Control.MOUSE_FILTER_PASS
	TooltipBindings.bind_edition(item, edition)
	var key: String = ICON_ALIASES.get(edition, "edition_" + edition)
	if not Badge.ICONS.has(key):
		key = "edition_" + DeckEditions.family(edition)
	var icon := Badge.create_icon(Badge.ICONS.get(key, Badge.ICONS.edition), 16)
	if not _edition_material:
		_edition_material = ShaderMaterial.new()
		_edition_material.shader = EditionShader
	icon.material = _edition_material
	icon.self_modulate = TINTS[DeckEditions.SCORES.get(edition, 0)]
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	item.add_child(icon)
	var label := Label.new()
	label.text = DeckEditions.label(edition)
	label.add_theme_font_override("font", Typefaces.CARD_BOLD)
	label.add_theme_font_size_override("font_size", EDITION_SIZE)
	label.add_theme_color_override("font_color", Color("#efe3ce"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_child(label)
	return item


static func edition_list(source: Array, centered := false) -> HFlowContainer:
	var editions := DeckEditions.active_ids(source)
	editions.sort_custom(func(a: String, b: String) -> bool:
		return DeckEditions.SCORES[a] > DeckEditions.SCORES[b])
	var flow := HFlowContainer.new()
	flow.name = "DeckCaseEditions"
	flow.alignment = FlowContainer.ALIGNMENT_CENTER if centered else FlowContainer.ALIGNMENT_BEGIN
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 2)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.mouse_filter = Control.MOUSE_FILTER_PASS
	for edition in editions:
		flow.add_child(_edition_item(edition))
	flow.visible = not editions.is_empty()
	return flow


func _add_editions(editions: Array, content: VBoxContainer, centered: bool) -> void:
	if editions.is_empty():
		return
	var flow := edition_list(editions, centered)
	if not flow.visible:
		flow.free()
		return
	var strip := ScrollContainer.new()
	strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	strip.mouse_filter = Control.MOUSE_FILTER_PASS
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_left = 13
	strip.offset_right = -13
	add_child(strip)
	strip.add_child(flow)
	var rule := ColorRect.new()
	rule.color = Color("#baa47c42")
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	rule.offset_left = 14
	rule.offset_right = -14
	add_child(rule)
	flow.resized.connect(_fit_editions.bind(flow, strip, rule, content))
	_fit_editions(flow, strip, rule, content)


func _fit_editions(flow: HFlowContainer, strip: ScrollContainer, rule: ColorRect, content: VBoxContainer) -> void:
	# Keep the name and count clear even on decks with many editions.
	var dense := flow.size.y > 36
	var height := clampf(flow.size.y, 18.0, 52.0)
	strip.offset_bottom = -4 if dense else -10
	strip.offset_top = strip.offset_bottom - height
	rule.offset_top = strip.offset_top - (4 if dense else 8)
	rule.offset_bottom = rule.offset_top + 1
	content.offset_bottom = rule.offset_top + (0 if dense else 6)
	content.add_theme_constant_override("separation", 2 if dense else 6)
	var icon := get_node_or_null("DeckCaseIcon") as TextureRect
	if icon:
		icon.offset_top = roundf((content.offset_bottom - icon.custom_minimum_size.y) * 0.5)
		icon.offset_bottom = icon.offset_top + icon.custom_minimum_size.y


func _layout_compact_heading() -> void:
	if size.x <= 0.0:
		return
	var content := get_node("DeckCaseHeadingContent") as Control
	var icon := get_node("DeckCaseIcon") as Control
	var icon_side := icon.size.x
	var gap := 8.0
	var text_width := minf(_compact_text_width, maxf(1.0, size.x - 24.0 - icon_side - gap))
	var left := roundf((size.x - icon_side - gap - text_width) * 0.5)
	icon.offset_left = left
	icon.offset_right = left + icon_side
	content.offset_left = left + icon_side + gap
	content.offset_right = content.offset_left + text_width - size.x

