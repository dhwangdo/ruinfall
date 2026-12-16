extends Control
class_name PortMapSettingsPanel

const BattleSpeed = preload("res://scripts/battle_animation_speed.gd")
const RunShortcuts = preload("res://scripts/run_shortcuts.gd")
const SECTION_FONT = preload("res://assets/fonts/MaruBuri-Bold.ttf")

signal close_requested
signal battle_deck_check_changed(enabled: bool)
signal battle_animation_speed_changed(preset: String)
signal volume_changed(effects: int)
signal music_changed(music: int)
signal volume_committed

var battle_deck_check_enabled := true
var animation_speed := "normal"
var effects_volume := 80
var music_volume := 70


func configure(battle_check_enabled: bool = true, speed_preset: String = "normal",
		effects: int = 80, music: int = 70) -> void:
	music_volume = music
	battle_deck_check_enabled = battle_check_enabled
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
	panel.custom_minimum_size = _panel_size()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)
	get_viewport().size_changed.connect(_resize_panel.bind(panel))

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 0)
	panel.add_child(body)
	var header_margin := _margin_container(12, 12, 14, 14)
	body.add_child(header_margin)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header_margin.add_child(header)
	var tabs := ButtonGroup.new()
	var options := _tab("설정", tabs)
	var shortcuts := _tab("단축키", tabs)
	options.button_pressed = true
	header.add_child(options)
	header.add_child(shortcuts)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var close_button := _button("닫기", Vector2(56, 38))
	close_button.pressed.connect(func(): close_requested.emit())
	header.add_child(close_button)
	body.add_child(_separator())

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var content_margin := _margin_container(24, 24, 16, 20)
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content_margin)
	var content := VBoxContainer.new()
	content.name = "SettingsContent"
	content.add_theme_constant_override("separation", 10)
	content_margin.add_child(content)
	content.add_child(_preference_toggle_row(
		"전투 전 덱 확인", "전투에 들어가기 전에 사용할 덱을 확인합니다.",
		battle_deck_check_enabled,
		func(enabled: bool):
			battle_deck_check_enabled = enabled
			battle_deck_check_changed.emit(enabled)
	))
	content.add_child(_animation_speed_row())
	content.add_child(_volume_row(true))
	content.add_child(_volume_row(false))
	var credits := _label("Willow and the Light · Dama-May · Tranquility Base (Ogg 변환)\nNight Cave · Decisions\nKevin MacLeod (incompetech.com) · CC BY 4.0\nhttps://creativecommons.org/licenses/by/4.0/", 13, Color("#afbab5"))
	credits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(credits)
	var keys := VBoxContainer.new()
	keys.name = "ShortcutContent"
	keys.visible = false
	keys.add_theme_constant_override("separation", 12)
	content_margin.add_child(keys)
	for section in RunShortcuts.sections():
		if keys.get_child_count() > 0:
			keys.add_child(_separator())
		var heading := _label(str(section.title), 18, Color("#E2C58D"))
		heading.add_theme_font_override("font", SECTION_FONT)
		keys.add_child(heading)
		keys.add_child(_shortcut_grid(section.rows))
	tabs.pressed.connect(func(tab: BaseButton):
		content.visible = tab == options
		keys.visible = tab == shortcuts
		scroll.scroll_vertical = 0
		_resize_panel(panel)
	)


func _tab(caption: String, group: ButtonGroup) -> Button:
	var tab := Button.new()
	tab.text = caption
	tab.custom_minimum_size = Vector2(68, 42)
	tab.toggle_mode = true
	tab.button_group = group
	tab.add_theme_font_override("font", SECTION_FONT)
	tab.add_theme_font_size_override("font_size", 20)
	tab.add_theme_color_override("font_color", Color("#9ba7a1"))
	tab.add_theme_color_override("font_pressed_color", Color("#f4d597"))
	tab.add_theme_color_override("font_hover_pressed_color", Color("#f4d597"))
	var line := StyleBoxFlat.new()
	line.draw_center = false
	line.border_width_bottom = 2
	line.border_color = Color("#dbb978")
	tab.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	tab.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	tab.add_theme_stylebox_override("pressed", line)
	return tab




func _volume_row(is_music: bool) -> Control:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _row_style())
	var margin := _margin_container(16, 16, 10, 10)
	row.add_child(margin)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	margin.add_child(line)
	var label := _label("배경음악" if is_music else "효과음", 18, Color("#EEE8DB"))
	label.custom_minimum_size.x = 78
	line.add_child(label)
	var slider := HSlider.new()
	slider.name = "MusicVolume" if is_music else "EffectsVolume"
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 40
	slider.value = music_volume if is_music else effects_volume
	slider.scrollable = false
	for key in ["slider", "grabber_area", "grabber_area_highlight"]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = Color("#43534c") if key == "slider" else Color("#deb979")
		bar.set_corner_radius_all(3)
		bar.content_margin_top = 3
		bar.content_margin_bottom = 3
		slider.add_theme_stylebox_override(key, bar)
	line.add_child(slider)
	var amount := _label("%d%%" % slider.value, 16, Color("#E2C58D"))
	amount.custom_minimum_size.x = 50
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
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


func _animation_speed_row() -> Control:
	var row := PanelContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_stylebox_override("panel", _row_style())
	var margin := _margin_container(16, 16, 13, 13)
	row.add_child(margin)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	margin.add_child(line)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_child(_label("전투 연출 속도", 18, Color("#EEE8DB")))
	var description := _label("카드와 적의 움직임을 조절합니다.", 15, Color("#b4c2bb"))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(description)
	line.add_child(copy)
	var selector := _selector()
	selector.name = "BattleAnimationSpeed"
	for label in BattleSpeed.LABELS:
		selector.add_item(label)
	selector.select(BattleSpeed.IDS.find(animation_speed))
	selector.item_selected.connect(func(index: int) -> void:
		animation_speed = BattleSpeed.IDS[index]
		battle_animation_speed_changed.emit(animation_speed)
	)
	line.add_child(selector)
	return row


func _selector() -> OptionButton:
	var selector := OptionButton.new()
	selector.custom_minimum_size = Vector2(136, 40)
	selector.add_theme_font_size_override("font_size", 16)
	selector.add_theme_color_override("font_color", Color("#EEE8DB"))
	selector.add_theme_stylebox_override("normal", _simple_style(Color("#161f1c"), Color("#52615b")))
	selector.add_theme_stylebox_override("hover", _simple_style(Color("#343237"), Color("#C5A365")))
	selector.add_theme_stylebox_override("pressed", _simple_style(Color("#161f1c"), Color("#C5A365")))
	return selector


func _preference_toggle_row(title_text: String, description_text: String, enabled: bool, changed: Callable) -> Control:
	var row := PanelContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_stylebox_override("panel", _row_style())
	var margin := _margin_container(16, 16, 13, 13)
	row.add_child(margin)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	margin.add_child(line)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_child(_label(title_text, 18, Color("#EEE8DB")))
	if not description_text.is_empty():
		var description := _label(description_text, 15, Color("#b4c2bb"))
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		copy.add_child(description)
	line.add_child(copy)
	var toggle := CheckButton.new()
	toggle.button_pressed = enabled
	toggle.custom_minimum_size = Vector2(52, 40)
	toggle.add_theme_icon_override("checked", _toggle_icon(true))
	toggle.add_theme_icon_override("unchecked", _toggle_icon(false))
	toggle.add_theme_icon_override("checked_mirrored", _toggle_icon(true))
	toggle.add_theme_icon_override("unchecked_mirrored", _toggle_icon(false))
	toggle.toggled.connect(changed)
	line.add_child(toggle)
	return row


func _shortcut_grid(rows: Array) -> GridContainer:
	var grid := GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	for shortcut in rows:
		var key := _label(str(shortcut[0]), 16, Color("#C5A365"))
		key.custom_minimum_size.x = 140
		key.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(key)
		var description := _label(str(shortcut[1]), 16, Color("#B9B7B2"))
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


func _panel_size() -> Vector2:
	var viewport_size := get_viewport_rect().size
	var keys := find_child("ShortcutContent", true, false) as Control
	var height := 556.0 if keys and keys.visible else (538.0 if viewport_size.x < 560 else 408.0)
	return Vector2(minf(600.0, viewport_size.x - 32.0), minf(height, viewport_size.y - 40.0))


func _resize_panel(panel: PanelContainer) -> void:
	if is_instance_valid(panel):
		panel.custom_minimum_size = _panel_size()


func _button(text: String, minimum_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = minimum_size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color("#EEE8DB"))
	button.add_theme_stylebox_override("normal", _simple_style(Color("#212c29"), Color("#52615b")))
	button.add_theme_stylebox_override("hover", _simple_style(Color("#303c36"), Color("#C5A365")))
	return button


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _margin_container(left: int, right: int, top: int, bottom: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_bottom", bottom)
	return margin


func _separator() -> ColorRect:
	var separator := ColorRect.new()
	separator.color = Color("#38463e")
	separator.custom_minimum_size.y = 1
	separator.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return separator


func _row_style() -> StyleBoxFlat:
	var row := _simple_style(Color("#212c29"), Color("#314039"))
	row.set_content_margin_all(0)
	return row


func _panel_style() -> StyleBoxFlat:
	var style := _simple_style(Color("#121b19"), Color("#766346"))
	style.set_corner_radius_all(5)
	style.content_margin_left = 0
	style.content_margin_top = 0
	style.content_margin_right = 0
	style.content_margin_bottom = 0
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
	style.shadow_size = 16
	style.shadow_offset = Vector2(0.0, 4.0)
	return style


func _simple_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 10
	style.content_margin_top = 7
	style.content_margin_right = 10
	style.content_margin_bottom = 7
	return style


func _toggle_icon(enabled: bool) -> ImageTexture:
	var fill := "#deb979" if enabled else "#43534c"
	var knob := "#1a2723" if enabled else "#bcc6bc"
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="22"><rect x="1" y="1" width="38" height="20" rx="10" fill="%s"/><circle cx="%s" cy="11" r="7" fill="%s"/></svg>' % [fill, "29" if enabled else "11", knob]
	var image := Image.new()
	image.load_svg_from_string(svg)
	return ImageTexture.create_from_image(image)
