extends SceneTree

const Rules := preload("res://scripts/map_rules.gd")
const RunSave := preload("res://scripts/run_save.gd")
const Battle := preload("res://scripts/battle_rules.gd")
const Catalog := preload("res://scripts/card_catalog.gd")
const Formatter := preload("res://scripts/card_description_formatter.gd")
const Storage := preload("res://scripts/deck_storage_service.gd")
const DeckView := preload("res://scripts/deck_card_view.gd")
const Services := preload("res://scripts/card_transmuter.gd")

class Game extends "res://scripts/main.gd":
	func _ready() -> void:
		set_process(false)
	func _save_run() -> bool:
		return true # Never write a player's save during a probe.
	func _show_map() -> void:
		pass
	func _focus_map_on_player() -> void:
		pass
	func _show_location_title(_after_landing := false) -> void:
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
			assert(game._card_header_style(card).bg_color == Color.TRANSPARENT)
			assert(game._card_style(card).bg_color == Color("#dfb9b2"))
			assert(game.CompactCardView.band_color_for(card) == Color("#59282b"))
			assert(game._card_style(card).border_color == game.CompactCardView.band_color_for(card))
			solar_count += 1
			continue
		assert(card.rarity == "basic")
		assert(card.id >= 1 and card.id <= 12)
		assert(game._card_header_style(card).bg_color == Color.TRANSPARENT)
		assert(game._card_style(card).bg_color == Color("#f5f1e6"))
		assert(game._card_style(card).border_width_left == 0)
		var ink := Color("#a64230") if card.basic_role == "attack" else Color("#326c90")
		assert(game.CompactCardView.rarity_frame_color(card) == ink.darkened(0.1))
		if card.basic_role == "attack":
			attacks[card.name] = true
		else:
			defenses[card.name] = true
	assert(attacks.size() == 2 and defenses.size() == 2 and solar_count == 2)
	_check_starter_actions(deck.cards)
	_check_display_order(deck.cards)
	await _check_region_entry_and_save(game)
	game.queue_free()
	await process_frame
	print("PASS: starter deck, health, region entry and save restoration without Lament")
	quit()


func _check_starter_actions(cards: Array) -> void:
	var by_name := {}
	for card in cards:
		by_name[card.name] = card
	var strike: Dictionary = by_name["기초 연격"]
	var guard: Dictionary = by_name["수비"]
	var draw: Dictionary = by_name["베기"]
	var prepare: Dictionary = by_name["회피"]
	for card in [strike, guard, draw, prepare]:
		assert(Services.transmuter_candidates(card).all(func(c): return not Catalog.STARTER_COPIES.has(c.name)))
		assert(not Formatter.format(card).contains("재련"))
	assert(Catalog.RARE_CARDS.any(func(c): return c.effect == "foresight" and c.rarity == "rare"))
	assert(not Catalog.COMMON_CARDS.any(func(c): return c.effect == "foresight"))
	var enemy := {"name": "target", "hp": 100, "max_hp": 100, "actions": [{"damage": 0}]}
	var before := Battle.start_battle([], 70, enemy, 70, [], 20, null, 42, true)
	var spare: Dictionary = by_name["태양의 파편"]
	before.piles = [[prepare, strike], [guard], [spare, draw], []].duplicate(true)
	for pile in before.piles:
		Battle._reveal_file_top(pile)
	var state := Battle.move_top_between_files(before, 0, 3)
	assert(state.forge_count == 0)
	state = Battle.draw_opening_hand(state)
	assert(state.hand.size() == 4 and state.hand[1].id == guard.id)
	assert(Formatter.format(state.hand[3]).contains("4씩 2번"))
	state = Battle.play_card(state, strike.id)
	assert(state.enemies[0].hp == 92)
	assert(prepare.cost == 0 and Formatter.format(prepare) == "방어를 3 얻습니다.")
	state = Battle.play_card(state, prepare.id)
	assert(state.energy == 2 and state.player_block == 3 and state.stars == 0)
	state = Battle.play_card(state, draw.id)
	assert(state.pending_draws == 1 and state.enemies[0].hp == 86)
	state = Battle.draw_from_file(state, 2)
	assert(state.hand.back().id == spare.id and state.pending_draws == 0)


func _check_display_order(cards: Array) -> void:
	var sample: Array = []
	for name in ["별의 샘", "두 장 뽑기", "회피", "수비", "기초 연격", "베기", "태양의 파편"]:
		sample.append((cards + Catalog.COMMON_CARDS).filter(func(c): return c.name == name)[0].duplicate(true))
	var names := func(c): return c.name
	var sorted := DeckView.sorted_cards(sample)
	assert(sorted.map(names) == ["태양의 파편", "두 장 뽑기", "별의 샘", "기초 연격", "베기", "회피", "수비"])
	sample[5].battle_cost_discount = 1
	assert(Battle.sort_hand({}, sample).map(names).slice(3, 5) == ["베기", "기초 연격"])
	var mixed := [Catalog.RARE_CARDS[0], Catalog.LEGENDARY_CARDS[0], Catalog.RARE_CARDS[1], Catalog.LEGENDARY_CARDS[1]]
	assert(DeckView.sorted_cards(mixed).map(func(c): return c.rarity) == ["legendary", "legendary", "rare", "rare"])
	assert(sample[0].name == "별의 샘" and sample.back().name == "태양의 파편")

	var rares := Catalog.RARE_CARDS.filter(func(c): return c.name in ["흑요석 단검", "절대영도", "견고한 태세", "소원"]).duplicate(true)
	var rare_order := ["소원", "견고한 태세", "절대영도", "흑요석 단검"]
	assert(DeckView.sorted_cards(rares).map(names) == rare_order)
	assert(Storage.group_cards(rares).map(func(group): return group.card.name) == rare_order)
	for card in rares:
		if card.name == "흑요석 단검":
			card.battle_cost_discount = 1
	assert(Battle.sort_hand({}, rares).map(names) == ["소원", "흑요석 단검", "견고한 태세", "절대영도"])

	# Both common and permanent event cards precede regular permanent cards.
	for event in [Catalog.create_god_heart(501), Catalog.create_gate_key(502)]:
		var selection := [sample[1], sample.back(), event]
		var expected := [event.name, "태양의 파편", "두 장 뽑기"]
		assert(DeckView.sorted_cards(selection).map(names) == expected)
		assert(Battle.sort_hand({}, selection).map(names) == expected)
		var groups := Storage.group_cards(selection)
		assert(groups.map(func(group): return group.card.name) == expected)
		var preview := DeckView.create({"cards": selection, "capacity": 3}, false)
		assert(preview.items.map(func(item): return item.group.card.name) == expected)
		assert(selection[0].name == "두 장 뽑기")


func _check_region_entry_and_save(game: Game) -> void:
	var map: Dictionary = game.run_state.map
	Rules.generate_region(map, 2, game.run_state.map_seed)
	game.run_state.position = map.safe_portals[1]
	game._use_current_map_tile(KEY_E)
	game._tick_portal_hold(game._portal_hold_started_ms + 1000)
	assert(Rules.region_index_at(game.run_state.position) == 2)
	assert(game.run_state.gods_lament_charges == 0, "Entering a ready region grants no Lament")
	game.run_state.position = map.safe_portals[2]
	game._use_current_map_tile(KEY_E)
	game._tick_portal_hold(game._portal_hold_started_ms + 1000)
	while game.screen_name == "runLoading":
		await process_frame
	assert(Rules.region_index_at(game.run_state.position) == 3)
	assert(game.map_visual_motion.camera_position() == Vector2(game.run_state.position) + Vector2(0.5, 0.5))
	assert(game.run_state.gods_lament_charges == 0, "Entering after region generation grants no Lament")
	var gateway_entry: Vector2i = map.safe_area_entries[3]
	assert(Rules.is_safe_area_tile(map, gateway_entry + Vector2i(2, 0)))
	assert(not Rules.is_safe_area_tile(map, gateway_entry))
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
	var station := Vector2i(1, 1)
	var input := station + Vector2i.DOWN
	saved.map.room_types[station] = "tinkerer"
	saved.map.service_slot_tiles[input] = {"kind": "tinkerer", "terrain_pos": station}
	saved.inventory_cards.append({"id": 99994, "name": "DIY", "effect": "diy", "rarity": "rare"})
	saved.sticker_service_uses = {"3,4": 2}
	var stored := {"id": 99995, "name": "분쇄", "effect": "demolish", "rarity": "rare", "stickers": ["kite"]}
	saved.floor_cards.append({"x": input.x, "y": input.y, "card": stored})
	RunSave.normalize_loaded_run(saved, fallback_name)
	assert(not saved.map.room_types.has(station) and not saved.map.service_slot_tiles.has(input))
	assert(stored.name == "진압")
	assert(saved.floor_cards.back().card.id == 99995 and not stored.has("stickers"))
	assert(saved.inventory_cards.all(func(c): return c.get("effect") != "diy"))
	assert(saved.terrain_service_uses["3,4"] == 2 and not saved.has("sticker_service_uses"))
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
