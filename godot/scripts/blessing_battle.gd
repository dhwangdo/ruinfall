extends RefCounted

const Cards = preload("res://scripts/card_catalog.gd")


static func setup(state: Dictionary, run: Dictionary, base_energy: int) -> void:
	var ids: Array = run.get("blessings", []).duplicate()
	state.blessings = ids
	if ids.is_empty():
		return
	var stats := int(ids.has("spirit")) + int(run.get("crown_level", 0))
	state.strength += stats
	state.agility += stats
	state.magic_resistance += int(ids.has("holy"))
	state.stars += 3 * int(ids.has("nebula")) + 6 * int(ids.has("cradle"))
	if ids.has("deadline"):
		state.energy += 20 - base_energy
	state.energy += int(ids.has("rush"))
	if ids.has("loaded"):
		state.double_next_attack_damage = true
	if ids.has("armor"):
		state.armor_charges = 3
	if ids.has("space"):
		state.piles.append([])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([state.battle_seed, "blessings"])
	if ids.has("support"):
		for deck in run.get("owned_decks", []).slice(1):
			if not deck.cards.is_empty():
				var card: Dictionary = deck.cards[rng.randi_range(0, deck.cards.size() - 1)].duplicate(true)
				card.erase("permanent_origin_id")
				card.id = state.next_generated_card_id
				state.next_generated_card_id -= 1
				card.token = true
				card.revealed = true
				state.hand.append(card)
	for enemy in state.enemies:
		if ids.has("night"):
			enemy.sleep = 5
		if ids.has("release"):
			enemy.strength = int(enemy.get("strength", 0)) - 3
		if ids.has("curse"):
			enemy.weak = int(enemy.get("weak", 0)) + 5
			enemy.vulnerable = int(enemy.get("vulnerable", 0)) + 5
	if ids.has("meteor"):
		var target := rng.randi_range(0, state.enemies.size() - 1)
		var enemy: Dictionary = state.enemies[target]
		enemy.weak = int(enemy.get("weak", 0)) + 2
		enemy.vulnerable = int(enemy.get("vulnerable", 0)) + 2
		state.meteor_target = target
	if ids.has("pioneer"):
		_take_cards(state, rng, "pioneer", 2)
	if ids.has("auto_rule"):
		_take_cards(state, rng, "auto_rule", 1)
	if ids.has("auto_rare"):
		_take_cards(state, rng, "auto_rare", 2)
	begin_turn(state)


static func _take_cards(state: Dictionary, rng: RandomNumberGenerator, mode: String, count: int) -> void:
	for i in count:
		var choices: Array[Vector2i] = []
		for p in state.piles.size():
			for j in state.piles[p].size():
				var c: Dictionary = state.piles[p][j]
				var eligible: bool = c.get("rarity") == "rare" if mode == "auto_rare" else c.get("rule", false)
				if eligible:
					choices.append(Vector2i(p, j))
		if choices.is_empty():
			return
		var index := choices[rng.randi_range(0, choices.size() - 1)]
		var pile: Array = state.piles[index.x]
		var card: Dictionary = pile.pop_at(index.y)
		if not pile.is_empty():
			pile.back().revealed = true
		card.revealed = true
		if mode == "pioneer":
			install(state, card)
		else:
			if mode == "auto_rule":
				card.battle_cost_discount = int(card.get("battle_cost_discount", 0)) + 1
			state.hand.append(card)


static func install(state: Dictionary, card: Dictionary) -> void:
	var copies := 2 if state.get("blessings", []).has("tome") else 1
	for i in copies:
		state.active_rule_cards.append(card.duplicate(true))
		if card.get("effect") == "evolution_theory":
			state.strength += int(card.get("value", 1))
			state.agility += int(card.get("value", 1))


static func begin_turn(state: Dictionary) -> void:
	var ids: Array = state.get("blessings", [])
	if ids.is_empty():
		return
	state.energy += int(ids.has("haste")) + int(ids.has("contract")) + int(ids.has("alignment")) + 3 * int(ids.has("frenzy"))
	state.temporary_solitaire_actions += int(ids.has("alignment"))
	if ids.has("overload") and state.temporary_solitaire_actions > 0:
		state.temporary_solitaire_actions -= 1
		state.energy += 1
	if ids.has("falling"):
		state.stars += state.temporary_solitaire_actions
		state.temporary_solitaire_actions = 0
	if ids.has("iron"):
		state.player_block += 4
	if ids.has("awaken") and state.turn == 3:
		state.strength += 3
		state.agility += 3
	if ids.has("void"):
		state.empty_before_draw = state.piles.count([])


static func tokens(state: Dictionary) -> Array:
	var cards := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([state.battle_seed, state.turn, "void"])
	var pool := Cards.BASIC_CARDS + Cards.SPECIAL_CARDS
	for i in int(state.get("empty_before_draw", 0)):
		var card := Cards._make_card(pool[rng.randi_range(0, pool.size() - 1)], state.next_generated_card_id)
		state.next_generated_card_id -= 1
		card.token = true
		card.revealed = true
		cards.append(card)
	state.erase("empty_before_draw")
	return cards


static func loss(state: Dictionary, amount: int, damage := true) -> int:
	if amount <= 0:
		return 0
	if state.get("armor_charges", 0) > 0:
		state.armor_charges -= 1
		return 0
	if damage:
		if state.get("blessings", []).has("absolute"):
			return mini(amount, 7)
		if state.get("blessings", []).has("fortress"):
			return mini(amount, 15)
	return amount


static func skipped(state: Dictionary, enemy: Dictionary) -> bool:
	return enemy.get("sleep", 0) > 0 or (state.get("blessings", []).has("slow") and int(state.turn) % 2 == 1)
