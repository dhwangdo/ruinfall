extends RefCounted

const BattleSpeed = preload("res://scripts/battle_animation_speed.gd")

const CardToPlayer = preload("res://scripts/battle_card_to_player.gd")
const EnemyStrike = preload("res://scripts/battle_enemy_strike.gd")
const HitPopup = preload("res://scripts/battle_hit_popup.gd")
const CardStickers = preload("res://scripts/stickers.gd")
const DefenseShield = preload("res://scripts/battle_defense_shield.gd")
const TooltipBindings = preload("res://scripts/tooltip_bindings.gd")
const EnemyView = preload("res://scripts/battle_enemy_view.gd")
const BattleHPBar = preload("res://scripts/battle_hp_bar.gd")

var active_popup: Control
var player_popup_kind := "damage"
var enemy_popups: Dictionary = {}
var popup_host: Control
var hit_flash: TextureRect
var flash_tween: Tween


func present_flee(game, previous_hp: int, remaining_hp: int) -> void:
	var choice_focus: Control = game.get_node_or_null("BattleChoiceFocus")
	if is_instance_valid(choice_focus):
		game.remove_child(choice_focus)
		choice_focus.queue_free()
	on_view_cleared(game)
	var hp_bar: ProgressBar = game.active_battle_player_hp
	if is_instance_valid(hp_bar):
		BattleHPBar.set_display_hp(hp_bar, game.active_battle_player_hp_text, previous_hp, false)
		BattleHPBar.set_display_hp(hp_bar, game.active_battle_player_hp_text, remaining_hp,
			not game.battle_draw_presentation._reduced_motion())
	_show_hit(game, previous_hp - remaining_hp)
	var portrait := game.find_child("PlayerPortrait", true, false) as TextureRect
	if not is_instance_valid(portrait):
		return
	# Animate a copy so the battle layout cannot reposition the departing sprite.
	var runner := portrait.duplicate(0) as TextureRect
	runner.name = "BattleFleePortrait"
	runner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	runner.z_index = 11
	game.add_child(runner)
	runner.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	runner.size = portrait.size
	runner.global_position = portrait.global_position
	var resting_color := portrait.self_modulate
	portrait.self_modulate.a = 0.0
	runner.self_modulate = resting_color * Color(1.0, 0.52, 0.45)
	var recoil_x := runner.global_position.x - 10.0
	var exit_x: float = game.get_viewport_rect().position.x - runner.size.x - 8.0
	var tween := runner.create_tween().set_speed_scale(BattleSpeed.multiplier())
	tween.tween_property(runner, "self_modulate", resting_color, 0.20)
	tween.parallel().tween_property(runner, "global_position:x", recoil_x, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.32)
	tween.tween_property(runner, "global_position:x", exit_x, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished


func present(game, before: Dictionary, final_state: Dictionary, draw_view: Dictionary, turn_view: Dictionary) -> void:
	var presenter = game.battle_draw_presentation
	var departures: Array = []
	for card in before.get("hand", []):
		if _retained(card) or str(card.get("effect", "")) == "slime":
			continue
		departures.append({"card": card, "source": game.battle_hand_card_widgets.get(int(card.get("id", -1)))})
	var ticket: int = await presenter.play_departures(game, departures, final_state, "discard")
	if ticket < 0:
		return
	if turn_view.has("corrosion"):
		_render_vitals(game, turn_view["corrosion"])
		_show_player_popup(game, "부식: 방어 절반", "debuff")
		if not await _wait(game, ticket, 0.18):
			return
	for hit in turn_view.get("hits", []):
		show_enemy_hit(game, hit, true)
		if not await _wait(game, ticket, 0.16):
			return
	if turn_view.has("explosion"):
		_render_vitals(game, turn_view.explosion)
		_show_hit(game, turn_view.explosion.damage)
		if not await _wait(game, ticket, 0.16):
			return
	if not await _present_toxic_slime(game, ticket, before, turn_view.get("toxic_slime", {})):
		return
	if not turn_view.get("steps", []).is_empty():
		if not await presenter.turn_banner(game, false, int(before["turn"])):
			return
	for step in _completed_intent_steps(turn_view.get("steps", [])):
		if not await _present_enemy_step(game, ticket, step):
			return
	if not presenter._is_current(game, ticket):
		return
	if player_popup_kind == "damage":
		_clear_popup()
	game.battle_turn_resolving = false
	if draw_view.has("before"):
		await presenter.begin_prepared(game, draw_view, final_state)
	else:
		game.battle_state = final_state
		game._show_battle()


func _present_toxic_slime(game, ticket: int, before: Dictionary, slime: Dictionary) -> bool:
	var presenter = game.battle_draw_presentation
	if slime.is_empty() or bool(slime.get("extra_turn", false)):
		_layout_retained_hand(game, before)
		return presenter._is_current(game, ticket)
	var items: Array = []
	for card in before.get("hand", []):
		if str(card.get("effect", "")) != "slime":
			continue
		var source: Control = game.battle_hand_card_widgets.get(int(card.get("id", -1)))
		if is_instance_valid(source) and source.is_visible_in_tree():
			items.append({"card": card, "source": source})
	var reduced: bool = presenter._reduced_motion()
	var gap := 20.0 if reduced else 50.0
	for index in items.size():
		items[index]["delay_ms"] = index * gap
	var completion: Array[bool] = []
	var layer: Control
	if not items.is_empty() and is_instance_valid(game.active_battle_player_hp):
		layer = CardToPlayer.new()
		layer.name = "BattleToxicSlimeFlights"
		layer.z_index = 110
		presenter.active_flights = layer
		game.add_child(layer)
		layer.configure(items, Callable(game, "_card_widget").bind(false, false, false),
			game.active_battle_player_hp.get_global_rect(), 460.0, reduced)
		_connect_layer(game, ticket, layer, completion)
		layer.play()
	# Capture flight poses first, then remove discarded cards from the visible fan.
	_layout_retained_hand(game, before)
	var last_delay := maxf(0.0, float(items.size() - 1)) * gap
	var impact := ((60.0 if reduced else 380.0) + last_delay) / 1000.0 if not items.is_empty() else 0.0
	var duration := ((120.0 if reduced else 460.0) + last_delay) / 1000.0 if not items.is_empty() else 0.0
	if not await _wait(game, ticket, impact):
		return false
	_render_vitals(game, slime.get("after", {}))
	_show_hit(game, int(slime.get("damage_taken", 0)))
	if not await _wait(game, ticket, duration - impact):
		return false
	return await _finish_layer(game, ticket, layer, completion)


func _completed_intent_steps(steps: Array) -> Array:
	var result := steps.duplicate(true)
	var seen_attack: Dictionary = {}
	var seen_any: Dictionary = {}
	for index in range(result.size() - 1, -1, -1):
		var step: Dictionary = result[index]
		var enemy := int(step.get("enemy_index", -1))
		var attack := bool(step.get("attack", false))
		step["attack_complete"] = (attack and not seen_attack.has(enemy)) or str(step.get("message_kind", "")) == "cancel"
		step["effects_complete"] = not seen_any.has(enemy)
		seen_any[enemy] = true
		if attack:
			seen_attack[enemy] = true
	return result


func _present_enemy_step(game, ticket: int, step: Dictionary) -> bool:
	var presenter = game.battle_draw_presentation
	var reduced: bool = presenter._reduced_motion()
	var attack := bool(step.get("attack", false))
	var motion := str(step.get("motion", "attack" if attack else "none"))
	var lunging := motion == "attack" or motion == "debuff"
	var duration := 0.025 if reduced else (EnemyStrike.DURATION if lunging else EnemyStrike.BUFF_DURATION)
	var impact := 0.01 if reduced else (EnemyStrike.DURATION * 0.38 if lunging else EnemyStrike.BUFF_DURATION * 0.4)
	var gap := 0.015 if reduced or attack else 0.0125
	var completion: Array[bool] = []
	var layer: Control
	var enemy_index := int(step.get("enemy_index", -1))
	var source: Control = game.battle_enemy_widgets.get(enemy_index)
	game._refresh_battle_step_effects(step.get("effect_state", {}))
	if not attack and is_instance_valid(source):
		EnemyView.consume_effect_description(source, str(step.get("message", "")), bool(step.get("effects_complete", false)))
	if motion != "none" and is_instance_valid(source):
		layer = EnemyStrike.new()
		layer.name = "BattleEnemyStrike"
		layer.z_index = 30
		presenter.active_flights = layer
		game.add_child(layer)
		layer.configure(source, Callable(game, "_battle_enemy_visual").bind(enemy_index), reduced, motion)
		_connect_layer(game, ticket, layer, completion)
		var saved_state: Dictionary = game.battle_state
		game.battle_state = step.get("effect_state", saved_state)
		layer.play()
		game.battle_state = saved_state
	if attack:
		game.game_audio.effect("enemy_attack")
	if not await _wait(game, ticket, impact):
		return false
	_render_vitals(game, step)
	if attack:
		if step.get("self_destruct", false):
			game.game_audio.effect("enemy_death")
		_show_hit(game, int(step.get("damage", 0)))
		for hit in step.get("hits", []):
			show_enemy_hit(game, hit, true)
		if is_instance_valid(source):
			var consumed := int(source.get_meta("consumed_attack_hits", 0)) + 1
			EnemyView.set_consumed_attack_hits(source, consumed)
			if is_instance_valid(layer) and is_instance_valid(layer.ghost):
				EnemyView.set_consumed_attack_hits(layer.ghost, consumed)
	if not await _wait(game, ticket, duration - impact):
		return false
	if not await _finish_layer(game, ticket, layer, completion):
		return false
	if is_instance_valid(source):
		EnemyView.consume_intent(source, bool(step.get("attack_complete", false)), bool(step.get("effects_complete", false)))
	return await _wait(game, ticket, gap)


func _connect_layer(game, ticket: int, layer: Control, completion: Array[bool]) -> void:
	var presenter = game.battle_draw_presentation
	layer.finished.connect(func(cancelled: bool) -> void:
		completion.append(cancelled)
		if cancelled and presenter._is_current(game, ticket):
			presenter._resume_cancelled_action.call_deferred(game, ticket)
	, CONNECT_ONE_SHOT)


func _finish_layer(game, ticket: int, layer: Control, completion: Array[bool]) -> bool:
	var presenter = game.battle_draw_presentation
	if not presenter._is_current(game, ticket):
		return false
	if is_instance_valid(layer) and completion.is_empty():
		await layer.finished
	if not presenter._is_current(game, ticket) or (not completion.is_empty() and completion[0]):
		return false
	presenter.active_flights = null
	if is_instance_valid(layer):
		layer.queue_free()
	return true


func _wait(game, ticket: int, seconds: float) -> bool:
	var presenter = game.battle_draw_presentation
	if seconds > 0.0:
		await game.get_tree().create_timer(BattleSpeed.seconds(seconds)).timeout
	return presenter._is_current(game, ticket)


func _retained(card: Dictionary) -> bool:
	return bool(card.get("preserve", false)) or CardStickers.retains_card(card)


func _layout_retained_hand(game, before: Dictionary) -> void:
	var fan: Control = game.active_battle_hand_area
	if not is_instance_valid(fan):
		return
	var kept: Array[Control] = []
	for card in before.get("hand", []):
		var widget: Control = game.battle_hand_card_widgets.get(int(card.get("id", -1)))
		if not is_instance_valid(widget):
			continue
		if _retained(card):
			kept.append(widget)
		else:
			widget.visible = false
	fan.card_controls = kept
	fan.window_start = 0
	fan.hovered_card = null
	fan._layout_cards()


func _render_vitals(game, values: Dictionary) -> void:
	var hp: ProgressBar = game.active_battle_player_hp
	if is_instance_valid(hp):
		var value := int(values.get("player_hp", hp.value))
		BattleHPBar.set_display_hp(hp, game.active_battle_player_hp_text, value,
			not game.battle_draw_presentation._reduced_motion())
	var strip: HBoxContainer = game.active_battle_defense_strip
	if not is_instance_valid(strip):
		return
	for child in strip.get_children():
		strip.remove_child(child)
		child.queue_free()
	for damage_type in ["physical", "magic"]:
		var key := "player_block" if damage_type == "physical" else "magic_resistance"
		var value := int(values.get(key, 0))
		if value > 0:
			var shield = DefenseShield.new()
			shield.configure(damage_type, value)
			strip.add_child(shield)
			var title := "방어" if damage_type == "physical" else "마법 저항"
			TooltipBindings.bind_status(shield, "%s %d" % [title, value], game._battle_status_tooltip(title + " " + str(value)), "shield" if damage_type == "physical" else "magic_resistance")
	var panel: Control = game.find_child("BattlePlayerPanel", true, false)
	if is_instance_valid(panel):
		game._bind_battle_player_effects(panel)


func _show_hit(game, damage: int) -> void:
	if damage > 0:
		player_hurt(game)
	else:
		game.game_audio.effect("player_block")
	_show_player_popup(game, "-%d" % damage if damage > 0 else "막음", "damage")


func player_hurt(game) -> void:
	game.game_audio.effect("player_hit")
	if game.battle_draw_presentation._reduced_motion():
		return
	if not is_instance_valid(hit_flash):
		var tint := Color("#ed3026")
		var texture := GradientTexture2D.new()
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2.ONE
		texture.gradient = Gradient.new()
		texture.gradient.colors = PackedColorArray([Color(tint, 0.015), Color(tint, 0.22)])
		texture.gradient.add_point(0.53, Color(tint, 0.045))
		hit_flash = TextureRect.new()
		hit_flash.name = "PlayerHitFlash"
		hit_flash.texture = texture
		hit_flash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hit_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_popup_parent(game).add_child(hit_flash)
		hit_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Reuse a single tint across consecutive strikes so they never stack.
	if flash_tween and flash_tween.is_valid():
		flash_tween.kill()
	hit_flash.modulate.a = 1.0
	hit_flash.show()
	flash_tween = hit_flash.create_tween()
	flash_tween.tween_property(hit_flash, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flash_tween.tween_callback(hit_flash.hide)


func _show_player_popup(game, text: String, kind: String) -> void:
	_clear_popup()
	if not is_instance_valid(game.active_battle_player_hp):
		return
	active_popup = HitPopup.new()
	active_popup.name = "BattlePlayerHitPopup"
	player_popup_kind = kind
	active_popup.finished.connect(_on_player_popup_finished.bind(active_popup.get_instance_id()), CONNECT_ONE_SHOT)
	_popup_parent(game).add_child(active_popup)
	active_popup.configure(text, game.active_battle_player_hp.get_global_rect(), kind,
		Callable(self, "_player_popup_anchor").bind(game))
	active_popup.play()


func show_enemy_hit(game, hit: Dictionary, update_hp := false) -> void:
	if hit.get("attack", false):
		game.game_audio.effect("card_attack")
	if int(hit["damage"]) <= 0:
		return
	game.game_audio.effect("enemy_hit")
	if int(hit["remaining_hp"]) == 0:
		game.game_audio.effect("enemy_death")
	var index := int(hit["enemy_index"])
	var target: Control = game.battle_enemy_widgets.get(index)
	if not is_instance_valid(target):
		return
	if update_hp:
		EnemyView.set_display_hp(target, hit["remaining_hp"], false)
	var portrait: Control = target.get_meta("enemy_portrait", null)
	if is_instance_valid(portrait):
		var previous: Tween = portrait.get_meta("hit_flash") if portrait.has_meta("hit_flash") else null
		if previous and previous.is_valid():
			previous.kill()
		portrait.self_modulate = Color(1.40, 0.49, 0.49)
		var tween := portrait.create_tween().set_speed_scale(BattleSpeed.multiplier())
		portrait.set_meta("hit_flash", tween)
		tween.tween_property(portrait, "self_modulate", Color.WHITE, 0.15)
	show_enemy_popup(game, index, "-%d" % int(hit["damage"]))


func show_enemy_popup(game, index: int, text: String, kind: String = "damage") -> void:
	var anchor := _enemy_popup_anchor(game, index)
	if anchor.size == Vector2.ZERO:
		return
	_retire_popup(enemy_popups.get(index))
	var popup := HitPopup.new()
	popup.name = "BattleEnemyEffectPopup_%d" % index
	enemy_popups[index] = popup
	popup.finished.connect(_on_enemy_popup_finished.bind(index, popup.get_instance_id()), CONNECT_ONE_SHOT)
	_popup_parent(game).add_child(popup)
	popup.configure(text, anchor, kind, Callable(self, "_enemy_popup_anchor").bind(game, index))
	popup.play()


func retire_enemy_popup(index: int) -> void:
	_retire_popup(enemy_popups.get(index))
	enemy_popups.erase(index)


func _popup_parent(game) -> Control:
	if not is_instance_valid(popup_host):
		popup_host = Control.new()
		popup_host.name = "BattlePopupLayer"
		popup_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
		popup_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		popup_host.z_index = 12
		game.add_child(popup_host)
	return popup_host


func _on_player_popup_finished(popup_id: int) -> void:
	if is_instance_valid(active_popup) and active_popup.get_instance_id() == popup_id:
		active_popup = null
		player_popup_kind = "damage"


func _on_enemy_popup_finished(index: int, popup_id: int) -> void:
	var popup = enemy_popups.get(index)
	if is_instance_valid(popup) and popup.get_instance_id() == popup_id:
		enemy_popups.erase(index)


func _player_popup_anchor(game) -> Rect2:
	if is_instance_valid(game) and game.is_inside_tree() and not game.is_queued_for_deletion() \
			and is_instance_valid(game.active_battle_player_hp):
		return game.active_battle_player_hp.get_global_rect()
	return Rect2()


func _enemy_popup_anchor(game, index: int) -> Rect2:
	if is_instance_valid(game) and game.is_inside_tree() and not game.is_queued_for_deletion():
		var widget: Control = game.battle_enemy_widgets.get(index)
		if is_instance_valid(widget):
			var hp: ProgressBar = widget.get_meta("enemy_hp_bar", null)
			if is_instance_valid(hp):
				return hp.get_global_rect()
			return widget.get_global_rect()
	return Rect2()


func on_view_cleared(game) -> void:
	if game.screen_name == "battle":
		return
	_clear_popup()
	for popup in enemy_popups.values():
		_retire_popup(popup)
	enemy_popups.clear()
	_retire_popup(popup_host)
	popup_host = null
	hit_flash = null
	flash_tween = null


func _retire_popup(popup) -> void:
	if is_instance_valid(popup):
		popup.hide()
		popup.queue_free()


func _clear_popup() -> void:
	_retire_popup(active_popup)
	active_popup = null
	player_popup_kind = "damage"
