extends Control

var energy := 0
var maximum_energy := 1
const ENERGY_COLOR := Color("#82dfff")
const SHORTAGE_DURATION := 0.72
const SHORTAGE_COLOR := Color("#ff5959")
var shortage_elapsed := SHORTAGE_DURATION


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func flash_shortage() -> void:
	shortage_elapsed = 0.0
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	shortage_elapsed = minf(SHORTAGE_DURATION, shortage_elapsed + delta)
	queue_redraw()
	if shortage_elapsed >= SHORTAGE_DURATION:
		set_process(false)


func text_color() -> Color:
	if shortage_elapsed < SHORTAGE_DURATION and (int(shortage_elapsed / 0.09) % 2 == 0 \
			or DisplayServer.accessibility_should_reduce_animation() == 1):
		return SHORTAGE_COLOR
	return ENERGY_COLOR


func configure(current_energy: int, max_energy: int) -> void:
	energy = current_energy
	maximum_energy = maxi(1, max_energy)
	queue_redraw()


func _draw() -> void:
	var font := preload("res://scripts/game_fonts.gd").make(700)
	var current := str(energy)
	var limit := "/%d" % maximum_energy
	var current_size := 42
	var limit_size := 25
	var gap := 4.0
	var width := font.get_string_size(current, HORIZONTAL_ALIGNMENT_LEFT, -1, current_size).x
	var total := width + gap + font.get_string_size(limit, HORIZONTAL_ALIGNMENT_LEFT, -1, limit_size).x
	var scale_factor := minf(1.0, size.x / total)
	draw_set_transform(size * 0.5, 0, Vector2.ONE * scale_factor)
	var start := -roundf(total * 0.5)
	var color := text_color()
	var limit_color := SHORTAGE_COLOR if color == SHORTAGE_COLOR else Color("#94a6b8")
	draw_string(font, Vector2(start, 14), current, HORIZONTAL_ALIGNMENT_LEFT, -1, current_size, color)
	draw_string(font, Vector2(start + width + gap, 13), limit, HORIZONTAL_ALIGNMENT_LEFT, -1, limit_size, limit_color)
