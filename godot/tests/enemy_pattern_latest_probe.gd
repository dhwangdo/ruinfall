extends SceneTree

const Catalog = preload("res://scripts/enemy_catalog.gd")
const Cards = preload("res://scripts/card_catalog.gd")
const Rules = preload("res://scripts/battle_rules.gd")
const Art = preload("res://scripts/enemy_tile_art.gd")
const Codex = preload("res://scripts/map_debug_enemy_codex.gd")
const MapRules = preload("res://scripts/map_rules.gd")
const Gates = preload("res://scripts/map_gate_rules.gd")
const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")
var _strike_id := 100


func _initialize() -> void:
	var candidates := Catalog._region_one_pair_candidates()
	var dog: Dictionary = candidates[0]
	assert(dog.name == "굶주린 들개")
	assert(dog.actions.map(func(action: Dictionary) -> int: return int(action.get("damage", 0))) == [11, 8, 0])
	assert(dog.actions[2].player_vulnerable_gain == 2)
	var rat: Dictionary = candidates[3]
	assert(rat.name == "하수구 쥐")
	assert(rat.actions[0].player_weak_gain == 2 and rat.actions[0].strength_gain == 2)
	assert(rat.actions[1].damage == 4 and rat.actions[1].hits == 2)
	assert(rat.actions[2].damage == 8 and not rat.actions[2].has("player_vulnerable_gain"))
	assert(candidates[1].actions[0].damage == 9 and not candidates[1].actions[0].has("player_weak_gain"))
	assert(rat.action_discard_count == 1 and rat.discard_priority == "rarity")
	for enemy in [dog, rat]:
		for action in enemy.actions:
			assert(action.random_no_repeat)
		for previous in enemy.actions.size():
			for turn in 20:
				var next_index := Rules._choose_next_enemy_action_index({"battle_seed": 42, "turn": turn}, enemy.actions, previous, 0)
				assert(next_index != previous)
	var wisp: Dictionary = candidates[2]
	assert(wisp.name == "도깨비불" and wisp.hp == 41)
	assert(Art.texture_for(wisp) != null)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var prepared_dog := Catalog._prepare_enemy(dog, 0, rng)
	var clay := Catalog.create_encounter(19, rng)
	var puppet_encounter := Catalog.create_encounter(20, rng)
	var colossus: Dictionary = puppet_encounter.enemies[0]
	assert(not colossus.actions[2].has("player_vulnerable_gain"))
	for attack in [[prepared_dog, 0, 11, 0], [prepared_dog, 1, 8, 3],
			[Catalog.create_encounter(1, rng), 0, 13, 0], [clay, 0, 12, 3], [colossus, 2, 10, 5]]:
		var attacker: Dictionary = attack[0].duplicate(true)
		attacker.action_index = attack[1]
		var battle := Rules.start_battle([], 70, attacker, 70)
		assert(battle.enemy_attack == attack[2])
		if attack[3] > 0:
			assert(battle.enemy_intent.contains("힘 +%d" % attack[3]))
		var trace := {}
		var after := Rules.end_turn(battle, null, trace)
		var hits: Array = trace.steps.filter(func(step): return step.get("attack", false))
		assert(hits.size() == 1 and hits[0].damage == attack[2])
		assert(after.enemies[0].strength == attack[3])
	clay.action_index = 1
	clay.hp = clay.max_hp - 12
	var healed := Rules.end_turn(Rules.start_battle([], 70, clay, 70))
	assert(healed.player_hp == 60 and healed.enemies[0].hp == clay.hp + 10)
	var sewer_rat := Catalog._prepare_enemy(rat, 0, rng)
	sewer_rat.action_index = 0
	var weakened := Rules.end_turn(Rules.start_battle([], 70, sewer_rat, 70))
	assert(weakened.player_weak == 2 and weakened.enemies[0].strength == 2)
	for index in range(3):
		sewer_rat.action_index = index
		var battle := Rules.start_battle([], 70, sewer_rat, 70)
		battle.piles = [PlainCards.deck().slice(0, 2)]
		battle.enemies[0].discard_pile_index = 0
		var view := {}
		Rules.end_turn(battle, null, view)
		assert(view.steps.size() == [2, 2, 1][index])
		assert(view.steps[0].file_discard.pile.size() == 1)
		assert(view.steps[0].motion == ("debuff" if index == 0 else "attack"))
		assert(not view.steps.back().has("file_discard") or index == 2)
	var puppeteer: Dictionary = puppet_encounter.enemies[1]
	assert(puppeteer.name == "인형술사" and puppeteer.hp == 6 and puppeteer.max_hp == 6)
	_check_puppeteer_death(puppet_encounter)
	for index in range(1000):
		assert(Catalog.pick_region_encounter(0, rng) != 22)
		assert(Catalog.pick_region_encounter_from_roll(0, float(index) / 1000.0) != 22)
	var wisp_battle := Rules.start_battle([], 70, Catalog._prepare_enemy(wisp, 0, rng), 70)
	for damage in [7, 7, 7, 20]:
		var player_hp: int = wisp_battle.player_hp
		assert(wisp_battle.status == "playing" and wisp_battle.enemies[0].hp > 0)
		assert(Catalog.intent_text(wisp_battle.enemies[0]).begins_with("피해 %d" % damage))
		wisp_battle = Rules.end_turn(wisp_battle)
		assert(wisp_battle.player_hp == player_hp - damage)
	assert(wisp_battle.status == "won" and wisp_battle.enemies[0].hp == 0)
	for id in [5, 92]:
		var trio := Catalog.create_encounter(id, rng)
		assert(trio.enemies.size() == 3)
		assert(Catalog.encounter_blueprints(id).all(func(enemy): return enemy.hp == 18))
		for index in trio.enemies.size():
			var enemy: Dictionary = trio.enemies[index]
			assert(enemy.name == "쥐" and enemy.hp in [17, 18, 19])
			assert(enemy.actions.map(func(action): return action.get("damage", 0)) == [5, 7, 0])
			assert(enemy.actions[2].strength_gain == 5)
			assert(enemy.actions.all(func(action): return action.random_no_repeat))
			enemy.action_index = index
		var rat_battle := Rules.start_battle([], 70, trio, 70)
		var turn_view := {}
		rat_battle = Rules.end_turn(rat_battle, null, turn_view)
		assert(rat_battle.player_hp == 58)
		assert(rat_battle.enemies.map(func(enemy): return enemy.strength) == [0, 0, 5])
		assert(turn_view.steps.all(func(step): return not step.has("action_name")))
		for index in trio.enemies.size():
			assert(rat_battle.enemies[index].action_index != index)
	assert(Catalog.create_encounter(90, rng).enemies.all(func(enemy): return enemy.actions[0].damage == 5))
	for entry in Codex.get_entries():
		assert(entry.encounter_index != 22)
		for group in entry.enemies:
			assert(group.enemy.actions.all(func(action): return not action.has("name")))
	_check_region_scaling(rng)
	_check_regional_pairs(rng)
	_check_regional_patterns(rng)
	_check_desert(rng)
	_check_debuff_curve()
	print("PASS: enemy patterns, regional rosters, HP and attack scaling, intents, and summons")
	quit()


func _check_regional_pairs(rng: RandomNumberGenerator) -> void:
	for region in [1, 2, 3]:
		var singles: Array = [Catalog.REGION_ONE_SINGLES, Catalog.REGION_TWO_SINGLES, Catalog.REGION_THREE_SINGLES][region - 1]
		var ids: Array = [Catalog.REGION_ONE_PAIR_IDS, Catalog.REGION_TWO_PAIR_IDS, Catalog.REGION_THREE_PAIR_IDS][region - 1]
		var rolls := {}
		var ordered := {}
		var frequencies := {}
		for i in 600:
			var id := Catalog.pick_region_encounter_from_roll(region - 1, (i + 0.5) / 600.0)
			rolls[id] = int(rolls.get(id, 0)) + 1
		var types := 5 if region == 2 else 6
		assert(ids.size() == types * (types - 1))
		assert(rolls.size() == singles.size() + ids.size())
		for id in singles:
			assert(rolls[id] == 50)
		for id in ids:
			assert(rolls[id] * ids.size() == 300)
			var encounter := Catalog.create_encounter(id, rng, region)
			assert(encounter.enemies.size() == 2)
			assert(encounter.enemies[0].name != encounter.enemies[1].name)
			ordered[encounter.name] = true
			for enemy in encounter.enemies:
				assert(enemy.name not in ["화약 운반병", "발효 슬라임", "족쇄 간수"])
				assert(Art.texture_for(enemy).get_size() == Vector2(32, 32))
				frequencies[enemy.name] = int(frequencies.get(enemy.name, 0)) + 1
		assert(ordered.size() == ids.size() and frequencies.size() == types)
		assert(frequencies.values().all(func(value): return value == 2 * (types - 1)))
	for id in Catalog.RETIRED_TWO_PAIRS:
		var pair := Catalog.create_encounter(id, rng, 2)
		assert(pair.enemies.size() == 2 and pair.enemies[0].name != pair.enemies[1].name)
		assert(pair.enemies.all(func(enemy): return not enemy.has("seals_pile")))
	assert(Catalog.create_encounter(36, rng).name == "화약 운반병 + 수색견")
	assert(Catalog.create_encounter(56, rng).name == "발효 슬라임 + 화약 운반병")
	assert(Catalog.create_encounter(66, rng).name == "굶주린 들개 + 칼잡이")


func _check_regional_patterns(rng: RandomNumberGenerator) -> void:
	for resistance in 2:
		var armor := Catalog.create_encounter(93, rng, 2)
		assert(armor.enemies.size() == 2 and armor.enemies[0].name == "녹슨 갑옷")
		var fight := Rules.start_battle([], 100, armor, 100)
		fight = Rules.end_turn(fight)
		assert(fight.player_hp == 84)
		fight.magic_resistance = resistance
		fight = Rules.end_turn(fight)
		assert(fight.player_hp == 84 and fight.player_corrosion == 2 * (1 - resistance))
		fight = Rules.end_turn(fight)
		assert(fight.player_hp == 62 and fight.enemies.all(func(e): return e.action_index == 0 and e.strength == 2))
		for hp in [42, 42, 16]:
			fight = Rules.end_turn(fight)
			assert(fight.player_hp == hp)
		assert(fight.enemies.all(func(e): return e.strength == 4))
	for check in [[136, 0, 0, 8], [157, 0, 1, 12], [13, 0, 0, 10], [13, 1, 0, 10]]:
		var attacker: Dictionary = Catalog.create_encounter(check[0], rng).enemies[check[1]]
		attacker.action_index = check[2]
		var result := Rules.end_turn(Rules.start_battle([], 100, attacker, 100))
		assert(result.player_hp == 100 - check[3] and result.enemies[0].strength == 2)
	var archer := Catalog.create_encounter(113, rng).enemies[0] as Dictionary
	assert(archer.name == "해골 궁수")
	var volley := Rules.end_turn(Rules.start_battle([], 100, archer, 100))
	assert(volley.player_hp == 92 and volley.player_weak == 0 and volley.player_vulnerable == 0)
	volley = Rules.end_turn(volley)
	assert(volley.player_hp == 92 and volley.player_weak == 1 and volley.player_vulnerable == 1)
	assert(Rules.end_turn(volley).player_hp == 71)
	for check in [[108, 1, 2], [120, 2, 2], [131, 1, 3]]:
		var enemy: Dictionary = Catalog.create_encounter(check[0], rng).enemies[0]
		enemy.action_index = check[1]
		var result := Rules.end_turn(Rules.start_battle([], 100, enemy, 100))
		assert(result.enemies[0].strength == check[2])
	var hammer: Dictionary = Catalog.create_encounter(127, rng, 2).enemies[0]
	assert(hammer.action_index == 0 and hammer.name == "대형 망치병")
	var blocked := Rules.start_battle([], 100, hammer, 100)
	blocked.player_block = 12
	blocked = Rules.end_turn(blocked)
	assert(blocked.enemies[0].action_index == 1)
	blocked = Rules.end_turn(blocked)
	assert(blocked.enemies[0].strength == 1 and blocked.enemies[0].action_index == 0)


func _check_region_scaling(rng: RandomNumberGenerator) -> void:
	var knight := Catalog.create_encounter(86, rng)
	assert(knight.name == "유리 기사" and knight.hp == 30)
	var duel := Rules.start_battle([], 70, knight, 70)
	assert(duel.enemy_attack == 20 and Rules.end_turn(duel).player_hp == 50)
	var swarm := Catalog.create_encounter(87, rng)
	assert(swarm.enemies.size() == 4)
	for bee in swarm.enemies:
		assert(bee.name == "유리 벌" and bee.hp == 5 and bee.actions[0].damage == 6)
	var swarm_battle := Rules.start_battle([], 70, swarm, 70)
	assert(Rules.end_turn(swarm_battle).player_hp == 46)
	assert(Gates.kill_options_for_encounters({87: 1}).is_empty())
	assert(Gates.kill_options_for_encounters({87: 2})[0].threshold == 8)
	assert(Catalog.create_encounter(86, rng, 2).hp == 37)
	assert(Catalog.create_encounter(86, rng, 3).hp == 45)
	var hp_multipliers := [1.0, 1.0, 1.0, 1.83, 2.22, 2.68, 3.25]
	var attack_multipliers := [1.0, 1.0, 1.0, 1.41, 1.63, 1.86, 2.15]
	for region in range(1, 8):
		var roster := Catalog.REGION_ONE_SINGLES + Catalog.LEGACY_ONE_PAIR_IDS
		if region == 1:
			roster = Catalog.REGION_ONE_SINGLES + Catalog.REGION_ONE_PAIR_IDS
		elif region == 2:
			roster = Catalog.REGION_TWO_SINGLES + Catalog.REGION_TWO_PAIR_IDS
		elif region == 3:
			roster = Catalog.REGION_THREE_SINGLES + Catalog.REGION_THREE_PAIR_IDS
		assert(87 not in roster and (86 in roster) == (region not in [2, 3]))
		var sampled := {}
		for x in range(1000):
			var cell := Vector2i(x % MapRules.WIDTH, region * MapRules.REGION_STRIDE + x / MapRules.WIDTH)
			var encounter_id := MapRules.seeded_region_encounter(cell, 123456)
			assert(encounter_id in roster)
			sampled[encounter_id] = true
		assert(sampled.size() == roster.size())
		for encounter_id: int in roster:
			var blueprints := Catalog.encounter_blueprints(encounter_id)
			var encounter := Catalog.create_encounter(encounter_id, rng, region)
			var enemies: Array = encounter.get("enemies", [encounter])
			for index in enemies.size():
				var enemy: Dictionary = enemies[index]
				var blueprint := blueprints[index]
				var base_hp := roundi(blueprint.hp * hp_multipliers[region - 1])
				assert(enemy.hp == enemy.max_hp)
				if blueprint.get("fixed_max_hp", false):
					assert(enemy.hp == base_hp)
				else:
					assert(enemy.hp >= roundi(base_hp * 0.95) and enemy.hp <= roundi(base_hp * 1.05))
				var actions: Array = blueprint.actions.duplicate(true)
				for action: Dictionary in actions:
					if action.has("damage"):
						action.damage = roundi(action.damage * attack_multipliers[region - 1])
				assert(enemy.actions == actions)

	var trio := Catalog.create_encounter(5, rng, 7)
	for index in trio.enemies.size():
		trio.enemies[index].action_index = index
	var battle := Rules.start_battle([], 70, trio, 70)
	assert(battle.enemy_attack == 11)
	assert(Catalog.intent_text(battle.enemies[1]).begins_with("피해 15"))
	var after := Rules.end_turn(battle)
	assert(after.player_hp == 44 and after.enemies[2].strength == 5)

	var roach := Catalog.create_encounter(25, rng, 7)
	assert(Catalog.intent_text(roach).contains("체력 23, 피해 11"))
	after = Rules.end_turn(Rules.start_battle([], 70, roach, 70))
	assert(after.player_hp == 70 and after.enemies.size() == 3)
	for child in after.enemies.slice(1):
		assert(child.hp == 23 and child.max_hp == 23 and child.actions[0].damage == 11)


func _check_puppeteer_death(encounter: Dictionary) -> void:
	var sweep: Dictionary = Cards.COMMON_CARDS.filter(func(c): return c.effect == "sweep")[0].duplicate()
	sweep.merge({"id": 101, "revealed": true, "token": true, "exhaust": true}, true)
	for selected in [0, 1]:
		var battle := Rules.start_battle([], 70, encounter, 70)
		battle.hand.append(sweep.duplicate())
		battle = Rules.play_card(Rules.select_enemy_target(battle, selected), sweep.id)
		assert(battle.enemies[1].hp == 0 and battle.enemies[0].hp > 0)
		assert(not Rules.enemy_intends_to_attack(battle.enemies[0]))
		assert(battle.enemy_attack == 0 and battle.enemy_intent == "행동 취소")
		battle = Rules.end_turn(battle)
		assert(battle.player_hp == 70 and battle.player_weak == 0 and battle.player_vulnerable == 0)
		assert(battle.enemies[0].strength == 0 and Rules.enemy_intends_to_attack(battle.enemies[0]))
		assert(Rules.end_turn(battle).player_hp < 70)
	var single := _strike(Rules.start_battle([], 70, encounter, 70), 1, 6)
	assert(Rules.end_turn(single).player_hp == 70)


func _strike(state: Dictionary, index: int, value := 300) -> Dictionary:
	var card: Dictionary = PlainCards.CARDS[0].duplicate()
	_strike_id += 1
	card.merge({"value": value, "id": _strike_id, "revealed": true, "token": true, "exhaust": true}, true)
	state.hand.append(card)
	return Rules.play_card(Rules.select_enemy_target(state, index), card.id)


func _check_desert(rng: RandomNumberGenerator) -> void:
	var fight := Rules.start_battle([], 500, Catalog.create_encounter(11, rng, 3), 500)
	assert(fight.enemies[0].strength == 1)
	fight = Rules.end_turn(fight)
	assert(fight.player_hp == 479)
	fight = Rules.end_turn(fight)
	assert(fight.player_vulnerable == 2 and fight.enemies[0].strength == 3)
	var bugs := Catalog.create_encounter(13, rng, 3)
	for bug in bugs.enemies:
		bug.action_index = 2
	fight = Rules.end_turn(Rules.start_battle([], 500, bugs, 500))
	assert(fight.player_weak == 1 and fight.player_corrosion == 1 and fight.player_hp == 500)
	assert(_strike(fight, 1).player_hp == 496)

	var tomb := Rules.start_battle([], 500, Catalog.create_encounter(138, rng, 3), 500)
	assert(tomb.enemies[2].hp == 8)
	assert(_strike(_strike(tomb.duplicate(true), 0), 1).status == "won")
	tomb.piles = [PlainCards.deck().slice(0, 3)]
	fight = _strike(tomb, 2, 8)
	assert(fight.energy == tomb.energy + 1 and fight.pending_draws == 2)
	fight = Rules.draw_from_file(Rules.draw_from_file(fight, 0), 0)
	assert(fight.hand.size() == 2 and fight.pending_draws == 0)
	assert(_strike(fight, 0).energy == fight.energy - 1)
	var options := Gates.kill_options_for_encounters({138: 2})
	assert(options.size() == 1 and options[0].enemy_name == "도굴꾼")

	fight = Rules.start_battle([], 500, Catalog.create_encounter(139, rng, 3), 500)
	for hit in [12, 18, 24, 30]:
		var hp: int = fight.player_hp
		fight = Rules.end_turn(fight)
		assert(fight.player_hp == hp - hit)
	fight = Rules.start_battle([], 500, Catalog.create_encounter(140, rng, 3), 500)
	fight = Rules.end_turn(Rules.end_turn(fight))
	assert(fight.player_paralysis == 2 and fight.player_hp == 478)
	assert(Rules.end_turn(fight).player_hp == 439)

	fight = Rules.end_turn(Rules.start_battle([], 500, Catalog.create_encounter(141, rng, 3), 500))
	assert(fight.player_hp == 500 and fight.player_confusion == 2 and fight.enemies.size() == 3)
	assert(fight.enemies[0].action_index != 0 and fight.enemies[1].hp == 1)
	assert(Art.texture_for(fight.enemies[1]) != null)
	for removed in [0, 1, 2]:
		var current := fight.duplicate(true)
		for i in removed:
			current = _strike(current, i + 1)
		current.enemies[0].action_index = 0
		current = Rules.end_turn(current)
		assert(current.player_hp == 500 - 12 * (2 - removed))
		assert(current.enemies.size() == 3 and current.enemies.all(func(e): return e.hp > 0))
		assert(current.enemies[1].id != current.enemies[2].id)
		if removed > 0:
			assert(current.enemies[1].id != fight.enemies[1].id)
		current = _strike(current, 0)
		assert(current.status == "won" and current.enemies.all(func(e): return e.hp == 0))

	for id in [143, 152]:
		var guards := Catalog.create_encounter(id, rng, 3)
		var jackal := 0 if id == 143 else 1
		fight = Rules.start_battle([], 500, guards, 500)
		assert(fight.enemies[jackal].physical_block == 20 and fight.enemies[1 - jackal].physical_block == 0)
		fight = Rules.end_turn(fight)
		assert(fight.enemies[jackal].strength == 1 and fight.enemies[jackal].physical_block == 0)
		fight = Rules.end_turn(_strike(fight, 1 - jackal))
		assert(fight.enemies[jackal].strength == 1)
	for id in [160, 165]:
		fight = Rules.end_turn(Rules.start_battle([], 500, Catalog.create_encounter(id, rng, 3), 500))
		assert(fight.player_hp == 500 and fight.player_paralysis == 1)
		assert(fight.player_weak == 2 and fight.player_vulnerable == 2)
		fight.player_weak += 3
		fight = _strike(fight, 1 if id == 160 else 0)
		assert(fight.player_weak == 0 and fight.player_vulnerable == 0 and fight.player_paralysis == 1)
	for id in [151, 168]:
		var moths := Catalog.create_encounter(id, rng, 3)
		for enemy in moths.enemies:
			enemy.action_index = 2 if enemy.name == "분노의 나방" else 0
		fight = Rules.end_turn(Rules.start_battle([], 500, moths, 500))
		assert(fight.player_confusion == 1 and fight.player_hp == 486)
		assert(fight.enemies.all(func(e): return e.strength == 2))


# Cumulative expectation by intent, including forced openers and no-repeat draws.
func _check_debuff_curve() -> void:
	var singles := [Catalog.REGION_ONE_SINGLES, Catalog.REGION_TWO_SINGLES, Catalog.REGION_THREE_SINGLES]
	var pairs := [Catalog.REGION_ONE_PAIR_IDS, Catalog.REGION_TWO_PAIR_IDS, Catalog.REGION_THREE_PAIR_IDS]
	# Expected first three turns, in units of 1/24, in StatusRules.DEBUFFS order.
	var opening := [[17, 18, 8, 0, 0], [18.4, 17.6, 13.6, 4, 6], [26, 24, 14, 10, 10]]
	for resistance in 3:
		var previous := {}
		for r in 3:
			var curve := {}
			for id in singles[r] + pairs[r]:
				var weight: float = 0.5 / (singles[r].size() if id in singles[r] else pairs[r].size())
				for enemy in Catalog.encounter_blueprints(id):
					var actions: Array = enemy.actions
					for i in actions.size():
						var action: Dictionary = actions[i]
						for kind in Rules.StatusRules.DEBUFFS:
							var amount := int(action.get("player_" + kind + "_gain", 0)) - resistance
							if amount <= 0:
								continue
							var p := float(i == enemy.opening_action_index) if enemy.has("opening_action_index") else 1.0 / actions.size()
							var total := 0.0
							for turn in 12:
								if action.get("cycle", false):
									p = float(turn % actions.size() == i)
								total += p * amount * weight
								var key := "%s-%d" % [kind, turn]
								curve[key] = curve.get(key, 0.0) + total
								if not action.get("cycle", false) and actions.size() > 1:
									p = (1.0 - p) / (actions.size() - 1)
			if resistance == 0:
				for i in Rules.StatusRules.DEBUFFS.size():
					var key := "%s-2" % Rules.StatusRules.DEBUFFS[i]
					assert(is_equal_approx(curve.get(key, 0.0) * 24.0, float(opening[r][i])))
			for key in previous:
				# With five pair candidates, these two cumulative curves cross.
				var delta: float = curve.get(key, 0.0) - previous[key]
				var gaps := {
					1: {"vulnerable-1": 24, "vulnerable-2": 6, "vulnerable-4": 30, "vulnerable-5": 12,
						"vulnerable-7": 36, "vulnerable-8": 18, "vulnerable-10": 42, "vulnerable-11": 24},
					2: {"corrosion-1": 16, "corrosion-4": 10, "corrosion-7": 4},
				}
				if resistance == 0 and gaps[r].has(key):
					assert(is_equal_approx(delta * 360.0, -float(gaps[r][key])))
				else:
					assert(delta >= -0.000001, "Region %d, resistance %d, %s" % [r + 1, resistance, key])
			previous = curve
