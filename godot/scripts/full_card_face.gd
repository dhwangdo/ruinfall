extends Control

const CardUse = preload("res://scripts/card_use.gd")
const Typefaces = preload("res://scripts/card_typefaces.gd")
const EventArt = preload("res://scripts/event_card_art.gd")
const LegendaryArt = preload("res://scripts/legendary_card_art.gd")
const VisualScale = preload("res://scripts/card_visual_scale.gd")
const RoleMark = preload("res://scripts/card_role_mark.gd")
const RoundedTexture = preload("res://scripts/rounded_texture.gd")

const PAPER := Color("#f5f1e6")
const RARE_PAPER := Color("#fcf3e6")
const RARE_FRAME := Color("#99702d")
const RARE_BOOKMARK := Color("#dfb65f")
const RARE_FRAME_WIDTH := 3
const INK := Color("#2a2926")
const RARE_INK := Color("#47285e")
const RARE_BAND := Color("#362040")
const RARE_COST_INK := Color("#40254c")
const BOOKMARK_ART := """
	<path fill="#{edge}" d="M6 2H38V47L22 41L6 47Z"/>
	<path fill="#{fill}" d="M7 2H37V45.4L22 39.2L7 45.4Z"/>
	<path fill="none" stroke="#{edge}" stroke-width=".85" d="M9 2V42L22 36.4L35 42V2"/>
"""
# Native 20x28 canvas keeps both sides of the small bookmark exactly 2px wide.
const COMPACT_BOOKMARK_ART := """
	<path fill="#{edge}" d="M1 1H19V27L10 24L1 27Z"/>
	<path fill="#{fill}" d="M3 1H17V24.22L10 21.89L3 24.22Z"/>
"""
const RADIANCE = preload("res://assets/cards/token/radiance.svg")
const RADIANCE_INK := Color("#145952", 0.19)
const INSET := 2.0
const RADIUS := 6
const COST_EDGE := 38.0
const TITLE_LEFT := 43.0
const COST_CENTER := 18.0
const RIBBON_CENTER := 22.0

# The drag preview duplicates these properties along with the child labels.
@export var bookmark := false
@export var role := -1
@export var family_ink := Color.TRANSPARENT
@export var sky: Texture2D
@export var illustration: Texture2D
static var _grain: ImageTexture
static var _bookmark: ImageTexture
static var _compact_bookmark: ImageTexture


func _init(card: Dictionary = {}) -> void:
	bookmark = is_bookmarked(card)
	sky = LegendaryArt.texture_for(card)
	family_ink = RoleMark.family_ink(card)
	if RoleMark.shows_on(card):
		role = CardUse.role(card)
	illustration = EventArt.ILLUSTRATIONS.get(card.get("effect", ""))
	if RoleMark.is_native_token(card) and card.get("effect") == "radiance":
		illustration = RADIANCE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func is_bookmarked(card: Dictionary) -> bool:
	return card.get("rarity") == "rare" and not EventArt.applies_to(card)


static func paper_grain() -> ImageTexture:
	if _grain != null:
		return _grain
	var image := Image.create(300, 420, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 770
	for y in 420:
		var shade := 0.018 + 0.052 * y / 420 + 0.018 * cos(y / 53.0)
		for x in 300:
			var edge := maxf(0.0, 1.0 - mini(mini(x, 299 - x), mini(y, 419 - y)) / 19.0)
			var alpha := shade + edge * edge * 0.115 + rng.randf_range(-0.032, 0.032)
			image.set_pixel(x, y, Color(0.40, 0.25, 0.09, alpha))
	image.generate_mipmaps()
	_grain = ImageTexture.create_from_image(image)
	return _grain


# Transparent padding lets the sampler smooth the outside edges as the hand rotates.
static func bookmark_texture(compact := false) -> ImageTexture:
	var texture := _compact_bookmark if compact else _bookmark
	if texture:
		return texture
	var art := (COMPACT_BOOKMARK_ART if compact else BOOKMARK_ART).format({
		"edge": RARE_FRAME.to_html(false), "fill": RARE_BOOKMARK.to_html(false)
	})
	var dimensions := Vector2i(20, 28) if compact else Vector2i(42, 50)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">%s</svg>' % [dimensions.x, dimensions.y, art]
	var image := Image.new()
	image.load_svg_from_string(svg, 4.0)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	texture = ImageTexture.create_from_image(image)
	if compact:
		_compact_bookmark = texture
	else:
		_bookmark = texture
	return texture


static func frame_width(card: Dictionary) -> int:
	if is_bookmarked(card):
		return RARE_FRAME_WIDTH
	return RoleMark.FRAME_WIDTH if RoleMark.uses_tile(card) else int(INSET)


func _draw() -> void:
	# Use full-card coordinates with a fixed text inset, independent of the border.
	draw_set_transform(-Vector2.ONE * INSET)
	var width := size.x + 2 * INSET
	var tile := role >= 0 or family_ink != Color.TRANSPARENT
	var inset := RARE_FRAME_WIDTH if bookmark else (RoleMark.FRAME_WIDTH if tile else int(INSET))
	var radius := RADIUS - inset
	var inner := Rect2(Vector2.ONE * INSET, size).grow(INSET - inset)
	RoundedTexture.draw_on(self, sky if sky else paper_grain(), inner, radius)
	if bookmark:
		_draw_bookmark(inner, radius)
	elif tile:
		var cap := StyleBoxFlat.new()
		cap.bg_color = RoleMark.COST_COLORS[role] if role >= 0 else family_ink
		# Overlap matching ink to cover the antialiased seam. Keep gold highlights clear.
		var panel := get_parent() as Control
		var frame := panel.get_theme_stylebox("panel") as StyleBoxFlat if panel and role < 0 else null
		var overlap := 1 if frame and frame.border_color == family_ink else 0
		cap.corner_radius_top_left = radius + overlap
		var start := inset - overlap
		draw_style_box(cap, Rect2(start, start, COST_EDGE - start, 41 - start))
		var line: Color = RoleMark.COLORS[role] if role >= 0 else family_ink
		draw_line(Vector2(COST_EDGE, 40), Vector2(width - inset, 40), line, 2.0, true)
		if illustration:
			var area := Rect2(inset, 41, inner.size.x, inner.end.y - 41)
			RoundedTexture.draw_on(self, illustration, area, radius, RADIANCE_INK if illustration == RADIANCE else EventArt.INK)


func _draw_bookmark(inner: Rect2, radius: int) -> void:
	var band := StyleBoxFlat.new()
	band.bg_color = RARE_BAND
	band.corner_radius_top_left = radius
	band.corner_radius_top_right = radius
	draw_style_box(band, Rect2(inner.position, Vector2(inner.size.x, 40 - inner.position.y)))
	draw_line(Vector2(inner.position.x, 40), Vector2(inner.end.x, 40), RARE_FRAME, 2.0, true)
	draw_texture_rect(bookmark_texture(), Rect2(0, 0, 42, 50), false)


static func add_header(body: Control, card: Dictionary, style: StyleBoxFlat, cost: String) -> void:
	var header := Panel.new()
	header.name = "CardHeader"
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_bottom = VisualScale.HEADER_HEIGHT
	header.mouse_filter = Control.MOUSE_FILTER_PASS
	header.add_theme_stylebox_override("panel", style)
	body.add_child(header)
	var rare := is_bookmarked(card)
	var tiled := RoleMark.uses_tile(card)
	var legendary: bool = card.get("rarity") == "legendary"
	var color := Color.WHITE
	if rare:
		color = Color("#fff9eb")
	elif tiled:
		color = INK
	elif legendary:
		color = LegendaryArt.TITLE

	var show_cost := tiled or rare or not cost.is_empty()
	if show_cost:
		var cost_ink := RoleMark.COST_INK if tiled else color
		if legendary:
			cost_ink = LegendaryArt.COST
		elif rare:
			cost_ink = RARE_COST_INK
		var value := _label("CardCost", "–" if cost.is_empty() else cost, cost_ink)
		value.add_theme_font_size_override("font_size", 23 if cost.length() == 1 else 17)
		var center := (RoleMark.FRAME_WIDTH + COST_EDGE) * 0.5 if tiled else COST_CENTER
		value.offset_right = 2 * ((RIBBON_CENTER if rare else center) - INSET)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.add_child(value)
		if not rare and not tiled and not legendary:
			var divider := Line2D.new()
			divider.default_color = Color(color, 0.4)
			divider.position = Vector2(34, 10) - Vector2.ONE * INSET
			divider.points = PackedVector2Array([Vector2.ZERO, Vector2(0, 21)])
			divider.width = 1.0
			divider.antialiased = true
			header.add_child(divider)

	var title := _label("CardTitle", str(card.get("name", "카드")), color)
	title.clip_text = true
	title.anchor_right = 1.0
	var left := COST_EDGE + 7.0 if tiled else TITLE_LEFT
	title.offset_left = (left if show_cost else 12.0) - INSET
	title.offset_right = -7.0
	if legendary:
		# Symmetric space keeps the title on the card axis even with a cost at left.
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.offset_left = 29.0 if show_cost else 7.0
		title.offset_right = -title.offset_left
	header.add_child(title)
	var width := VisualScale.BASE_SIZE.x - INSET * 2 - title.offset_left + title.offset_right
	var pixels := Typefaces.NAME_SIZE
	while pixels > 8 and Typefaces.CARD_BOLD.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > width:
		pixels -= 1
	title.add_theme_font_size_override("font_size", pixels)


static func _label(node_name: String, content: String, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = content
	label.add_theme_font_override("font", Typefaces.CARD_BOLD)
	label.add_theme_color_override("font_color", color)
	label.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	return label
