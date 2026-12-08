extends SceneTree

const Rules := preload("res://scripts/map_rules.gd")
const RunSave := preload("res://scripts/run_save.gd")

class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		set_process(false)
	func _save_run() -> bool:
		return true # Never write a player's save during a probe.
	func _show_map() -> void:
		pass
	func _focus_map_on_player() -> void:
		pass
	func _open_player_name_setup() -> void:
		pass
	func _start_background_map_generation(_map_seed: int, _start_region: int) -> void:
		pass


func _init() -> void:
	call_deferred("run")


func run() -> void:
	var game := Game.new()
	root.add_child(game)
	game._start_run()
	assert(game.run_state.owned_decks.size() == 1)
	var deck: Dictionary = game.run_state.owned_decks[0]
	assert(deck.id == "starter" and deck.capacity == 20 and deck.rare_slot_capacity == 0)
	# Floor-card materialization also advances the shared ID counter.
	assert(deck.cards.size() == 14 and game.run_state.next_card_id >= 15)
	assert(game.run_state.deck == deck.cards and game.run_state.active_deck_id == deck.id)
	assert(game.run_state.player_hp == 70 and game.run_state.max_hp == 70)
	assert(game.run_state.gods_lament_charges == 0)
	var attacks := {}
	var defenses := {}
	var solar_count := 0
	for card in deck.cards:
		if card.effect == "solar_fragment":
			assert(card.rarity == "permanent" and card.id == card.permanent_origin_id)
			assert(game._card_header_style(card).bg_color == Color("#823b2e"))
			solar_count += 1
			continue
		assert(card.rarity == "basic")
		assert(card.id >= 1 and card.id <= 12)
		assert(game._card_header_style(card).bg_color == Color("#555b60"))
		if card.basic_role == "attack":
			attacks[card.name] = true
		else:
			defenses[card.name] = true
	assert(attacks.size() == 2 and defenses.size() == 2 and solar_count == 2)
	await _check_region_entry_and_save(game)
	game.queue_free()
	await process_frame
	print("PASS: starter deck, health, region entry and save restoration without Lament")
	quit()


func _check_region_entry_and_save(game: Game) -> void:
	var map: Dictionary = game.run_state.map
	Rules.generate_region(map, 2, game.run_state.map_seed)
	game.run_state.skip_safe_leave_warning = true
	game.run_state.position = map.safe_portals[1]
	game._use_current_map_tile()
	assert(Rules.region_index_at(game.run_state.position) == 2)
	assert(game.run_state.gods_lament_charges == 0, "Entering a ready region grants no Lament")
	game.run_state.position = map.safe_portals[2]
	game._use_current_map_tile()
	while game.screen_name == "runLoading":
		await process_frame
	assert(Rules.region_index_at(game.run_state.position) == 3)
	assert(game.map_visual_motion.camera_position() == Vector2(game.run_state.position) + Vector2(0.5, 0.5))
	assert(game.run_state.gods_lament_charges == 0, "Entering after region generation grants no Lament")
	var gateway_entry: Vector2i = map.safe_area_entries[3]
	assert(Rules.is_safe_area_tile(map, gateway_entry + Vector2i(3, 0)))
	assert(not Rules.is_safe_area_tile(map, gateway_entry + Vector2i.RIGHT))
	var saved: Dictionary = game.run_state.duplicate(true)
	var fallback_name := func() -> String: return "탐험가"
	saved.gods_lament_charges = 2
	saved.max_hp = 60
	saved.player_hp = 78
	saved.inventory_cards.append({"id": 99999, "name": "과감한 회피", "effect": "defend", "cost": 1, "discard_cost": 2})
	var retired := {"id": 99998, "name": "무쇠 난동", "effect": "iron_rampage"}
	saved.deck.append(retired)
	saved.owned_decks[0].cards.append(retired)
	saved.floor_cards.append({"card": retired})
	saved.inventory_cards.append({"id": 99997, "name": "약점 보완", "effect": "cover_weakness", "value": 8})
	saved.inventory_cards.append({"id": 99996, "name": "수레바퀴", "effect": "dice_wheel", "value": 1})
	RunSave.normalize_loaded_run(saved, fallback_name)
	assert(saved.gods_lament_charges == 0, "Old saved charges are cleared")
	assert(saved.max_hp == 70 and saved.player_hp == 70, "Old saves are capped at 70 HP")
	var inventory: Array = saved.inventory_cards
	assert(inventory[-3].cost == 0 and inventory[-3].discard_cost == 2)
	assert(inventory[-2].value == 6 and inventory[-1].value == 3)
	assert(retired not in saved.deck and retired not in saved.owned_decks[0].cards)
	assert(not saved.floor_cards.any(func(drop): return drop.get("card") == retired))
	saved.erase("gods_lament_charges")
	saved.player_hp = 32
	RunSave.normalize_loaded_run(saved, fallback_name)
	assert(saved.gods_lament_charges == 0, "Old saves with no charge field get zero")
	assert(saved.player_hp == 32, "Updating maximum HP preserves existing damage below the cap")
