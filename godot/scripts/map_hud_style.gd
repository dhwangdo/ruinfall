extends RefCounted
class_name PortMapHudStyle

# 5 distinct map top-HUD visual themes selectable live from Settings:
# - classic:        Original flat matte dark HUD (baseline)
# - obsidian_glass: Modern sleek translucent obsidian + 1px hairline top color accents (no icons)
# - iron_engrave:   Dark-fantasy double-framed basalt with subtle tarnished-bronze corner filigree
# - monolith_flat:  Ultra-minimal sharp borderless dark smoke + crisp 2px bottom accent bars
# - dungeon_stone:  Carved monochrome masonry matching VoidTileArt walls + clean 1-color line icons

const DEFAULT_THEME := "obsidian_glass"

const THEMES := [
	{"id": "classic", "label": "클래식"},
	{"id": "obsidian_glass", "label": "흑요석"},
	{"id": "iron_engrave", "label": "고대 각인"},
	{"id": "monolith_flat", "label": "모노리스"},
	{"id": "dungeon_stone", "label": "던전 석판"},
]

static var _style_cache: Dictionary = {}
static var _icon_cache: Dictionary = {}


static func normalize_theme(theme_id: String) -> String:
	for entry in THEMES:
		if str(entry["id"]) == theme_id:
			return theme_id
	return DEFAULT_THEME


static func theme_options() -> Array:
	return THEMES


# --- Button Dimensions & Layout Metrics per Theme ---

static func button_size(theme_id: String, role: String) -> Vector2:
	var tid := normalize_theme(theme_id)
	match tid:
		"classic":
			match role:
				"search": return Vector2(76, 52)
				"restart": return Vector2(104, 52)
				"inventory": return Vector2(126, 52)
				_: return Vector2(82, 52)
		"obsidian_glass":
			match role:
				"search": return Vector2(68, 38)
				"restart": return Vector2(92, 38)
				"inventory": return Vector2(98, 38)
				_: return Vector2(68, 38)
		"iron_engrave":
			match role:
				"search": return Vector2(74, 42)
				"restart": return Vector2(98, 42)
				"inventory": return Vector2(106, 42)
				_: return Vector2(74, 42)
		"monolith_flat":
			match role:
				"search": return Vector2(64, 36)
				"restart": return Vector2(88, 36)
				"inventory": return Vector2(92, 36)
				_: return Vector2(64, 36)
		"dungeon_stone":
			match role:
				"search": return Vector2(84, 42)
				"restart": return Vector2(108, 42)
				"inventory": return Vector2(114, 42)
				_: return Vector2(84, 42)
	return Vector2(84, 42)


static func button_separation(theme_id: String) -> int:
	match normalize_theme(theme_id):
		"monolith_flat":
			return 6
		"obsidian_glass":
			return 6
		_:
			return 8


static func hp_bar_height(theme_id: String) -> int:
	match normalize_theme(theme_id):
		"classic": return 28
		"obsidian_glass": return 26
		"iron_engrave": return 30
		"monolith_flat": return 22
		"dungeon_stone": return 28
	return 26


static func restart_progress_insets(theme_id: String) -> Vector4:
	# (left, top, right, bottom) positive insets inside the restart button
	match normalize_theme(theme_id):
		"classic": return Vector4(0, 0, 0, 0)
		"obsidian_glass": return Vector4(1, 3, 1, 1)
		"iron_engrave": return Vector4(4, 4, 4, 4)
		"monolith_flat": return Vector4(0, 0, 0, 2)
		"dungeon_stone": return Vector4(3, 3, 3, 5)
	return Vector4(2, 2, 2, 2)


# --- Action Button Styling ---

static func style_action_button(button: Button, theme_id: String, role: String, font: Font) -> void:
	var tid := normalize_theme(theme_id)
	button.custom_minimum_size = button_size(tid, role)
	button.add_theme_font_override("font", font)
	button.icon = null
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	match tid:
		"classic":
			button.add_theme_font_size_override("font_size", 16)
			button.remove_theme_constant_override("outline_size")
			if role == "restart":
				var tc := Color("#fff4eb")
				button.add_theme_color_override("font_color", tc)
				button.add_theme_color_override("font_hover_color", tc)
				button.add_theme_color_override("font_pressed_color", tc)
				button.add_theme_color_override("font_disabled_color", Color(tc, 0.56))
				var s := _flat_box(Color("#783a35"), Color("#8e3935"), 1, 3, 12, 10)
				button.add_theme_stylebox_override("normal", s)
				button.add_theme_stylebox_override("hover", s)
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

		"obsidian_glass":
			# Sleek translucent obsidian pill with crisp 1px rim and subtle 2px role-colored top accent.
			var tc := Color("#f0e1bc") if role == "inventory" else (Color("#f5d6d0") if role == "restart" else Color("#dce2ec"))
			var bg := Color(0.18, 0.08, 0.08, 0.88) if role == "restart" else Color(0.07, 0.08, 0.11, 0.88)
			var bg_hov := Color(0.26, 0.11, 0.11, 0.94) if role == "restart" else Color(0.12, 0.14, 0.19, 0.94)
			var bg_prs := Color(0.11, 0.05, 0.05, 0.96) if role == "restart" else Color(0.05, 0.06, 0.08, 0.96)
			var rim := Color("#783936") if role == "restart" else (Color("#736038") if role == "inventory" else Color("#3c4352"))
			var rim_hov := Color("#c4584f") if role == "restart" else (Color("#d6b265") if role == "inventory" else Color("#8a95ab"))
			var top_acc := Color("#b84b44") if role == "restart" else (Color("#c9a353") if role == "inventory" else Color("#6a7488"))
			var top_hov := Color("#e36b62") if role == "restart" else (Color("#ecd084") if role == "inventory" else Color("#b5c0d4"))
			button.add_theme_font_size_override("font_size", 14)
			button.add_theme_color_override("font_color", tc)
			button.add_theme_color_override("font_hover_color", Color.WHITE)
			button.add_theme_color_override("font_pressed_color", tc.darkened(0.12))
			button.add_theme_color_override("font_disabled_color", Color(tc, 0.42))
			button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
			button.add_theme_constant_override("outline_size", 1)
			button.add_theme_stylebox_override("normal", _accent_box(bg, rim, top_acc, true, 3, 11, 7))
			button.add_theme_stylebox_override("hover", _accent_box(bg_hov, rim_hov, top_hov, true, 3, 11, 7))
			button.add_theme_stylebox_override("pressed", _accent_box(bg_prs, rim, top_acc.darkened(0.3), true, 3, 11, 7))
			button.add_theme_stylebox_override("disabled", _accent_box(Color(bg, 0.45), Color(rim, 0.45), Color(top_acc, 0.4), true, 3, 11, 7))

		"iron_engrave":
			# Dark-fantasy engraved basalt tablet with double hairline frame & subtle corner filigree.
			var tc := Color("#f2e3c2") if role == "inventory" else (Color("#f5dbd2") if role == "restart" else Color("#e2ddd2"))
			button.add_theme_font_size_override("font_size", 14)
			button.add_theme_color_override("font_color", tc)
			button.add_theme_color_override("font_hover_color", Color("#fff9eb"))
			button.add_theme_color_override("font_pressed_color", tc.darkened(0.15))
			button.add_theme_color_override("font_disabled_color", Color(tc, 0.44))
			button.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.85))
			button.add_theme_constant_override("outline_size", 2)
			var variant := "crimson" if role == "restart" else ("bronze" if role == "inventory" else "pewter")
			button.add_theme_stylebox_override("normal", _engrave_box(variant, "normal"))
			button.add_theme_stylebox_override("hover", _engrave_box(variant, "hover"))
			button.add_theme_stylebox_override("pressed", _engrave_box(variant, "pressed"))
			button.add_theme_stylebox_override("disabled", _engrave_box(variant, "disabled"))

		"monolith_flat":
			# Ultra-minimal borderless dark smoke with sharp 0px corners & crisp 2px bottom bar.
			var tc := Color("#f0dfa8") if role == "inventory" else (Color("#f0c8c2") if role == "restart" else Color("#d2d8e2"))
			var bg := Color(0.16, 0.06, 0.06, 0.72) if role == "restart" else Color(0.05, 0.06, 0.08, 0.74)
			var bg_hov := Color(0.24, 0.09, 0.09, 0.88) if role == "restart" else Color(0.11, 0.13, 0.17, 0.88)
			var bg_prs := Color(0.09, 0.04, 0.04, 0.92) if role == "restart" else Color(0.04, 0.05, 0.07, 0.92)
			var bar := Color("#a83c36") if role == "restart" else (Color("#bfa052") if role == "inventory" else Color("#4a5364"))
			var bar_hov := Color("#e05c53") if role == "restart" else (Color("#f0d07a") if role == "inventory" else Color("#a7b3c9"))
			button.add_theme_font_size_override("font_size", 14)
			button.add_theme_color_override("font_color", tc)
			button.add_theme_color_override("font_hover_color", Color.WHITE)
			button.add_theme_color_override("font_pressed_color", tc.darkened(0.12))
			button.add_theme_color_override("font_disabled_color", Color(tc, 0.38))
			button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
			button.add_theme_constant_override("outline_size", 1)
			button.add_theme_stylebox_override("normal", _monolith_box(bg, bar, 10, 6))
			button.add_theme_stylebox_override("hover", _monolith_box(bg_hov, bar_hov, 10, 6))
			button.add_theme_stylebox_override("pressed", _monolith_box(bg_prs, bar.darkened(0.25), 10, 6))
			button.add_theme_stylebox_override("disabled", _monolith_box(Color(bg, 0.4), Color(bar, 0.35), 10, 6))

		"dungeon_stone":
			# Refined desaturated carved masonry matching VoidTileArt walls + crisp monochrome line glyph.
			var tc := Color("#f2e4c4") if role == "inventory" else (Color("#f5d9d2") if role == "restart" else Color("#dfe3ea"))
			var ic := Color("#e0be6e") if role == "inventory" else (Color("#e8b6ac") if role == "restart" else Color("#bcc3d0"))
			button.icon = _mono_glyph(role, ic)
			button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.expand_icon = false
			button.add_theme_constant_override("h_separation", 6)
			button.add_theme_font_size_override("font_size", 14)
			button.add_theme_color_override("font_color", tc)
			button.add_theme_color_override("font_hover_color", Color.WHITE)
			button.add_theme_color_override("font_pressed_color", tc.darkened(0.1))
			button.add_theme_color_override("font_disabled_color", Color(tc, 0.45))
			button.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.4))
			button.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.04, 0.85))
			button.add_theme_constant_override("outline_size", 2)
			var variant := "crimson" if role == "restart" else ("gilded" if role == "inventory" else "slate")
			button.add_theme_stylebox_override("normal", _masonry_box(variant, "normal"))
			button.add_theme_stylebox_override("hover", _masonry_box(variant, "hover"))
			button.add_theme_stylebox_override("pressed", _masonry_box(variant, "pressed"))
			button.add_theme_stylebox_override("disabled", _masonry_box(variant, "disabled"))


# --- HP Bar & Gold Styling ---

static func style_hp_panel(panel: PanelContainer, bar: ProgressBar, label: Label,
		theme_id: String, width: float, low_hp: bool, font: Font) -> void:
	var tid := normalize_theme(theme_id)
	var h := hp_bar_height(tid)
	panel.custom_minimum_size = Vector2(width, h)
	label.add_theme_font_override("font", font)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.88))
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_font_size_override("font_size", 14 if h <= 24 else 15)

	match tid:
		"classic":
			var ps := StyleBoxFlat.new()
			ps.bg_color = Color("#2c2825")
			ps.border_color = Color("#512522")
			ps.set_border_width_all(2)
			ps.set_corner_radius_all(3)
			panel.add_theme_stylebox_override("panel", ps)
			var bg := StyleBoxFlat.new()
			bg.bg_color = Color("#2c2825")
			bg.set_corner_radius_all(2)
			var fill := StyleBoxFlat.new()
			fill.bg_color = Color("#b34a42")
			fill.set_corner_radius_all(2)
			bar.add_theme_stylebox_override("background", bg)
			bar.add_theme_stylebox_override("fill", fill)
			label.add_theme_font_size_override("font_size", 16)
			label.add_theme_color_override("font_color", Color.WHITE)

		"obsidian_glass":
			var ps := StyleBoxFlat.new()
			ps.bg_color = Color(0.06, 0.07, 0.10, 0.90)
			ps.border_color = Color("#4a5163")
			ps.set_border_width_all(1)
			ps.set_corner_radius_all(3)
			ps.content_margin_left = 2
			ps.content_margin_right = 2
			ps.content_margin_top = 2
			ps.content_margin_bottom = 2
			panel.add_theme_stylebox_override("panel", ps)
			bar.add_theme_stylebox_override("background", _gradient_bar_style(Color("#121318"), Color("#191b22"), 2))
			bar.add_theme_stylebox_override("fill", _gradient_bar_style(
				Color("#d45348") if low_hp else Color("#bf423b"),
				Color("#8a231c") if low_hp else Color("#7d211d"), 2))
			label.add_theme_color_override("font_color", Color("#f5f7fa"))

		"iron_engrave":
			panel.add_theme_stylebox_override("panel", _engrave_box("hp", "normal"))
			bar.add_theme_stylebox_override("background", _gradient_bar_style(Color("#0d0c0e"), Color("#171416"), 1))
			bar.add_theme_stylebox_override("fill", _gradient_bar_style(
				Color("#c44737") if low_hp else Color("#9e2f2a"),
				Color("#6b1712") if low_hp else Color("#571412"), 1))
			label.add_theme_color_override("font_color", Color("#f2ebde"))

		"monolith_flat":
			var ps := StyleBoxFlat.new()
			ps.bg_color = Color(0.06, 0.07, 0.09, 0.84)
			ps.border_color = Color("#343a47")
			ps.border_width_bottom = 1
			ps.set_corner_radius_all(0)
			panel.add_theme_stylebox_override("panel", ps)
			var bg := StyleBoxFlat.new()
			bg.bg_color = Color(0.08, 0.08, 0.10, 0.85)
			var fill := StyleBoxFlat.new()
			fill.bg_color = Color("#d94c3d") if low_hp else Color("#b83933")
			bar.add_theme_stylebox_override("background", bg)
			bar.add_theme_stylebox_override("fill", fill)
			label.add_theme_color_override("font_color", Color("#f2f4f8"))

		"dungeon_stone":
			panel.add_theme_stylebox_override("panel", _masonry_box("hp_frame", "normal"))
			bar.add_theme_stylebox_override("background", _gradient_bar_style(Color("#0f0d10"), Color("#1a171b"), 1))
			bar.add_theme_stylebox_override("fill", _gradient_bar_style(
				Color("#cc4a3b") if low_hp else Color("#ad3630"),
				Color("#781c16") if low_hp else Color("#6b1b18"), 1))
			label.add_theme_color_override("font_color", Color("#f7f4ee"))


static func style_hp_fill_only(bar: ProgressBar, theme_id: String, low_hp: bool) -> void:
	match normalize_theme(theme_id):
		"classic":
			return
		"obsidian_glass":
			bar.add_theme_stylebox_override("fill", _gradient_bar_style(
				Color("#d45348") if low_hp else Color("#bf423b"),
				Color("#8a231c") if low_hp else Color("#7d211d"), 2))
		"iron_engrave":
			bar.add_theme_stylebox_override("fill", _gradient_bar_style(
				Color("#c44737") if low_hp else Color("#9e2f2a"),
				Color("#6b1712") if low_hp else Color("#571412"), 1))
		"monolith_flat":
			var fill := StyleBoxFlat.new()
			fill.bg_color = Color("#d94c3d") if low_hp else Color("#b83933")
			bar.add_theme_stylebox_override("fill", fill)
		"dungeon_stone":
			bar.add_theme_stylebox_override("fill", _gradient_bar_style(
				Color("#cc4a3b") if low_hp else Color("#ad3630"),
				Color("#781c16") if low_hp else Color("#6b1b18"), 1))


static func style_gold_container(pill: PanelContainer, gold_label: Label, theme_id: String, font: Font) -> void:
	var tid := normalize_theme(theme_id)
	gold_label.add_theme_font_override("font", font)
	gold_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.85))
	gold_label.add_theme_constant_override("outline_size", 2)

	match tid:
		"classic":
			pill.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
			gold_label.add_theme_font_size_override("font_size", 18)
			gold_label.add_theme_color_override("font_color", Color("#f2cf69"))
			gold_label.remove_theme_constant_override("outline_size")

		"obsidian_glass":
			var ps := StyleBoxFlat.new()
			ps.bg_color = Color(0.07, 0.08, 0.11, 0.86)
			ps.border_color = Color("#6b5932")
			ps.set_border_width_all(1)
			ps.set_corner_radius_all(3)
			ps.content_margin_left = 9
			ps.content_margin_right = 10
			ps.content_margin_top = 3
			ps.content_margin_bottom = 3
			pill.add_theme_stylebox_override("panel", ps)
			gold_label.add_theme_font_size_override("font_size", 15)
			gold_label.add_theme_color_override("font_color", Color("#f2cf69"))

		"iron_engrave":
			pill.add_theme_stylebox_override("panel", _engrave_box("gold_pill", "normal"))
			gold_label.add_theme_font_size_override("font_size", 15)
			gold_label.add_theme_color_override("font_color", Color("#ebd07a"))

		"monolith_flat":
			var ps := StyleBoxFlat.new()
			ps.bg_color = Color(0.05, 0.06, 0.08, 0.68)
			ps.border_color = Color("#9e813c")
			ps.border_width_bottom = 2
			ps.set_corner_radius_all(0)
			ps.content_margin_left = 8
			ps.content_margin_right = 9
			ps.content_margin_top = 2
			ps.content_margin_bottom = 3
			pill.add_theme_stylebox_override("panel", ps)
			gold_label.add_theme_font_size_override("font_size", 15)
			gold_label.add_theme_color_override("font_color", Color("#f5d678"))

		"dungeon_stone":
			pill.add_theme_stylebox_override("panel", _masonry_box("gold_pill", "normal"))
			gold_label.add_theme_font_size_override("font_size", 15)
			gold_label.add_theme_color_override("font_color", Color("#f0cf70"))


# --- Internal StyleBox Builders ---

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


static func _accent_box(bg: Color, rim: Color, accent: Color, top_accent: bool, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = rim
	s.set_border_width_all(1)
	if top_accent:
		s.border_width_top = 2
		s.border_color = accent.lerp(rim, 0.35)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0.0, 2.0)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func _monolith_box(bg: Color, bar: Color, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = bar
	s.border_width_left = 0
	s.border_width_right = 0
	s.border_width_top = 0
	s.border_width_bottom = 2
	s.set_corner_radius_all(0)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y + 1
	return s


static func _gradient_bar_style(top_col: Color, bot_col: Color, radius: int) -> StyleBoxTexture:
	var key := "grad:%s:%s:%d" % [top_col.to_html(), bot_col.to_html(), radius]
	if _style_cache.has(key):
		return _style_cache[key]
	const H := 24
	var img := Image.create(4, H, false, Image.FORMAT_RGBA8)
	var hi := top_col.lightened(0.16)
	for y in range(H):
		var t := float(y) / float(H - 1)
		var col := hi if y == 0 else top_col.lerp(bot_col, t)
		for x in range(4):
			img.set_pixel(x, y, col)
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	_style_cache[key] = s
	return s


static func _engrave_box(variant: String, state: String) -> StyleBoxTexture:
	# Darkest-Dungeon / Stoneshard inspired double-line tarnished bronze/pewter frame with subtle corner ticks.
	var key := "engrave:%s:%s" % [variant, state]
	if _style_cache.has(key):
		return _style_cache[key]

	var ink := Color("#060709")
	var top_bg := Color("#191b22")
	var bot_bg := Color("#101217")
	var outer_rim := Color("#5c564b")
	var inner_rim := Color("#2c2a26")
	var corner_tick := Color("#9c8658")
	var alpha := 1.0

	match variant:
		"bronze":
			top_bg = Color("#1e1d1c")
			bot_bg = Color("#121111")
			outer_rim = Color("#8f7748")
			inner_rim = Color("#3d3321")
			corner_tick = Color("#d4b46a")
		"crimson":
			top_bg = Color("#451b1a")
			bot_bg = Color("#2b0f0f")
			outer_rim = Color("#87423a")
			inner_rim = Color("#2e1312")
			corner_tick = Color("#c76d5f")
		"hp":
			top_bg = Color("#101014")
			bot_bg = Color("#0c0c0f")
			outer_rim = Color("#706759")
			inner_rim = Color("#24211d")
			corner_tick = Color("#b89e69")
		"gold_pill":
			top_bg = Color("#131317")
			bot_bg = Color("#0c0c0f")
			outer_rim = Color("#7d693f")
			inner_rim = Color("#292316")
			corner_tick = Color("#cca95e")

	if state == "hover":
		top_bg = top_bg.lightened(0.10)
		bot_bg = bot_bg.lightened(0.08)
		outer_rim = outer_rim.lightened(0.24)
		corner_tick = corner_tick.lightened(0.20)
	elif state == "pressed":
		top_bg = bot_bg.darkened(0.25)
		bot_bg = bot_bg.darkened(0.15)
		outer_rim = outer_rim.darkened(0.20)
	elif state == "disabled":
		alpha = 0.45

	const SZ := 24
	var img := Image.create(SZ, SZ, false, Image.FORMAT_RGBA8)
	for y in range(SZ):
		var grad_t := float(y) / float(SZ - 1)
		var fill := top_bg.lerp(bot_bg, grad_t)
		for x in range(SZ):
			var col := fill
			if x == 0 or y == 0 or x == SZ - 1 or y == SZ - 1:
				col = ink
			elif x == 1 or y == 1 or x == SZ - 2 or y == SZ - 2:
				col = outer_rim
				# Subtle 4px L-shaped filigree accent strictly in the 4 corners.
				var near_x := x <= 4 or x >= SZ - 5
				var near_y := y <= 4 or y >= SZ - 5
				if near_x and near_y:
					col = corner_tick
			elif x == 2 or y == 2 or x == SZ - 3 or y == SZ - 3:
				col = ink
			elif x == 3 or y == 3 or x == SZ - 4 or y == SZ - 4:
				col = inner_rim
			img.set_pixel(x, y, col)

	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	s.texture_margin_left = 7.0
	s.texture_margin_right = 7.0
	s.texture_margin_top = 7.0
	s.texture_margin_bottom = 7.0
	s.modulate_color = Color(1, 1, 1, alpha)
	if variant == "hp":
		s.content_margin_left = 4
		s.content_margin_right = 4
		s.content_margin_top = 4
		s.content_margin_bottom = 4
	elif variant == "gold_pill":
		s.content_margin_left = 10
		s.content_margin_right = 11
		s.content_margin_top = 4
		s.content_margin_bottom = 4
	else:
		s.content_margin_left = 12
		s.content_margin_right = 12
		s.content_margin_top = 8 if state == "pressed" else 7
		s.content_margin_bottom = 6 if state == "pressed" else 7
	_style_cache[key] = s
	return s


static func _masonry_box(variant: String, state: String) -> StyleBoxTexture:
	# Refined desaturated carved-stone slab directly matching VoidTileArt dungeon walls (no noisy studs!).
	var key := "masonry:%s:%s" % [variant, state]
	if _style_cache.has(key):
		return _style_cache[key]

	var ink := Color("#07080a")
	var face := Color("#1c1f25")
	var rim_top := Color("#7a8290")
	var rim_side := Color("#4c525e")
	var lip := Color("#111318")
	var alpha := 1.0
	var recessed := variant == "hp_frame" or variant == "gold_pill"

	match variant:
		"gilded":
			face = Color("#1e2024")
			rim_top = Color("#bda162")
			rim_side = Color("#736038")
			lip = Color("#12110e")
		"crimson":
			face = Color("#471d1b")
			rim_top = Color("#a85850")
			rim_side = Color("#6b312c")
			lip = Color("#240d0c")
		"hp_frame":
			face = Color("#0f1014")
			rim_top = Color("#747b87")
			rim_side = Color("#4a505c")
			lip = Color("#2a2e36")
		"gold_pill":
			face = Color("#121318")
			rim_top = Color("#9e844a")
			rim_side = Color("#5c4c29")
			lip = Color("#3b311b")

	if state == "hover":
		face = face.lightened(0.10)
		rim_top = rim_top.lightened(0.18)
		rim_side = rim_side.lightened(0.16)
	elif state == "pressed":
		face = face.darkened(0.22)
		rim_top = rim_side.darkened(0.25)
		lip = ink
	elif state == "disabled":
		alpha = 0.45

	var pressed := state == "pressed"
	const G := 14
	var img := Image.create(G, G, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(G):
		for x in range(G):
			if (x == 0 or x == G - 1) and (y == 0 or y == G - 1):
				continue
			if x == 0 or y == 0 or x == G - 1 or y == G - 1 \
				or ((x == 1 or x == G - 2) and (y == 1 or y == G - 2)):
				img.set_pixel(x, y, ink)
			elif y == G - 2:
				img.set_pixel(x, y, lip)
			elif y == 1:
				img.set_pixel(x, y, lip if pressed else rim_top)
			elif x == 1 or x == G - 2:
				img.set_pixel(x, y, rim_side)
			elif (recessed or pressed) and y == 2:
				img.set_pixel(x, y, face.darkened(0.4))
			else:
				img.set_pixel(x, y, face)

	img.resize(G * 2, G * 2, Image.INTERPOLATE_NEAREST)
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	s.texture_margin_left = 8.0
	s.texture_margin_right = 8.0
	s.texture_margin_top = 8.0
	s.texture_margin_bottom = 8.0
	s.modulate_color = Color(1, 1, 1, alpha)
	if variant == "hp_frame":
		s.content_margin_left = 4
		s.content_margin_right = 4
		s.content_margin_top = 4
		s.content_margin_bottom = 4
	elif variant == "gold_pill":
		s.content_margin_left = 9
		s.content_margin_right = 10
		s.content_margin_top = 4
		s.content_margin_bottom = 4
	else:
		s.content_margin_left = 10
		s.content_margin_right = 11
		s.content_margin_top = 8 if pressed else 6
		s.content_margin_bottom = 6 if pressed else 8
	_style_cache[key] = s
	return s


static func _mono_glyph(role: String, tint: Color) -> ImageTexture:
	# Ultra-crisp 1:1 14x14 minimalist monochrome line glyphs (no chunky cartoon outlines).
	var key := "mono:%s:%s" % [role, tint.to_html()]
	if _icon_cache.has(key):
		return _icon_cache[key]
	var rows: Array = []
	match role:
		"search":
			rows = [
				"..............",
				"...xxxx.......",
				"..x....x......",
				".x......x.....",
				".x......x.....",
				".x......x.....",
				"..x....x......",
				"...xxxx.......",
				".......xx.....",
				"........xx....",
				".........xx...",
				"..........xx..",
				"...........x..",
				"..............",
			]
		"restart":
			rows = [
				"..............",
				"....xxxxx.....",
				"..xx.....xx...",
				".x.......x.x..",
				".x......xxxxx.",
				".x........xx..",
				".x............",
				".x............",
				".x..........x.",
				"..xx.......x..",
				"....xxxxxxx...",
				"..............",
				"..............",
				"..............",
			]
		"inventory":
			rows = [
				"..............",
				"....xxxxxxxx..",
				"....x......x..",
				"..xxxxxxx..x..",
				"..x.....x..x..",
				"..x.....x..x..",
				"..x.....x..x..",
				"..x.....x..x..",
				"..x.....xxxx..",
				"..x.....x.....",
				"..x.....x.....",
				"..xxxxxxx.....",
				"..............",
				"..............",
			]
		"settings":
			rows = [
				"..............",
				"......xx......",
				"..x..xxxx..x..",
				".xxx.x..x.xxx.",
				"..xxxx..xxxx..",
				"...xx....xx...",
				".xxx..xx..xxx.",
				".xxx..xx..xxx.",
				"...xx....xx...",
				"..xxxx..xxxx..",
				".xxx.x..x.xxx.",
				"..x..xxxx..x..",
				"......xx......",
				"..............",
			]
		_:
			rows = [".."]
	var h := rows.size()
	var w := str(rows[0]).length()
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(h):
		var line := str(rows[y])
		for x in range(line.length()):
			if line.substr(x, 1) == "x":
				img.set_pixel(x, y, tint)
	var tex := ImageTexture.create_from_image(img)
	_icon_cache[key] = tex
	return tex
