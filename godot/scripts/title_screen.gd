extends Control

const MapView = preload("res://scripts/map_view.gd")
const TileArt = preload("res://scripts/void_tile_art.gd")
const TYPEFACE = preload("res://assets/fonts/MaruBuri-Bold.ttf")
const CELL := 90
var defeat := false
var _stars: Array[Dictionary] = []
var _elapsed := 0.0
var _title := Label.new()
var menu := VBoxContainer.new()


func _ready() -> void:
	name = "DefeatScreen" if defeat else "TitleScreen"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	menu.name = "Menu"
	menu.add_theme_constant_override("separation", 9)
	center.add_child(menu)
	var lettering := FontVariation.new()
	lettering.base_font = TYPEFACE
	lettering.spacing_glyph = 4 if defeat else 9
	_title.text = "탐험 실패" if defeat else "RUINFALL"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_override("font", lettering)
	_title.add_theme_color_override("font_color", Color("#ec9985") if defeat else Color("#f5e6bf"))
	menu.add_child(_title)
	if defeat:
		var reason := Label.new()
		reason.text = "체력이 0이 되었습니다."
		reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reason.add_theme_color_override("font_color", Color("#bbb4af"))
		menu.add_child(reason)
	var space := Control.new()
	space.custom_minimum_size.y = 26 if defeat else 48
	menu.add_child(space)
	resized.connect(_layout)
	_layout()


func menu_item(caption: String, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(204, 52)
	button.size_flags_horizontal = SIZE_SHRINK_CENTER
	button.add_theme_font_override("font", TYPEFACE)
	button.add_theme_font_size_override("font_size", 24 if primary else 21)
	button.add_theme_color_override("font_color", Color("#f4efe2") if primary else Color("#bbb9b2"))
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		if state != "normal":
			button.add_theme_color_override("font_" + state + "_color", Color("#ffcc61"))
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	if action.is_valid():
		button.pressed.connect(action)
	menu.add_child(button)
	return button


func _layout() -> void:
	_title.add_theme_font_size_override("font_size", clampi(int((size.x - 110) / 6.1), 30, 52 if defeat else 88))
	_stars.clear()
	for y in range(ceili(size.y / CELL)):
		for x in range(ceili(size.x / CELL)):
			var rect := Rect2(x * CELL, y * CELL, CELL, CELL)
			var delta := (rect.get_center() - size * 0.5).abs()
			var dim := 0.13 if delta.x < _title.get_minimum_size().x * 0.5 and delta.y < 174 else 1.0
			_stars.append({"pos": Vector2i(x, y), "rect": rect, "region": 5, "dim": dim, "north_ledge": false})


func _process(delta: float) -> void:
	_elapsed += delta * 0.54
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), TileArt.void_background_color())
	MapView.draw_stars(self, _stars, _elapsed)
