extends SceneTree

const Storage = preload("res://scripts/deck_storage_service.gd")

class ProbeMain:
	extends "res://scripts/main.gd"

	func _ready() -> void:
		pass

	func _save_run() -> bool:
		return true

	func _show_map() -> void:
		screen_name = "map"
		deck_editor_session_active = false


func _initialize() -> void:
	call_deferred("_run_probe")


func _run_probe() -> void:
	var game = ProbeMain.new()
	root.add_child(game)
	var center := Vector2i(13, 8)
	var outside := center + Vector2i(2, 0)
	var inside := center + Vector2i.RIGHT
	var cards := [{"id": 1, "name": "검증 카드", "rarity": "rare", "cost": 1}]
	var starter := {"id": "starter", "name": "검증", "cards": cards, "capacity": 25,
		"rare_slot_capacity": 1, "editions": []}
	game.run_state = {
		"map": {"safe_area_entries": {0: center + Vector2i(-3, 0)}, "gateway_centers": {0: center},
			"walkable": {outside: true, inside: true}, "room_types": {}, "gold_piles": {},
			"enemy_positions": [], "enemy_encounters": {}, "enemy_states": [],
			"enemy_memory": {}, "enemy_memory_states": {}, "seen": {}, "visible_now": {}},
		"position": outside, "deck": cards, "owned_decks": [starter], "active_deck_id": "starter",
		"inventory_cards": [], "inventory_consumables": [], "floor_cards": [],
		"floor_deck_drops": [], "floor_consumable_drops": [], "blessings": [],
		"gold": 0, "keys": 0, "player_hp": 50, "max_hp": 50,
		"next_card_id": 1, "next_consumable_id": 1,
	}
	game.screen_name = "map"
	game.map_debug_controller.session.active = true
	var drag := {"kind": "run-card", "source_area": "deck", "source_deck_id": "starter", "card_id": 1}
	for position in [inside, outside, inside, inside]:
		game.map_debug_controller.teleport(game, position)
		game._show_deck()
		assert(not game.deck_editor_overlay.find_child("DeckCaseLockTooltip", true, false))
		assert(Storage.can_card_move_to_target_by_safe_rules({"area": "inventory"}, drag, game) == (position == inside))
		game._show_map()
	print("SAFE_AREA_UNLOCK_PROBE=PASS")
	quit()
