extends SceneTree

const Rules = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Formatter = preload("res://scripts/card_description_formatter.gd")


func _card(title: String, id := 1) -> Dictionary:
	for template in Catalog.SPECIAL_CARDS + Catalog.RARE_CARDS:
		if template.name == title:
			return Catalog._make_card(template, id)
	assert(false, title)
	return {}


func _battle(title: String, cost: int) -> Dictionary:
	var enemy := {"hp": 45, "max_hp": 45, "actions": [{"damage": 3}]}
	var state := Rules.start_battle([], 70, enemy, 70)
	var card := _card(title)
	assert(card.cost == cost and Rules.CardUse.role(card) == Rules.CardUse.Role.DEFENSE)
	state.hand = [card]
	state.agility = 2
	return state


func _play(state: Dictionary, base: int) -> Dictionary:
	var card: Dictionary = state.hand[0]
	var preview := Formatter.format(card, state, true)
	var expected := base + 2
	assert(preview.contains("방어 %d)" % expected) or preview.contains("방어를 %d " % expected), preview)
	var result := Rules.play_card(state, card.id)
	assert(result.player_block == expected and result.energy == state.energy - card.cost, card.name)
	return result


func _initialize() -> void:
	var result := _play(_battle("허물 벗기", 0), 9)
	assert(result.exhausted.size() == 1 and result.discard.is_empty())
	var state := _battle("빈틈 메우기", 0)
	_play(state, 9)
	state.hand.append(_card("빈틈 메우기", 2))
	_play(state, 3)
	state = _battle("진형 유지", 2)
	_play(state, 12)
	state.hand.append(_card("진형 유지", 2))
	state.hand.append(_card("반사광", 3))
	_play(state, 16)
	result = _play(_battle("반사광", 1), 5)
	assert(result.hand.size() == 1 and result.hand[0].effect == "radiance")
	result = _play(_battle("결사 방어", 1), 13)
	result = Rules.draw_refilled_hand(Rules.end_turn(result))
	assert(result.energy == result.max_energy - 1)
	result = Rules.draw_refilled_hand(Rules.end_turn(result))
	assert(result.energy == result.max_energy)
	state = _battle("주사위 갑주", 1)
	result = Rules.play_card(state, 1)
	assert(result.energy == state.energy and result.hand.size() == 1 and result.player_block == 0)
	state.dice = [1, 17, 4]
	assert(_play(state, 17).dice == state.dice)
	state.deck_editions = ["ace"]
	assert(_play(state, 20).dice == state.dice)
	state = _battle("별의 요새", 2)
	state.stars = 1
	state.temporary_solitaire_actions = 2
	result = _play(state, 22)
	assert(result.stars == 1 and result.temporary_solitaire_actions == 2)
	state = _battle("갈무리", 1)
	result = Rules.play_card(state, 1)
	assert(result.hand.size() == 1 and result.energy == state.energy and result.player_block == 0)
	state.hand.append(_card("반사광", 2))
	state.hand.append(_card("주사위 갑주", 3))
	state.piles.append([_card("결사 방어", 4)])
	result = Rules.play_card(state, 1)
	assert(result.pending_discard_count == 1 and result.player_block == 0)
	result = Rules.discard_hand_card_for_pending_play(result, 2)
	assert(result.player_block == 11 and result.energy == state.energy - 1)
	assert(result.hand.map(func(c): return c.id) == [3, 4] and result.pending_draws == 0)
	_check_new_cards()
	print("PASS: defense previews, next-turn draws, vulnerability transfer and defense on draw")
	quit()


func _check_new_cards() -> void:
	var state := _battle("반전", 2)
	state.player_vulnerable = 3
	var enemy: Dictionary = state.enemies[0].duplicate(true)
	enemy.vulnerable = 2
	state.enemies.append(enemy)
	var defeated := enemy.duplicate(true)
	defeated.hp = 0
	state.enemies.append(defeated)
	var result := _play(state, 12)
	assert(result.player_vulnerable == 0 and result.enemy_vulnerable == 3)
	assert(result.enemies.map(func(e): return e.vulnerable) == [3, 5, 2])

	state = _battle("한숨 돌리기", 0)
	state.hand.append(_card("역장", 10))
	state.piles = [[_card("결사 방어", 11), _card("주사위 갑주", 12)]]
	assert(state.hand[1].rarity == "rare" and state.hand[1].cost == 1)
	result = Rules.play_card(state, 10)
	assert(result.active_rule_cards.size() == 1 and result.exhausted.size() == 1)
	result = _play(result, 3)
	assert(result.pending_random_turn_draws == 1 and result.hand.is_empty())
	result = Rules.end_turn(result)
	assert(result.pending_random_turn_draws == 0 and result.hand.size() == 2)
	assert(result.player_block == 2)
	result.hand.append(_card("반사광", 20))
	result = Rules.play_card(result, 20)
	assert(result.player_block == 9 and result.hand.back().effect == "radiance")
	result.pending_draws = 1
	result.piles = [[_card("반전", 21)]]
	result = Rules.draw_from_file(result, 0)
	assert(result.player_block == 10 and result.hand.back().id == 21)

	state = _battle("한숨 돌리기", 0)
	state.active_rule_cards = [_card("역장", 30), _card("역장", 31)]
	state.piles = [[_card("반전", 32)], []]
	state.discard = [_card("반사광", 33)]
	result = Rules.end_turn(Rules.play_card(state, 1))
	assert(result.has("refill_draw_files") and result.hand.is_empty() and result.player_block == 0)
	assert(result.pending_random_turn_draws == 1)
	result = Rules.draw_refilled_hand(result)
	assert(result.pending_random_turn_draws == 0 and result.player_block == result.hand.size() * 2)
