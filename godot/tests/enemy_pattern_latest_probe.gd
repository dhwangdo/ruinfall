extends SceneTree

const Catalog = preload("res://scripts/enemy_catalog.gd")
const Rules = preload("res://scripts/battle_rules.gd")
const Art = preload("res://scripts/enemy_tile_art.gd")
const Codex = preload("res://scripts/map_debug_enemy_codex.gd")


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
	assert(rat.actions[2].damage == 6 and rat.actions[2].player_vulnerable_gain == 1)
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
	var puppeteer: Dictionary = puppet_encounter.enemies[1]
	assert(puppeteer.name == "인형술사" and puppeteer.hp == 6 and puppeteer.max_hp == 6)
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
			assert(enemy.actions[2].strength_gain == 3)
			assert(enemy.actions.all(func(action): return action.random_no_repeat))
			enemy.action_index = index
		var rat_battle := Rules.start_battle([], 70, trio, 70)
		var turn_view := {}
		rat_battle = Rules.end_turn(rat_battle, null, turn_view)
		assert(rat_battle.player_hp == 58)
		assert(rat_battle.enemies.map(func(enemy): return enemy.strength) == [0, 0, 3])
		assert(turn_view.steps.all(func(step): return not step.has("action_name")))
		for index in trio.enemies.size():
			assert(rat_battle.enemies[index].action_index != index)
	assert(Catalog.create_encounter(90, rng).enemies.all(func(enemy): return enemy.actions[0].damage == 5))
	for entry in Codex.get_entries():
		assert(entry.encounter_index != 22)
		for group in entry.enemies:
			assert(group.enemy.actions.all(func(action): return not action.has("name")))
	print("PASS: region-one damage, strength, healing, independent rat patterns, wisp cycle and unnamed actions")
	quit()
