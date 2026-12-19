extends Control

const Typefaces = preload("res://scripts/card_typefaces.gd")
const EventArt = preload("res://scripts/event_card_art.gd")
const LegendaryArt = preload("res://scripts/legendary_card_art.gd")
const VisualScale = preload("res://scripts/card_visual_scale.gd")
const RoleMark = preload("res://scripts/card_role_mark.gd")
const RoundedTexture = preload("res://scripts/rounded_texture.gd")

const PAPER := Color("#f5f1e6")
const RARE_PAPER := Color("#fcf3e6")
const RARE_PRINT = preload("res://assets/cards/frames/rare.png")
const INK := Color("#2a2926")
const RARE_INK := Color("#47285e")
const RARE_COST_INK := Color("#40254c")
const RADIANCE = preload("res://assets/cards/token/radiance.svg")
const RADIANCE_INK := Color("#145952", 0.19)
const INSET := 2.0
const RADIUS := 6
const TITLE_LEFT := 43.0
const COST_CENTER := 18.0
const RIBBON_CENTER := 22.0

# The drag preview duplicates these properties along with the child labels.
@export var bookmark := false
@export var arc: int = RoleMark.Arc.NONE
@export var printed_cost := ""
@export var sky: Texture2D
@export var illustration: Texture2D
static var _grain: ImageTexture


func _init(card: Dictionary = {}) -> void:
	bookmark = is_bookmarked(card)
	sky = LegendaryArt.texture_for(card)
	arc = RoleMark.arc_for(card)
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
	# Short fibers stay visible when the fine grain is filtered down to hand size.
	var fibers := FastNoiseLite.new()
	fibers.seed = 1541
	fibers.frequency = 0.21
	fibers.fractal_octaves = 2
	for y in 420:
		var shade := 0.018 + 0.052 * y / 420 + 0.018 * cos(y / 53.0)
		for x in 300:
			var edge := maxf(0.0, 1.0 - mini(mini(x, 299 - x), mini(y, 419 - y)) / 19.0)
			var grain := rng.randf_range(-0.042, 0.042) + 0.035 * fibers.get_noise_2d(x * 0.48, y)
			var alpha := clampf(shade + edge * edge * 0.115 + grain, 0.0, 1.0)
			image.set_pixel(x, y, Color(0.40, 0.25, 0.09, alpha))
	image.generate_mipmaps()
	_grain = ImageTexture.create_from_image(image)
	return _grain


static func frame_width(card: Dictionary) -> int:
	# The sky fills the whole card. Printed cards already carry their own border.
	if card.get("rarity") == "legendary" or is_bookmarked(card) or RoleMark.arc_for(card) != RoleMark.Arc.NONE:
		return 0
	return int(INSET)


func _draw() -> void:
	draw_set_transform(-Vector2.ONE * INSET)
	var inner := Rect2(Vector2.ONE * INSET, size)
	if sky:
		RoundedTexture.draw_on(self, sky, inner.grow(INSET), RADIUS)
		return
	RoundedTexture.draw_on(self, paper_grain(), inner, RADIUS - INSET)
	if illustration:
		# Keep the illustration below the title rule and inside the inner print.
		var area := inner.grow_individual(-6, -42, -6, -6)
		RoundedTexture.draw_on(self, illustration, area, 3, RADIANCE_INK if illustration == RADIANCE else EventArt.INK)
	if bookmark or arc != RoleMark.Arc.NONE:
		var frame: Texture2D = RARE_PRINT if bookmark else RoleMark.FRAMES[arc]
		RoundedTexture.draw_on(self, frame, Rect2(Vector2.ZERO, VisualScale.BASE_SIZE.round()), RADIUS)
		if not printed_cost.is_empty():
			RoleMark.draw_cost(self, arc, printed_cost)


static func add_header(body: Control, card: Dictionary, style: StyleBoxFlat, cost: String) -> void:
	var header := Panel.new()
	header.name = "CardHeader"
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_bottom = VisualScale.HEADER_HEIGHT
	header.mouse_filter = Control.MOUSE_FILTER_PASS
	header.add_theme_stylebox_override("panel", style)
	body.add_child(header)
	var rare := is_bookmarked(card)
	var has_arc: bool = body.arc != RoleMark.Arc.NONE
	var legendary: bool = card.get("rarity") == "legendary"
	var color := Color.WHITE
	if rare:
		color = Color("#fff9eb")
	elif has_arc:
		color = INK
	elif legendary:
		color = LegendaryArt.TITLE

	var show_cost := not cost.is_empty()
	if has_arc:
		body.printed_cost = cost
	elif show_cost:
		var cost_ink := color
		if legendary:
			cost_ink = LegendaryArt.COST
		elif rare:
			cost_ink = RARE_COST_INK
		var value := _label("CardCost", cost, cost_ink)
		var digits := 22 if rare else 23
		value.add_theme_font_size_override("font_size", digits if cost.length() == 1 else 17)
		if rare:
			value.offset_top = 3
			value.offset_bottom = 3
		value.offset_right = 2 * ((RIBBON_CENTER if rare else COST_CENTER) - INSET)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.add_child(value)
		if not rare and not legendary:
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
	title.offset_left = (TITLE_LEFT if show_cost else 12.0) - INSET
	title.offset_right = -7.0
	if rare or has_arc:
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# Leave four pixels between the fitted title and the arc or bookmark.
		title.offset_left = 43 if rare else 40
		title.offset_right = -12
		title.offset_top = 3
		title.offset_bottom = 3
	elif legendary:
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
