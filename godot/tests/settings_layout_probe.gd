extends SceneTree

const SettingsPanel = preload("res://scripts/map_settings_panel.gd")
const Shortcuts = preload("res://scripts/run_shortcuts.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = Vector2i.ZERO
	var descriptions := str(Shortcuts.rows())
	assert(not descriptions.contains("Ctrl + F") and not descriptions.contains("덱 금고"))
	assert(not descriptions.contains("한 턴 쉬기"))
	for retired_hint in ["F8", "Enter", "1초", "확대", "축소", "배율"]:
		assert(not descriptions.contains(retired_hint))
	assert(Shortcuts.sections()[0].rows[0] == ["WASD · 방향키 · 1~9", "이동"])
	assert(Shortcuts.sections().size() == 3)
	assert(Shortcuts.sections()[2].title == "진행")
	for width in [1280, 640, 400]:
		root.size = Vector2i(width, 820)
		await process_frame
		var view := SettingsPanel.new()
		root.add_child(view)
		for frame in range(6):
			await process_frame
		var panel: Control = view.find_child("SettingsPanel", true, false)
		var content: Control = view.find_child("SettingsContent", true, false)
		assert(panel.get_global_rect().position.x >= 0 and panel.get_global_rect().end.x <= width)
		assert(content.size.x > panel.size.x * 0.8)
		var option_count := 0
		for child in content.get_children():
			if child is PanelContainer:
				option_count += 1
				assert(absf(child.size.x - content.size.x) < 1.0)
		assert(option_count == 4)
		var music := content.find_child("MusicVolume", true, false) as HSlider
		assert(music.size.x >= 80 and music.value == 70)
		music.value = 15
		assert(view.music_volume == 15 and view.effects_volume == 80)
		var effects := content.find_child("EffectsVolume", true, false) as HSlider
		assert(effects.size.x >= 80 and effects.value == 80)
		effects.value = 0
		assert(view.effects_volume == 0)
		effects.value = 100
		assert(view.effects_volume == 100)
		var keys: Control = view.find_child("ShortcutContent", true, false)
		assert(content.visible and not keys.visible)
		for button in view.find_children("*", "Button", true, false):
			if button.text == "단축키":
				button.button_pressed = true
		for frame in 4:
			await process_frame
		assert(keys.visible and not content.visible and keys.size.x <= panel.size.x)
		for child in keys.get_children():
			if child is GridContainer:
				assert(child.size.x <= keys.size.x + 1.0)
				for label in child.get_children():
					assert(label.get_theme_font_size("font_size") == 16)
			elif child is Label:
				assert(child.get_theme_font("font") == SettingsPanel.SECTION_FONT)
				assert(child.get_theme_color("font_color") == Color("#E2C58D"))
		print("Settings width ", width, ": panel ", panel.size, " content ", content.size)
		view.queue_free()
		await process_frame
	print("PASS: preferences and shortcuts at three sizes")
	quit()
