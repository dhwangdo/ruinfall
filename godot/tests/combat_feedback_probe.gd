extends SceneTree

const Rules = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")


class AudioLog extends "res://scripts/game_audio.gd":
	var played := []
	var damages := []
	func play_attack(family: String, damage: int) -> void:
		played.append(ATTACK_SOUNDS[family])
		damages.append(damage)

	func effect(sound: String) -> void:
		played.append(sound)


class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		_install_theme()
	func _process(_delta: float) -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 850)
	var game := Game.new()
	var audio := AudioLog.new()
	for card in [Catalog.QUICK_STEP, {"rule": true}, Catalog.SOLAR_FRAGMENT, {"effect": "sand_toss"},
			{"effect": "scale_armor"}, {"kind": "strike", "grants_block": true}]:
		audio.play_card(card)
	assert(audio.played == ["card_skill", "card_skill", "card_magic", "card_harm", "card_defense", "card_impact"])
	audio.played.clear()
	audio.damages.clear()
	game.game_audio = audio
	game.size = Vector2(root.size)
	root.add_child(game)
	game.run_state = {"deck": [], "max_hp": 70, "player_name": "확인"}
	var enemy := {"name": "쥐", "hp": 100, "max_hp": 100, "actions": [{"damage": 4, "hits": 2}]}
	var solar := Catalog._make_permanent_card(Catalog.SOLAR_FRAGMENT, 97)
	game.battle_state = Rules.start_battle([], 70, enemy, 70)
	game.battle_state.hand = [solar]
	game._show_battle()
	assert(audio.played == ["place"])
	audio.played.clear()
	for i in 4:
		await process_frame
	await game._execute_card_play(solar.id)
	await create_timer(1.0).timeout
	assert(audio.played == ["card_magic", "card_magic", "card_magic", "card_magic"], str(audio.played))
	assert(audio.damages == [6, 6, 6, 6])
	audio.played.clear()
	audio.damages.clear()
	var mace: Dictionary = Catalog.COMMON_CARDS.filter(func(c): return c.name == "청동 철퇴")[0].duplicate(true)
	mace.id = 99
	for card in [mace, Catalog.create_radiance_card(98)]:
		var trial := Rules.start_battle([], 70, enemy, 70)
		trial.hand = [card]
		var view := {}
		Rules.play_card(trial, card.id, view)
		assert(view.hits[0].attack_family == ("impact" if card.id == 99 else "magic"))
	var slash: Dictionary = Catalog.BASIC_CARDS.filter(func(c): return c.name == "기초 연격")[0].duplicate(true)
	slash.id = 100
	var start := Rules.start_battle([], 70, enemy, 70)
	start.hand = [slash]
	start.enemy_physical_block = 4
	start.enemies[0].physical_block = 4
	game.battle_state = start
	game._show_battle()
	assert(audio.played == ["place"])
	audio.played.clear()
	for i in 4:
		await process_frame
	await game._execute_card_play(slash.id)
	await create_timer(0.6).timeout
	assert(audio.played == ["card_attack", "card_attack"], str(audio.played))
	assert(audio.damages == [0, 4])
	assert(game.battle_state.enemies[0].hp == 96)
	audio.played.clear()
	game.battle_state.player_block = 6
	var storm: Dictionary = Catalog.RARE_CARDS.filter(func(c): return c.effect == "steel_storm")[0].duplicate(true)
	storm.id = 101
	game.battle_state.active_rule_cards = [storm]
	game._show_battle()
	for i in 3:
		await process_frame
	game._end_turn()
	var flashed := false
	var saw_block := false
	var saw_hp_loss := false
	var reduced: bool = game.battle_draw_presentation._reduced_motion()
	var enemy_banner := false
	var saw_lunge := false
	var deadline := Time.get_ticks_msec() + 4500
	while game.battle_turn_resolving and Time.get_ticks_msec() < deadline:
		await process_frame
		var flash: TextureRect = game.battle_turn_presentation.hit_flash
		if "player_hit" in audio.played:
			if not reduced and is_instance_valid(flash) and flash.visible:
				assert(flash.mouse_filter == Control.MOUSE_FILTER_IGNORE)
				assert(flash.size.is_equal_approx(game.size))
				saw_hp_loss = true
		elif "player_block" in audio.played:
			assert(not is_instance_valid(flash))
			saw_block = true
		var widget: Control = game.battle_enemy_widgets[0]
		var banner := game.get_node_or_null("BattleTurnBanner")
		if banner and game.battle_turn_resolving:
			assert(flashed and not saw_lunge, str([flashed, saw_lunge, banner.get_child(0).get_child(0).text]))
			assert(banner.get_child(0).get_child(0).text == "적 턴")
			assert(banner.get_child(0).get_child(1).text == "1턴")
			enemy_banner = true
		if widget.get_meta("enemy_portrait").self_modulate.g < 0.6:
			flashed = true
		var layer = game.battle_draw_presentation.active_flights
		if is_instance_valid(layer) and layer.name == "BattleEnemyStrike" and is_instance_valid(layer.ghost):
			saw_lunge = true
			assert(widget.get_meta("enemy_hp_text").text == "90 / 100")
			assert(layer.ghost.get_meta("enemy_hp_text").text == "90 / 100")
	assert(flashed and enemy_banner and saw_lunge and not game.battle_turn_resolving)
	assert(audio.played == ["enemy_hit", "turn_enemy", "player_block", "player_hit", "turn_player"], str(audio.played))
	assert(saw_block and (saw_hp_loss or reduced))
	assert(game.battle_state.enemies[0].hp == 90 and game.battle_state.player_hp == 68)
	if not reduced:
		var flash := game.battle_turn_presentation.hit_flash
		game.battle_turn_presentation.player_hurt(game)
		assert(game.battle_turn_presentation.hit_flash == flash)
		await create_timer(0.3).timeout
		assert(not flash.visible)
	var stacked := Rules.start_battle([], 70, {"enemies": [enemy.duplicate(true), enemy.duplicate(true)]}, 70)
	stacked.active_rule_cards = [storm, storm]
	stacked.player_block = 120
	var trace := {}
	var result := Rules.end_turn(stacked, null, trace)
	assert(result.status == "won" and trace.steps.is_empty())
	assert(trace.hits.map(func(hit): return hit.damage).reduce(func(a, b): return a + b) == 200)
	var blast := Rules.start_battle([], 70, {"enemies": [
		{"hp": 3, "max_hp": 3, "powder": 6, "actions": [{}]}, enemy.duplicate(true)
	]}, 70)
	var storm_blast := blast.duplicate(true)
	storm_blast.enemies.resize(1)
	storm_blast.active_rule_cards = [storm]
	storm_blast.player_block = 4
	var turn_view := {}
	Rules.end_turn(storm_blast, null, turn_view)
	assert(turn_view.explosion == {"player_hp": 68, "player_block": 0, "damage": 2})
	blast.hand = [slash]
	result = Rules.play_card(blast, slash.id, trace)
	assert(result.cards_played == 1 and result.damage_dealt == 9)
	assert(Rules.play_card(blast, slash.id).damage_dealt == 9)
	assert(trace.hits.size() == 2 and trace.hits[0].attack and not trace.hits[1].attack)
	assert(trace.hits[1].remaining_hp == 94 and result.enemies[1].hp == 94)
	audio.played.clear()
	for hit in trace.hits:
		game.battle_turn_presentation.show_enemy_hit(game, hit)
	assert(audio.played == ["card_attack", "enemy_death", "enemy_hit"], str(audio.played))
	var wisp := Rules.start_battle([], 70, {"hp": 3, "max_hp": 3, "actions": [{"damage": 1, "self_destruct": true}]}, 70)
	var wisp_view := {}
	Rules.end_turn(wisp, null, wisp_view)
	assert(wisp_view.steps.back().get("self_destruct", false))
	var caster := {"name": "쥐", "hp": 100, "max_hp": 100,
		"actions": [{"player_weak_gain": 2, "player_vulnerable_gain": 1}]}
	for resistance in [0, 1, 2]:
		deadline = Time.get_ticks_msec() + 4500
		while game.battle_draw_presentation.active and Time.get_ticks_msec() < deadline:
			await process_frame
		assert(not game.battle_draw_presentation.active)
		game.battle_state = Rules.start_battle([], 70, caster.duplicate(true), 70)
		game.battle_state.magic_resistance = resistance
		game._show_battle()
		await process_frame
		audio.played.clear()
		game._end_turn()
		assert(game.battle_turn_resolving)
		deadline = Time.get_ticks_msec() + 4500
		while game.battle_turn_resolving and Time.get_ticks_msec() < deadline:
			await process_frame
		assert(not game.battle_turn_resolving)
		var expected := ["turn_enemy", "debuff" if resistance < 2 else "magic_resist",
			"debuff" if resistance < 1 else "magic_resist", "turn_player"]
		assert(audio.played == expected, str([resistance, audio.played]))
	audio.played.clear()
	game._show_battle_result()
	assert(audio.played == ["victory"])
	game.queue_free()
	await process_frame
	print("PASS: blocked slash, player block and partial damage cues, non-stacking red flash, Steel Storm, lunge HP and lethal multi-target hits")
	quit()
