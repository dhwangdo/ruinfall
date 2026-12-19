extends RichTextLabel

const Typefaces = preload("res://scripts/card_typefaces.gd")
const DescriptionText = preload("res://scripts/card_description_text.gd")
const LegendaryArt = preload("res://scripts/legendary_card_art.gd")
const Face = preload("res://scripts/full_card_face.gd")
const TARGET_LINES := 5
const MIN_SIZE_FOR_LINE_COUNT := 12

@export var bookmark := false
@export var legendary := false
@export var effect_list := false
static var _numbers := RegEx.create_from_string("\\[b\\](\\d+(?:\\.\\d+)?)\\[/b\\]")


func configure(card: Dictionary, source: String) -> void:
	name = "BattleCardDescription"
	bookmark = Face.is_bookmarked(card)
	legendary = card.get("rarity") == "legendary"
	effect_list = card.get("effect") == "kaleidoscope"
	bbcode_enabled = true
	scroll_active = false
	autowrap_mode = TextServer.AUTOWRAP_WORD
	language = "ko"
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_font_override("normal_font", Typefaces.CARD_BODY)
	add_theme_font_override("bold_font", Typefaces.CARD_BOLD)
	add_theme_color_override("default_color", LegendaryArt.TEXT if legendary else Color("#292b28"))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_top = 53 if bookmark else 46
	offset_bottom = -11 if bookmark else -9
	offset_left = 8 if bookmark else 7
	if DescriptionText.has_forge_requirement(source):
		offset_left = 5
	offset_right = -offset_left
	set_description(source)


func _ready() -> void:
	resized.connect(_fit)
	_fit()


func set_description(source: String) -> void:
	var markup := DescriptionText.for_card(source, legendary, effect_list)
	if get_meta("card_description_bbcode", "") == markup:
		return
	set_meta("card_description_bbcode", markup)
	_fit()


func _fit() -> void:
	if not is_inside_tree() or size.x < 1 or size.y < 1:
		return
	var markup: String = get_meta("card_description_bbcode", "")
	for pixels in range(Typefaces.BODY_SIZE, 9, -1):
		add_theme_font_size_override("normal_font_size", pixels)
		add_theme_font_size_override("bold_font_size", pixels)
		text = _numbers.sub(markup, "[font_size=%d][b]$1[/b][/font_size]" % (pixels + 1), true)
		if pixels > MIN_SIZE_FOR_LINE_COUNT and get_line_count() > TARGET_LINES:
			continue
		for gap in [3, 2, 1, 0]:
			add_theme_constant_override("line_separation", gap)
			add_theme_constant_override("paragraph_separation", 2 * gap)
			if get_content_height() <= size.y and get_content_width() <= size.x + 0.5:
				return
