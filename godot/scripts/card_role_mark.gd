extends PanelContainer

const CardUse = preload("res://scripts/card_use.gd")
const EventArt = preload("res://scripts/event_card_art.gd")
const Role = CardUse.Role

const ATTACK := Color("#f46559")
const DEFENSE := Color("#68bef5")
const COLORS := [Color("#d4685e"), Color("#65a5cc"), Color("#c69e51"), Color("#a78dd0")]
const FULL_WIDTH := 24.0
# Each path runs from the bottom right to the top edge in a 22 x 20 viewBox.
const MARK_PATHS := [
	"M22 20H0L10 0",
	"M22 20H5V0",
	"M22 20H9L1 10L9 0",
	"M0 20L10 0H13L3 20ZM22 20H5L15 0",
]
static var _marks: Dictionary = {}


# Card drags duplicate the widget. Keep the mark on the copy as well.
@export var role: CardUse.Role = Role.SKILL
@export var mark_width := 22.0
@export var show_mark := false
@export var corner_radius := 0.0


func _init(card: Dictionary = {}, width := 22.0, radius := 0.0) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	role = CardUse.role(card)
	mark_width = width
	show_mark = shows_on(card)
	corner_radius = radius


func _draw() -> void:
	if show_mark:
		draw_mark(self, Rect2(size.x - mark_width, 0, mark_width, size.y), role, corner_radius)


static func shows_on(card: Dictionary) -> bool:
	return card.get("rarity", "") in ["starter", "basic", "special"] and not EventArt.applies_to(card)


# Title and cost share the same reference rectangle, even on cards with no cost.
func add_title(title: Label, cost: Label, card_width: float, font_size: int) -> void:
	var inset := mark_width + 2.0
	var content := Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(content)
	if cost != null:
		inset = maxf(inset, cost.get_minimum_size().x + 4.0)
		cost.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		cost.offset_right = inset
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		content.add_child(cost)
	var font := title.get_theme_font("font")
	var width := card_width - 2.0 * inset
	var fitted := font_size
	while fitted > 7 and font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > width:
		fitted -= 1
	title.name = "CardTitle"
	title.add_theme_font_size_override("font_size", fitted)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.offset_left = inset
	title.offset_right = -inset
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.mouse_filter = Control.MOUSE_FILTER_PASS
	content.add_child(title)


# Rasterize each shape once. Mipmaps keep diagonal edges smooth on rotated hand cards.
static func draw_mark(canvas: CanvasItem, rect: Rect2, card_role: CardUse.Role, radius := 0.0) -> void:
	if not rect.has_area():
		return
	var key := Vector2i(card_role, int(radius))
	if not _marks.has(key):
		var path: String = MARK_PATHS[card_role]
		if radius > 0:
			var rx := radius * 22.0 / rect.size.x
			var ry := radius * 20.0 / rect.size.y
			path += "H%f A%f %f 0 0 1 22 %f" % [22.0 - rx, rx, ry, ry]
		else:
			path += "H22"
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="22" height="20"><path fill="white" d="%sZ"/></svg>' % path
		var image := Image.new()
		image.load_svg_from_string(svg, 8.0)
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_marks[key] = ImageTexture.create_from_image(image)
	canvas.draw_texture_rect(_marks[key], rect, false, COLORS[card_role])
