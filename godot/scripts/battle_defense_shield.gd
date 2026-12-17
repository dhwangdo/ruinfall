extends Control

const Fonts = preload("res://scripts/game_fonts.gd")
const FONT_SIZE := 26
const OUTLINE := Color("#061012")
const TEXT_X := 32
const SHIELD_SVG := """<svg xmlns="http://www.w3.org/2000/svg" width="28" height="32">
	<path fill="#86caff" stroke="#061012" stroke-width="2" stroke-linejoin="round" d="M14 2.5L26 6.5L25 17Q24.5 24 14 29.5Q3.5 24 3 17L2 6.5Z"/>
	<path fill="#246da5" d="M14 6.5L22 9.2L21.3 17Q20.8 21.6 14 25Z"/>
</svg>"""
static var _shield_texture: ImageTexture
const SPARK := [
	Vector2(10, 1), Vector2(13, 9), Vector2(20, 12), Vector2(13, 15),
	Vector2(10, 23), Vector2(7, 15), Vector2(0, 12), Vector2(7, 9),
]
const BLOCK_COLOR := Color("#246da5")
const RESISTANCE_COLOR := Color("#7851a6")

var amount := 0
var shield_color := BLOCK_COLOR


func configure(kind: String, value: int) -> void:
	amount = maxi(0, value)
	shield_color = RESISTANCE_COLOR if kind == "magic" else BLOCK_COLOR
	if kind != "magic":
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if _shield_texture == null:
			var image := Image.new()
			image.load_svg_from_string(SHIELD_SVG, 4.0)
			image.fix_alpha_edges()
			image.generate_mipmaps()
			_shield_texture = ImageTexture.create_from_image(image)
	var width := Fonts.make(800).get_string_size(str(amount), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	custom_minimum_size = Vector2(TEXT_X + width, 32)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	queue_redraw()


func _draw() -> void:
	if amount <= 0:
		return
	var magic := shield_color == RESISTANCE_COLOR
	var tint := Color("#e1bdff") if magic else Color("#9bdbff")
	if magic:
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * (32.0 / 24.0))
		draw_polyline(SPARK + [SPARK[0]], OUTLINE, 2.4, true)
		draw_colored_polygon(SPARK, Color("#d1a7ff"))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect(_shield_texture, Rect2(0, 0, 28, 32), false)
	var font := Fonts.make(800)
	var at := Vector2(TEXT_X, 25)
	draw_string_outline(font, at, str(amount), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 5, OUTLINE)
	draw_string(font, at, str(amount), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, tint)
