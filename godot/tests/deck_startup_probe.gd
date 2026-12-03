extends SceneTree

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
	assert(deck.cards.size() == 12 and game.run_state.next_card_id >= 13)
	assert(game.run_state.deck == deck.cards and game.run_state.active_deck_id == deck.id)
	assert(game.run_state.player_hp == 60 and game.run_state.max_hp == 60)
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
		assert(card.id >= 1 and card.id <= 10)
		assert(game._card_header_style(card).bg_color == Color("#555b60"))
		if card.basic_role == "attack":
			attacks[card.name] = true
		else:
			defenses[card.name] = true
	assert(attacks.size() == 2 and defenses.size() == 2 and solar_count == 2)
	game.queue_free()
	await process_frame
	print("PASS: new run has 60 HP, no Lament, and one 20-slot deck with 10 basics and 2 Solar Fragments")
	quit()
