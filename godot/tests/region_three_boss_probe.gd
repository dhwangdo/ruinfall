extends SceneTree

const Catalog = preload("res://scripts/enemy_catalog.gd")
const Rules = preload("res://scripts/battle_rules.gd")
const Intent = preload("res://scripts/battle_enemy_intent.gd")
const Status = preload("res://scripts/battle_status_text.gd")
const Art = preload("res://scripts/enemy_tile_art.gd")
const MapRules = preload("res://scripts/map_rules.gd")
const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")


func _initialize() -> void:
	_check_pool()
	_check_twins()
	_check_armor()
	_check_leviathan()
	quit()


func _fight(id: int, resistance := 0) -> Dictionary:
	var state := Rules.start_battle([], 2000, Catalog.create_encounter(id, null, 3), 2000, [], -1, null, 923)
	state.magic_resistance = resistance
	return state


func _hit(state: Dictionary, target: int, amount: int) -> Dictionary:
	var next := Rules.select_enemy_target(state, target)
	var card: Dictionary = PlainCards.CARDS[0].duplicate()
	card.merge({"id": 700 + next.get("cards_played", 0), "value": amount, "revealed": true, "token": true, "exhaust": true}, true)
	next.hand.append(card)
	return Rules.play_card(next, card.id)


func _check_pool() -> void:
	var pool: Array = Catalog.GATEWAY_BOSSES[3]
	assert(pool == [175, 176, 177])
	var chosen := {}
	for seed_value in 64:
		var map := MapRules.create_empty_map(seed_value)
		var midpoint := Vector2i(36, MapRules.REGION_STRIDE * 3 + 30)
		MapRules._add_gateway_chamber(map, 3, midpoint)
		var id := MapRules.gateway_boss_encounter(map, midpoint)
		assert(id in pool and id not in Catalog.REGION_THREE_SINGLES and id not in Catalog.REGION_THREE_PAIR_IDS)
		chosen[id] = true
	assert(chosen.size() == 3)
	for id in pool:
		for enemy in _fight(id).enemies:
			assert(enemy.is_boss and Art.texture_for(enemy) != null)
			assert(not Status.enemy_status_text(enemy, {}).is_empty())
	print("PASS: region three pool, seed coverage, artwork and boss traits")


func _check_twins() -> void:
	var state := _fight(175)
	assert(state.enemies[0].hp == 240 and state.enemies[1].hp == 220)
	var expected := [0, 21, 60, 18, 0, 30, 66, 24]
	for turn in expected.size():
		var active := turn % 2
		var resting: Dictionary = state.enemies[1 - active]
		assert(Catalog.intent_text(resting) == "교대 대기" and not Rules.enemy_intends_to_attack(resting))
		var trace := {}
		var hp: int = state.player_hp
		state = Rules.end_turn(state, null, trace)
		assert(hp - state.player_hp == expected[turn])
		assert(not trace.steps.is_empty())
		for step in trace.steps:
			assert(step.enemy_index == active)
		if turn == 0:
			assert(state.player_vulnerable == 2 and state.player_paralysis == 2)
	# Kill either partner on every beat, including just before a scheduled attack.
	state = _fight(175, 2)
	for beat in 4:
		var moon := _hit(state, 0, 240)
		assert(moon.status == "playing" and moon.target_enemy_index == 1)
		for i in 3:
			var attack: int = (5 + moon.enemy_strength) * 3
			assert(moon.enemy_attack == attack)
			var hp: int = moon.player_hp
			moon = Rules.end_turn(moon)
			assert(hp - moon.player_hp == attack)
		assert(_hit(moon, 1, 220).status == "won")
		var sun := _hit(state, 1, 220)
		assert(sun.status == "playing" and sun.target_enemy_index == 0)
		var attacks: bool = beat in [1, 2]
		for i in 3:
			assert(sun.enemy_attack == (36 + sun.enemy_strength if attacks else 0))
			var strength: int = sun.enemy_strength
			sun = Rules.end_turn(sun)
			assert(sun.enemy_strength == strength + (0 if attacks else 4))
			attacks = not attacks
		assert(_hit(sun, 0, 240).status == "won")
		state = Rules.end_turn(state)
	print("PASS: alternating twins and both solo cycles from every beat")


func _check_armor() -> void:
	for resistance in 4:
		var state := _fight(176, resistance)
		assert(state.enemy_hp == 400 and state.enemy_attack == 24)
		state = Rules.end_turn(Rules.end_turn(state))
		assert(state.player_hp == 1976 and state.enemy_physical_block == 40)
		assert(state.player_weak == maxi(0, 2 - resistance) and state.player_confusion == 3 - resistance)
		assert(state.enemy_attack == 56)
		if resistance == 0:
			var weakened := _hit(state, 0, 30)
			assert(weakened.enemy_attack == 36 and weakened.enemy_physical_block == 20)
		if resistance != 3:
			continue
		var storm: Dictionary = state.duplicate(true)
		storm.active_rule_cards.append({"effect": "steel_storm"})
		storm.player_block = 15
		storm = Rules.end_turn(storm)
		# The storm removes 15 from the shield, then the player blocks 15 of 41.
		assert(storm.player_hp == 1976 - 26 and storm.enemy_hp == 400)
		for spent in [0, 15, 30, 40, 55]:
			var bash := _hit(state, 0, spent) if spent else state.duplicate(true)
			var damage := 16 + maxi(0, 40 - spent)
			assert(bash.enemy_attack == damage and bash.enemy_intent == "피해 %d" % damage)
			var widget := Intent.new()
			widget.configure(bash.enemies[0], bash)
			assert(widget.damage == damage)
			widget.free()
			bash = Rules.end_turn(bash)
			assert(bash.player_hp == 1976 - damage and bash.enemy_physical_block == 0)
			assert(bash.enemy_attack == 27)
			bash = Rules.end_turn(bash)
			assert(bash.enemy_strength == 3 and bash.enemy_attack == 27)
			bash = Rules.end_turn(Rules.end_turn(bash))
			assert(bash.enemy_attack == 59)
	print("PASS: golden armor resistance, remaining block, intent and damage")


func _check_leviathan() -> void:
	for resistance in 4:
		var start := _fight(177, resistance)
		assert(start.enemy_hp == 720 and start.enemy_action_index == 2)
		var first := Rules.end_turn(start)
		assert(first.player_corrosion == 3 - resistance and first.player_confusion == maxi(0, 1 - resistance))
		assert(first.player_hp == 2000 and first.enemy_hp == 680 and first.enemy_strength == 2)
	var state := _fight(177)
	state.pending_extra_turns = 1
	state = Rules.end_turn(state)
	assert(state.enemy_hp == 720 and state.enemy_strength == 0 and state.enemy_action_index == 2)
	for turn in 18:
		var previous: int = state.enemy_action_index
		assert(state.enemy_attack == [26 + turn * 2, (11 + turn * 2) * 2, 0][previous])
		var trace := {}
		state = Rules.end_turn(state, null, trace)
		assert(state.enemy_action_index != previous)
		assert(state.enemy_hp == 720 - 40 * (turn + 1) and state.enemy_strength == 2 * (turn + 1))
		assert(trace.steps.back().effect_state.enemies[0].hp == state.enemy_hp)
		assert(state.status == ("won" if turn == 17 else "playing"))
	assert(state.get("damage_dealt", 0) == 0)
	var lethal := Rules.end_turn(_fight(177, 3))
	lethal = _hit(lethal, 0, 640)
	lethal.player_hp = 1
	lethal = Rules.end_turn(lethal)
	assert(lethal.status == "lost" and lethal.enemy_hp == 40)
	var final_hit := _hit(_fight(177), 0, 700)
	final_hit = Rules.end_turn(final_hit)
	assert(final_hit.status == "won" and final_hit.enemy_hp == 0 and final_hit.damage_dealt == 700)
	print("PASS: Leviathan opening, no repeats, extra turns, HP loss and victory without attacks")

