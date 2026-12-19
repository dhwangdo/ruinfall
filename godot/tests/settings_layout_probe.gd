extends SceneTree

const SettingsPanel = preload("res://scripts/map_settings_panel.gd")
const Motion = preload("res://scripts/motion_settings.gd")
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
		var initial_rect := panel.get_global_rect()
		var content: Control = view.find_child("SettingsContent", true, false)
		assert(panel.get_global_rect().position.x >= 0 and panel.get_global_rect().end.x <= width)
		assert(content.size.x >= panel.size.x * 0.6)
		var speed := content.find_child("BattleAnimationSpeed", true, false) as Label
		assert(speed.text == "x1.0" and panel.get_global_rect().encloses(speed.get_global_rect()))
		var previous := content.find_child("PreviousSpeed", true, false) as Button
		var next := content.find_child("NextSpeed", true, false) as Button
		previous.pressed.emit()
		assert(speed.text == "x0.75" and view.animation_speed == "three_quarters")
		next.pressed.emit()
		assert(speed.text == "x1.0")
		var music := content.find_child("MusicVolume", true, false) as HSlider
		assert(music.size.x >= 80 and music.value == 70)
		assert(music.accessibility_name == "배경음악")
		music.value = 15
		assert(view.music_volume == 15 and view.effects_volume == 80)
		var effects := content.find_child("EffectsVolume", true, false) as HSlider
		assert(effects.size.x >= 80 and effects.value == 80)
		assert(effects.accessibility_name == "효과음")
		var area := view.find_children("*", "ScrollContainer", true, false)[0].get_global_rect() as Rect2
		var top_gap := speed.get_global_rect().position.y - area.position.y
		assert(top_gap < 50 and area.encloses(effects.get_global_rect()))
		assert(content.find_children("*", "HSlider", true, false).size() == 2)
		assert(previous.size.x >= 52 and next.size.y >= 48)
		var shake := content.find_child("ScreenShake", true, false) as SettingsPanel.EffectSwitch
		var flash := content.find_child("HitFlash", true, false) as Button
		assert(shake.button_pressed and flash.button_pressed)
		assert(shake.text.is_empty() and flash.text.is_empty())
		shake.button_pressed = false
		assert(not Motion.screen_shake and Motion.hit_flash)
		if DisplayServer.accessibility_should_reduce_animation() != 1:
			shake._process(0.025)
			assert(is_equal_approx(shake.progress, 0.5))
			shake.button_pressed = true
			shake._process(0.0125)
			assert(is_equal_approx(shake.progress, 0.75))
			shake.button_pressed = false
			shake._process(0.05)
		assert(shake.progress == 0.0 and not shake.is_processing())
		flash.button_pressed = false
		assert(not Motion.hit_flash)
		var config := ConfigFile.new()
		Motion.save_settings(config)
		Motion.load_settings(ConfigFile.new())
		assert(Motion.screen_shake and Motion.hit_flash)
		Motion.load_settings(config)
		assert(not Motion.screen_shake and not Motion.hit_flash)
		shake.button_pressed = true
		flash.button_pressed = true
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
		assert(panel.get_global_rect() == initial_rect)
		for child in keys.get_children():
			if child is GridContainer:
				assert(child.size.x <= keys.size.x + 1.0)
				for label in child.get_children():
					assert(label.get_theme_font_size("font_size") == 16)
					assert(label.get_line_count() == 1)
			elif child is Label:
				assert(child.get_theme_font("font") == SettingsPanel.section_font)
				assert(child.get_theme_color("font_color") == SettingsPanel.GOLD)
		var credits: Control = view.find_child("CreditsContent", true, false)
		assert(not credits.visible)
		for button in view.find_children("*", "Button", true, false):
			if button.text == "크레딧":
				button.button_pressed = true
		for frame in 5:
			await process_frame
		assert(credits.visible and not keys.visible and not content.visible)
		assert(credits.size.x <= panel.size.x)
		assert(panel.get_global_rect() == initial_rect)
		for button in view.find_children("*", "Button", true, false):
			if button.text == "설정":
				button.button_pressed = true
		for frame in 4:
			await process_frame
		assert(content.visible and panel.get_global_rect() == initial_rect)
		print("Settings width ", width, ": panel ", panel.size, " content ", content.size)
		view.queue_free()
		await process_frame
	_check_screen_shake()
	print("PASS: settings at three sizes, effect preferences and screen shake")
	quit()


func _check_screen_shake() -> void:
	var map := preload("res://scripts/map_view.gd").new()
	root.add_child(map)
	var origin := map.position
	map.set_portal_progress(0.65)
	if DisplayServer.accessibility_should_reduce_animation() != 1:
		assert(map.position != origin)
	Motion.screen_shake = false
	map.set_portal_progress(0.65)
	assert(map.position == origin)
	map._update_destruction_shake(0.0)
	assert(map.position == origin)
	Motion.screen_shake = true
	map._update_destruction_shake(0.0)
	if DisplayServer.accessibility_should_reduce_animation() != 1:
		assert(map.position != origin)
	map.free()
