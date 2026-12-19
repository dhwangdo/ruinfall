extends SceneTree

const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")

const Rules = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Enemies = preload("res://scripts/enemy_catalog.gd")
const Codex = preload("res://scripts/map_debug_enemy_codex.gd")
const Text = preload("res://scripts/card_description_text.gd")
const Formatter = preload("res://scripts/card_description_formatter.gd")
const RunSave = preload("res://scripts/run_save.gd")

var next_id := 100


func card(effect: String) -> Dictionary:
	for pool in [PlainCards.CARDS, Catalog.BASIC_CARDS, Catalog.COMMON_CARDS, Catalog.RARE_CARDS, Catalog.LEGENDARY_CARDS]:
		for blueprint in pool:
			if blueprint.effect == effect:
				next_id += 1
				var value: Dictionary = blueprint.duplicate(true)
				value.merge({"id": next_id, "revealed": true}, true)
				return value
	assert(false, "missing effect: " + effect)
	return {}


func state() -> Dictionary:
	var result := Rules.start_battle([], 1000, {"enemies": [
		{"name": "A", "hp": 1000, "weak": 0, "vulnerable": 0, "actions": [{"damage": 1}]},
		{"name": "B", "hp": 1000, "weak": 0, "vulnerable": 0, "actions": [{"damage": 1}]},
	]}, 1000)
	result.energy = 99
	return result


func play(before: Dictionary, effect: String) -> Dictionary:
	var value := card(effect)
	before.hand.append(value)
	return Rules.play_card(before, value.id)


func _check_retired_card_data() -> void:
	var before := state()
	before.enemies[0].hp = 1
	before.next_card_echo_triggers = 2
	var strike := card("strike")
	strike.stickers = ["bulb", "die", "sapphire"]
	before.hand.append(strike)
	var after := Rules.play_card(before, strike.id)
	assert(after.hand.is_empty() and after.dice.is_empty())
	assert(after.enemies[0].hp == 0 and after.enemies[0].weak == 0)
	assert(after.enemies[1].weak == 0 and after.enemy_weak == 0)
	var defend := card("defend")
	defend.sticker = "ruby"
	after.hand.append(defend)
	after = Rules.play_card(after, defend.id)
	assert(after.enemies[0].vulnerable == 0 and after.enemies[1].vulnerable == 0)


func _check_common_defense() -> void:
	var base_values := {"무리한 방어": 9, "과감한 회피": 13, "철의 노래": 5, "재주넘기": 7,
		"얼음 방패": 7, "약점 보완": 6, "행운의 방패": 8, "안전책": 5, "위압": 5, "유리 방패": 10, "혼신의 방어": 15, "굴려 막기": 8,
		"백스텝": 5, "항마 방패": 10, "철벽": 24}
	for blueprint in Catalog.COMMON_CARDS:
		var name := str(blueprint.name)
		if not base_values.has(name):
			continue
		var base_block: int = base_values[name]
		var defense_card := blueprint.duplicate(true)
		defense_card.id = 8000
		var before := state()
		before.agility = 3
		before.hand = [defense_card]
		for _discard in range(int(defense_card.get("discard_cost", 0))):
			before.hand.append(card("strike"))
		assert(Formatter.format(defense_card).contains("방어를 %d 얻습니다." % base_block), name)
		assert(Formatter.format(defense_card, before, true).contains("방어를 %d 얻습니다." % (base_block + 3)), name)
		assert(Rules.play_card(before, defense_card.id).player_block == base_block + 3, name)
		if name not in ["백스텝", "항마 방패", "철벽"]:
			var saved_card := defense_card.duplicate(true)
			saved_card.value = base_block + 1
			saved_card.erase("bonus_block")
			RunSave._update_saved_cards({"deck": [saved_card]})
			assert(saved_card.value == base_block and saved_card.get("bonus_block", 0) == defense_card.get("bonus_block", 0), name)


func _check_card_names() -> void:
	var shield := card("dice_brass_die")
	for old_name in ["황동 주사위", "십이각 방패"]:
		var old := {"effect": shield.effect, "name": old_name, "value": 7, "cost": 0}
		RunSave._update_saved_cards({"deck": [old]})
		assert(old.name == "행운의 방패" and old.value == 8 and old.cost == 0)
		assert(old.description == shield.description)
	var legacy := RunSave.PREVIOUS_CARD_NAMES
	var saved := {"deck": [], "inventory_cards": [], "floor_cards": [], "owned_decks": [{"cards": []}]}
	var expected := []
	for blueprint in Catalog.COMMON_CARDS + Catalog.RARE_CARDS:
		if not legacy.has(blueprint.name):
			continue
		var copy: Dictionary = blueprint.duplicate(true)
		copy.id = expected.size()
		expected.append(blueprint)
		copy.name = legacy[blueprint.name]
		if copy.has("cost"):
			copy.cost = 0
		copy.description = ""
		saved.deck.append(copy)
		saved.inventory_cards.append(copy.duplicate(true))
		saved.floor_cards.append({"card": copy.duplicate(true)})
		saved.owned_decks[0].cards.append(copy.duplicate(true))
	assert(expected.size() == legacy.size())
	RunSave._update_saved_cards(saved)
	for cards in RunSave._saved_card_arrays(saved, true):
		for copy in cards:
			var current: Dictionary = expected[copy.id]
			assert(copy.name == current.name and copy.name != legacy[current.name])
			assert(copy.get("cost", 0) == 0)
			assert(copy.description == current.description)
	var permanent := {"effect": "legal_interpretation", "name": "금서 해방", "rarity": "permanent"}
	var guard := {"effect": "defend", "name": "철벽", "rarity": "common"}
	var quick := {"effect": "quick_step", "name": "퀵스텝", "rarity": "common"}
	var draw_file := {"effect": "draw_entire_file", "name": "뽑아내기", "rarity": "rare"}
	var drop := {"altar_tier": "special", "card": {"rarity": "special", "effect": "quick_step", "name": "퀵스텝"}}
	guard.rarity = "special"
	RunSave._update_saved_cards({"deck": [permanent, guard, quick, draw_file], "floor_cards": [drop]})
	assert(guard.rarity == "common" and draw_file.rarity == "rare")
	assert(drop.altar_tier == "common" and drop.card.rarity == "common")
	assert(quick.name == "두 장 뽑기" and quick.draw == 2)
	assert(draw_file.name == "뽑아내기")
	assert(permanent.name == "금서 해방" and guard.name == "철벽")


func _check_star_cards_and_overload() -> void:
	for row in [["battle_plan", 1, 1], ["starlight", 2, 0], ["super_strategist", 4, 0]]:
		var before := state()
		before.piles = [[card("strike"), card("strike")]]
		var after := play(before, row[0])
		assert(after.energy == 98 and after.stars == row[1] and after.pending_draws == row[2])
	var opening := state()
	opening.piles = [[card("strike")]]
	var slash := play(opening, "ruler_compass")
	assert(slash.enemies[0].hp == 989 and slash.stars == 1 and slash.pending_draws == 0)
	assert(not Formatter.format(card("ruler_compass")).contains("뽑"))
	var result := play(state(), "overload")
	assert(result.energy == 102 and result.player_confusion == 2 and result.player_paralysis == 0)
	assert(result.exhausted.is_empty() and result.discard.size() == 1)

	var retired := ["dice_discard_lowest", "plate_armor", "dice_fusion", "composure", "nebula",
		"dice_polarize", "law_research", "dice_critical", "supernova", "star_fortress", "dash", "dice_counter_roll", "dice_lucky_seven"]
	for blueprint in Catalog.COMMON_CARDS + Catalog.RARE_CARDS:
		assert(blueprint.effect not in retired)
	var saved := {"deck": retired.map(func(effect): return {"effect": effect})}
	saved.deck.append_array([
		{"name": "대전략가", "effect": "super_strategist", "value": 3, "draw": 2, "cost": 0},
		{"name": "과부하", "effect": "overload", "self_debuffs": {"paralysis": 1}, "exhaust": true},
		{"name": "행운의 동전", "effect": "dice_lucky_coin", "draw": 1},
	])
	RunSave._remove_retired_cards(saved)
	RunSave._update_saved_cards(saved)
	assert(saved.deck.size() == 3 and saved.deck[0].name == "초신성" and saved.deck[0].cost == 0)
	assert(saved.deck[0].value == 4 and not saved.deck[0].has("draw"))
	assert(saved.deck[1].self_debuffs == {"confusion": 2} and not saved.deck[1].has("exhaust"))
	assert(not saved.deck[2].has("draw"))


func _initialize() -> void:
	_check_star_cards_and_overload()
	_check_card_names()
	_check_retired_card_data()
	_check_common_defense()
	var old_quill := {"effect": "sulfur_quill", "rarity": "permanent"}
	var old_aries := {"effect": "aries", "rarity": "legendary", "edition_bound": true}
	var old_serendipity := {"effect": "dice_serendipity", "rarity": "rare"}
	var old_legend := {"effect": "leo", "rarity": "legendary", "edition_bound": true}
	var old_deck := {"cards": [old_aries, old_serendipity, old_legend, card("strike")],
		"editions": ["legendAries", "legendLeo", "sunkenLegend", "metallurgy", "giant",
			"ace", "bigPocket", "arcana", "recycle", "riggedDice", "polarization"]}
	var old_save := {"deck": [old_quill, old_aries, old_serendipity], "floor_cards": [{"card": old_quill}, {"card": old_serendipity}],
		"owned_decks": [old_deck], "inventory_cards": [old_aries, old_serendipity]}
	RunSave._remove_retired_cards(old_save)
	assert(old_save.deck.is_empty() and old_save.floor_cards.is_empty() and old_save.inventory_cards.is_empty())
	assert(old_deck.cards.size() == 2 and old_deck.cards[0] == old_legend and old_deck.cards[1].effect == "strike")
	assert(old_deck.editions == ["recycle", "riggedDice", "polarization"])
	var before := state()
	var demolish := play(state(), "demolish")
	assert(demolish.enemies[0].hp == 980 and demolish.enemies[0].weak == 3 and demolish.enemies[0].vulnerable == 3)
	assert(demolish.enemies[1].weak == 0 and demolish.enemies[1].vulnerable == 0)
	var after := play(before, "scale_armor")
	assert(after.energy == 97 and after.player_block == 5)
	assert(after.enemies[0].weak == 2 and after.enemies[1].weak == 0)
	assert(Formatter.format(card("scale_armor")).contains("약화를 2 부여합니다."))

	before = Rules.select_enemy_target(state(), 1)
	after = play(before, "knee_strike")
	assert(after.enemies[0].weak == 0 and after.enemies[1].weak == 2 and after.enemies[1].hp == 988)
	assert(Formatter.format(card("knee_strike")).contains("약화를 2 부여합니다."))

	var sand := card("sand_toss")
	assert(not Rules.CardUse.requires_target(sand))
	assert(Formatter.format(sand) == "버리기 1.\n모든 적에게 약화를 1 부여합니다.")
	sand.use_mode = "targeted"
	assert(not Rules.CardUse.requires_target(sand))
	before = state()
	before.enemies.append({"hp": 0, "weak": 0})
	var discarded := card("strike")
	before.hand = [sand, discarded, card("defend")]
	after = Rules.play_card(before, sand.id)
	assert(after.pending_discard_count == 1 and after.enemies[0].weak == 0 and after.enemies[1].weak == 0)
	after = Rules.discard_hand_card_for_pending_play(after, discarded.id)
	assert(after.enemies[0].weak == 1 and after.enemies[1].weak == 1 and after.enemies[2].weak == 0)
	assert(after.energy == 99 and after.hand.size() == 1 and after.discard.size() == 2)

	# Odin is now a non-attack all-enemy debuff; strength/agility must not add damage/block.
	before = state()
	before.strength = 20
	before.agility = 20
	before.forge_count = 2
	after = play(before, "odin_spear")
	assert(after.energy == 96 and after.player_block == 0)
	for target in after.enemies:
		assert(target.hp == 1000 and target.weak == 3 and target.vulnerable == 3)

	# Forge upgrades the duration of Iron Song, using an unplayable card as its substrate.
	for forged in [false, true]:
		before = state()
		var song := card("iron_song")
		before.hand = [song]
		if forged:
			before.piles = [[card("combat_manual")]]
			before = Rules.move_hand_card_to_file(before, song.id, 0)
			song = before.piles[0].pop_back()
			assert(song.forged)
			before.hand = [song]
			before.piles.clear()
		var preview_state := before.duplicate(true)
		preview_state.agility = 3
		assert(Formatter.format(song, preview_state, true).contains("방어를 8"))
		after = Rules.play_card(before, song.id)
		assert(after.player_block == 5)
		after.agility = 2 if forged else 0
		after = Rules.draw_refilled_hand(Rules.end_turn(after))
		assert(after.player_block == (7 if forged else 5))
		after.agility = 3
		after = Rules.draw_refilled_hand(Rules.end_turn(after))
		assert(after.player_block == (8 if forged else 0))
		after = Rules.draw_refilled_hand(Rules.end_turn(after))
		assert(after.player_block == 0)

	# Removing initial block must also remove agility/hand-manual bonuses on those cards.
	for effect in ["steel_storm", "sturdy_stance"]:
		before = state()
		before.agility = 20
		before.hand = [card("combat_manual")]
		after = play(before, effect)
		assert(after.player_block == 0 and after.active_rule_cards.size() == 1)

	# Explicit hand discard triggers both the new rule and Takwolsu's two random draws.
	before = play(state(), "recycling")
	before.piles = [[card("strike"), card("defend"), card("strike")]]
	var takwolsu := card("saeongjima")
	var evade := card("defend")
	evade.discard_cost = 1
	before.hand = [evade, takwolsu]
	var stars_before_discard := int(before.stars)
	after = Rules.play_card(before, evade.id)
	assert(after.hand.size() == 2 and after.strength == 1 and after.stars == stars_before_discard)

	# File discard uses the same triggers. Turn-end cleanup triggers neither.
	before = play(state(), "recycling")
	before.hand = []
	before.piles = [[card("strike"), card("defend"), card("saeongjima")]]
	before.pending_pile_operation = "discardTop"
	after = Rules.resolve_pile_operation(before, 0)
	assert(after.hand.size() == 2 and after.strength == 1)
	before = play(state(), "recycling")
	before.hand = [card("saeongjima"), card("strike")]
	before.piles = [[card("strike"), card("defend"), card("strike")]]
	after = Rules.end_turn(before)
	assert(after.strength == 0 and after.hand.size() == 1)

	# Enemy forced discard is also a real discard, unlike turn-end cleanup.
	before = play(state(), "recycling")
	before.hand = []
	before.piles = [[card("strike"), card("defend"), card("saeongjima")]]
	before.enemies[0].discard_pile_index = 0
	Rules._discard_targeted_file_top(before, 0, 1)
	assert(before.hand.size() == 2 and before.strength == 1)

	# Repeated Wish calls in the same turn advance a persistent random stream.
	before = state()
	before.battle_seed = 42
	var signatures := {}
	for use in 6:
		before.hand = []
		var previous_rng: Variant = before.get("wish_random_state")
		before = play(before, "wish")
		assert(before.wish_random_state != previous_rng)
		var names := PackedStringArray()
		for generated in before.hand:
			assert(generated.token and generated.rarity == "rare")
			names.append(generated.name)
		signatures[",".join(names)] = true
	assert(signatures.size() > 1, "Wish kept restarting the same stream")

	# Suppression damage and damage-derived defense remain synchronized.
	after = play(state(), "suppression")
	assert(after.enemies[0].hp == 988 and after.player_block == 12)
	before = state()
	before.enemies[0].hp = 4
	before.enemies[0].physical_block = 6
	before.agility = 2
	after = play(before, "suppression")
	assert(after.enemies[0].hp == 0 and after.player_block == 6)
	before = state()
	var dodge := card("defend")
	dodge.value = 0
	before.hand = [dodge, card("strike"), card("strike")]
	var bold_evade: Dictionary = {}
	for item in Catalog.COMMON_CARDS:
		if item.name == "과감한 회피":
			bold_evade = item.duplicate(true)
	bold_evade.id = 9000
	before.energy = 0
	before.hand = [bold_evade, card("strike"), card("strike")]
	after = Rules.play_card(before, 9000)
	assert(after.energy == 0 and after.player_block == 13 and after.hand.is_empty())

	assert(Catalog.LEGENDARY_CARDS.size() == 8 and Catalog.LEGENDARY_CARDS[0].effect == "leo" \
		and Catalog.LEGENDARY_CARDS[0].cost == 0)
	for pool in [Catalog.COMMON_CARDS, Catalog.RARE_CARDS]:
		for item in pool:
			assert(item.effect not in ["star_ark", "mass_deal"])
	for entry in Codex.get_entries():
		for group in entry.enemies:
			assert(group.enemy.name not in ["미라 사제", "지룡", "공허 해파리"])
			for action in group.enemy.actions:
				assert(action.get("damage_type", "physical") != "magic")
	assert(not after.has("player_magic_block"))
	assert(Text.to_bbcode("{defense}방어").contains("[color=#17639c]"))
	assert(Text.to_bbcode("{resist}마법 저항").contains("[color=#7341a5]"))
	assert(Text.to_bbcode("{star}★").contains("[color=#89601e]"))
	assert(not Text.to_bbcode("{rule}룰").contains("[color"))
	for role in ["공격", "방어", "스킬", "룰"]:
		for prefix in ["{forge}재련", "{forge}재련 x99"]:
			var rendered := Text.to_bbcode("%s: [%s 카드]" % [prefix, role])
			assert(rendered.contains("[color") == (role == "방어"))
			assert(rendered.contains("[b]%s[/b]" % role))
	assert(Text.for_card("카드를 2장 뽑습니다.").contains("[/b]\u2060장"))
	print("PASS: rebalanced effects, Iron Song forge duration, explicit vs cleanup discards, enemy discard, Wish stream, unified defense, retired pools/enemies")
	quit()
