extends RefCounted
class_name PortMapHudStyle

# Keep the map HUD on its original classic style.
const DEFAULT_THEME := "classic"
const HP_FILL_RADIUS := 2

const THEMES := [{"id": "classic", "label": "클래식"}]



static func normalize_theme(theme_id: String) -> String:
	for entry in THEMES:
		if str(entry["id"]) == theme_id:
			return theme_id
	return DEFAULT_THEME


static func theme_options() -> Array:
	return THEMES


# --- Button Dimensions & Layout Metrics per Theme ---

static func button_size(_theme_id: String, role: String) -> Vector2:
	match role:
		"restart": return Vector2(104, 52)
		"inventory": return Vector2(126, 52)
		_: return Vector2(82, 52)


static func button_separation(_theme_id: String) -> int:
	return 8


static func hp_bar_height(_theme_id: String) -> int:
	return 28


# Draw the hold meter as part of the native button background, before its text.
class HoldProgress extends RefCounted:
	const COLOR := Color("#df463c", 0.52)
	var button: Button
	var ratio := 0.0:
		set(value):
			if ratio != value:
				ratio = value
				if is_instance_valid(button):
					button.queue_redraw()

	func _init(target: Button) -> void:
		button = target
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var base := button.get_theme_stylebox(state)
			button.add_theme_stylebox_override(state, HoldBackground.new(base, self))


class HoldBackground extends StyleBox:
	var base: StyleBox
	var progress: HoldProgress
	var meter_fill := StyleBoxFlat.new()

	func _init(original: StyleBox, meter: HoldProgress) -> void:
		base = original
		progress = meter
		meter_fill.bg_color = HoldProgress.COLOR
		if original is StyleBoxFlat:
			meter_fill.set_corner_radius_all(maxi(0, original.corner_radius_top_left - 1))
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			set_content_margin(side, base.get_margin(side))

	func _draw(canvas_item: RID, rect: Rect2) -> void:
		base.draw(canvas_item, rect)
		if progress.ratio > 0.0:
			var fill := rect.grow(-1.0)
			fill.size.x *= minf(1.0, progress.ratio)
			meter_fill.draw(canvas_item, fill)


static func style_action_button(button: Button, theme_id: String, role: String, font: Font) -> void:
	button.custom_minimum_size = button_size(theme_id, role)
	button.add_theme_font_override("font", font)
	button.icon = null
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	button.add_theme_font_size_override("font_size", 16)
	button.remove_theme_constant_override("outline_size")
	if role == "restart":
		var tc := Color("#fff4eb")
		button.add_theme_color_override("font_color", tc)
		button.add_theme_color_override("font_hover_color", tc)
		button.add_theme_color_override("font_pressed_color", tc)
		button.add_theme_color_override("font_disabled_color", Color(tc, 0.56))
		var s := _flat_box(Color("#39302f"), Color("#685451"), 1, 3, 12, 10)
		button.add_theme_stylebox_override("normal", s)
		button.add_theme_stylebox_override("hover", _flat_box(Color("#4a3332"), Color("#aa6860"), 1, 3, 12, 10))
		button.add_theme_stylebox_override("pressed", s)
		button.add_theme_stylebox_override("disabled", _flat_box(Color("#783a35", 0.56), Color("#8e3935", 0.56), 1, 3, 12, 10))
	else:
		var tc := Color("#edf2ef")
		button.add_theme_color_override("font_color", tc)
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_color_override("font_pressed_color", tc)
		button.add_theme_color_override("font_disabled_color", Color(tc, 0.56))
		button.add_theme_stylebox_override("normal", _flat_box(Color("#29302c"), Color("#52615b"), 1, 3, 12, 10))
		button.add_theme_stylebox_override("hover", _flat_box(Color("#333a35"), Color("#d6874b"), 1, 3, 12, 10))
		button.add_theme_stylebox_override("pressed", _flat_box(Color("#171b18"), Color("#d6874b"), 1, 3, 12, 10))
		button.add_theme_stylebox_override("disabled", _flat_box(Color("#29302c", 0.56), Color("#52615b", 0.56), 1, 3, 12, 10))


static func style_hp_panel(panel: PanelContainer, bar: ProgressBar, label: Label,
		theme_id: String, width: float, _low_hp: bool, font: Font) -> void:
	var h := hp_bar_height(theme_id)
	panel.custom_minimum_size = Vector2(width, h)
	label.add_theme_font_override("font", font)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.88))
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_font_size_override("font_size", 14 if h <= 24 else 15)

	var ps := StyleBoxFlat.new()
	ps.bg_color = Color("#2c2825")
	ps.border_color = Color("#512522")
	ps.set_border_width_all(2)
	ps.set_corner_radius_all(HP_FILL_RADIUS + ps.border_width_left)
	panel.add_theme_stylebox_override("panel", ps)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#2c2825")
	bg.set_corner_radius_all(HP_FILL_RADIUS)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#b34a42")
	fill.set_corner_radius_all(HP_FILL_RADIUS)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color.WHITE)


static func style_hp_extension(extension: ColorRect) -> void:
	var mask := ShaderMaterial.new()
	mask.shader = preload("res://shaders/hp_extension.gdshader")
	mask.set_shader_parameter("radius", float(HP_FILL_RADIUS))
	extension.material = mask
	var sync_size := func(): mask.set_shader_parameter("extent", extension.size)
	extension.resized.connect(sync_size)
	extension.ready.connect(sync_size, CONNECT_ONE_SHOT)


static func style_hp_fill_only(_bar: ProgressBar, _theme_id: String, _low_hp: bool) -> void:
	pass


static func style_gold_container(pill: PanelContainer, gold_label: Label, _theme_id: String, font: Font) -> void:
	gold_label.add_theme_font_override("font", font)
	gold_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.85))
	gold_label.add_theme_constant_override("outline_size", 2)

	pill.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	gold_label.add_theme_font_size_override("font_size", 18)
	gold_label.add_theme_color_override("font_color", Color("#f2cf69"))
	gold_label.remove_theme_constant_override("outline_size")


static func _flat_box(bg: Color, border: Color, bw: int, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s
