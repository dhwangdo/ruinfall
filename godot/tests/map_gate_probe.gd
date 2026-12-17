extends SceneTree

const MapRules = preload("res://scripts/map_rules.gd")
const GateRules = preload("res://scripts/map_gate_rules.gd")
const BattleSetup = preload("res://scripts/battle_setup.gd")
const EnemyCatalog = preload("res://scripts/enemy_catalog.gd")
const MapTravel = preload("res://scripts/map_travel.gd")


func _initialize() -> void:
	# 1. Verify non-bridge gate placement & full 8-way connectivity with ALL gates closed across 5 seeds x 3 regions.
	var total_gates := 0
	var total_enemies := 0
	for raw_seed in [101, 2026, 7777, 42424, 98765]:
		var seed_val: int = int(raw_seed)
		var map_data := MapRules.create_empty_map(seed_val)
		for raw_region in [1, 2, 3]:
			var region: int = int(raw_region)
			MapRules.generate_region(map_data, region, seed_val)
			var start_y := region * MapRules.REGION_STRIDE
			var end_y := start_y + MapRules.REGION_HEIGHT - 1
			var enemy_counts := {}
			for cell: Vector2i in map_data.enemy_encounters:
				if cell.y < start_y or cell.y > end_y:
					continue
				var encounter := EnemyCatalog.create_encounter(int(map_data.enemy_encounters[cell]))
				for enemy in encounter.get("enemies", [encounter]):
					enemy_counts[enemy.name] = int(enemy_counts.get(enemy.name, 0)) + 1
			var gates_in_region: Dictionary = {}
			var gate_targets := {}
			var gates: Dictionary = map_data.get("gates", {})
			for raw_pos in gates.keys():
				var gpos: Vector2i = raw_pos
				if gpos.y >= start_y and gpos.y <= end_y:
					gates_in_region[gpos] = gates[raw_pos]
					assert(not map_data.get("enemy_positions", []).has(gpos), "Enemy duplicated on gate")
					var opts: Array = (gates[raw_pos] as Dictionary).get("options", [])
					assert(opts.size() == 1 and opts[0].kind == "proof_kill_enemy", "Gate must have one kill condition")
					assert(int(enemy_counts.get(opts[0].enemy_name, 0)) >= opts[0].threshold, "The required enemies must spawn in this region")
					assert(not gate_targets.has(opts[0].enemy_name), "Gate targets must be unique within a region")
					gate_targets[opts[0].enemy_name] = true
			var region_enemies := 0
			for raw_ep in map_data.get("enemy_positions", []):
				var ep: Vector2i = raw_ep
				if ep.y >= start_y and ep.y <= end_y:
					region_enemies += 1
			total_gates += gates_in_region.size()
			total_enemies += region_enemies
			var min_gates := 4
			var max_gates := 6
			assert(gates_in_region.size() >= min_gates and gates_in_region.size() <= max_gates,
				"Expected %d–%d gates in region %d seed %d, got %d" % [min_gates, max_gates, region, seed_val, gates_in_region.size()])

			# Compare 8-way tile reachability WITH gates open vs WITH all gates closed!
			var walkable: Dictionary = map_data["walkable"]
			var all_region_walkable: Dictionary = {}
			for raw_cell in walkable.keys():
				var cell: Vector2i = raw_cell
				if cell.y >= start_y and cell.y <= end_y and MapRules.is_walkable(map_data, cell):
					all_region_walkable[cell] = true
			var start_cell := Vector2i(MapRules.START.x, start_y)
			if not all_region_walkable.has(start_cell):
				start_cell = Vector2i(MapRules.START.x, start_y + MapRules.REGION_HEIGHT / 2)
			var open_vis := _bfs_reachable(all_region_walkable, {}, start_cell)
			var closed_vis := _bfs_reachable(all_region_walkable, gates_in_region, start_cell)
			for portal: Vector2i in map_data.portal_positions:
				if MapRules.region_index_at(portal) == region:
					assert(closed_vis.has(portal + Vector2i.UP), "Portal approach blocked by facilities")
			assert(closed_vis.size() == open_vis.size() - gates_in_region.size(),
				"Gates disconnected reachable tiles in seed %d region %d: closed=%d open=%d gates=%d" % [
					seed_val, region, closed_vis.size(), open_vis.size(), gates_in_region.size()])

	# 2. Verify inventory-only card submission, proof checks, and stacked debts.
	var run_state := {
		"gold": 100,
		"player_hp": 10,
		"max_hp": 70,
		"region_battle_wins": 3,
		"active_deck_id": "d1",
		"owned_decks": [{
			"id": "d1",
			"capacity": 30,
			"editions": ["quickHammer"],
			"cards": [
				{"id": 1, "name": "초월", "rarity": "rare", "description": "무적을 2 얻습니다."},
				{"id": 2, "name": "던지기", "rarity": "special", "effect": "dice_throw", "description": "10 주사위를 얻습니다.", "stickers": ["moonstone"]},
				{"id": 3, "name": "운 시험", "rarity": "special", "effect": "dice_luck_test", "description": "주사위를 2개 얻습니다."},
			],
		}],
		"deck": [],
		"inventory_cards": [
			{"id": 50, "name": "소원", "rarity": "rare", "stickers": ["bookmark"]},
			{"id": 51, "name": "잽", "rarity": "basic", "stickers": ["moonstone"]},
		],
		"gate_next_battle_debuffs": 0,
		"gate_next_battle_enemy_strength": 0,
		"gate_vision_penalty": 0,
	}
	# HP cost must not kill player (10 HP cannot pay 10 HP).
	assert(not bool(GateRules.evaluate_option(run_state, {"category": "currency", "kind": "hp", "amount": 10})["ok"]))
	assert(bool(GateRules.evaluate_option(run_state, {"category": "currency", "kind": "hp", "amount": 9})["ok"]))
	# Proof <= 10 HP succeeds with zero consumption.
	assert(bool(GateRules.evaluate_option(run_state, {"category": "proof", "kind": "proof_low_hp", "threshold": 10})["ok"]))
	assert(GateRules.apply_option(run_state, {"category": "proof", "kind": "proof_low_hp", "threshold": 10}))
	assert(int(run_state["player_hp"]) == 10)
	# Retired card payments are replaced on load and cannot consume cards.
	var retired := [{"kind": "inv_rare_card"}, {"kind": "inv_sticker_card"}, {"kind": "inv_specific_sticker_card"}]
	var gate := {"opened": false, "options": retired}
	GateRules.normalize_closed_gate_costs({"gates": {Vector2i.ZERO: gate}})
	assert(gate.options.size() == 3)
	for option in gate.options:
		assert(not option.kind.begins_with("inv_"))
	for option in retired:
		assert(not GateRules.apply_option(run_state, option))
	assert(run_state.inventory_cards.size() == 2)
	# Debt stacking & enemy strength.
	assert(GateRules.apply_option(run_state, {"category": "debt", "kind": "debt_enemy_strength", "amount": 3}))
	assert(GateRules.apply_option(run_state, {"category": "debt", "kind": "debt_enemy_strength", "amount": 4}))
	assert(int(run_state["gate_next_battle_enemy_strength"]) == 7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var prep := BattleSetup.prepare_encounter(EnemyCatalog.create_encounter(25, rng), 0, 7)
	assert(int(prep.encounter.enemies[0].strength) == 7)
	var debuff_trial := {"category": "trial", "kind": "debt_random_debuff", "amount": 2}
	assert(GateRules.apply_option(run_state, debuff_trial) and GateRules.apply_option(run_state, debuff_trial))
	assert(run_state.gate_next_battle_debuffs == 2)

	# 3. Verify reveal_visible with radius 1 reveals only immediate 3x3 neighborhood.
	var tiny_map := MapRules.create_empty_map(123)
	for y in range(20, 27):
		for x in range(100, 107):
			tiny_map["walkable"][Vector2i(x, y)] = true
	MapRules.reveal_visible(tiny_map, Vector2i(103, 23), 1)
	assert(tiny_map["visible_now"].size() == 9, "Radius 1 on open floor should reveal exact 3x3 = 9 tiles")

	print("PASS: gates=%d enemies=%d (ratio=%.1f%%), single reachable kill conditions, 100%% connectivity with all gates closed, rules and vision verified" % [
		total_gates, total_enemies, 100.0 * float(total_gates) / float(total_gates + total_enemies)
	])
	quit(0)


func _bfs_reachable(walkable: Dictionary, blocked: Dictionary, start_cell: Vector2i) -> Dictionary:
	var visited: Dictionary = {start_cell: true}
	var q: Array[Vector2i] = [start_cell]
	var qi := 0
	while qi < q.size():
		var cur := q[qi]
		qi += 1
		for dir in MapRules.MOVE_EIGHT_DIRECTIONS:
			var nxt: Vector2i = cur + dir
			if walkable.has(nxt) and not blocked.has(nxt) and not visited.has(nxt):
				visited[nxt] = true
				q.append(nxt)
	return visited
