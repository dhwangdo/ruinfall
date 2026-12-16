extends SceneTree

const Rules = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Storage = preload("res://scripts/deck_storage_service.gd")

class AudioLog extends "res://scripts/game_audio.gd":
	var sounds := []
	func effect(sound: String) -> void:
		sounds.append(sound)


class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		_install_theme()
	func _process(_delta: float) -> void:
		battle_play_queue.tick(self)
	func _save_run() -> bool:
		return true


func _initialize() -> void:
	run.call_deferred()


func card(effect: String, id: int) -> Dictionary:
	for template in Catalog.SPECIAL_CARDS + Catalog.RARE_CARDS:
		if template.effect == effect:
			return Catalog._make_card(template, id)
	assert(false, effect)
	return {}


func run() -> void:
	root.size = Vector2i(1280, 820)
	var game := Game.new()
	var audio := AudioLog.new()
	game.game_audio = audio
	root.add_child(game)
	game.size = Vector2(root.size)
	game.run_state = {"map": {}, "position": Vector2i.ZERO, "player_avatar": "", "max_hp": 70,
		"player_name": "probe", "deck": [], "inventory_cards": [], "inventory_consumables": [],
		"floor_cards": [], "floor_consumable_drops": [], "floor_deck_drops": [], "owned_decks": []}
	game.screen_name = "map"
	game._open_player_name_setup()
	for button in game.player_name_setup_overlay.find_children("*", "Button", true, false):
		if button.text == "↻":
			button.pressed.emit()
	assert(audio.sounds == ["avatar_roll"])
	game.player_name_setup_overlay.queue_free()
	await process_frame
	audio.sounds.clear()
	game.map_debug_controller.session.active = true
	game.map_debug_controller.handle_action(game, "open_card_catalog", {})
	await process_frame
	await process_frame
	var panel = game.map_debug_controller.active_card_catalog
	assert(is_instance_valid(panel) and panel._cards.size() > 100)
	assert(panel._cards.size() == panel._visuals.size() and panel._visuals[0].is_visible_in_tree())
	assert(panel._cards.filter(func(c): return c.name == "딱정벌레 부적").size() == 1)
	assert(not panel._cards.any(func(c): return c.name in ["늑대 부적", "거북이 부적"]))
	var scroll := panel.find_child("AllCardsScroll", true, false) as ScrollContainer
	scroll.scroll_vertical = 99999
	await process_frame
	assert(scroll.scroll_vertical > 0)
	for button in panel.find_children("*", "Button", true, false):
		if button.text == "닫기":
			button.pressed.emit()
	await process_frame
	assert(not is_instance_valid(game.map_debug_controller.active_card_catalog))
	game.map_debug_controller.session.active = false
	for id in game.INVENTORY_CAPACITY:
		game.run_state.inventory_cards.append({"id": id})
	game._quick_pick_up_floor_items()
	assert(audio.sounds.is_empty())
	game.run_state.floor_cards = [{"x": 0, "y": 0, "card": {"id": 100}}]
	game._quick_pick_up_floor_items()
	Storage.move_floor_card_to_inventory(game, 100)
	assert(audio.sounds == ["denied", "denied"] and game.run_state.floor_cards.size() == 1)
	audio.sounds.clear()
	var charm := card("beetle_talisman", 41)
	assert(charm.rarity == "rare" and not Rules.CardUse.is_playable(charm))
	var enemy := {"hp": 35, "max_hp": 35, "actions": [{"damage": 3}]}
	var state := Rules.start_battle([charm], 70, enemy, 70)
	assert(state.strength == 1 and state.agility == 1)
	for forged in [false, true]:
		var core := card("plate_armor", 42)
		core.forged = forged
		state = Rules.start_battle([], 70, enemy, 70)
		state.hand = [core]
		state.energy = 0
		var result := Rules.play_card(state, core.id)
		assert(result.energy == (3 if forged else 1) and result.exhausted.size() == 1)
		assert(result.discard.is_empty() and result.hand.is_empty())
	var nova := card("supernova", 51)
	game.battle_state = Rules.start_battle([], 70, enemy, 70)
	game.battle_state.hand = [nova, card("dice_critical", 52), card("iron_song", 53)]
	game.battle_state.energy = 0
	game.battle_state.stars = 2
	game._show_battle()
	await process_frame
	await process_frame
	for id in [51, 52, 53]:
		var widget: Control = game.battle_hand_card_widgets[id]
		game._play_card(id)
		await process_frame
		assert(not game.battle_play_queue.contains(id))
		assert(widget.is_visible_in_tree() and widget.modulate.a == 1.0 and not widget.drag_payload.is_empty())
		assert(game.battle_state.hand.size() == 3 and game.battle_state.energy == 0)
	assert(audio.sounds == ["denied", "denied", "denied"], str(audio.sounds))
	game.battle_keyboard_drag._select(game, 51)
	assert(root.gui_is_dragging())
	game.battle_keyboard_drag._commit_or_cancel(game, Vector2(560, 380))
	await create_timer(0.32).timeout
	assert(audio.sounds.size() == 4 and game.battle_hand_card_widgets[51].modulate.a == 1.0)
	game.battle_state.stars = 3
	game._play_card(51)
	for frame in 180:
		await process_frame
		if not game.battle_play_queue.busy:
			break
	assert(game.battle_state.energy == 3 and game.battle_state.stars == 0 and game.battle_state.hand.size() == 2)
	game.queue_free()
	await process_frame
	print("PASS: avatar roll, all-card grid, full inventory, beetle, core exhaust, rejected plays and successful retry")
	quit()
