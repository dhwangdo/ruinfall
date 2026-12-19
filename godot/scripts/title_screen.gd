extends Control

const MapView = preload("res://scripts/map_view.gd")
const TileArt = preload("res://scripts/void_tile_art.gd")
const TYPEFACE = preload("res://assets/fonts/MaruBuri-Bold.ttf")
const SKY_STARS := [Vector2(0.13, 0.53), Vector2(0.32, 0.11), Vector2(0.78, 0.23), Vector2(0.87, 0.76)]
const FIRST_STAR_DEPTH := 4.5 # Screen heights below the title.
const FALL_BRIGHTNESS := 3.5
const CELL := 90
signal fall_started
signal landed
signal selection_changed

const DESCENT_HEIGHTS := 10.0
const FALL_CUE_SECONDS := 1.34
# J19 starts 500 ms before the two-second wind ends.
const DESCENT_SECONDS := FALL_CUE_SECONDS + 1.50
var _flight_time := -1.0
var _extra_scroll := 0.0
var _map_viewport: Control
var _descent := 0.0
var _center := CenterContainer.new()
var defeat := false
var _stars: Array[Dictionary] = []
var _elapsed := 0.0
var _title := Label.new()
var menu := VBoxContainer.new()
var _selected: Button


func _ready() -> void:
	name = "DefeatScreen" if defeat else "TitleScreen"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_center)
	menu.name = "Menu"
	menu.add_theme_constant_override("separation", 9)
	_center.add_child(menu)
	var lettering := FontVariation.new()
	lettering.base_font = TYPEFACE
	lettering.spacing_glyph = 4 if defeat else 9
	_title.text = "탐험 실패" if defeat else "RUINFALL"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_override("font", lettering)
	_title.add_theme_color_override("font_color", Color("#ec9985") if defeat else Color("#f5e6bf"))
	menu.add_child(_title)
	if not defeat:
		var space := Control.new()
		space.custom_minimum_size.y = 48
		menu.add_child(space)
	resized.connect(_layout)
	_layout()


func menu_item(caption: String, action: Callable, primary := false) -> Button:
	var button := _menu_button(caption, action, primary)
	menu.add_child(button)
	return button


func enable_navigation() -> void:
	var buttons := menu.get_children().filter(func(child): return child is Button)
	_selected = buttons[0]
	for i in buttons.size():
		var button: Button = buttons[i]
		button.focus_neighbor_top = button.get_path_to(buttons[i - 1])
		button.focus_neighbor_bottom = button.get_path_to(buttons[(i + 1) % buttons.size()])
		button.focus_neighbor_left = button.focus_neighbor_top
		button.focus_neighbor_right = button.focus_neighbor_bottom
		button.mouse_entered.connect(button.grab_focus)
		button.focus_entered.connect(_select.bind(button))
		var normal := button.get_theme_color("font_color")
		button.add_theme_color_override("font_hover_color", normal)
		button.focus_exited.connect(func():
			button.add_theme_color_override("font_color", normal)
			button.add_theme_color_override("font_hover_color", normal)
		)
	_selected.grab_focus()


func _select(button: Button) -> void:
	var highlight := button.get_theme_color("font_focus_color")
	button.add_theme_color_override("font_color", highlight)
	button.add_theme_color_override("font_hover_color", highlight)
	if button != _selected:
		_selected = button
		selection_changed.emit()


func set_settings_open(open: bool) -> void:
	menu.focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED if open else FOCUS_BEHAVIOR_INHERITED
	if not open:
		_selected.grab_focus()


func _menu_button(caption: String, action: Callable, primary := false) -> Button:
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
	return button


func _layout() -> void:
	_title.add_theme_font_size_override("font_size", clampi(int((size.x - 110) / 6.1), 30, 52 if defeat else 88))
	_stars.clear()


func _add_star_rows(first: int, last: int) -> void:
	for y in range(first, last):
		# Keep region 1's sparse stars visible during the fast part of the fall.
		var brightness := lerpf(1.0, FALL_BRIGHTNESS, smoothstep(0.0, 3.5 * size.y, y * CELL))
		for x in range(ceili(size.x / CELL)):
			var rect := Rect2(x * CELL, y * CELL, CELL, CELL)
			var dim := brightness
			if defeat:
				var delta := (rect.get_center() - size * 0.5).abs()
				dim = 0.13 if y * CELL < size.y and delta.x < _title.get_minimum_size().x * 0.5 and delta.y < 174 else 1.0
			_stars.append({"pos": Vector2i(x, y), "rect": rect, "region": 5 if defeat else 1, "dim": dim, "north_ledge": false})


func begin_descent() -> void:
	_flight_time = 0.0


func attach_map(viewport: Control) -> void:
	_map_viewport = viewport
	_position_map()


func _position_map() -> void:
	var remaining := DESCENT_HEIGHTS - _descent
	_map_viewport.position.y = remaining * size.y
	_map_viewport.modulate.a = smoothstep(0.0, 0.85, 1.0 - remaining)


func _process(delta: float) -> void:
	_elapsed += delta * 0.54
	queue_redraw()
	if _flight_time < 0.0:
		return
	# Keep scrolling at the current speed if generation needs more time.
	var step := minf(delta, 1.0 / 30.0)
	if _map_viewport == null and _flight_time >= DESCENT_SECONDS * 0.7:
		_extra_scroll += step * DESCENT_HEIGHTS * 1.25 / DESCENT_SECONDS
		return
	var previous := _flight_time
	_flight_time = minf(DESCENT_SECONDS, _flight_time + step)
	if previous < FALL_CUE_SECONDS and _flight_time >= FALL_CUE_SECONDS:
		fall_started.emit()
	var t := _flight_time / DESCENT_SECONDS
	var progress := t * t / (t * t + (1.0 - t) * (1.0 - t))
	_descent = progress * DESCENT_HEIGHTS
	_center.position.y = -_descent * size.y
	if _map_viewport != null:
		_position_map()
	if _flight_time >= DESCENT_SECONDS:
		_flight_time = -1.0
		landed.emit()


func _draw_sky_stars() -> void:
	var shift := Vector2(0, -_descent * size.y)
	for i in SKY_STARS.size():
		var pos: Vector2 = (SKY_STARS[i] * size + shift).round()
		var light := 0.43 + 0.21 * sin(_elapsed * (1.7 + 0.25 * i) + i * 2.2)
		draw_rect(Rect2(pos - Vector2.ONE, Vector2(2, 2)), Color(0.84, 0.89, 1.0, light))


func _draw() -> void:
	var background := TileArt.void_background_color()
	var offset := (_descent + _extra_scroll) * size.y
	if not defeat:
		offset -= FIRST_STAR_DEPTH * size.y
		background = Color.BLACK.lerp(background, smoothstep(-size.y, size.y, offset))
	draw_rect(Rect2(Vector2.ZERO, size), background)
	if not defeat and _descent < 1.0:
		_draw_sky_stars()
	if offset + size.y <= 0.0 or size.x <= 0.0:
		return
	var columns := ceili(size.x / CELL)
	var first := maxi(0, floori(offset / CELL) - 1) * columns
	var last := (ceili((offset + size.y) / CELL) + 1) * columns
	if last > _stars.size():
		_add_star_rows(_stars.size() / columns, last / columns)
	draw_set_transform(Vector2(0, -offset))
	MapView.draw_stars(self, _stars.slice(first, last), _elapsed)
	if not defeat and _descent > DESCENT_HEIGHTS - 1.0:
		var landing := smoothstep(DESCENT_HEIGHTS - 1.0, DESCENT_HEIGHTS, _descent)
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(Vector2.ZERO, size), Color(background, landing * (1.0 - 1.0 / FALL_BRIGHTNESS)))
