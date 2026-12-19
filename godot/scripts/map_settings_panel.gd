extends Control
class_name PortMapSettingsPanel

const BattleSpeed = preload("res://scripts/battle_animation_speed.gd")
const MotionSettings = preload("res://scripts/motion_settings.gd")
const RunShortcuts = preload("res://scripts/run_shortcuts.gd")
static var section_font := _panel_font(preload("res://assets/fonts/MaruBuri-Bold.ttf"))
static var body_font := _panel_font(preload("res://assets/fonts/MaruBuri-SemiBold.ttf"))
const GOLD := Color("#edcb92")
const IVORY := Color("#efe9d9")
const MUTED := Color("#afaba7")

signal close_requested
signal battle_animation_speed_changed(preset: String)
signal volume_changed(effects: int)
signal music_changed(music: int)
signal volume_committed
signal motion_changed

var animation_speed := "normal"
var effects_volume := 80
var music_volume := 70


static func _panel_font(source: FontFile) -> FontFile:
	# Rasterize fixed-size UI text without generating an MSDF for every new glyph.
	var font := FontFile.new()
	font.data = source.data
	return font


func configure(speed_preset: String = "normal", effects: int = 80, music: int = 70) -> void:
	music_volume = music
	effects_volume = effects
	animation_speed = speed_preset if BattleSpeed.IDS.has(speed_preset) else "normal"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 150
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.0, 0.0, 0.0, 0.60)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(_on_backdrop_input)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.name = "SettingsPanel"
	panel.add_theme_stylebox_override("panel", _style(Color("#19191c"), Color("#766650"), 1))
	center.add_child(panel)

	var layout := BoxContainer.new()
	layout.add_theme_constant_override("separation", 0)
	panel.add_child(layout)
	var rail := PanelContainer.new()
	rail.add_theme_stylebox_override("panel", _style(Color("#101012")))
	layout.add_child(rail)
	var menu := BoxContainer.new()
	menu.add_theme_constant_override("separation", 0)
	rail.add_child(menu)
	var tabs := ButtonGroup.new()
	var options := _tab("설정", tabs)
	var shortcuts := _tab("단축키", tabs)
	var attribution := _tab("크레딧", tabs)
	options.button_pressed = true
	menu.add_child(options)
	menu.add_child(shortcuts)
	menu.add_child(attribution)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu.add_child(spacer)
	var close := _button("닫기")
	close.custom_minimum_size = Vector2(64, 54)
	close.pressed.connect(func(): close_requested.emit())
	menu.add_child(close)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 16)
	scroll.add_child(margin)
	var content := VBoxContainer.new()
	content.name = "SettingsContent"
	content.add_theme_constant_override("separation", 19)
	margin.add_child(content)
	content.add_child(_animation_speed_row())
	content.add_child(_separator())
	content.add_child(_effect_row("화면 흔들림", "ScreenShake", MotionSettings.screen_shake))
	content.add_child(_effect_row("피격 시 붉은 화면", "HitFlash", MotionSettings.hit_flash))
	content.add_child(_separator())
	content.add_child(_volume_row(true))
	content.add_child(_volume_row(false))

	var credits := _credits()
	margin.add_child(credits)
	var keys := VBoxContainer.new()
	keys.name = "ShortcutContent"
	keys.visible = false
	keys.add_theme_constant_override("separation", 16)
	margin.add_child(keys)
	for section in RunShortcuts.sections():
		if keys.get_child_count() > 0:
			keys.add_child(_separator())
		var heading := _label(str(section.title), 18, GOLD)
		heading.add_theme_font_override("font", section_font)
		keys.add_child(heading)
		keys.add_child(_shortcut_grid(section.rows))
	var resize := func():
		var viewport := get_viewport_rect().size
		var narrow := viewport.x < 720
		layout.vertical = narrow
		menu.vertical = not narrow
		rail.custom_minimum_size.x = 0 if narrow else 120
		for side in ["left", "right"]:
			margin.add_theme_constant_override("margin_" + side, 14 if narrow else 26)
		var selected := _style(Color("#252226"))
		selected.border_color = GOLD
		if narrow:
			selected.border_width_bottom = 3
		else:
			selected.border_width_left = 3
		for tab in [options, shortcuts, attribution]:
			tab.add_theme_stylebox_override("pressed", selected)
			tab.add_theme_stylebox_override("hover_pressed", selected)
		for grid in keys.get_children():
			if grid is GridContainer:
				grid.columns = 1 if viewport.x < 540 else 2
		var height := 586 if narrow else 532
		panel.custom_minimum_size = Vector2(minf(720, viewport.x - 24), minf(height, viewport.y - 32))
	tabs.pressed.connect(func(tab: BaseButton):
		content.visible = tab == options
		keys.visible = tab == shortcuts
		credits.visible = tab == attribution
		scroll.scroll_vertical = 0
	)
	get_viewport().size_changed.connect(resize)
	resize.call()


func _tab(caption: String, group: ButtonGroup) -> Button:
	var tab := _button(caption)
	tab.custom_minimum_size = Vector2(74, 54)
	tab.toggle_mode = true
	tab.button_group = group
	tab.add_theme_font_override("font", section_font)
	tab.add_theme_font_size_override("font_size", 19)
	return tab


func _volume_row(is_music: bool) -> Control:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var line := HBoxContainer.new()
	row.add_child(line)
	var caption := "배경음악" if is_music else "효과음"
	var label := _label(caption, 18, IVORY)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(label)
	var slider := HSlider.new()
	slider.name = "MusicVolume" if is_music else "EffectsVolume"
	slider.accessibility_name = caption
	slider.custom_minimum_size.y = 42
	slider.value = music_volume if is_music else effects_volume
	slider.scrollable = false
	for key in ["slider", "grabber_area", "grabber_area_highlight"]:
		slider.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	var blank := ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
	for key in ["grabber", "grabber_highlight", "grabber_disabled"]:
		slider.add_theme_icon_override(key, blank)
	slider.draw.connect(func():
		var stride := slider.size.x / 20.0
		var y := floorf(slider.size.y / 2) - 3
		var fill := GOLD.lightened(0.2) if slider.get_viewport().gui_get_hovered_control() == slider else GOLD
		for i in 20:
			var bar := Rect2(i * stride, y, stride - 2, 6)
			slider.draw_rect(bar, Color("#505054"))
			bar.size.x *= clampf(slider.ratio * 20 - i, 0, 1)
			if bar.size.x > 0:
				slider.draw_rect(bar, fill)
	)
	row.add_child(slider)
	var amount := _label("%d%%" % slider.value, 17, GOLD)
	line.add_child(amount)
	slider.value_changed.connect(func(value: float):
		amount.text = "%d%%" % value
		if is_music:
			music_volume = int(value)
			music_changed.emit(music_volume)
		else:
			effects_volume = int(value)
			volume_changed.emit(effects_volume)
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			volume_committed.emit()
	)
	slider.drag_ended.connect(func(changed: bool):
		if changed:
			volume_committed.emit()
	)
	return row


func _option_row(caption: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var title := _label(caption, 18, IVORY)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(title)
	return row


func _animation_speed_row() -> Control:
	var row := _option_row("전투 연출 속도")
	var value := _label(BattleSpeed.label(BattleSpeed.IDS.find(animation_speed)), 18, GOLD)
	value.name = "BattleAnimationSpeed"
	var speed_font := FontVariation.new()
	speed_font.base_font = body_font
	speed_font.spacing_glyph = 1
	value.add_theme_font_override("font", speed_font)
	value.custom_minimum_size.x = 60
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for direction in [-1, 1]:
		var arrow := _button("")
		arrow.name = "PreviousSpeed" if direction == -1 else "NextSpeed"
		arrow.accessibility_name = "이전 속도" if direction == -1 else "다음 속도"
		arrow.custom_minimum_size = Vector2(52, 52)
		arrow.draw.connect(_draw_arrow.bind(arrow, direction))
		arrow.pressed.connect(_change_speed.bind(direction, value))
		row.add_child(arrow)
		if direction == -1:
			row.add_child(value)
	return row


func _draw_arrow(arrow: Button, direction: int) -> void:
	var center := arrow.size * 0.5
	var tip := center + Vector2(direction * 6, 0)
	var back := center - Vector2(direction * 5, 0)
	var points := PackedVector2Array([back + Vector2(0, -11), tip, back + Vector2(0, 11)])
	arrow.draw_polyline(points, GOLD if arrow.is_hovered() or arrow.is_pressed() else IVORY, 4.0, true)


func _change_speed(direction: int, label: Label) -> void:
	var index := posmod(BattleSpeed.IDS.find(animation_speed) + direction, BattleSpeed.IDS.size())
	animation_speed = BattleSpeed.IDS[index]
	label.text = BattleSpeed.label(index)
	battle_animation_speed_changed.emit(animation_speed)


class EffectSwitch extends Button:
	const TRACK := Vector2(64, 30)
	const SLIDE_SECONDS := 0.05
	var progress := 0.0

	func _ready() -> void:
		progress = float(button_pressed)
		set_process(false)
		toggled.connect(func(on: bool):
			if DisplayServer.accessibility_should_reduce_animation() == 1:
				progress = float(on)
				queue_redraw()
			else:
				set_process(true)
		)

	func _process(delta: float) -> void:
		var target := float(button_pressed)
		progress = move_toward(progress, target, delta / SLIDE_SECONDS)
		queue_redraw()
		if progress == target:
			set_process(false)

	func _draw() -> void:
		var origin := ((size - TRACK) * 0.5).round()
		var color := MUTED.lerp(GOLD, progress)
		draw_rect(Rect2(origin, TRACK), color, false, 2.0)
		var offset := Vector2(roundf(4 + progress * (TRACK.x - TRACK.y)), 4)
		draw_rect(Rect2(origin + offset, Vector2(22, 22)), color)


func _effect_row(caption: String, id: String, enabled: bool) -> Control:
	var row := _option_row(caption)
	var toggle := EffectSwitch.new()
	toggle.name = id
	toggle.accessibility_name = caption
	toggle.toggle_mode = true
	toggle.button_pressed = enabled
	toggle.custom_minimum_size = Vector2(164, 48)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		toggle.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	toggle.toggled.connect(func(on: bool):
		if id == "ScreenShake":
			MotionSettings.screen_shake = on
		else:
			MotionSettings.hit_flash = on
		motion_changed.emit()
	)
	row.add_child(toggle)
	return row


func _credits() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "CreditsContent"
	box.visible = false
	box.add_theme_constant_override("separation", 12)
	var title := _label("배경음악", 20, GOLD)
	title.add_theme_font_override("font", section_font)
	box.add_child(title)
	for entry in [
		["Kevin MacLeod · incompetech.com", "Night Cave (원곡) · CC BY 4.0\n반복 편집 · Dama-May · Tranquility Base\nDecisions · Drums of the Deep · Magistar\nhttps://creativecommons.org/licenses/by/4.0/"],
		["Cleyton Kauffman", "Exploration Theme · Underwater Theme II"],
		["yd", "Desert theme · I swear I saw it - background track"],
		["cynicmusic", "Crystal Cave (song18)"],
		["Sheetwise Studio", "Rune Halls · 04 Goblin Tunnels"],
		["HaelDB", "Cave Theme"],
	]:
		box.add_child(_separator())
		var author := _label(entry[0], 16, IVORY)
		author.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(author)
		var tracks := _label(entry[1], 14, MUTED)
		tracks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tracks.add_theme_constant_override("line_spacing", 5)
		box.add_child(tracks)
	return box


func _shortcut_grid(rows: Array) -> GridContainer:
	var grid := GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 16)
	for shortcut in rows:
		var key := _label(str(shortcut[0]), 16, GOLD)
		key.custom_minimum_size.x = 164
		key.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(key)
		var description := _label(str(shortcut[1]), 16, IVORY)
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(description)
	return grid


func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close_requested.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close_requested.emit()
		get_viewport().set_input_as_handled()


# Set text at ready so Godot does not shape it with the default MSDF font before entering the tree.
func _button(caption: String) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(42, 42)
	button.add_theme_font_override("font", body_font)
	button.add_theme_font_size_override("font_size", 16)
	button.ready.connect(func(): button.text = caption, CONNECT_ONE_SHOT)
	button.add_theme_color_override("font_color", MUTED)
	for key in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(key, GOLD)
	for key in ["normal", "hover", "pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	return button


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", body_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.ready.connect(func(): label.text = text, CONNECT_ONE_SHOT)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _separator() -> ColorRect:
	var separator := ColorRect.new()
	separator.color = Color("#3a393b")
	separator.custom_minimum_size.y = 1
	separator.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return separator


func _style(background: Color, border := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	return style
