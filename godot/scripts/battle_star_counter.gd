extends Control

const TEMPORARY := Color("#ff70b3")
const PERMANENT := Color("#ffd044")
const EMPTY := Color("#98a6b3")
const FONT = preload("res://scripts/game_fonts.gd")
const COUNTER_WIDTH := 112
const STAR_ROW_LIMIT := 3

var temporary := 0
var permanent := 0


func place_by_files(scroll: ScrollContainer, row: HBoxContainer) -> void:
	# Pin the counter to the unscrolled file origin, outside the card hit area.
	var origin := scroll.global_position + row.position
	global_position = (origin + Vector2(-size.x - 14.0, 17.0 - size.y * 0.5)).round()


func configure(temporary_count: int, permanent_count: int) -> void:
	temporary = maxi(0, temporary_count)
	permanent = maxi(0, permanent_count)
	queue_redraw()


func _star_text(count: int, show_row: bool) -> String:
	if show_row:
		return "★" + "\u2009★".repeat(count - 1)
	return "★ %d" % count


func _draw() -> void:
	var both := temporary > 0 and permanent > 0
	var total := temporary + permanent
	var show_row := total > 0 and total <= STAR_ROW_LIMIT
	var font := FONT.make(700)
	var font_size := 22 if both and not show_row else 27
	var gap := 6 if show_row else 12
	var first_count := temporary if temporary > 0 else permanent
	var first := _star_text(first_count, show_row)
	var second := _star_text(permanent, show_row) if both else ""
	var first_width := font.get_string_size(first, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var width := first_width
	if both:
		width += gap + font.get_string_size(second, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var fit := minf(1.0, size.x / width)
	var left := -roundf(width * 0.5)
	var baseline := roundf(font_size * 0.34)
	draw_set_transform(size * 0.5, 0, Vector2.ONE * fit)
	var color := PERMANENT if permanent > 0 else EMPTY
	if temporary > 0:
		color = TEMPORARY
	draw_string(font, Vector2(left, baseline), first, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	if both:
		var right := left + first_width + gap
		draw_string(font, Vector2(right, baseline), second, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, PERMANENT)
