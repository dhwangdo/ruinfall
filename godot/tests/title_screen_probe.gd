extends SceneTree

const Save = preload("res://scripts/run_save.gd")

class Game extends "res://scripts/main.gd":
	func _load_settings() -> void:
		pass
	func _open_player_name_setup() -> void:
		pass
	func _start_background_map_generation(_map_seed: int, _start_region: int) -> void:
		pass


func _initialize() -> void:
	run.call_deferred()


func _launch(path: String) -> Game:
	var game := Game.new()
	game.run_save_path = path
	game.size = Vector2(1280, 820)
	root.add_child(game)
	return game


func _menu(game: Game) -> Dictionary:
	var title := game.get_node("TitleScreen")
	var items := {}
	for item in title.menu.get_children():
		if item is Button:
			items[item.text] = item
	return items


func _wait_for_map(game: Game) -> void:
	assert(game.title_transition_active and game.screen_name == "title")
	assert(game.game_audio._sounds.has("title_enter"))
	var curtain := game.get_node("TitleTransition") as ColorRect
	var saw_map := false
	var deadline := Time.get_ticks_msec() + 6000
	while game.title_transition_active and Time.get_ticks_msec() < deadline:
		await process_frame
		if game.screen_name == "map" and is_instance_valid(curtain) and curtain.modulate.a > 0:
			saw_map = true
	assert(saw_map and not game.title_transition_active)
	assert(game.game_audio._music_player.volume_linear > 0)


func run() -> void:
	var path := "user://title-probe-%d.save" % OS.get_process_id()
	Save.clear_run_save(path)
	var game := _launch(path)
	await process_frame
	assert(game.screen_name == "title" and game.run_state.is_empty())
	assert(game.game_audio._music_player.playing and game.game_audio._track == "title")
	assert(absf(game.game_audio._music_player.stream.get_length() - 134.4) < 0.2)
	assert(game.game_audio._sounds.is_empty())
	assert(not FileAccess.file_exists(path))
	var items := _menu(game)
	assert(items.keys() == ["탐험 시작", "설정"])
	items["설정"].pressed.emit()
	assert(is_instance_valid(game.map_settings_overlay))
	game.map_settings_overlay.close_requested.emit()
	items["탐험 시작"].pressed.emit()
	await _wait_for_map(game)
	assert(game.screen_name == "map" and game._save_run())
	assert(game.game_audio._music_player.playing and game.game_audio._track == "region_1")
	assert(game.game_audio._sounds.size() == 1)
	var seed_value: int = game.run_state.map_seed
	game.queue_free()
	await process_frame
	game = _launch(path)
	items = _menu(game)
	assert(game.screen_name == "title" and items.keys() == ["이어하기", "새 탐험", "설정"])
	assert(game.game_audio._music_player.playing and game.game_audio._track == "title")
	items["새 탐험"].pressed.emit()
	assert(game.game_audio._sounds.is_empty())
	assert(game.run_state.is_empty() and Save.read_saved_run(path).state.map_seed == seed_value)
	items["이어하기"].pressed.emit()
	await _wait_for_map(game)
	assert(game.screen_name == "map" and game.run_state.map_seed == seed_value)
	assert(game.game_audio._music_player.playing and game.game_audio._track == "region_1")
	game.queue_free()
	await process_frame
	set_meta("resume_after_f5", true)
	game = _launch(path)
	assert(game.screen_name == "map" and not has_meta("resume_after_f5"))
	assert(game.game_audio._sounds.is_empty())
	assert(game.run_state.map_seed == seed_value)
	game.battle_state = {"status": "lost"}
	game._show_battle()
	await process_frame
	assert(game.screen_name == "defeat" and not FileAccess.file_exists(path))
	var defeat := game.get_node("DefeatScreen")
	var retry := defeat.menu.get_child(-1) as Button
	assert(retry.text == "다시 시작" and retry.is_visible_in_tree())
	assert(defeat.menu.get_child(0).text == "탐험 실패")
	assert(defeat.menu.get_global_rect().get_center().distance_to(game.size * 0.5) < 2.0)
	retry.pressed.emit()
	await process_frame
	assert(game.screen_name == "map" and game.run_state.player_hp == game.run_state.max_hp)
	game.queue_free()
	await process_frame
	Save.clear_run_save(path)
	print("PASS: title, settings, new-run selection, resume, F5 bypass, defeat and retry using an isolated save")
	quit()
