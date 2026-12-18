extends RefCounted

class_name PortBattleRules

const CardUse = preload("res://scripts/card_use.gd")
const StatusRules = preload("res://scripts/battle_status_rules.gd")
const DiceRules = preload("res://scripts/battle_dice_rules.gd")
const Bless = preload("res://scripts/blessing_battle.gd")

const STARTING_ENERGY := 3
const CARDS_PER_FILE := 5
const ECLIPSE_DRAWS := 4
const MAX_OBSIDIAN_FORGES := CardUse.MAX_OBSIDIAN_FORGES
const EnemyCatalog = preload("res://scripts/enemy_catalog.gd")
const CardCatalog = preload("res://scripts/card_catalog.gd")
const DeckEditions = preload("res://scripts/deck_editions.gd")
const SolitaireRules = preload("res://scripts/solitaire_rules.gd")


static func start_battle(deck: Array, player_hp: int, encounter: Dictionary = {}, max_player_hp: int = -1,
		deck_editions: Array = [], deck_capacity: int = -1, initial_draw_view: Variant = null,
		supplied_seed: int = -1, defer_opening_draw: bool = false, confiscation_view: Variant = null,
		inventory_cards: Array = [], run: Dictionary = {}) -> Dictionary:
	var random := RandomNumberGenerator.new()
	if supplied_seed >= 0:
		random.seed = supplied_seed
	else:
		random.randomize()
	var battle_seed := supplied_seed if supplied_seed >= 0 else int(random.randi())
	var cards: Array = deck.duplicate(true)
	# Deal innate cards separately so they never replace a normal file draw.
	var innate_hand: Array = []
	for index in range(cards.size() - 1, -1, -1):
		if cards[index].get("innate", false):
			var innate: Dictionary = cards.pop_at(index)
			innate["revealed"] = true
			innate_hand.push_front(innate)
	var editions := DeckEditions.active_ids(deck_editions)
	var cards_per_file := 4 if editions.has("fantastic") else CARDS_PER_FILE
	var quick_hammer_forged := 0
	for _attempt in range(2 * DeckEditions.tier(editions, "quickHammer")):
		if _apply_quick_hammer(cards, random):
			quick_hammer_forged += 1
	var talisman_strength := 0
	var talisman_agility := 0
	for card in cards:
		CardUse.mode(card)
		if str(card.get("effect", "")) in ["wolf_talisman", "beetle_talisman"]:
			talisman_strength += int(card.get("value", 1))
		if str(card.get("effect", "")) in ["turtle_talisman", "beetle_talisman"]:
			talisman_agility += int(card.get("value", 1))
	_shuffle(cards, random)
	var pile_count := ceili(float(maxi(deck_capacity, cards.size())) / cards_per_file)
	if not innate_hand.is_empty():
		pile_count = maxi(1, pile_count)
	var piles: Array = []
	for pile_index in range(pile_count):
		piles.append([])
	for card_index in range(cards.size()):
		var pile_index := mini(int(card_index / cards_per_file), pile_count - 1)
		cards[card_index]["revealed"] = false
		piles[pile_index].append(cards[card_index])
	for pile in piles:
		_reveal_file_top(pile)

	var enemy := encounter.duplicate(true) if not encounter.is_empty() else EnemyCatalog.create_encounter(1, random)
	var enemies: Array = enemy.get("enemies", [enemy]).duplicate(true)
	if enemies.is_empty():
		enemies.append(EnemyCatalog.create_encounter(1, random))
	var primary_index := 0
	for index in enemies.size():
		if enemies[index].get("is_boss", false):
			primary_index = index
			break
	if editions.has("ambush"):
		for target in enemies:
			if int(target.get("hp", 0)) > 0:
				target["vulnerable"] = int(target.get("vulnerable", 0)) + 1
	var primary_enemy: Dictionary = enemies[primary_index]
	var state := {
		"enemies": enemies,
		"target_enemy_index": primary_index,
		"enemy_name": str(primary_enemy.get("name", "적")),
		"enemy_hp": int(primary_enemy.get("hp", 24)),
		"enemy_max_hp": int(primary_enemy.get("max_hp", primary_enemy.get("hp", 24))),
		"enemy_strength": int(primary_enemy.get("strength", 0)),
		"enemy_vulnerable": int(primary_enemy.get("vulnerable", 0)),
		"enemy_weak": int(primary_enemy.get("weak", 0)),
		"enemy_hand_strength_gain": int(primary_enemy.get("hand_strength_gain", 0)),
		"enemy_empty_energy_strength_gain": int(primary_enemy.get("empty_energy_strength_gain", 0)),
		"enemy_powder": int(primary_enemy.get("powder", 0)),
		"enemy_physical_block": int(primary_enemy.get("physical_block", 0)),
		"enemy_boon": int(primary_enemy.get("boon", 0)),
		"enemy_thorns": int(primary_enemy.get("thorns", 0)),
		"enemy_sturdy_threshold": int(primary_enemy.get("sturdy_threshold", 0)),
		"enemy_quickness_ready": bool(primary_enemy.get("quickness_ready", false)),
		"enemy_berserk": int(primary_enemy.get("berserk", 0)),
		"enemy_first_action_completed": bool(primary_enemy.get("first_action_completed", false)),
		"enemy_stunned": bool(primary_enemy.get("stunned", false)),
		"enemy_solitaire_hit_bonus": int(primary_enemy.get("solitaire_hit_bonus", 0)),
		"enemy_solitaire_hit_bonus_stacks": int(primary_enemy.get("solitaire_hit_bonus_stacks", 0)),
		"enemy_is_boss": bool(primary_enemy.get("is_boss", false)),
		"tutorial_skip_enabled": bool(primary_enemy.get("tutorial_skip_enabled", false)),
		"acted_this_turn": false,
		"idle_turn_streak": 0,
		"enemy_actions": primary_enemy.get("actions", []).duplicate(true),
		"enemy_action_index": int(primary_enemy.get("action_index", 0)),
		"enemy_attack": 0,
		"enemy_intent": "",
		"enemy_trait": str(primary_enemy.get("trait", "")),
		"battle_seed": battle_seed,
		"player_hp": player_hp,
		"max_player_hp": maxi(player_hp, max_player_hp) if max_player_hp >= 0 else player_hp,
		"player_block": 0,
		"agility": talisman_agility,
		"player_corrosion": 0,
		"player_paralysis": 0,
		"player_confusion": 0,
		"magic_resistance": 0,
		"pending_magic_resistance_loss": 0,
		"cards_played_this_turn": 0,
		"pending_after_play_card_id": -1,
		"player_weak": 0,
		"player_vulnerable": 0,
		"player_invulnerability_turns": 0,
		"energy": STARTING_ENERGY,
		"max_energy": STARTING_ENERGY,
		"stars": 0,
		"temporary_solitaire_actions": 2 + DeckEditions.tier(editions, "firstSolitaire"),
		"strength": talisman_strength,
		"pending_strength_loss": 0,
		"radiance_played_this_turn": 0,
		"turn": 1,
		"opening_draw_pending": defer_opening_draw,
		"piles": piles,
		"cards_per_file": cards_per_file,
		"deck_editions": editions,
		"recycle_used": false,
		"deck_capacity": deck_capacity,
		"hand": [],
		"discard": [],
		"exhausted": [],
		"active_rule_cards": [],
		"pending_draws": 0,
		"pending_pile_draw_count": 0,
		"pending_entire_file_draws": 0,
		"pending_foresight_draws": 0,
		"pending_battery_energy": 0,
		"pending_extra_turns": 0,
		"pending_radiance": [],
		"pending_iron_song": [],
		"random_draw_sequence": 0,
		"reshuffle_count": 0,
		# Generated hand cards must not collide with the -1 "no card" sentinel.
		"next_generated_card_id": 2000000000,
		"forge_count": quick_hammer_forged,
		"discard_count": 0,
		"toxic_slime_added": false,
		"pending_summoners": [],
		"repeat_next_attack": false,
		"repeat_next_attack_count": 0,
		"double_next_attack_damage": false,
		"next_card_echo_triggers": 0,
		"leo_repeats": 0,
		"dice": [],
		"pending_play_card_id": -1,
		"pending_discard_count": 0,
		"pending_pile_operation": "",
		"pending_pile_operation_count": 0,
		"status": "playing",
		"message": "각 파일의 맨 위 카드를 손패로 가져왔습니다.",
	}
	if not inventory_cards.is_empty() and deck.any(func(c): return c.get("effect") == "smuggle"):
		state["smuggle_pool"] = inventory_cards.duplicate(true)
	state["energy"] = maxi(0, int(state["max_energy"]) - _enemy_energy_recovery_penalty(state["enemies"]))
	var base_energy := int(state.energy)
	state["energy"] += DeckEditions.tier(editions, "gambit")
	var setup_random := RandomNumberGenerator.new()
	setup_random.seed = int(state["battle_seed"])
	state["hand"].append_array(innate_hand)
	Bless.setup(state, run, base_energy)
	_load_enemy_aliases(state)
	if state.has("meteor_target"):
		_blessing_hits(state)
		if state.status != "playing":
			return state
	_add_encounter_start_cards(state)
	_confiscate_rare_cards(state, setup_random, confiscation_view)
	_queue_full_files(state)
	_prepare_enemy_pile_seals(state, setup_random)
	_apply_enemy_turn_start(state)
	if defer_opening_draw:
		sync_hand_stats(state)
		state["message"] = "첫 손패를 뽑기 전에 솔리테어 행동을 할 수 있습니다."
		_refresh_enemy_intent(state)
	else:
		_resolve_opening_draw(state, initial_draw_view)
	return _jackpot(state)


static func _blessing_draws(state: Dictionary, count: int) -> void:
	if count <= 0:
		return
	var available := _available_draw_card_count(state)
	if has_pending_hand_draw(state):
		state.deferred_blessing_draws = int(state.get("deferred_blessing_draws", 0)) + count
	else:
		state.pending_draws = mini(available, int(state.get("pending_draws", 0)) + count)


static func _turn_blessings(state: Dictionary, opening: bool, view: Variant) -> void:
	var ids: Array = state.get("blessings", [])
	if ids.is_empty():
		return
	var draws := int(ids.has("insight")) + int(ids.has("alignment")) + int(state.get("deferred_blessing_draws", 0))
	state.erase("deferred_blessing_draws")
	var random_count := int(ids.has("eye")) + int(ids.has("compact")) + int(ids.has("contract"))
	if opening:
		random_count += 2 * int(ids.has("prepared"))
		if ids.has("lucky"):
			DiceRules.gain_die(state, 20, view)
		DiceRules.gain_dice(state, int(ids.has("laplace")) + 2 * int(ids.has("ammo")), view)
	if ids.has("whim"):
		var face := DiceRules.gain_die(state, -1, view)
		if int(face.value) % 2 == 0:
			draws += 1
		else:
			state.energy += 1
	if ids.has("void"):
		for card in Bless.tokens(state):
			_add_drawn_card(state, card)
	if random_count > 0:
		_draw_random_cards(state, random_count)
		state.pending_draws = mini(state.pending_draws, _available_draw_card_count(state))
	_blessing_draws(state, draws)
	if state.has("ammo_hits"):
		_blessing_hits(state, view)
	sync_hand_stats(state)


static func _blessing_hits(state: Dictionary, view: Variant = null) -> void:
	if state.has("meteor_target"):
		var index := int(state.meteor_target)
		state.erase("meteor_target")
		var enemy: Dictionary = state.enemies[index]
		var blocked := mini(int(enemy.get("physical_block", 0)), 50)
		enemy.physical_block = int(enemy.get("physical_block", 0)) - blocked
		var damage := mini(50 - blocked, enemy.hp)
		enemy.hp -= damage
		_record_enemy_hit(state, view, index, enemy, damage)
		_check_enemy_half_hp_passive(state, index)
		_load_enemy_aliases(state)
	for face in state.get("ammo_hits", []):
		_apply_direct_damage(state, face, view)
	state.erase("ammo_hits")
	_resolve_enemy_death_effects(state, view)
	_ensure_living_target(state)
	if _resolve_lethal_damage(state):
		state.status = "lost"
	elif _all_enemies_defeated(state):
		state.status = "won"
		state.pending_draws = 0


static func _last_card(state: Dictionary) -> void:
	if state.hand.is_empty() and state.get("blessings", []).has("last") and not state.get("last_used", false):
		state.last_used = true
		_blessing_draws(state, 3)


# Reserve the seven cards before resolving any draws. Resume after player choices.
static func _queue_full_files(state: Dictionary) -> void:
	if not state.get("blessings", []).has("jackpot"):
		return
	for pile in state.piles:
		if pile.size() == SolitaireRules.MAX_FILE_HEIGHT:
			var stacked: Array = pile.duplicate()
			stacked.reverse()
			state.get_or_add("jackpot_queue", []).append_array(stacked)
			pile.clear()
	if state.has("jackpot_queue"):
		state.pending_draws = mini(int(state.get("pending_draws", 0)), _available_draw_card_count(state))

static func _jackpot(state: Dictionary) -> Dictionary:
	if has_pending_hand_draw(state) or state.get("resolving_jackpot", false) or not state.has("jackpot_queue"):
		return state
	while not state.jackpot_queue.is_empty() and state.status == "playing":
		if _has_pending_file_draw(state) or state.pending_pile_operation != "" or state.get("pending_smuggle", 0) > 0:
			return state
		var card: Dictionary = state.jackpot_queue.pop_front()
		card.revealed = true
		if not CardUse.is_playable(card) or not has_play_resources(state, card) or StatusRules.card_limit_reached(state):
			state.hand.append(card)
			continue
		_ensure_living_target(state)
		state.resolving_jackpot = true
		state.hand.append(card)

		state = _resolve_card_play(state, card.id)
		state.erase("resolving_jackpot")

	state.erase("jackpot_queue")
	state.message = "잭팟! " + str(state.message)
	return state


static func draw_opening_hand(state: Dictionary, draw_view: Variant = null) -> Dictionary:
	if state.get("status") != "playing" or not bool(state.get("opening_draw_pending", false)):
		return state
	var next: Dictionary = state.duplicate(true)
	_resolve_opening_draw(next, draw_view)
	return _jackpot(next)


static func has_pending_hand_draw(state: Dictionary) -> bool:
	return bool(state.get("opening_draw_pending", false)) or state.has("refill_draw_files")


static func draw_refilled_hand(state: Dictionary, draw_view: Variant = null) -> Dictionary:
	if state.get("status") != "playing" or not state.has("refill_draw_files"):
		return state
	var next: Dictionary = state.duplicate(true)
	var file_indexes: Array[int] = next["refill_draw_files"]
	next.erase("refill_draw_files")
	if next.deck_editions.has("eclipse"):
		if _begin_eclipse_draw(next, draw_view, false):
			return next
	else:
		_draw_from_file_indexes(next, file_indexes, draw_view)
	_complete_turn_draw(next, int(next.get("target_enemy_index", 0)), draw_view)
	return _jackpot(next)


static func _resolve_opening_draw(state: Dictionary, draw_view: Variant) -> void:
	state["opening_draw_pending"] = false
	if state.get("blessings", []).has("void"):
		state.empty_before_draw = state.piles.count([])
	if state.deck_editions.has("eclipse"):
		if _begin_eclipse_draw(state, draw_view, true):
			return
	else:
		_draw_from_files(state, draw_view)
	_finish_opening_draw(state, draw_view)


static func _finish_opening_draw(state: Dictionary, draw_view: Variant) -> void:
	var editions: Array = state.get("deck_editions", [])
	var gambit := DeckEditions.tier(editions, "gambit")
	if gambit > 0:
		_draw_random_cards(state, 2 * gambit)
	if editions.has("openingRoll"):
		DiceRules.gain_dice(state, 3, draw_view)
		DiceRules.discard_lowest(state)
	if editions.has("bigPocket"):
		DiceRules.gain_dice(state, 3, draw_view)
	if editions.has("arcana"):
		DiceRules.gain_dice(state, 5, draw_view)
	_turn_blessings(state, true, draw_view)
	_prepare_enemy_discard_targets(state)
	_add_enemy_intent_tokens_to_files(state)
	_refresh_enemy_intent(state)


static func select_enemy_target(state: Dictionary, enemy_index: int) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	sync_hand_stats(next)
	var enemies: Array = next.get("enemies", [])
	if enemy_index < 0 or enemy_index >= enemies.size() or int(enemies[enemy_index].get("hp", 0)) <= 0:
		return next
	next["target_enemy_index"] = enemy_index
	_load_enemy_aliases(next, enemy_index)
	_refresh_enemy_intent(next)
	return next


static func _load_enemy_aliases(state: Dictionary, enemy_index: int = -1) -> void:
	var enemies: Array = state.get("enemies", [])
	if enemies.is_empty():
		return
	var index := int(state.get("target_enemy_index", 0)) if enemy_index < 0 else enemy_index
	index = clampi(index, 0, enemies.size() - 1)
	state["target_enemy_index"] = index
	var enemy: Dictionary = enemies[index]
	state["enemy_name"] = str(enemy.get("name", "적"))
	state["enemy_hp"] = int(enemy.get("hp", 0))
	state["enemy_max_hp"] = int(enemy.get("max_hp", enemy.get("hp", 0)))
	state["enemy_strength"] = int(enemy.get("strength", 0))
	state["enemy_vulnerable"] = int(enemy.get("vulnerable", 0))
	state["enemy_weak"] = int(enemy.get("weak", 0))
	state["enemy_hand_strength_gain"] = int(enemy.get("hand_strength_gain", 0))
	state["enemy_empty_energy_strength_gain"] = int(enemy.get("empty_energy_strength_gain", 0))
	state["enemy_powder"] = int(enemy.get("powder", 0))
	state["enemy_physical_block"] = int(enemy.get("physical_block", 0))
	state["enemy_boon"] = int(enemy.get("boon", 0))
	state["enemy_thorns"] = int(enemy.get("thorns", 0))
	state["enemy_sturdy_threshold"] = int(enemy.get("sturdy_threshold", 0))
	state["enemy_quickness_ready"] = bool(enemy.get("quickness_ready", false))
	state["enemy_berserk"] = int(enemy.get("berserk", 0))
	state["enemy_first_action_completed"] = bool(enemy.get("first_action_completed", false))
	state["enemy_stunned"] = bool(enemy.get("stunned", false))
	state["enemy_solitaire_hit_bonus"] = int(enemy.get("solitaire_hit_bonus", 0))
	state["enemy_solitaire_hit_bonus_stacks"] = int(enemy.get("solitaire_hit_bonus_stacks", 0))
	state["enemy_is_boss"] = bool(enemy.get("is_boss", false))
	state["enemy_actions"] = enemy.get("actions", []).duplicate(true)
	state["enemy_action_index"] = int(enemy.get("action_index", 0))
	state["enemy_trait"] = str(enemy.get("trait", ""))


static func _save_enemy_aliases(state: Dictionary) -> void:
	var enemies: Array = state.get("enemies", [])
	var index := int(state.get("target_enemy_index", 0))
	if index < 0 or index >= enemies.size():
		return
	var enemy: Dictionary = enemies[index]
	enemy["hp"] = int(state.get("enemy_hp", enemy.get("hp", 0)))
	enemy["max_hp"] = int(state.get("enemy_max_hp", enemy.get("max_hp", enemy.get("hp", 0))))
	enemy["strength"] = int(state.get("enemy_strength", enemy.get("strength", 0)))
	enemy["vulnerable"] = int(state.get("enemy_vulnerable", enemy.get("vulnerable", 0)))
	enemy["weak"] = int(state.get("enemy_weak", enemy.get("weak", 0)))
	if enemy.has("powder") or int(state.get("enemy_powder", 0)) != 0:
		enemy["powder"] = int(state.get("enemy_powder", enemy.get("powder", 0)))
	enemy["physical_block"] = int(state.get("enemy_physical_block", enemy.get("physical_block", 0)))
	enemy["boon"] = int(state.get("enemy_boon", enemy.get("boon", 0)))
	enemy["thorns"] = int(state.get("enemy_thorns", enemy.get("thorns", 0)))
	enemy["sturdy_threshold"] = int(state.get("enemy_sturdy_threshold", enemy.get("sturdy_threshold", 0)))
	enemy["quickness_ready"] = bool(state.get("enemy_quickness_ready", enemy.get("quickness_ready", false)))
	enemy["berserk"] = int(state.get("enemy_berserk", enemy.get("berserk", 0)))
	enemy["first_action_completed"] = bool(state.get("enemy_first_action_completed", enemy.get("first_action_completed", false)))
	enemy["stunned"] = bool(state.get("enemy_stunned", enemy.get("stunned", false)))
	enemy["solitaire_hit_bonus_stacks"] = int(state.get("enemy_solitaire_hit_bonus_stacks", enemy.get("solitaire_hit_bonus_stacks", 0)))
	enemy["action_index"] = int(state.get("enemy_action_index", enemy.get("action_index", 0)))
	enemy["actions"] = state.get("enemy_actions", enemy.get("actions", [])).duplicate(true)
	enemies[index] = enemy
	state["enemies"] = enemies


static func _all_enemies_defeated(state: Dictionary) -> bool:
	for enemy in state.get("enemies", []):
		if int(enemy.get("hp", 0)) > 0 and not enemy.get("treasure_jar", false) and not enemy.get("statue", false):
			return false
	return true


static func _ensure_living_target(state: Dictionary) -> void:
	var enemies: Array = state.get("enemies", [])
	var current := int(state.get("target_enemy_index", 0))
	if current >= 0 and current < enemies.size() and int(enemies[current].get("hp", 0)) > 0:
		return
	for index in range(enemies.size()):
		if int(enemies[index].get("hp", 0)) > 0:
			state["target_enemy_index"] = index
			_load_enemy_aliases(state, index)
			return


static func _retarget_random_living_enemy(state: Dictionary) -> void:
	var enemies: Array = state.get("enemies", [])
	var current := int(state.get("target_enemy_index", 0))
	if current >= 0 and current < enemies.size() and int(enemies[current].get("hp", 0)) > 0:
		_load_enemy_aliases(state, current)
		return
	var living: Array[int] = []
	for index in range(enemies.size()):
		if int(enemies[index].get("hp", 0)) > 0:
			living.append(index)
	if living.is_empty():
		return
	var random := RandomNumberGenerator.new()
	random.seed = int(state.get("battle_seed", 0)) + int(state.get("turn", 1)) * 104729 + 31337
	if state.has("retarget_random_state"):
		random.state = int(state["retarget_random_state"])
	var chosen := living[random.randi_range(0, living.size() - 1)]
	state["retarget_random_state"] = random.state
	state["target_enemy_index"] = chosen
	_load_enemy_aliases(state, chosen)


static func rapid_fire_stacks(state: Dictionary) -> int:
	return maxi(int(state.get("repeat_next_attack_count", 0)), 1 if bool(state.get("repeat_next_attack", false)) else 0)


static func _restore_enemy_target(state: Dictionary, preferred_index: int) -> void:
	var enemies: Array = state.get("enemies", [])
	if preferred_index >= 0 and preferred_index < enemies.size() and int(enemies[preferred_index].get("hp", 0)) > 0:
		state["target_enemy_index"] = preferred_index
		_load_enemy_aliases(state, preferred_index)
	else:
		_ensure_living_target(state)


static func has_play_resources(state: Dictionary, card: Dictionary) -> bool:
	return DiceRules.has_required_dice(state, card) \
		and (card.get("effect") != "smuggle" or not state.get("smuggle_pool", []).is_empty()) \
		and (card.get("effect") != "supernova" or int(state.get("stars", 0)) >= 3)


static func eridanus_remaining(state: Dictionary) -> int:
	for rule in state.get("active_rule_cards", []):
		if rule.get("effect") == "eridanus":
			return maxi(0, int(rule.value) - int(state.get("file_plays", 0)))
	return 0


static func playable_file_index(state: Dictionary, card_id: int) -> int:
	if eridanus_remaining(state) == 0 or has_pending_hand_draw(state):
		return -1
	for i in unsealed_file_indexes(state):
		var pile: Array = state.piles[i]
		if not pile.is_empty() and pile.back().get("revealed", false) and pile.back().id == card_id:
			return i
	return -1


static func play_source_card(state: Dictionary, card_id: int) -> Dictionary:
	var index := _hand_card_index(state.get("hand", []), card_id)
	if index >= 0:
		return state.hand[index]
	var file := playable_file_index(state, card_id)
	return state.piles[file].back() if file >= 0 else {}


static func play_card(state: Dictionary, card_id: int, play_view: Variant = null) -> Dictionary:
	if play_view is Dictionary:
		play_view["hits"] = []
		play_view.erase("dice_rolls")
		play_view.erase("resolved_message")
	var next: Dictionary = state.duplicate(true)
	sync_hand_stats(next)
	if next.get("status") != "playing":
		return next
	if has_pending_hand_draw(next):
		return _with_message(next, "카드를 먼저 뽑으세요.")
	if int(next.get("pending_smuggle", 0)) > 0:
		return next
	if int(next.get("pending_draws", 0)) > 0 or int(next.get("pending_pile_draw_count", 0)) > 0:
		return _with_message(next, "드로우할 파일을 먼저 선택하세요.")
	if int(next.get("pending_play_card_id", -1)) >= 0:
		return _with_message(next, "먼저 버릴 카드를 선택하거나 취소하세요.")
	if str(next.get("pending_pile_operation", "")) != "":
		return _with_message(next, "파일 하나를 선택해 카드 효과를 마무리하세요.")
	var card := play_source_card(next, card_id)
	if card.is_empty():
		return _with_message(next, "이 카드는 현재 사용할 수 없습니다.")
	if not CardUse.is_playable(card):
		return _with_message(next, "%s은(는) 사용할 수 없습니다." % str(card.get("name", "카드")))
	if StatusRules.card_limit_reached(next):
		return _with_message(next, "마비: 이번 턴에는 카드를 3장까지만 사용할 수 있습니다.")
	if not has_play_resources(next, card):
		return _with_message(next, "초신성: ★★★가 필요합니다.") if card.get("effect") == "supernova" else next
	if not can_pay_card_cost(next, card):
		return _with_message(next, "에너지가 부족합니다.")
	var from_file := _hand_card_index(next.hand, card_id) < 0
	var discard_cost := int(card.get("discard_cost", 0))
	if discard_cost > 0:
		if next.hand.size() - int(not from_file) < discard_cost:
			return _with_message(next, "버릴 카드 %d장이 필요합니다." % discard_cost)
		# Reserve the top card so a discard-triggered draw cannot take it.
		if from_file:
			var file := playable_file_index(next, card_id)
			next["reserved_file_play"] = {"file": file, "card": next.piles[file].pop_back()}
		next["pending_play_card_id"] = card_id
		next["pending_discard_count"] = discard_cost
		next["message"] = "%s: 손패에서 버릴 카드 %d장을 선택하세요." % [card.get("name", "카드"), discard_cost]
		return _auto_discard_if_forced(next, play_view)
	return _resolve_card_play(next, card_id, play_view)


static func choose_smuggled_card(state: Dictionary, card_id: int, play_view: Variant = null) -> Dictionary:
	if state.get("status") != "playing" or int(state.get("pending_smuggle", 0)) <= 0:
		return state
	var index := _hand_card_index(state.smuggle_pool, card_id)
	if index < 0:
		return state
	var next := state.duplicate(true)
	var borrowed: Dictionary = next.smuggle_pool.pop_at(index)
	borrowed.revealed = true
	next.hand.append(borrowed)
	next.pending_smuggle -= 1
	# Taking an inventory card is not a draw. Keep its ID for permanent consumption.
	next = _finish_card_effects(next, play_view)
	_refresh_enemy_intent(next)
	return next


static func discard_hand_card_for_pending_play(state: Dictionary, discarded_card_id: int,
		play_view: Variant = null) -> Dictionary:
	if play_view is Dictionary:
		play_view["hits"] = []
		play_view.erase("dice_rolls")
		play_view.erase("resolved_message")
	var next := _discard_hand_card_for_pending_play_once(state, discarded_card_id, play_view)
	return _auto_discard_if_forced(next, play_view)


static func _discard_hand_card_for_pending_play_once(state: Dictionary, discarded_card_id: int,
		play_view: Variant = null) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	sync_hand_stats(next)
	var pending_id := int(next.get("pending_play_card_id", -1))
	if pending_id < 0 or discarded_card_id == pending_id:
		return _with_message(next, "사용할 카드와 다른 카드를 선택하세요.")
	var discard_index := _hand_card_index(next["hand"], discarded_card_id)
	if discard_index < 0:
		return _with_message(next, "버릴 카드를 찾을 수 없습니다.")
	var source: Dictionary = next.get("reserved_file_play", {}).get("card", {})
	if source.is_empty():
		source = play_source_card(next, pending_id)
	if source.get("effect") == "true_discard":
		# Keep the original in the run until victory, even when discard triggers a draw.
		next.get_or_add("extracted_card_ids", {})[discarded_card_id] = true
	var discarded: Dictionary = next["hand"].pop_at(discard_index)
	var saeongjima_draws := _discard_card(next, discarded, true, true, true, play_view)
	if saeongjima_draws > 0:
		_draw_random_cards(next, saeongjima_draws)
	var remaining_discards := maxi(0, int(next.get("pending_discard_count", 1)) - 1)
	next["pending_discard_count"] = remaining_discards
	if remaining_discards > 0:
		next["message"] = "버릴 카드 %d장을 더 선택하세요." % remaining_discards
	if next["status"] != "playing":
		next["pending_play_card_id"] = -1
		next["pending_discard_count"] = 0
		return next
	if remaining_discards > 0:
		return next
	next["pending_play_card_id"] = -1
	return _resolve_card_play(next, pending_id, play_view)


static func _auto_discard_if_forced(state: Dictionary, play_view: Variant = null) -> Dictionary:
	var next := state
	while int(next.get("pending_play_card_id", -1)) >= 0:
		var pending_id := int(next["pending_play_card_id"])
		var eligible_ids: Array[int] = []
		for card in next.get("hand", []):
			var card_id := int(card.get("id", -1))
			if card_id != pending_id:
				eligible_ids.append(card_id)
		var required := maxi(0, int(next.get("pending_discard_count", 0)))
		if eligible_ids.size() > required:
			break
		if eligible_ids.is_empty():
			next = next.duplicate(true)
			next["pending_play_card_id"] = -1
			next["pending_discard_count"] = 0
			next = _resolve_card_play(next, pending_id, play_view)
			continue
		next = _discard_hand_card_for_pending_play_once(next, eligible_ids[0], play_view)
	return next


static func cancel_pending_play(state: Dictionary) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	sync_hand_stats(next)
	if int(next.get("pending_play_card_id", -1)) >= 0:
		if next.has("reserved_file_play"):
			var reserved: Dictionary = next.reserved_file_play
			next.piles[reserved.file].append(reserved.card)
			next.erase("reserved_file_play")
		next["pending_play_card_id"] = -1
		next["pending_discard_count"] = 0
		next["message"] = "카드 사용을 취소했습니다."
	return next


static func resolve_pile_operation(state: Dictionary, file_index: int, play_view: Variant = null) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	sync_hand_stats(next)
	var operation := str(next.get("pending_pile_operation", ""))
	if operation not in ["discardTop", "moveTopToBottom"]:
		return next
	var files: Array = next["piles"]
	if file_index < 0 or file_index >= files.size() or files[file_index].is_empty():
		return _with_message(next, "카드가 있는 파일을 선택하세요.")
	var card: Dictionary = files[file_index].pop_back()
	if operation == "discardTop":
		var saeongjima_draws := _discard_card(next, card, false, true, false, play_view)
		if saeongjima_draws > 0:
			_draw_random_cards(next, saeongjima_draws)
	else:
		card["revealed"] = true
		files[file_index].push_front(card)
	_reveal_file_top(files[file_index])
	next["pending_draws"] = mini(int(next.get("pending_draws", 0)), _available_draw_card_count(next))
	next["pending_pile_draw_count"] = mini(int(next.get("pending_pile_draw_count", 0)), _available_draw_card_count(next))
	var remaining_ops := maxi(0, int(next.get("pending_pile_operation_count", 1)) - 1)
	var has_pile_cards := false
	for pile in files:
		if not pile.is_empty():
			has_pile_cards = true
			break
	if remaining_ops > 0 and has_pile_cards:
		next["pending_pile_operation_count"] = remaining_ops
		next["message"] = "%d번 파일의 맨 위 카드를 %s했습니다. (남은 %d회)" % [
			file_index + 1,
			"버렸습니다" if operation == "discardTop" else "맨 밑으로 옮겼습니다",
			remaining_ops,
		]
		return _auto_resolve_forced_pile_discard(next, play_view)
	next["pending_pile_operation"] = ""
	next["pending_pile_operation_count"] = 0
	next["message"] = "%d번 파일의 맨 위 카드를 %s했습니다." % [
		file_index + 1,
		"버렸습니다" if operation == "discardTop" else "맨 밑으로 옮겼습니다",
	]
	return _finish_card_effects(next, play_view)


static func _has_pending_file_draw(state: Dictionary) -> bool:
	return int(state.get("pending_draws", 0)) > 0 or int(state.get("pending_pile_draw_count", 0)) > 0


static func can_draw_from_file(state: Dictionary, file_index: int) -> bool:
	if not _has_pending_file_draw(state):
		return false
	var files: Array = state.get("piles", [])
	if file_index < 0 or file_index >= files.size() or files[file_index].is_empty():
		return false
	return not sealed_file_indexes(state).has(file_index)


static func draw_from_file(state: Dictionary, file_index: int, play_view: Variant = null) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	if not _has_pending_file_draw(next):
		return next
	sync_hand_stats(next)
	var files: Array = next.get("piles", [])
	if file_index < 0 or file_index >= files.size():
		return _with_message(next, "드로우할 파일을 선택하세요.")
	if sealed_file_indexes(next).has(file_index):
		return _with_message(next, "봉인된 파일에서는 카드를 뽑을 수 없습니다.")
	var pile: Array = files[file_index]
	if pile.is_empty():
		return _with_message(next, "비어 있는 파일입니다. 다른 파일을 선택하세요.")
	var fixed_file_draw := int(next.get("pending_pile_draw_count", 0)) > 0
	var draws_to_take := int(next.get("pending_pile_draw_count", 0)) if fixed_file_draw else 1
	var drawn_count := 0
	for _draw_index in range(draws_to_take):
		if pile.is_empty():
			break
		_draw_from_file(next, pile)
		drawn_count += 1
	files[file_index] = pile
	next["piles"] = files
	if fixed_file_draw:
		var remaining_entire := maxi(0, int(next.get("pending_entire_file_draws", 0)) - 1)
		if remaining_entire > 0 and _available_draw_card_count(next) > 0:
			next["pending_entire_file_draws"] = remaining_entire
			next["pending_pile_draw_count"] = SolitaireRules.MAX_FILE_HEIGHT
		else:
			next["pending_entire_file_draws"] = 0
			next["pending_pile_draw_count"] = 0
	else:
		next["pending_draws"] = maxi(0, int(next.get("pending_draws", 0)) - 1)
	next["pending_draws"] = mini(int(next.get("pending_draws", 0)), _available_draw_card_count(next))
	if drawn_count == 0:
		next["pending_draws"] = 0
		next["pending_pile_draw_count"] = 0
		next["pending_entire_file_draws"] = 0
		next["message"] = "드로우할 카드가 없습니다."
	elif int(next.get("pending_entire_file_draws", 0)) > 0:
		next["message"] = "모두 뽑을 다음 파일을 선택하세요. (남은 %d회)" % int(next["pending_entire_file_draws"])
	elif int(next.get("pending_pile_draw_count", 0)) > 0:
		next["message"] = "선택한 파일에서 카드 %d장을 더 뽑으세요." % int(next["pending_pile_draw_count"])
	elif int(next.get("pending_draws", 0)) > 0:
		next["message"] = "다음 드로우 파일을 선택하세요. (남은 %d장)" % int(next["pending_draws"])
	else:
		next["message"] = "%d번 파일에서 %d장 드로우" % [file_index + 1, drawn_count]
	if next.has("eclipse_opening") and int(next.pending_draws) == 0:
		var opening := bool(next.eclipse_opening)
		next.erase("eclipse_opening")
		if opening:
			_finish_opening_draw(next, play_view)
		else:
			_complete_turn_draw(next, int(next.target_enemy_index), play_view)
	return _finish_card_effects(next, play_view)


static func move_hand_card_to_file(state: Dictionary, card_id: int, target_file: int) -> Dictionary:
	return move_cards_to_file(state, {"source": "hand", "card_id": card_id}, target_file)


static func move_top_between_files(state: Dictionary, source_file: int, target_file: int) -> Dictionary:
	var files: Array = state.get("piles", [])
	var card_index: int = files[source_file].size() - 1 if source_file >= 0 and source_file < files.size() else -1
	return move_cards_to_file(state, SolitaireRules.file_payload(state, source_file, card_index), target_file)


static func move_cards_to_file(state: Dictionary, payload: Dictionary, target_file: int) -> Dictionary:
	var error := SolitaireRules.move_error(state, payload, target_file)
	if error != "":
		return _with_message(state, error)
	var next: Dictionary = state.duplicate(true)
	sync_hand_stats(next)
	var files: Array = next["piles"]
	var moving: Array = SolitaireRules.source_cards(next, payload)
	var from_hand := str(payload.get("source", "")) == "hand"
	var star_cost := SolitaireRules.solitaire_star_cost(next, moving[0], from_hand)
	var uses_temporary_action := star_cost == 0 and int(next.get("temporary_solitaire_actions", 0)) > 0
	var target_card: Dictionary = files[target_file].back() if not files[target_file].is_empty() else {}
	var updated_target: Dictionary = target_card
	var consumes_target := false
	var forge_count := 0
	var placed: Array = []
	for moving_card in moving:
		# Every card uses the destination and discounts from BEFORE the move.
		var forge_probe: Dictionary = state.duplicate(false)
		var result := _resolve_forge_placement(forge_probe, moving_card, target_card)
		var card: Dictionary = result.get("card", moving_card)
		var applied := bool(result.get("applied", false))
		if applied:
			forge_count += 1
			consumes_target = consumes_target or bool(result.get("consumes_target", false))
			if str(moving_card.get("effect", "")) == "exchange":
				updated_target = result.get("target", target_card)
		if from_hand:
			card["revealed"] = true
		elif card.get("effect") == "kaleidoscope":
			CardCatalog.EventRules.reroll_on_move(next, card)
		placed.append(card)
	if from_hand:
		next["hand"].remove_at(_hand_card_index(next["hand"], int(payload["card_id"])))
	else:
		var source_file := int(payload["source_index"])
		files[source_file].resize(int(payload["card_index"]))
		_reveal_file_top(files[source_file])
	if consumes_target:
		_exhaust_card(next, files[target_file].pop_back())
	elif not target_card.is_empty():
		files[target_file][-1] = updated_target
	files[target_file].append_array(placed)
	_reveal_file_top(files[target_file])
	sync_hand_stats(next)
	next["forge_count"] = int(next.get("forge_count", 0)) + forge_count
	if uses_temporary_action:
		next["temporary_solitaire_actions"] = int(next["temporary_solitaire_actions"]) - 1
	else:
		next["stars"] = int(next["stars"]) - star_cost
	_apply_afterglow(next, 1 if uses_temporary_action else star_cost)
	_arm_solitaire_enemy_bonuses(next)
	next["acted_this_turn"] = true
	next["idle_turn_streak"] = 0
	next["message"] = "%d장을 %d번 파일로 옮겼습니다." % [moving.size(), target_file + 1]
	if forge_count > 0:
		next["message"] += " · %d장 재련" % forge_count
	if forge_count > 0 and next.get("blessings", []).has("spark") and not next.get("spark_used", false):
		next.spark_used = true
		next.energy += 1
		_blessing_draws(next, 2)
	if from_hand:
		_last_card(next)
		if next.get("blessings", []).has("exchange") and next.get("exchange_turn", 0) != next.turn:
			next.exchange_turn = next.turn
			_blessing_draws(next, 1)
	if files[target_file].size() == SolitaireRules.MAX_FILE_HEIGHT:
		_queue_full_files(next)
	return _jackpot(next)


static func _has_active_rule(state: Dictionary, effect: String) -> bool:
	for rule_card in state.get("active_rule_cards", []):
		if str(rule_card.get("effect", "")) == effect:
			return true
	return false


static func _resolve_forge_placement(state: Dictionary, moving_card: Dictionary, target_card: Dictionary) -> Dictionary:
	var target_cost := effective_card_cost(state, target_card) if target_card.has("cost") else 0
	if not CardUse.matches_forge_target(moving_card, target_card, target_cost):
		return {"applied": false, "card": moving_card, "target": target_card}
	if moving_card.get("effect") == "obsidian_dagger":
		var dagger := moving_card.duplicate(true)
		_add_obsidian_forge(dagger)
		state["forge_count"] = int(state.get("forge_count", 0)) + 1
		return {"applied": true, "card": dagger, "target": {}, "consumes_target": true}
	var forged_card := moving_card.duplicate(true)
	var updated_target := target_card.duplicate(true)
	if moving_card.get("effect") == "exchange":
		forged_card["base_cost"] = moving_card.get("base_cost", moving_card["cost"])
		updated_target["base_cost"] = target_card.get("base_cost", target_card["cost"])
		forged_card["cost"] = int(target_card["cost"])
		updated_target["cost"] = int(moving_card["cost"])
	forged_card["forged"] = true
	if str(forged_card.get("effect", "")) == "spinning_slash":
		forged_card["use_mode"] = "untargeted"
	state["forge_count"] = int(state.get("forge_count", 0)) + 1
	return {"applied": true, "card": forged_card, "target": updated_target}


static func _add_obsidian_forge(card: Dictionary) -> void:
	var completed: Array = card.get("forge_costs_completed", [])
	completed.append(completed.size() + 1)
	card["forge_costs_completed"] = completed
	card["forged"] = true


static func _apply_quick_hammer(cards: Array, random: RandomNumberGenerator) -> bool:
	var candidates: Array[int] = []
	for index in range(cards.size()):
		var card: Dictionary = cards[index]
		var effect := str(card.get("effect", ""))
		if bool(card.get("forged", false)) or effect == "exchange":
			continue
		if effect == "obsidian_dagger":
			if (card.get("forge_costs_completed", []) as Array).size() < MAX_OBSIDIAN_FORGES:
				candidates.append(index)
		elif card.has("forge_cost") or card.has("forge_costs") or card.has("forge_target_name") or bool(card.get("forge_any", false)):
			candidates.append(index)
	if candidates.is_empty():
		return false
	var selected: int = candidates[random.randi_range(0, candidates.size() - 1)]
	var forged_card: Dictionary = cards[selected]
	if str(forged_card.get("effect", "")) == "obsidian_dagger":
		_add_obsidian_forge(forged_card)
	else:
		forged_card["forged"] = true
		if str(forged_card.get("effect", "")) == "spinning_slash":
			forged_card["use_mode"] = "untargeted"
	return true


static func _incubate_eggs(state: Dictionary) -> void:
	for pile in state.piles:
		# The top card is uncovered. Lower cards can still be face down from the deal.
		for index in range(pile.size() - 1):
			var egg: Dictionary = pile[index]
			if egg.get("effect") != "egg" or not egg.get("revealed", false):
				continue
			egg.value += 1
			if egg.value >= CardCatalog.EGG_HATCH_TURNS:
				var hatched := CardCatalog.hatch_egg(egg.id, state.battle_seed)
				hatched.revealed = true
				if egg.get("token", false):
					hatched["token"] = true
				pile[index] = hatched
			if not egg.get("token", false):
				# Record progress even if the card leaves the piles later this battle.
				var updates: Dictionary = state.get_or_add("egg_updates", {})
				updates[egg.id] = egg.value


static func end_turn(state: Dictionary, draw_view: Variant = null, turn_view: Variant = null) -> Dictionary:
	if turn_view is Dictionary:
		turn_view.clear()
		turn_view["steps"] = []
	if draw_view is Dictionary:
		draw_view.clear()
	var next: Dictionary = state.duplicate(true)
	sync_hand_stats(next)
	if next.get("status") != "playing":
		return next
	if has_pending_hand_draw(next):
		return _with_message(next, "카드를 먼저 뽑으세요.")
	if int(next.get("pending_draws", 0)) > 0 or int(next.get("pending_pile_draw_count", 0)) > 0:
		return _with_message(next, "드로우할 파일을 먼저 선택하세요.")
	if int(next.get("pending_discard_count", 0)) > 0 or int(next.get("pending_play_card_id", -1)) >= 0:
		return _with_message(next, "먼저 버릴 카드를 선택하거나 취소하세요.")
	if int(next.get("pending_smuggle", 0)) > 0:
		return next
	_load_enemy_aliases(next)
	_save_enemy_aliases(next)
	if str(next.get("pending_pile_operation", "")) != "":
		return _with_message(next, "파일을 선택해 카드 효과를 마무리하세요.")
	if next.get("blessings", []).has("frenzy"):
		next.player_hp = maxi(0, next.player_hp - Bless.loss(next, 5 * int(next.energy), false))
		if _resolve_lethal_damage(next):
			next.status = "lost"
			next.defeat_reason = "폭주로 쓰러졌습니다."
			return next
	_incubate_eggs(next)
	var temporary_stars := int(next.get("temporary_solitaire_actions", 0))
	next["temporary_solitaire_actions"] = 0
	var acted_this_turn := int(next.get("cards_played_this_turn", 0)) > 0 or bool(next.get("acted_this_turn", false))
	next["acted_this_turn"] = false
	if acted_this_turn:
		next["idle_turn_streak"] = 0
	else:
		next["idle_turn_streak"] = int(next.get("idle_turn_streak", 0)) + 1
	if bool(next.get("tutorial_skip_enabled", false)) and int(next.get("idle_turn_streak", 0)) >= 2:
		var skip_enemies: Array = next.get("enemies", [])
		for skip_index in range(skip_enemies.size()):
			var skip_enemy: Dictionary = skip_enemies[skip_index]
			skip_enemy["hp"] = 0
			skip_enemies[skip_index] = skip_enemy
		next["enemies"] = skip_enemies
		next["enemy_hp"] = 0
		_discard_turn_end_hand(next, next["hand"].duplicate(true))
		next["status"] = "won"
		next["message"] = "전투에서 승리했습니다."
		return next
	var preferred_target_index := int(next.get("target_enemy_index", 0))
	var primary_enemy_index := -1
	var enemies_for_turn: Array = next.get("enemies", [])
	for enemy_index in range(enemies_for_turn.size()):
		if int(enemies_for_turn[enemy_index].get("hp", 0)) > 0:
			primary_enemy_index = enemy_index
			break
	if primary_enemy_index < 0:
		_discard_turn_end_hand(next, next["hand"].duplicate(true))
		next["status"] = "won"
		return next
	next["target_enemy_index"] = primary_enemy_index
	_load_enemy_aliases(next, primary_enemy_index)
	var turn_end_hand: Array = next["hand"].duplicate(true)
	var block_before_bonuses := int(next.player_block)
	if next.get("deck_editions", []).has("starBarrier"):
		next.player_block += 5 * (temporary_stars + int(next.stars))
		_apply_afterglow(next, temporary_stars + int(next.stars))
		next.stars = 0
	for rule in next.get("active_rule_cards", []):
		if rule.get("effect") == "citadel":
			for pile in next.piles:
				if pile.is_empty():
					next.player_block += int(rule.value)
	if turn_view is Dictionary and next.player_block > block_before_bonuses:
		turn_view["citadel"] = {"player_block": next.player_block, "magic_resistance": next.magic_resistance}
	if int(next.get("player_corrosion", 0)) > 0:
		next["player_block"] = int(next.get("player_block", 0)) / 2
		if turn_view is Dictionary:
			turn_view["corrosion"] = {"player_hp": next["player_hp"], "player_block": next["player_block"]}
	var steel_storm_count := 0
	for rule_card in next.get("active_rule_cards", []):
		if str(rule_card.get("effect", "")) == "steel_storm":
			steel_storm_count += 1
	if steel_storm_count > 0 and int(next.get("player_block", 0)) > 0:
		var storm_random := RandomNumberGenerator.new()
		storm_random.seed = hash([next.get("battle_seed", 0), next.get("turn", 1), "steel_storm"])
		for _storm_index in range(steel_storm_count):
			var targets: Array[int] = []
			for i in range(next.enemies.size()):
				if next.enemies[i].hp > 0:
					targets.append(i)
			if targets.is_empty():
				break
			# Roll each point, then show one hit per enemy.
			var amounts := {}
			var remaining := int(next.player_block)
			while remaining > 0 and not targets.is_empty():
				var slot := storm_random.randi_range(0, targets.size() - 1)
				var target := targets[slot]
				var recipient: Dictionary = next.enemies[target]
				var points := remaining if targets.size() == 1 else 1
				amounts[target] = int(amounts.get(target, 0)) + points
				remaining -= points
				if amounts[target] >= recipient.hp + int(recipient.get("physical_block", 0)):
					targets.remove_at(slot)
			for enemy_index in amounts:
				var amount := int(amounts[enemy_index])
				var storm_enemy: Dictionary = next.enemies[enemy_index]
				var blocked := mini(amount, int(storm_enemy.get("physical_block", 0)))
				var damage := amount - blocked
				storm_enemy["physical_block"] = int(storm_enemy.get("physical_block", 0)) - blocked
				var dealt := mini(int(storm_enemy["hp"]), damage)
				storm_enemy["hp"] -= dealt
				_record_enemy_hit(next, turn_view, enemy_index, storm_enemy, dealt)
				_check_enemy_half_hp_passive(next, enemy_index)
		var hp_before_explosions := int(next["player_hp"])
		var block_before_explosions := int(next["player_block"])
		_resolve_enemy_death_effects(next, turn_view)
		if turn_view is Dictionary and (next.player_hp != hp_before_explosions or next.player_block < block_before_explosions):
			turn_view["explosion"] = {"player_hp": next.player_hp, "player_block": next.player_block,
				"damage": maxi(0, hp_before_explosions - next.player_hp)}
		_load_enemy_aliases(next)
		if str(next.get("status", "playing")) == "lost":
			_discard_turn_end_hand(next, turn_end_hand)
			return next
		if _all_enemies_defeated(next):
			_discard_turn_end_hand(next, turn_end_hand)
			next["status"] = "won"
			next["message"] = "강철의 폭풍 · 승리!"
			return next
		_ensure_living_target(next)
	var toxic_slime_count := 0
	for held_card in next.get("hand", []):
		if str(held_card.get("effect", "")) == "slime":
			toxic_slime_count += 1
	var toxic_slime_damage := toxic_slime_count * 12
	var toxic_before := {
		"player_hp": int(next.get("player_hp", 0)),
		"player_block": int(next.get("player_block", 0)),
	}
	var toxic_blocked := 0
	var toxic_damage_taken := 0
	var toxic_extra_turn := int(next.get("pending_extra_turns", 0)) > 0
	if next.player_hp > 0 and toxic_slime_damage > 0 and int(next.get("player_invulnerability_turns", 0)) <= 0:
		toxic_blocked = mini(toxic_slime_damage, int(next.get("player_block", 0)))
		next["player_block"] = int(next.get("player_block", 0)) - toxic_blocked
		toxic_damage_taken = Bless.loss(next, toxic_slime_damage - toxic_blocked)
		next["player_hp"] = maxi(0, int(next.get("player_hp", 0)) - toxic_damage_taken)
		next["message"] = "유독성 점액: 피해 %d (방어 %d)" % [toxic_damage_taken, toxic_blocked]
		if _resolve_lethal_damage(next):
			_record_toxic_slime_turn_view(turn_view, toxic_slime_count, toxic_slime_damage,
				toxic_damage_taken, toxic_blocked, toxic_before, next, toxic_extra_turn, true)
			_discard_turn_end_hand(next, turn_end_hand)
			next["status"] = "lost"
			next["defeat_reason"] = "유독성 점액으로 쓰러졌습니다."
			return next
	if toxic_slime_count > 0:
		_record_toxic_slime_turn_view(turn_view, toxic_slime_count, toxic_slime_damage,
			toxic_damage_taken, toxic_blocked, toxic_before, next, toxic_extra_turn, false)

	if int(next.get("pending_extra_turns", 0)) > 0:
		next["pending_extra_turns"] = int(next["pending_extra_turns"]) - 1
		return _begin_extra_turn(next, preferred_target_index, turn_end_hand, draw_view)
	_resolve_enemies_turn(next, turn_view)
	if str(next.get("status", "playing")) != "playing":
		_discard_turn_end_hand(next, turn_end_hand)
		return next
	_ensure_living_target(next)
	_spawn_enemy_minions(next)
	_apply_shared_turn_end_strength(next)
	_discard_turn_end_hand(next, turn_end_hand)
	_expire_temporary_bonuses(next)
	if int(next.get("player_invulnerability_turns", 0)) > 0:
		next["player_invulnerability_turns"] = int(next["player_invulnerability_turns"]) - 1
	_preserve_turn_end_block(next)
	next["turn"] = int(next["turn"]) + 1
	next["radiance_played_this_turn"] = 0
	StatusRules.begin_turn(next)
	_apply_enemy_turn_start(next)
	_reset_solitaire_enemy_bonuses(next)
	_prepare_enemy_pile_seals(next)
	next["energy"] = _recover_battle_energy(next)
	_begin_turn_draw(next, preferred_target_index, draw_view)
	return _jackpot(next)


static func _expire_temporary_bonuses(state: Dictionary) -> void:
	sync_hand_stats(state)
	var strength_loss := int(state.get("pending_strength_loss", 0))
	if strength_loss != 0:
		state["strength"] = int(state.get("strength", 0)) - strength_loss
		state["pending_strength_loss"] = 0
	var resistance_loss := int(state.get("pending_magic_resistance_loss", 0))
	if resistance_loss != 0:
		state["magic_resistance"] = maxi(0, int(state.get("magic_resistance", 0)) - resistance_loss)
		state["pending_magic_resistance_loss"] = 0
	state["next_card_echo_triggers"] = 0
	var turn := int(state.get("turn", 1))
	state["free_card_contracts"] = state.get("free_card_contracts", []).filter(func(expiry): return int(expiry) > turn)


static func _preserve_turn_end_block(state: Dictionary) -> void:
	if state.get("blessings", []).has("eternity"):
		return
	var limit := 10 if state.get("blessings", []).has("inertia") else 0
	for rule_card in state.get("active_rule_cards", []):
		if rule_card.get("effect", "") == "sturdy_stance":
			limit += CardCatalog.STURDY_STANCE_BLOCK_LIMIT
	state["player_block"] = mini(int(state.get("player_block", 0)), limit)


static func _begin_extra_turn(state: Dictionary, preferred_target_index: int, turn_end_hand: Array, draw_view: Variant = null) -> Dictionary:
	var next := state
	_clear_enemy_physical_blocks(next)
	for enemy in next.enemies:
		if enemy.get("sleep", 0) > 0:
			enemy.sleep -= 1
	_discard_turn_end_hand(next, turn_end_hand)
	_expire_temporary_bonuses(next)
	_preserve_turn_end_block(next)
	next["turn"] = int(next.get("turn", 1)) + 1
	next["radiance_played_this_turn"] = 0
	StatusRules.decay(next)
	StatusRules.begin_turn(next)
	_decay_enemy_statuses(next)
	_apply_enemy_turn_start(next)
	_reset_solitaire_enemy_bonuses(next)
	next["energy"] = _recover_battle_energy(next)
	_begin_turn_draw(next, preferred_target_index, draw_view)
	if not has_pending_hand_draw(next):
		next["message"] = "추가 턴을 시작합니다."
	return _jackpot(next)


static func _begin_turn_draw(state: Dictionary, preferred_target_index: int, draw_view: Variant) -> void:
	_revive_with_phoenix(state)
	# A reshuffle resumes at _complete_turn_draw, so these bonuses apply only once.
	_apply_before_turn_draw(state)
	state["temporary_solitaire_actions"] = 2 + DeckEditions.tier(state.get("deck_editions", []), "firstSolitaire")
	Bless.begin_turn(state)
	if state.deck_editions.has("eclipse"):
		_restore_enemy_target(state, preferred_target_index)
		if _begin_eclipse_draw(state, draw_view, false, true):
			return
	else:
		_draw_from_files(state, draw_view, true)
	if state.has("refill_draw_files"):
		_restore_enemy_target(state, preferred_target_index)
		_refresh_enemy_intent(state)
		return
	_complete_turn_draw(state, preferred_target_index, draw_view)


static func _complete_turn_draw(state: Dictionary, preferred_target_index: int, draw_view: Variant) -> void:
	_apply_after_turn_draw(state, draw_view)
	_turn_blessings(state, false, draw_view)
	_prepare_enemy_discard_targets(state)
	_add_enemy_intent_tokens_to_files(state)
	_restore_enemy_target(state, preferred_target_index)
	_refresh_enemy_intent(state)


static func _resolve_enemies_turn(state: Dictionary, turn_view: Variant = null) -> void:
	# Shield bash uses the block left after all player turn-end damage.
	var expired_blocks := _clear_enemy_physical_blocks(state)
	_load_enemy_aliases(state)
	sync_hand_stats(state)
	# Resolve every attack before decay or any action's non-attack effects.
	var enemies: Array = state.get("enemies", [])
	var cancelled: Array[int] = []
	var attack_results: Dictionary = {}
	for enemy_index in range(enemies.size()):
		if int(enemies[enemy_index].get("hp", 0)) <= 0:
			continue
		if Bless.skipped(state, enemies[enemy_index]):
			cancelled.append(enemy_index)
			if enemies[enemy_index].get("sleep", 0) > 0:
				enemies[enemy_index].sleep -= 1
			continue
		if not _resolve_enemy_attack_step(state, enemies, enemy_index, cancelled, attack_results, turn_view,
				expired_blocks[enemy_index]):
			return
		enemies = state.get("enemies", [])

	# Old statuses cover the complete attack phase; new statuses retain their full duration.
	_apply_player_status_turn_end(state, {})
	_decay_enemy_statuses(state)
	for enemy_index in range(enemies.size()):
		if cancelled.has(enemy_index) or int(enemies[enemy_index].get("hp", 0)) <= 0:
			continue
		_apply_enemy_action_effects_step(state, enemies, enemy_index, attack_results, turn_view)
	_resolve_enemy_death_effects(state, turn_view)
	if _resolve_lethal_damage(state):
		state["status"] = "lost"
	elif _all_enemies_defeated(state):
		state["status"] = "won"
		state["message"] += " · 모든 적을 쓰러뜨렸습니다."


static func _resolve_enemy_attack_step(state: Dictionary, enemies: Array, enemy_index: int,
		cancelled: Array[int], attack_results: Dictionary, turn_view: Variant, expired_block: int) -> bool:
	_load_enemy_aliases(state, enemy_index)
	var actions: Array = state.get("enemy_actions", [])
	var action_index := clampi(int(state.get("enemy_action_index", 0)), 0, actions.size() - 1) if not actions.is_empty() else -1
	var action: Dictionary = actions[action_index] if action_index >= 0 else {}
	if bool(state.get("enemy_stunned", false)):
		cancelled.append(enemy_index)
		if action.has("original_action"):
			actions[action_index] = action.original_action
		state["enemy_stunned"] = false
		if int(enemies[enemy_index].get("chain_skips", 0)) > 0:
			enemies[enemy_index].chain_skips -= 1
			state.enemy_stunned = enemies[enemy_index].chain_skips > 0
			state.enemy_action_index = _choose_next_enemy_action_index(state, actions, action_index, enemy_index)
		_save_enemy_aliases(state)
		_record_enemy_turn_message_step(turn_view, enemy_index, enemies[enemy_index],
			"행동 취소", "enemy", "cancel", state)
		return true
	var temporary_strength := _temporary_enemy_strength(state)
	var raw_damage := EnemyCatalog.attack_base_damage(action, expired_block) + int(state.get("enemy_strength", 0)) + temporary_strength
	var hits := maxi(1, int(action.get("hits", 1)))
	var total_damage := 0
	var total_blocked := 0
	var protected_by_invulnerability := state.has("phoenix_pending") or int(state.get("player_invulnerability_turns", 0)) > 0
	if int(action.get("damage", 0)) > 0 and not protected_by_invulnerability:
		for _hit_index in range(hits):
			var incoming := StatusRules.attack_damage(
				raw_damage,
				int(state.get("enemy_weak", 0)),
				int(state.get("player_vulnerable", 0))
			)
			if state.get("blessings", []).has("slow"):
				incoming *= 2
			var blocked := mini(incoming, int(state.get("player_block", 0)))
			var damage := Bless.loss(state, incoming - blocked)
			state["player_block"] = int(state.get("player_block", 0)) - blocked
			total_damage += damage
			total_blocked += blocked
			state["player_hp"] = maxi(0, int(state.get("player_hp", 0)) - damage)
			_record_enemy_turn_view_step(turn_view, enemy_index, enemies[enemy_index], true, damage, state)
			if int(state["player_hp"]) <= 0:
				break
	elif int(action.get("damage", 0)) > 0:
		for _hit_index in range(hits):
			_record_enemy_turn_view_step(turn_view, enemy_index, enemies[enemy_index], true, 0, state)
	if _resolve_lethal_damage(state):
		state["status"] = "lost"
		state["message"] = "%s의 공격으로 쓰러졌습니다." % state["enemy_name"]
		_save_enemy_aliases(state)
		return false
	attack_results[enemy_index] = {"damage": total_damage, "blocked": total_blocked}
	if bool(action.get("self_destruct", false)):
		state["enemy_hp"] = 0
		_save_enemy_aliases(state)
		var step: Variant = turn_view["steps"].back() if turn_view is Dictionary and not turn_view.get("steps", []).is_empty() else null
		if step is Dictionary and step.get("enemy_index") == enemy_index:
			step["self_destruct"] = true
		_resolve_enemy_death_effects(state, step)
		if str(state.get("status", "playing")) != "playing":
			return false
	return true


static func _apply_enemy_action_effects_step(state: Dictionary, enemies: Array, enemy_index: int,
		attack_results: Dictionary, turn_view: Variant) -> void:
	_load_enemy_aliases(state, enemy_index)
	var actions: Array = state.get("enemy_actions", [])
	if actions.is_empty():
		return
	var action_index := clampi(int(state.get("enemy_action_index", 0)), 0, actions.size() - 1)
	var action: Dictionary = actions[action_index]
	var total_damage := int(attack_results.get(enemy_index, {}).get("damage", 0))
	var total_blocked := int(attack_results.get(enemy_index, {}).get("blocked", 0))
	var protected_by_invulnerability := int(state.get("player_invulnerability_turns", 0)) > 0
	var effect_messages: Array[String] = []
	state["enemy_first_action_completed"] = true
	var toxic_slime_count := maxi(0, int(action.get("toxic_slime_count", 0)))
	if toxic_slime_count > 0:
		var hand: Array = state.get("hand", [])
		var generated_id := int(state.get("next_generated_card_id", -1))
		for _slime_index in range(toxic_slime_count):
			hand.append(CardCatalog.create_toxic_slime_card(generated_id))
			generated_id -= 1
		state["hand"] = hand
		state["next_generated_card_id"] = generated_id
		var slime_message := "유독성 점액 %d장 추가" % toxic_slime_count
		effect_messages.append("손패에 " + slime_message)
		_record_enemy_turn_message_step(turn_view, enemy_index, enemies[enemy_index],
			slime_message, "player", "debuff", state)
	var enemy_weak_gain := int(action.get("weak_gain", 0))
	var enemy_vulnerable_gain := int(action.get("vulnerable_gain", 0))
	state["enemy_weak"] = int(state.get("enemy_weak", 0)) + enemy_weak_gain
	state["enemy_vulnerable"] = int(state.get("enemy_vulnerable", 0)) + enemy_vulnerable_gain
	var self_debuff_parts: Array[String] = []
	if enemy_weak_gain > 0:
		self_debuff_parts.append("자신에게 약화 %d" % enemy_weak_gain)
	if enemy_vulnerable_gain > 0:
		self_debuff_parts.append("자신에게 취약 %d" % enemy_vulnerable_gain)
	if not self_debuff_parts.is_empty():
		_record_enemy_turn_message_step(turn_view, enemy_index, enemies[enemy_index],
			" · ".join(self_debuff_parts), "enemy", "self_debuff", state)
	var powder_gain := int(action.get("powder_gain", 0))
	if powder_gain > 0:
		state["enemy_powder"] = int(state.get("enemy_powder", 0)) + powder_gain
		effect_messages.append("화약 +%d" % powder_gain)
	var strength_gain := int(action.get("strength_gain", 0))
	if strength_gain > 0:
		state["enemy_strength"] = int(state.get("enemy_strength", 0)) + strength_gain
		effect_messages.append("힘 +%d" % strength_gain)
	var team_gain := int(action.get("team_strength_gain", 0))
	if team_gain > 0:
		state.enemy_strength += team_gain
		for i in enemies.size():
			if i != enemy_index and enemies[i].hp > 0:
				enemies[i].strength = int(enemies[i].get("strength", 0)) + team_gain
		effect_messages.append("자신과 동료 힘 +%d" % team_gain)
	var turn_end_strength_gain := int(enemies[enemy_index].get("turn_end_strength_gain", 0))
	if turn_end_strength_gain > 0:
		state["enemy_strength"] = int(state.get("enemy_strength", 0)) + turn_end_strength_gain
		effect_messages.append("턴 종료 힘 +%d" % turn_end_strength_gain)
	var block_gain := int(action.get("block_gain", 0))
	if block_gain > 0:
		state["enemy_physical_block"] = int(state.get("enemy_physical_block", 0)) + block_gain
		effect_messages.append("방어 +%d" % block_gain)
	var heal_gain := int(action.get("heal_gain", 0))
	if heal_gain > 0:
		var healed := mini(heal_gain, int(state.get("enemy_max_hp", 0)) - int(state.get("enemy_hp", 0)))
		state["enemy_hp"] = int(state.get("enemy_hp", 0)) + healed
		effect_messages.append("체력 +%d" % healed)
	var boon_gain := int(action.get("boon_gain", 0))
	if boon_gain > 0:
		state["enemy_boon"] = int(state.get("enemy_boon", 0)) + boon_gain
		effect_messages.append("가호 +%d" % boon_gain)
	var strength_loss := int(action.get("strength_loss", 0))
	if strength_loss > 0:
		state["strength"] = maxi(0, int(state.get("strength", 0)) - strength_loss)
		effect_messages.append("플레이어 힘 -%d" % strength_loss)
	var agility_loss := int(action.get("agility_loss", 0))
	if agility_loss > 0:
		state["agility"] = maxi(0, int(state.get("agility", 0)) - agility_loss)
		effect_messages.append("플레이어 강인함 -%d" % agility_loss)
	for kind in StatusRules.DEBUFFS:
		var requested := int(action.get("player_" + kind + "_gain", action.get("next_turn_player_" + kind + "_gain", 0)))
		if requested <= 0:
			continue
		var applied := StatusRules.apply_player_debuff(state, kind, requested)
		var status_message := "%s %d 부여" % [StatusRules.LABELS[kind], applied] if applied > 0 else "%s 차단" % StatusRules.LABELS[kind]
		effect_messages.append(status_message)
		_record_enemy_turn_message_step(turn_view, enemy_index, enemies[enemy_index],
			status_message, "player", "debuff", state, applied)
	var player_debuff_parts: Array[String] = []
	if strength_loss > 0:
		player_debuff_parts.append("힘 %d 감소" % strength_loss)
	if agility_loss > 0:
		player_debuff_parts.append("강인함 %d 감소" % agility_loss)
	if not player_debuff_parts.is_empty():
		_record_enemy_turn_message_step(turn_view, enemy_index, enemies[enemy_index],
			" · ".join(player_debuff_parts), "player", "debuff", state)
	var discard_view: Dictionary = {}
	var discard_count := int(action.get("discard_count", 0)) + int(enemies[enemy_index].get("action_discard_count", 0))
	if discard_count > 0:
		var discarded_name := _discard_targeted_file_top(state, enemy_index, discard_count, discard_view)
		if discarded_name != "":
			effect_messages.append("파일 맨 위 %s 버림" % discarded_name)
	if not discard_view.is_empty():
		if turn_view is Dictionary:
			for face in discard_view.get("dice_rolls", []):
				DiceRules.record_roll(turn_view, face)
		var discarded_count := int(discard_view.get("count", 0))
		var discard_message := "%d번 파일: %d장 버림" % [int(discard_view["file_index"]) + 1, discarded_count] \
			if discarded_count > 0 else "%d번 파일은 비어 있음" % (int(discard_view["file_index"]) + 1)
		_record_enemy_turn_message_step(turn_view, enemy_index, enemies[enemy_index],
			discard_message, "enemy", "debuff", state)
	var hp_loss := mini(int(state.enemy_hp), int(enemies[enemy_index].get("turn_end_hp_loss", 0)))
	if hp_loss > 0:
		state.enemy_hp -= hp_loss
		effect_messages.append("체력 -%d" % hp_loss)
	var own_effect_message := _enemy_action_effect_message(enemies[enemy_index], action)
	if hp_loss > 0:
		own_effect_message = "체력 -%d · %s" % [hp_loss, own_effect_message]
	if own_effect_message != "":
		_record_enemy_turn_message_step(turn_view, enemy_index, enemies[enemy_index],
			own_effect_message, "enemy", "buff", state)
	if action.get("execution", false):
		action.hits += 1
	if action.has("original_action"):
		# Restore cycle, loop and random-selection metadata before advancing.
		actions[action_index] = action.original_action
	if bool(enemies[enemy_index].get("rests_when_blocked", false)) and int(action.get("damage", 0)) > 0:
		state["enemy_action_index"] = 1 if total_damage == 0 and actions.size() > 1 else 0
	else:
		state["enemy_action_index"] = _choose_next_enemy_action_index(state, actions, action_index, enemy_index)
	state["message"] += " · %s · 피해 %d (방어 %d)" % [state["enemy_name"], total_damage, total_blocked]
	if protected_by_invulnerability:
		state["message"] += " · 무적"
	if not effect_messages.is_empty():
		state["message"] += " · " + " · ".join(effect_messages)
	if action.get("summon") in ["roachHatchling", "mirage"]:
		var pending_summoners: Array = state.get("pending_summoners", [])
		pending_summoners.append(enemy_index)
		state["pending_summoners"] = pending_summoners
		var summon_message := "분신 보충" if action.summon == "mirage" else EnemyCatalog.roach_summon_description(enemies[enemy_index])
		_record_enemy_turn_message_step(turn_view, enemy_index, enemies[enemy_index],
			summon_message, "enemy", "buff", state)
	_save_enemy_aliases(state)
	_clear_enemy_discard_target(state, enemy_index)


static func _enemy_step_effect_snapshot(state: Dictionary) -> Dictionary:
	var snapshot: Dictionary = {}
	for key in state:
		if not state[key] is Array and not state[key] is Dictionary:
			snapshot[key] = state[key]
	for key in ["enemies", "hand", "deck_editions", "active_rule_cards", "pending_iron_song", "pending_radiance", "dice"]:
		if state.has(key):
			snapshot[key] = state[key].duplicate(true) if state[key] is Array or state[key] is Dictionary else state[key]
	_save_enemy_aliases(snapshot)
	return snapshot


static func _record_enemy_turn_view_step(turn_view: Variant, enemy_index: int, enemy: Dictionary, attack: bool, damage: int, state: Dictionary) -> void:
	if not turn_view is Dictionary:
		return
	var steps: Array = turn_view.get("steps", [])
	steps.append({
		"enemy_index": enemy_index,
		"enemy_id": enemy.get("id", null),
		"attack": attack,
		"motion": "attack" if attack else "none",
		"damage": damage,
		"player_hp": int(state.get("player_hp", 0)),
		"player_block": int(state.get("player_block", 0)),
		"magic_resistance": int(state.get("magic_resistance", 0)),
		"effect_state": _enemy_step_effect_snapshot(state),
	})
	turn_view["steps"] = steps


static func _record_enemy_turn_message_step(turn_view: Variant, enemy_index: int, enemy: Dictionary,
		message: String, message_target: String, message_kind: String, state: Dictionary,
		debuff_applied: int = -1) -> void:
	if message == "":
		return
	_record_enemy_turn_view_step(turn_view, enemy_index, enemy, false, 0, state)
	if not turn_view is Dictionary:
		return
	var steps: Array = turn_view.get("steps", [])
	var step: Dictionary = steps.back()
	step["message"] = message
	step["message_target"] = message_target
	if debuff_applied >= 0:
		step["debuff_applied"] = debuff_applied
	step["message_kind"] = "debuff" if message_kind == "self_debuff" else message_kind
	step["motion"] = message_kind if message_kind in ["buff", "debuff"] else "none"
	steps[-1] = step
	turn_view["steps"] = steps


static func _enemy_turn_status_label(kind: String, value: int) -> String:
	var label := "취약" if kind == "vulnerable" else "약화"
	return "%s %d" % [label, value]


static func _enemy_action_effect_message(enemy: Dictionary, action: Dictionary) -> String:
	var parts: Array[String] = []
	if action.has("team_strength_gain"):
		parts.append("자신과 동료 힘 +%d" % action.team_strength_gain)
	var strength_gain := maxi(0, int(action.get("strength_gain", 0))) + maxi(0, int(enemy.get("turn_end_strength_gain", 0)))
	if strength_gain > 0:
		parts.append("힘 +%d" % strength_gain)
	var block_gain := int(action.get("block_gain", 0))
	if block_gain > 0:
		parts.append("방어 +%d" % block_gain)
	var heal_gain := int(action.get("heal_gain", 0))
	if heal_gain > 0:
		parts.append("체력 +%d" % mini(heal_gain, int(enemy.get("max_hp", enemy.get("hp", 0))) - int(enemy.get("hp", 0))))
	var boon_gain := int(action.get("boon_gain", 0))
	if boon_gain > 0:
		parts.append("가호 +%d" % boon_gain)
	var powder_gain := int(action.get("powder_gain", 0))
	if powder_gain > 0:
		parts.append("화약 +%d" % powder_gain)
	return " · ".join(parts)


static func _record_toxic_slime_turn_view(turn_view: Variant, count: int, damage: int, damage_taken: int, blocked: int, before: Dictionary, state: Dictionary, extra_turn: bool, lethal: bool) -> void:
	if not turn_view is Dictionary or count <= 0:
		return
	turn_view["toxic_slime"] = {
		"count": count,
		"damage": damage,
		"damage_taken": damage_taken,
		"blocked": blocked,
		"before": before.duplicate(),
		"after": {
			"player_hp": int(state.get("player_hp", 0)),
			"player_block": int(state.get("player_block", 0)),
		},
		"extra_turn": extra_turn,
		"lethal": lethal,
	}


static func _apply_player_status_turn_end(state: Dictionary, changes: Dictionary) -> void:
	StatusRules.decay(state)
	for kind in StatusRules.DEBUFFS:
		if int(changes.get(kind, 0)) > 0:
			StatusRules.apply_player_debuff(state, kind, int(changes[kind]))


static func _choose_next_enemy_action_index(state: Dictionary, actions: Array, previous_index: int, enemy_index: int) -> int:
	if actions.size() <= 1:
		return 0
	var safe_previous_index := clampi(previous_index, 0, actions.size() - 1)
	var previous_action: Dictionary = actions[safe_previous_index]
	if previous_action.has("loop_to"):
		return int(previous_action["loop_to"])
	var first_action: Dictionary = actions[0]
	if bool(first_action.get("cycle", false)):
		return (safe_previous_index + 1) % actions.size()
	var random_no_repeat := bool(first_action.get("random_no_repeat", false))
	var choose_any := bool(first_action.get("random_each_turn", false)) and not random_no_repeat
	var candidates: Array[int] = []
	for candidate_index in range(actions.size()):
		if choose_any or candidate_index != safe_previous_index:
			candidates.append(candidate_index)
	if candidates.is_empty():
		return 0
	var random := RandomNumberGenerator.new()
	random.seed = int(state.get("battle_seed", 0)) + int(state.get("turn", 1)) * 7919 + enemy_index * 101 + safe_previous_index
	return candidates[random.randi_range(0, candidates.size() - 1)]


static func _record_enemy_hit(state: Dictionary, view: Variant, index: int, enemy: Dictionary, damage: int, attack := false) -> void:
	state["damage_dealt"] = int(state.get("damage_dealt", 0)) + damage
	if not view is Dictionary or (damage <= 0 and not attack):
		return
	var hits: Array = view.get_or_add("hits", [])
	hits.append({"enemy_index": index, "enemy_id": str(enemy.get("id", "")), "damage": damage,
		"remaining_hp": enemy["hp"], "attack": attack})


# Each activation contributes one rule. Stay at zero HP until the next turn,
# so further hits in the same enemy phase cannot spend another activation.
static func _resolve_lethal_damage(state: Dictionary) -> bool:
	if state.player_hp > 0 or state.has("phoenix_pending"):
		return false
	var rules: Array = state.get("active_rule_cards", [])
	for i in rules.size():
		if rules[i].get("effect") == "phoenix":
			state["phoenix_pending"] = int(rules.pop_at(i).value)
			return false
	return true


static func _revive_with_phoenix(state: Dictionary) -> void:
	if not state.has("phoenix_pending"):
		return
	state.player_hp = mini(state.max_player_hp, state.phoenix_pending)
	state.erase("phoenix_pending")
	state.player_invulnerability_turns += 1
	state.message = "피닉스 발동"


static func _remove_twin_rests(state: Dictionary) -> void:
	for index in state.enemies.size():
		var twin: Dictionary = state.enemies[index]
		if twin.hp <= 0 or not twin.get("twin", false):
			continue
		# Preserve the next real action even if the partner died during a rest.
		var next: Dictionary = twin.actions[twin.action_index]
		if next.get("twin_rest", false):
			next = twin.actions[(twin.action_index + 1) % twin.actions.size()]
		twin.actions = twin.actions.filter(func(action): return not action.get("twin_rest", false))
		twin.action_index = twin.actions.find(next)
		if state.target_enemy_index == index:
			_load_enemy_aliases(state, index)


static func _resolve_enemy_death_effects(state: Dictionary, view: Variant = null) -> void:
	var enemies: Array = state.get("enemies", [])
	while true:
		var dead_index := -1
		for enemy_index in range(enemies.size()):
			if int(enemies[enemy_index].get("hp", 0)) <= 0 and not bool(enemies[enemy_index].get("death_resolved", false)):
				dead_index = enemy_index
				break
		if dead_index < 0:
			break
		var dead: Dictionary = enemies[dead_index]
		if dead.get("twin", false):
			_remove_twin_rests(state)
		if dead.get("cleanse_on_death", false):
			state.player_weak = 0
			state.player_vulnerable = 0
		if dead.get("treasure_jar", false):
			state.energy += 2
			state.pending_draws = mini(int(state.get("pending_draws", 0)) + 2, _available_draw_card_count(state))
			state.message += " · 보물 항아리 파괴 · 에너지 +2 · 카드 2장 뽑기"
		if dead.get("mirage", false):
			for i in enemies.size():
				if enemies[i].get("summoner_id") == dead.id:
					enemies[i].hp = 0
					if i == state.get("target_enemy_index", 0):
						state.enemy_hp = 0
		var powder := int(dead.get("powder", 0))
		var confiscated: Array = dead.get("confiscated_cards", [])
		for card in confiscated:
			var returned_card: Dictionary = card.duplicate(true)
			returned_card["revealed"] = true
			state["hand"].append(returned_card)
			sync_hand_stats(state)
		if not confiscated.is_empty():
			state["message"] += " · 압수된 카드를 손패로 돌려받았습니다."
		var stun_target_name := str(dead.get("stun_ally_on_death", ""))
		if stun_target_name == "puppetColossus":
			for ally_index in range(enemies.size()):
				if ally_index == dead_index or int(enemies[ally_index].get("hp", 0)) <= 0:
					continue
				if str(enemies[ally_index].get("name", "")) == "꼭두각시 거병":
					enemies[ally_index]["stunned"] = true
					if ally_index == state.get("target_enemy_index", 0):
						state["enemy_stunned"] = true
		dead["death_resolved"] = true
		dead["confiscated_cards"] = []
		enemies[dead_index] = dead
		state["enemies"] = enemies
		if powder <= 0:
			continue
		var protected := state.has("phoenix_pending") or int(state.get("player_invulnerability_turns", 0)) > 0
		if not protected:
			var player_block := int(state.get("player_block", 0))
			var player_blocked := mini(powder, player_block)
			var player_damage := Bless.loss(state, powder - player_blocked)
			state["player_block"] = player_block - player_blocked
			state["player_hp"] = maxi(0, int(state.get("player_hp", 0)) - player_damage)
			state["message"] += " · %s 폭발: 플레이어 피해 %d" % [dead.get("name", "적"), player_damage]
		else:
			state["message"] += " · %s 폭발: 무적" % dead.get("name", "적")
		for enemy_index in range(enemies.size()):
			if enemy_index == dead_index or int(enemies[enemy_index].get("hp", 0)) <= 0:
				continue
			var enemy: Dictionary = enemies[enemy_index]
			var enemy_block := int(enemy.get("physical_block", 0))
			var blocked := mini(powder, enemy_block)
			enemy["physical_block"] = enemy_block - blocked
			var dealt := mini(int(enemy["hp"]), powder - blocked)
			enemy["hp"] -= dealt
			_record_enemy_hit(state, view, enemy_index, enemy, dealt)
			if enemy.has("chains"):
				_check_enemy_half_hp_passive(state, enemy_index)
			enemies[enemy_index] = enemy
		state["enemies"] = enemies
		if _resolve_lethal_damage(state):
			state["status"] = "lost"
			state["defeat_reason"] = "%s의 폭발로 쓰러졌습니다." % dead.get("name", "적")
			return
	state["enemies"] = enemies
	if _all_enemies_defeated(state) and str(state.get("status", "playing")) == "playing":
		state["status"] = "won"
		# Simultaneous victory has no following turn to restore HP.
		_revive_with_phoenix(state)


static func _is_attack_card(card: Dictionary) -> bool:
	return CardUse.is_attack(card)


static func sync_hand_stats(state: Dictionary) -> void:
	# Track only the contribution already applied, so changes to real strength
	# and agility remain intact when a book enters/leaves the hand.
	var amount := _held_stat_amount(state)
	var delta := amount - int(state.get("applied_hand_stat_bonus", 0))
	state["strength"] = int(state.get("strength", 0)) + delta
	state["agility"] = int(state.get("agility", 0)) + delta
	state["applied_hand_stat_bonus"] = amount


static func hand_stat_bonus_delta(state: Dictionary) -> int:
	return _held_stat_amount(state) - int(state.get("applied_hand_stat_bonus", 0))


static func _held_stat_amount(state: Dictionary) -> int:
	var bonus := 0
	for held_card in state.get("hand", []):
		if str(held_card.get("effect", "")) in ["combat_manual", "strategy_book"]:
			bonus += int(held_card.get("value", 0))
	return bonus


static func _resolve_card_play(state: Dictionary, card_id: int, play_view: Variant = null) -> Dictionary:
	sync_hand_stats(state)
	var next: Dictionary = state
	_load_enemy_aliases(next)
	var prep := _prepare_card_play(next, card_id)
	if not bool(prep.get("ok", false)):
		return prep["state"]
	var card_index: int = int(prep["card_index"])
	var card: Dictionary = prep["card"]
	var cost: int = int(prep["cost"])
	var effect: String = str(prep["effect"])
	var was_confused := int(next.get("player_confusion", 0)) > 0
	next["energy"] = int(next["energy"]) - cost
	var contracts: Array = next.get("free_card_contracts", [])
	if not contracts.is_empty():
		contracts.pop_front()
	next["cards_played_this_turn"] = int(next.get("cards_played_this_turn", 0)) + 1
	next["cards_played"] = int(next.get("cards_played", 0)) + 1
	var is_attack := _is_attack_card(card)
	var extra_runs := int(next.get("leo_repeats", 0)) + maxi(0, int(next.get("next_card_echo_triggers", 0)) - 1)
	if next.get("blessings", []).has("dual") and next.cards_played_this_turn == 1:
		extra_runs += 1
	for enemy in next.enemies:
		if enemy.get("sleep", 0) > 0:
			enemy.sleep -= 1
	next["next_card_echo_triggers"] = 0
	next["leo_repeats"] = 0
	if is_attack:
		var rapid_stacks := rapid_fire_stacks(next)
		if rapid_stacks > 0:
			extra_runs += rapid_stacks
			next["repeat_next_attack_count"] = 0
			next["repeat_next_attack"] = false
	var total_runs := 1 + extra_runs
	if card_index >= 0:
		next.hand.remove_at(card_index)
	else:
		var file := int(prep.file)
		if next.has("reserved_file_play"):
			next.erase("reserved_file_play")
		else:
			next.piles[file].pop_back()
		_reveal_file_top(next.piles[file])
		next["file_plays"] = int(next.get("file_plays", 0)) + 1
	if card_index >= 0:
		_last_card(next)
	sync_hand_stats(next)
	var thorn_damage_total := 0
	for run_index in range(total_runs):
		if run_index > 0 and (_all_enemies_defeated(next) or int(next.get("player_hp", 0)) <= 0):
			break
		if run_index > 0:
			_retarget_random_living_enemy(next)
		# Cleansing on Brave Strike must occur before damage is calculated.
		StatusRules.cleanse(next, card.get("remove_player_debuffs", {}))
		if effect == "meteor":
			next["stars"] = int(next.get("stars", 0)) + int(card.get("meteor_star_gain", 0))
		var hit_count := _compute_card_hit_count(next, card, effect)
		var enemy_hp_before_attack := int(next["enemy_hp"])
		var hit_start: int = play_view.get("hits", []).size() if play_view is Dictionary else 0
		var attack_totals := _resolve_card_attack_phase(next, card, effect, hit_count, play_view)
		if play_view is Dictionary and play_view.has("hits"):
			var family := CardUse.attack_family(card)
			for i in range(hit_start, play_view.hits.size()):
				if play_view.hits[i].get("attack", false):
					play_view.hits[i]["attack_family"] = family
		var total_damage: int = int(attack_totals["total_damage"])
		var run_thorns: int = int(attack_totals["thorn_damage_total"])
		thorn_damage_total += run_thorns
		if effect == "hunting_journal" and enemy_hp_before_attack > 0 and int(next.enemy_hp) == 0:
			CardCatalog.EventRules.record_kill(next, card)
		if effect == "radiance":
			next["radiance_played_this_turn"] = int(next.get("radiance_played_this_turn", 0)) + 1
		_apply_card_defense_and_resistance(next, card, effect, total_damage, enemy_hp_before_attack)
		_apply_card_play_effect(next, card, card_id, effect, play_view)
		if effect == "breakthrough_finish" and enemy_hp_before_attack > 0 and int(next["enemy_hp"]) <= 0:
			next["energy"] = int(next["energy"]) + 3
			next["message"] += " · 에너지 3 획득"
			if not _all_enemies_defeated(next):
				next["pending_draws"] = mini(int(next.get("pending_draws", 0)) + 2, _available_draw_card_count(next))
		for kind in card.get("self_debuffs", {}):
			StatusRules.apply_player_debuff(next, str(kind), int(card["self_debuffs"][kind]))
		if run_thorns > 0:
			if int(next.get("player_invulnerability_turns", 0)) > 0:
				next["message"] += " · 가시 피해 무적"
			else:
				var thorn_blocked := mini(run_thorns, int(next.get("player_block", 0)))
				next["player_block"] = int(next.get("player_block", 0)) - thorn_blocked
				var thorn_taken := Bless.loss(next, run_thorns - thorn_blocked)
				next["player_hp"] = maxi(0, int(next.get("player_hp", 0)) - thorn_taken)
				next["message"] += " · 가시 피해 %d (방어 %d)" % [thorn_taken, thorn_blocked]
		_save_enemy_aliases(next)
		if next.has("ammo_hits"):
			_blessing_hits(next, play_view)
		_resolve_lethal_damage(next)
		_resolve_enemy_death_effects(next, play_view)
		if not _all_enemies_defeated(next) and int(next.get("player_hp", 0)) > 0:
			_apply_per_run_draws_and_pile_ops(next, card, effect)
		if _all_enemies_defeated(next) or int(next.get("player_hp", 0)) <= 0:
			break
	_finalize_card_destination_and_draws(next, card, effect)
	return _resolve_post_play_outcomes(next, card, card_id, effect, thorn_damage_total, was_confused, play_view)


static func _prepare_card_play(next: Dictionary, card_id: int) -> Dictionary:
	var card_index := _hand_card_index(next["hand"], card_id)
	var reserved: Dictionary = next.get("reserved_file_play", {})
	var file := -1
	var card: Dictionary
	if card_index >= 0:
		card = next.hand[card_index]
	elif not reserved.is_empty() and reserved.card.id == card_id:
		file = reserved.file
		card = reserved.card
	else:
		file = playable_file_index(next, card_id)
		if file < 0:
			return {"ok": false, "state": next}
		card = next.piles[file].back()
	if not has_play_resources(next, card):
		return {"ok": false, "state": next}
	if StatusRules.card_limit_reached(next):
		next["pending_play_card_id"] = -1
		next["pending_discard_count"] = 0
		return {"ok": false, "state": _with_message(next, "마비: 이번 턴에는 카드를 3장까지만 사용할 수 있습니다.")}
	var cost := 0 if next.get("resolving_jackpot", false) else effective_card_cost(next, card)
	var economics_research_count := 0
	for rule_card in next.get("active_rule_cards", []):
		if str(rule_card.get("effect", "")) == "economics_research":
			economics_research_count += 1
	if int(next["energy"]) - cost < -3 * economics_research_count:
		next["pending_play_card_id"] = -1
		return {"ok": false, "state": _with_message(next, "에너지가 부족합니다.")}
	var effect := str(card.get("effect", ""))
	if effect in CardUse.EXECUTION_EFFECTS and not can_execute_enemy(next, int(next.get("target_enemy_index", 0)), effect):
		if effect == "gate_key":
			return {"ok": false, "state": _with_message(next, "체력이 %d 이하인 적을 선택하세요." % CardCatalog.GATE_KEY_HP_LIMIT)}
		return {"ok": false, "state": _with_message(next, "체력이 절반 이하인 적을 선택하세요.")}
	return {
		"ok": true,
		"card_index": card_index,
		"card": card,
		"file": file,
		"cost": cost,
		"effect": effect,
	}


static func enemy_intends_to_attack(enemy: Dictionary) -> bool:
	if bool(enemy.get("stunned", false)):
		return false
	var actions: Array = enemy.get("actions", [])
	if actions.is_empty():
		return false
	var action_index := clampi(int(enemy.get("action_index", 0)), 0, actions.size() - 1)
	var action: Dictionary = actions[action_index]
	return int(action.get("damage", 0)) > 0


static func can_execute_enemy(state: Dictionary, index: int, effect := "death_sentence") -> bool:
	var enemies: Array = state.get("enemies", [])
	if index < 0 or index >= enemies.size():
		return false
	var enemy: Dictionary = enemies[index]
	var hp := int(enemy.get("hp", 0))
	if effect == "gate_key":
		return hp > 0 and hp <= CardCatalog.GATE_KEY_HP_LIMIT
	return hp > 0 and hp * 2 <= int(enemy.get("max_hp", hp))


static func _compute_card_base_damage(next: Dictionary, card: Dictionary, effect: String) -> int:
	if effect == "radiance":
		return 4 + maxi(0, int(next.get("radiance_played_this_turn", 0))) * 4 \
			+ 3 * DeckEditions.tier(next.get("deck_editions", []), "sharpLight")
	if effect == "shield_bash":
		return maxi(0, int(next.get("player_block", 0)))
	if effect == "guillotine" and can_execute_enemy(next, int(next.target_enemy_index)):
		return int(card.value) * 2
	if effect == "exploit_opening":
		var enemies: Array = next.get("enemies", [])
		var target_index := clampi(int(next.get("target_enemy_index", 0)), 0, maxi(0, enemies.size() - 1))
		if target_index < enemies.size() and not enemy_intends_to_attack(enemies[target_index]):
			return int(card.get("value", 11)) * 2
		return int(card.get("value", 11))
	return int(card.get("value", 0))


static func _compute_card_hit_count(next: Dictionary, card: Dictionary, effect: String) -> int:
	var hit_count := int(card.get("attack_hits", 1))
	if effect == "meteor":
		hit_count = int(next.get("stars", 0)) + int(next.get("temporary_solitaire_actions", 0))
	elif effect == "hydra":
		hit_count = 9
	elif effect == "five_hit":
		hit_count = 5
	elif effect == "double_hit" and bool(card.get("forged", card.get("upgraded", false))):
		hit_count = 2
	elif effect == "obsidian_dagger":
		var completed_forges: Array = card.get("forge_costs_completed", [])
		hit_count = 1 + completed_forges.size()
	return hit_count


static func _execute_single_attack_hit(next: Dictionary, target_index: int, base_damage: int, play_view: Variant) -> Dictionary:
	var before_hp := int(next["enemies"][target_index].get("hp", 0))
	var hit_result := _resolve_attack_hit(next, target_index, base_damage)
	var remaining_hp := int(next["enemies"][target_index].get("hp", 0))
	var dealt := maxi(0, before_hp - remaining_hp)
	_record_enemy_hit(next, play_view, target_index, next["enemies"][target_index], dealt, true)
	return hit_result


static func _resolve_card_attack_phase(next: Dictionary, card: Dictionary, effect: String, hit_count: int, play_view: Variant) -> Dictionary:
	if effect == "kaleidoscope":
		return _resolve_kaleidoscope(next, card, play_view)
	if effect == "armor_burst" or effect in CardUse.EXECUTION_EFFECTS:
		return _resolve_direct_card_damage(next, card, effect, play_view)
	if not _is_attack_card(card):
		next["message"] = str(card.get("name", "카드")) + " 효과를 적용했습니다."
		return {"total_damage": 0, "thorn_damage_total": 0}
	var selected_enemy_index := int(next.get("target_enemy_index", 0))
	if effect == "dice_all_in":
		var consumed_values := DiceRules.consume_all(next)
		var all_in_total_damage := 0
		var all_in_thorns := 0
		var all_in_hits := 0
		var all_in_random := RandomNumberGenerator.new()
		all_in_random.seed = int(next.get("battle_seed", 0)) + int(next.get("turn", 1)) * 104729 + int(card.get("id", 0)) * 7919
		if next.has("all_in_random_state"):
			all_in_random.state = int(next["all_in_random_state"])
		for die_val in consumed_values:
			for _repeat in range(hit_count):
				var living_targets: Array[int] = []
				for candidate_index in range(next.get("enemies", []).size()):
					if int(next["enemies"][candidate_index].get("hp", 0)) > 0:
						living_targets.append(candidate_index)
				if living_targets.is_empty():
					break
				var target_index := living_targets[all_in_random.randi_range(0, living_targets.size() - 1)]
				var hit_res := _execute_single_attack_hit(next, target_index, die_val, play_view)
				all_in_total_damage += int(hit_res.get("damage", 0))
				all_in_thorns += int(hit_res.get("thorns", 0))
				all_in_hits += 1
		next["all_in_random_state"] = all_in_random.state
		_load_enemy_aliases(next, selected_enemy_index)
		var all_in_suffix := " (%d회 공격)" % all_in_hits if all_in_hits > 1 else ""
		next["message"] = "%s: 피해 %d%s · 무작위 대상" % [card.get("name", "카드"), all_in_total_damage, all_in_suffix]
		return {"total_damage": all_in_total_damage, "thorn_damage_total": all_in_thorns}
	var base_damage := _compute_card_base_damage(next, card, effect)
	var dice_bonus_consumed := false
	var collapse_ray_triggered := false
	if effect == "dice_collapse_ray":
		var collapse_res := DiceRules.consume_card_die(next, effect)
		if not bool(collapse_res.get("consumed", false)):
			next["message"] = "%s: 조건 미충족 (15+ 주사위 필요)" % card.get("name", "카드")
			return {"total_damage": 0, "thorn_damage_total": 0}
		dice_bonus_consumed = true
		collapse_ray_triggered = true
	elif effect == "dice_gamble_strike":
		var gamble_res := DiceRules.consume_qualifying(next, 8)
		if bool(gamble_res.get("consumed", false)):
			base_damage += 10
			dice_bonus_consumed = true
	var randomized_targeting := effect == "meteor" or effect == "hydra"
	var target_indexes: Array[int] = [selected_enemy_index]
	if randomized_targeting:
		target_indexes.clear()
	elif effect in ["sweep", "odin_spear"] or bool(card.get("all_targets", false)) \
		or (effect == "spinning_slash" and bool(card.get("forged", card.get("upgraded", false)))):
		target_indexes.clear()
		for target_index in range(next.get("enemies", []).size()):
			if int(next["enemies"][target_index].get("hp", 0)) > 0:
				target_indexes.append(target_index)
	var total_damage := 0
	var thorn_damage_total := 0
	if randomized_targeting:
		var attack_random := RandomNumberGenerator.new()
		attack_random.seed = int(next.get("battle_seed", 0)) + int(next.get("turn", 1)) * 104729 + int(card.get("id", 0)) * 7919
		if next.has("attack_random_state"):
			attack_random.state = int(next["attack_random_state"])
		for _hit_index in range(hit_count):
			var living_targets: Array[int] = []
			for candidate_index in range(next.get("enemies", []).size()):
				if int(next["enemies"][candidate_index].get("hp", 0)) > 0:
					living_targets.append(candidate_index)
			if living_targets.is_empty():
				break
			var target_index := living_targets[attack_random.randi_range(0, living_targets.size() - 1)]
			var hit_result := _execute_single_attack_hit(next, target_index, base_damage, play_view)
			total_damage += int(hit_result.get("damage", 0))
			thorn_damage_total += int(hit_result.get("thorns", 0))
		next["attack_random_state"] = attack_random.state
	else:
		for target_index in target_indexes:
			_load_enemy_aliases(next, target_index)
			var damage_to_target := 0
			for _hit_index in range(hit_count):
				if int(next.get("enemy_hp", 0)) <= 0:
					break
				var hit_result := _execute_single_attack_hit(next, target_index, base_damage, play_view)
				damage_to_target += int(hit_result.get("damage", 0))
				thorn_damage_total += int(hit_result.get("thorns", 0))
			total_damage += damage_to_target
	if collapse_ray_triggered and selected_enemy_index >= 0 and selected_enemy_index < next.get("enemies", []).size():
		var target_enemy: Dictionary = next["enemies"][selected_enemy_index]
		if int(target_enemy.get("hp", 0)) > 0:
			target_enemy["weak"] = int(target_enemy.get("weak", 0)) + 2
			target_enemy["vulnerable"] = int(target_enemy.get("vulnerable", 0)) + 2
	_load_enemy_aliases(next, selected_enemy_index)
	var hit_suffix := " (%d회 공격)" % hit_count if hit_count > 1 else ""
	var target_suffix := " · 모든 적" if target_indexes.size() > 1 else ""
	var random_suffix := " · 무작위 대상" if randomized_targeting else ""
	var dice_suffix := " · 주사위 소모" if dice_bonus_consumed else ""
	next["message"] = "%s: 피해 %d%s%s%s%s" % [card.get("name", "카드"), total_damage, hit_suffix, target_suffix, random_suffix, dice_suffix]
	return {"total_damage": total_damage, "thorn_damage_total": thorn_damage_total}


static func _resolve_kaleidoscope(state: Dictionary, card: Dictionary, view: Variant) -> Dictionary:
	var target: int = state.target_enemy_index
	var damage := 0
	var thorns := 0
	for facet in card.facets:
		match facet:
			"hit", "sweep":
				var targets := [target] if facet == "hit" else range(state.enemies.size())
				for i in targets:
					if state.enemies[i].hp <= 0:
						continue
					var hit := _execute_single_attack_hit(state, i, 5 if facet == "hit" else 3, view)
					damage += int(hit.damage)
					thorns += int(hit.thorns)
			"weak", "vulnerable":
				var enemy: Dictionary = state.enemies[target]
				if enemy.hp > 0:
					enemy[facet] = int(enemy.get(facet, 0)) + 1
			"block":
				state.player_block += maxi(0, 5 + int(state.agility))
			"die":
				DiceRules.gain_dice(state, 1, view)
			"star":
				state.stars += 1
			"strength", "agility", "energy":
				state[facet] += 1
			"invincible":
				state.player_invulnerability_turns += 1
			# Draw choices use the normal pending_draws flow after all five effects.
	_load_enemy_aliases(state, target)
	state.message = card.name
	return {"total_damage": damage, "thorn_damage_total": thorns}


static func _resolve_direct_card_damage(state: Dictionary, card: Dictionary, effect: String, play_view: Variant) -> Dictionary:
	var damage := int(card.get("value", 0))
	if effect == "armor_burst":
		damage = int(state.get("player_block", 0))
		state["player_block"] = 0
	var total := _apply_direct_damage(state, damage, play_view, effect)
	state["message"] = "%s · 피해 %d" % [card.get("name", "카드"), total]
	return {"total_damage": total, "thorn_damage_total": 0}


static func _apply_direct_damage(state: Dictionary, damage: int, play_view: Variant, effect := "") -> int:
	var execute := effect in CardUse.EXECUTION_EFFECTS
	var selected := int(state.get("target_enemy_index", 0))
	var enemies: Array = state["enemies"]
	var total := 0
	for index in range(enemies.size()):
		var enemy: Dictionary = enemies[index]
		var hp := int(enemy.get("hp", 0))
		if hp <= 0 or (execute and (index != selected or not can_execute_enemy(state, index, effect))):
			continue
		var block := int(enemy.get("physical_block", 0))
		var blocked := 0 if execute else mini(block, damage)
		var dealt := hp if execute else mini(hp, maxi(0, damage - blocked))
		enemy["physical_block"] = block - blocked
		enemy["hp"] = hp - dealt
		total += dealt
		# Only direct card impacts use the attack cue. Passive damage keeps its own sound.
		_record_enemy_hit(state, play_view, index, enemy, dealt, dealt > 0 and not effect.is_empty())
		if dealt > 0:
			_check_enemy_half_hp_passive(state, index)
	_load_enemy_aliases(state, selected)
	return total


static func base_card_block(state: Dictionary, card: Dictionary) -> int:
	var base := int(card.get("block_value", card.get("value", 0)))
	match card.get("effect"):
		"last_card_guard", "hold_formation":
			var others := 0
			for held in state.get("hand", []):
				if held.get("id") != card.get("id"):
					others += 1
			var count := others if card.effect == "hold_formation" else int(others == 0)
			return base + count * int(card["bonus_block"])
		"star_fortress":
			var stars := int(state.get("stars", 0)) + int(state.get("temporary_solitaire_actions", 0))
			return base + stars * int(card["bonus_block"])
		"dice_armor":
			var index := DiceRules.find_highest_index(state)
			return DiceRules.effective_value(state, state["dice"][index]) if index >= 0 else 0
	return base


static func _apply_card_defense_and_resistance(next: Dictionary, card: Dictionary, effect: String, total_damage: int, enemy_hp_before_attack: int) -> void:
	var defense := 0
	if CardUse.grants_base_block(card):
		var base_block := base_card_block(next, card)
		if effect == "dice_safety_net":
			var safety_res := DiceRules.consume_qualifying(next, 5)
			if bool(safety_res.get("consumed", false)):
				base_block += int(card.get("bonus_block", 0))
		defense = maxi(0, base_block + int(next.get("agility", 0)))
		next["player_block"] = int(next.get("player_block", 0)) + defense
		next["message"] += " · 방어 %d 획득" % defense
	if effect == "suppression":
		defense = maxi(0, mini(total_damage, enemy_hp_before_attack) + int(next.get("agility", 0)))
		next["player_block"] = int(next.get("player_block", 0)) + defense
		next["message"] += " · 방어 %d 획득" % defense
	next["magic_resistance"] = int(next.get("magic_resistance", 0)) + int(card.get("magic_resistance", 0))
	var temporary_resistance := int(card.get("temporary_magic_resistance", 0))
	next["magic_resistance"] = int(next.get("magic_resistance", 0)) + temporary_resistance
	next["pending_magic_resistance_loss"] = int(next.get("pending_magic_resistance_loss", 0)) + temporary_resistance


static func _apply_card_play_effect(next: Dictionary, card: Dictionary, card_id: int, effect: String, play_view: Variant = null) -> void:
	var temporary_strength := int(card.get("temporary_strength", 0))
	if temporary_strength > 0:
		next["strength"] = int(next.get("strength", 0)) + temporary_strength
		next["pending_strength_loss"] = int(next.get("pending_strength_loss", 0)) + temporary_strength
		next["message"] += " · 이번 턴 힘 %d 획득" % temporary_strength
	var discard_energy_gain := int(card.get("discard_energy_gain", 0))
	if discard_energy_gain > 0:
		next["energy"] = int(next.get("energy", 0)) + discard_energy_gain
		next["message"] += " · 에너지 +%d" % discard_energy_gain
	match effect:
		"play_script":
			var index: int = next.enemy_action_index
			if index >= 0 and index < next.enemy_actions.size():
				var current: Dictionary = next.enemy_actions[index]
				next.enemy_actions[index] = {"damage": 0, "strength_gain": card.value,
					"original_action": current.get("original_action", current)}
				# An enemy trait that triggers on every action still applies.
				if int(next.enemies[next.target_enemy_index].get("action_discard_count", 0)) == 0:
					_clear_enemy_discard_target(next, next.target_enemy_index)
		"smuggle":
			next["pending_smuggle"] = mini(int(next.get("pending_smuggle", 0)) + 1, next.smuggle_pool.size())
		"last_hourglass":
			next["pending_extra_turns"] = int(next.get("pending_extra_turns", 0)) + 1
		"blank_contract":
			var contracts: Array = next.get("free_card_contracts", [])
			contracts.append(int(next.get("turn", 1)) + 1)
			next["free_card_contracts"] = contracts
		"legal_interpretation":
			var brought := _bring_random_rules(next, int(card.get("value", 1)))
			next["message"] += " · 룰 카드 %d장 가져옴" % brought
		"leo":
			next.leo_repeats += 1
		"crux":
			next.energy += int(card.value)
			next.stars += int(card.value)
		"virgo":
			for kind in StatusRules.DEBUFFS:
				next["player_" + kind] = 0
		"strategy_book", "taurus":
			var gain := int(card.get("value", 4))
			next["strength"] = int(next.get("strength", 0)) + gain
			next["agility"] = int(next.get("agility", 0)) + gain
			next["message"] += " · 힘·강인함 %d 획득" % gain
		"ruler_compass", "star_guard":
			next["stars"] = int(next["stars"]) + 1
			next["message"] += " · ★ 1 획득"
		"battle_plan", "starlight", "super_strategist", "god_heart":
			var star_gain := int(card.get("value", 3 if effect == "super_strategist" else 2))
			next["stars"] = int(next.get("stars", 0)) + star_gain
			next["message"] += " · ★ %d 획득" % star_gain
		"beastification":
			var strength_gain := int(card.get("upgraded_value", card.get("value", 0))) if bool(card.get("forged", card.get("upgraded", false))) else int(card.get("value", 0))
			next["strength"] = int(next.get("strength", 0)) + strength_gain
			next["message"] += " · 힘 %d 획득" % strength_gain
		"metalization":
			var toughness_gain := int(card.get("upgraded_value", card.get("value", 0))) if bool(card.get("forged", card.get("upgraded", false))) else int(card.get("value", 0))
			next["agility"] = int(next.get("agility", 0)) + toughness_gain
			next["message"] += " · 강인함 %d 획득" % toughness_gain
		"sand_toss", "absolute_zero":
			var weakness := int(card.get("value", 1))
			_save_enemy_aliases(next)
			for enemy in next.get("enemies", []):
				if int(enemy.get("hp", 0)) > 0:
					enemy["weak"] = int(enemy.get("weak", 0)) + weakness
			_load_enemy_aliases(next)
			next["message"] += " · 모든 적에게 약화 %d 부여" % weakness
		"shatter":
			if int(next.get("enemy_hp", 0)) > 0:
				next["enemy_vulnerable"] = int(next.get("enemy_vulnerable", 0)) + 1
				_save_enemy_aliases(next)
				next["message"] += " · 취약 1 부여"
		"knee_strike", "scale_armor":
			if int(next.get("enemy_hp", 0)) > 0:
				next["enemy_weak"] = int(next.get("enemy_weak", 0)) + 2
				_save_enemy_aliases(next)
				next["message"] += " · 약화 2 부여"
		"odin_spear", "solar_fragment":
			var stacks := int(card["value"])
			_save_enemy_aliases(next)
			for enemy in next.get("enemies", []):
				if int(enemy.get("hp", 0)) > 0:
					enemy["weak"] = int(enemy.get("weak", 0)) + stacks
					enemy["vulnerable"] = int(enemy.get("vulnerable", 0)) + stacks
			_load_enemy_aliases(next)
			next["message"] += " · 모든 적에게 약화·취약 %d 부여" % stacks
		"demolish":
			if int(next.get("enemy_hp", 0)) > 0:
				next["enemy_vulnerable"] = int(next.get("enemy_vulnerable", 0)) + 2
				next["enemy_weak"] = int(next.get("enemy_weak", 0)) + 2
				_save_enemy_aliases(next)
				next["message"] += " · 취약·약화 2 부여"
		"adrenaline":
			next["player_hp"] = maxi(0, int(next.get("player_hp", 0)) - Bless.loss(next, 3, false))
			next["energy"] = int(next.get("energy", 0)) + int(card.get("value", 2))
			next["message"] += " · 체력 -3 · 에너지 +%d" % int(card.get("value", 2))
		"blood_struggle":
			next["player_hp"] = maxi(0, int(next.get("player_hp", 0)) - Bless.loss(next, 1, false))
			next["message"] += " · 체력 -1"
		"overload", "genius_invention":
			var gained_energy := int(card.get("value", 3))
			next["energy"] = int(next.get("energy", 0)) + gained_energy
			next["message"] += " · 에너지 +%d" % gained_energy
		"desperate_guard":
			next["pending_energy_loss"] = int(next.get("pending_energy_loss", 0)) + 1
		"battery":
			var battery_energy := int(card.get("value", 3))
			next["pending_battery_energy"] = int(next.get("pending_battery_energy", 0)) + battery_energy
			next["message"] += " · 다음 턴 에너지 +%d" % battery_energy
		"iron_song", "heavy_armor":
			var pending_song: Array = next.get("pending_iron_song", [])
			var repeats := 2 if effect == "iron_song" and bool(card.get("forged", card.get("upgraded", false))) else 1
			pending_song.append({"name": card.name, "turns": repeats, "amount": int(card.get("value", 0))})
			next["pending_iron_song"] = pending_song
			next["message"] += " · 다음 %d턴 시작 시 반복" % repeats
		"catch_breath":
			next["pending_random_turn_draws"] = int(next.get("pending_random_turn_draws", 0)) + 1
		"reverse_vulnerability":
			var transferred := int(next.get("player_vulnerable", 0))
			next["player_vulnerable"] = 0
			_save_enemy_aliases(next)
			for enemy in next.get("enemies", []):
				if int(enemy.get("hp", 0)) > 0:
					enemy["vulnerable"] = int(enemy.get("vulnerable", 0)) + transferred
			_load_enemy_aliases(next)
		"steel_storm", "sturdy_stance", "force_field", "recycling", "osiris_sun", "librarians_privilege", "law_research", "economics_research", "optics_research", "phoenix", "eridanus", "requiem", "citadel", "dice_wheel", "dice_rig_fate":
			Bless.install(next, card)
			next["message"] += " · 룰 활성화"
		"dash":
			var dash_draw_count := int(card.get("value", 0))
			if bool(card.get("forged", card.get("upgraded", false))):
				dash_draw_count = int(card.get("upgraded_value", dash_draw_count))
			var dash_drawn := _draw_random_cards(next, dash_draw_count)
			if not next.get("blessings", []).has("knowledge"):
				next["message"] += " · 카드를 무작위로 %d장 뽑음" % dash_drawn
		"evolution_theory":
			var evolution_gain := int(card.get("value", 1))
			Bless.install(next, card)
			next["message"] += " · 힘·강인함 %d 획득 · 룰 활성화" % evolution_gain
		"meteor":
			_apply_afterglow(next, int(next.stars) + int(next.temporary_solitaire_actions))
			next["stars"] = 0
			next["temporary_solitaire_actions"] = 0
			next["message"] += " · ★ 모두 소모"
		"orion":
			var orion_gain := int(card.get("value", 10))
			next["strength"] = int(next.get("strength", 0)) + orion_gain
			next["message"] += " · 힘 %d 획득" % orion_gain
		"ophiuchus":
			var healed := mini(int(card.get("value", 5)), int(next.get("max_player_hp", next.get("player_hp", 0))) - int(next.get("player_hp", 0)))
			next["player_hp"] = int(next.get("player_hp", 0)) + maxi(0, healed)
			next["message"] += " · 체력 %d 회복" % maxi(0, healed)
		"horologium":
			next["pending_extra_turns"] = int(next.get("pending_extra_turns", 0)) + 1
			next["message"] += " · 추가 턴 예약"
		"fermented_slime":
			next["energy"] = int(next.get("energy", 0)) + int(card.get("value", 1))
			next["message"] += " · 에너지 %d 획득" % int(card.get("value", 1))
		"relic":
			var relic_value := int(card.get("value", 4))
			var relic_enemies: Array = next.get("enemies", [])
			for enemy_index in range(relic_enemies.size()):
				var relic_enemy: Dictionary = relic_enemies[enemy_index]
				if str(relic_enemy.get("variant", "")) != "goblin":
					continue
				relic_enemy["strength"] = int(relic_enemy.get("strength", 0)) - relic_value
				relic_enemies[enemy_index] = relic_enemy
			next["enemies"] = relic_enemies
			_load_enemy_aliases(next, int(next.get("target_enemy_index", 0)))
			next["message"] += " · 도깨비 힘 %d 감소" % relic_value
		"plate_armor":
			var energy_gain := int(card.get("upgraded_value", card.get("value", 1))) if bool(card.get("forged", card.get("upgraded", false))) else int(card.get("value", 1))
			next["energy"] = int(next.get("energy", 0)) + energy_gain
			next["message"] += " · 에너지 %d 획득" % energy_gain
		"foresight":
			next["pending_foresight_draws"] = int(next.get("pending_foresight_draws", 0)) + int(card.get("draw", 2))
			next["message"] += " · 다음 턴 시작 시 드로우 예약"
		"light_travel_time":
			var pending_radiance: Array = next.get("pending_radiance", [])
			pending_radiance.append({"turns": 2, "count": int(card.get("value", 3))})
			next["pending_radiance"] = pending_radiance
			next["message"] += " · 다다음 턴 광채 %d장 예약" % int(card.get("value", 3))
		"transcend", "vela":
			next["player_invulnerability_turns"] = int(next.get("player_invulnerability_turns", 0)) + int(card.get("value", 2))
			next["message"] += " · 무적 %d 획득" % int(card.get("value", 2))
		"light_cluster", "reflected_light":
			next["hand"].append(_create_battle_radiance(next))
			sync_hand_stats(next)
			next["message"] += " · 광채 1장 생성"
		"large_prism", "nebula":
			var radiance_count := 3 if effect == "large_prism" else 1
			for _radiance_index in range(radiance_count):
				next["hand"].append(_create_battle_radiance(next))
				sync_hand_stats(next)
			next["message"] += " · 광채 %d장 생성" % radiance_count
			if effect == "nebula":
				next["stars"] = int(next.get("stars", 0)) + 2
				next["message"] += " · ★ 2 획득"
		"warm_up":
			var temporary_gain := int(card.get("value", 4))
			next["strength"] = int(next.get("strength", 0)) + 1 + temporary_gain
			next["pending_strength_loss"] = int(next.get("pending_strength_loss", 0)) + temporary_gain
			next["message"] += " · 힘 %d 획득 · 턴 종료 시 힘 %d 감소" % [1 + temporary_gain, temporary_gain]
		"supernova":
			if int(next.get("stars", 0)) >= 3:
				next["stars"] = int(next.get("stars", 0)) - 3
				_apply_afterglow(next, 3)
				next["energy"] = int(next.get("energy", 0)) + 3
				next["message"] += " · ★ 3 소모 · 에너지 3 획득"
		"wish":
			var wish_random := RandomNumberGenerator.new()
			wish_random.seed = int(next.get("battle_seed", 0))
			if next.has("wish_random_state"):
				wish_random.state = int(next["wish_random_state"])
			for _wish_index in range(int(card.get("value", 3))):
				var wish_card := CardCatalog.create_random_rare_token(int(next["next_generated_card_id"]), wish_random)
				next["next_generated_card_id"] = int(next["next_generated_card_id"]) - 1
				next["hand"].append(wish_card)
				sync_hand_stats(next)
			next["wish_random_state"] = wish_random.state
			next["message"] += " · 무작위 희귀 카드 %d장 생성" % int(card.get("value", 3))
		"rapid_fire":
			var stacks := rapid_fire_stacks(next) + 1
			next["repeat_next_attack_count"] = stacks
			next["repeat_next_attack"] = true
			next["message"] += " · 다음 공격 %d회 발동" % (1 + stacks)
		"parallel_mirror":
			var copied_count := 0
			var current_hand: Array = next.get("hand", []).duplicate()
			for held_card in current_hand:
				if int(held_card.get("id", -1)) != card_id and str(held_card.get("effect", "")) == "radiance":
					var copy: Dictionary = held_card.duplicate(true)
					copy["id"] = int(next["next_generated_card_id"])
					next["next_generated_card_id"] = int(next["next_generated_card_id"]) - 1
					copy["revealed"] = true
					next["hand"].append(copy)
					sync_hand_stats(next)
					copied_count += 1
			next["message"] += " · 광채 %d장 복사" % copied_count
		"dice_lucky_seven":
			DiceRules.gain_die(next, 7, play_view)
			DiceRules.gain_die(next, 7, play_view)
		"dice_shooting_star":
			next["stars"] = int(next.get("stars", 0)) + 1
			DiceRules.gain_die(next, -1, play_view)
			next["message"] += " · ★ 1 획득"
		"dice_lucky_coin":
			var coin := DiceRules.gain_die(next, -1, play_view)
			if coin.gained and coin.effective >= 11:
				next["energy"] += 1
				next["message"] += " · 에너지 +1"
		"dice_shield":
			DiceRules.gain_die(next, -1, play_view)
		"dice_throw":
			DiceRules.gain_die(next, 10, play_view)
			next["message"] += " · 10 주사위 획득"
		"dice_treasure_pouch":
			DiceRules.gain_die(next, 5, play_view)
			DiceRules.gain_die(next, 15, play_view)
			next["message"] += " · 5와 15 주사위 획득"
		"dice_brass_die":
			DiceRules.gain_die(next, 12, play_view)
			next["message"] += " · 12 주사위 획득"
		"dice_luck_test", "dice_daring_toss", "dice_twin_fangs":
			DiceRules.gain_dice(next, 2, play_view)
			next["message"] += " · 주사위 2개 획득"
		"dice_bold_strike":
			DiceRules.gain_die(next, 8, play_view)
			DiceRules.gain_die(next, 10, play_view)
			DiceRules.gain_die(next, 15, play_view)
			next["message"] += " · 8, 10, 15 주사위 획득"
		"dice_cascade":
			DiceRules.gain_dice(next, 3, play_view)
			var dropped := DiceRules.discard_lowest(next)
			if bool(dropped.get("discarded", false)):
				next["message"] += " · 주사위 3개 획득 · 최저 주사위(%d) 버림" % int(dropped.get("effective", 0))
			else:
				next["message"] += " · 주사위 3개 획득"
		"dice_counter_roll":
			var counter_res := DiceRules.consume_qualifying(next, 5)
			if bool(counter_res.get("consumed", false)):
				DiceRules.gain_dice(next, 1, play_view)
				next["message"] += " · 주사위(%d) 소모 · 주사위 1개 획득" % int(counter_res.get("effective", 0))
		"dice_lucky_punch":
			if int(next.get("enemy_hp", 0)) > 0:
				var punch_res := DiceRules.consume_qualifying(next, 12)
				if bool(punch_res.get("consumed", false)):
					next["enemy_weak"] = int(next.get("enemy_weak", 0)) + 1
					next["enemy_vulnerable"] = int(next.get("enemy_vulnerable", 0)) + 1
					_save_enemy_aliases(next)
					next["message"] += " · 주사위(%d) 소모 · 약화·취약 1 부여" % int(punch_res.get("effective", 0))
		"dice_palm_reading":
			var palm_res := DiceRules.consume_card_die(next, effect)
			if bool(palm_res.get("consumed", false)):
				next["stars"] = int(next.get("stars", 0)) + 1
				var palm_drawn := _draw_random_cards(next, 3)
				next["message"] += " · 주사위(%d) 소모 · ★ 1 획득" % int(palm_res.get("effective", 0))
				if not next.get("blessings", []).has("knowledge"):
					next["message"] += " · 무작위로 %d장 뽑음" % palm_drawn
		"dice_refracted_ray":
			var ray_count := 1
			var ray_res := DiceRules.consume_qualifying(next, 15)
			if bool(ray_res.get("consumed", false)):
				ray_count += 2
			for _r in range(ray_count):
				next["hand"].append(_create_battle_radiance(next))
				sync_hand_stats(next)
			next["message"] += " · 광채 %d장 생성" % ray_count
		"dice_godsend":
			var godsend_res := DiceRules.consume_card_die(next, effect)
			if bool(godsend_res.get("consumed", false)):
				next["energy"] = int(next.get("energy", 0)) + 2
				var avail_godsend := _available_draw_card_count(next)
				next["pending_draws"] = mini(int(next.get("pending_draws", 0)) + 2, avail_godsend)
				next["message"] += " · 주사위(%d) 소모 · 에너지 +2 · 2장 드로우" % int(godsend_res.get("effective", 0))
		"dice_catastrophe":
			var cat_res := DiceRules.consume_card_die(next, effect)
			if bool(cat_res.get("consumed", false)):
				_save_enemy_aliases(next)
				for enemy in next.get("enemies", []):
					if int(enemy.get("hp", 0)) > 0:
						enemy["weak"] = int(enemy.get("weak", 0)) + 3
						enemy["vulnerable"] = int(enemy.get("vulnerable", 0)) + 3
				_load_enemy_aliases(next)
				next["message"] += " · 주사위(%d) 소모 · 모든 적 약화·취약 3 부여" % int(cat_res.get("effective", 0))
		"dice_critical":
			var crit_res := DiceRules.consume_card_die(next, effect)
			if bool(crit_res.get("consumed", false)):
				next["double_next_attack_damage"] = true
				next["message"] += " · 주사위(%d) 소모 · 다음 공격 피해 2배" % int(crit_res.get("effective", 0))
		"dice_discard_lowest":
			var discarded_all := DiceRules.consume_all(next)
			if not discarded_all.is_empty():
				next["stars"] = int(next.get("stars", 0)) + discarded_all.size()
				next["message"] += " · 주사위 %d개 버림 · ★ %d 획득" % [discarded_all.size(), discarded_all.size()]
		"dice_fusion":
			var fuse_res := DiceRules.fuse_if_at_most_20(next)
			if bool(fuse_res.get("fused", false)):
				DiceRules.record_roll(play_view, int(fuse_res["value"]))
				next["message"] += " · 주사위 %d개 융합 -> %d" % [int(fuse_res.get("count", 0)), int(fuse_res.get("value", 0))]
		"dice_polarize":
			var pol_res := DiceRules.polarize(next)
			if bool(pol_res.get("applied", false)):
				next["message"] += " · 양극화 (%d→%d / %d→%d)" % [
					int(pol_res.get("low_before", 0)), int(pol_res.get("low_after", 0)),
					int(pol_res.get("high_before", 0)), int(pol_res.get("high_after", 0)),
				]
		"dice_golden_die":
			var gold_forged := bool(card.get("forged", card.get("upgraded", false)))
			var boost_amount := int(card.get("upgraded_value", 4)) if gold_forged else int(card.get("value", 2))
			var gold_res := DiceRules.boost_highest(next, boost_amount)
			if bool(gold_res.get("applied", false)):
				next["message"] += " · 최고 주사위 %d→%d" % [int(gold_res.get("before", 0)), int(gold_res.get("after", 0))]
			elif next.get("dice", []).is_empty():
				var face := 16 if gold_forged else 12
				DiceRules.gain_die(next, face, play_view)
				next["message"] += " · %d 주사위 획득" % face
		"dice_gambling":
			var extra_die := DiceRules.gain_die(next)
			var rerolled := DiceRules.reroll_all(next)
			if extra_die.gained and extra_die.discarded_lowest == -1:
				DiceRules.record_roll(play_view, rerolled.back())
			if not rerolled.is_empty():
				next["message"] += " · 주사위 %d개 재굴림" % rerolled.size()
		"dice_flip_fate":
			var flip_res := DiceRules.flip_lowest(next)
			if bool(flip_res.get("applied", false)):
				next["message"] += " · 최저 주사위 뒤집기 %d→%d" % [int(flip_res.get("before", 0)), int(flip_res.get("after", 0))]
		"dice_gold_and_silver":
			DiceRules.gain_die(next, 1, play_view)
			DiceRules.gain_die(next, 20, play_view)
			next["message"] += " · 1과 20 주사위 획득"
		"dice_twenty_leaf_clover":
			var clover := DiceRules.gain_die(next, int(card["value"]), play_view)
			if bool(clover["gained"]):
				next["message"] += " · 주사위 %d 획득" % int(clover["value"])
		"dice_echo":
			var echo_res := DiceRules.consume_card_die(next, effect)
			if bool(echo_res.get("consumed", false)):
				var prev_triggers := int(next.get("next_card_echo_triggers", 0))
				next["next_card_echo_triggers"] = (prev_triggers + 2) if prev_triggers > 1 else 3
				next["message"] += " · 주사위(%d) 소모 · 다음 카드 %d회 발동" % [
					int(echo_res.get("effective", 0)), int(next["next_card_echo_triggers"])]


static func _bring_random_rules(state: Dictionary, count: int) -> int:
	var random := RandomNumberGenerator.new()
	var sequence := int(state.get("random_draw_sequence", 0))
	random.seed = int(state.get("battle_seed", 0)) + int(state.get("turn", 1)) * 104729 + sequence * 7919
	state["random_draw_sequence"] = sequence + 1
	var files: Array = state["piles"]
	var brought := 0
	for _draw in range(count):
		var choices: Array[Vector2i] = []
		for file_index in range(files.size()):
			for card_index in range(files[file_index].size()):
				if bool(files[file_index][card_index].get("rule", false)):
					choices.append(Vector2i(file_index, card_index))
		if choices.is_empty():
			break
		var choice := choices[random.randi_range(0, choices.size() - 1)]
		var card: Dictionary = files[choice.x].pop_at(choice.y)
		card["revealed"] = true
		card["battle_cost_discount"] = int(card.get("battle_cost_discount", 0)) + 1
		state["hand"].append(card)
		_reveal_file_top(files[choice.x])
		brought += 1
	return brought


static func _apply_per_run_draws_and_pile_ops(next: Dictionary, card: Dictionary, effect: String) -> void:
	var available_draws := _available_draw_card_count(next)
	var draw_count := int(card.get("draw", 0))
	if bool(card.get("forged", card.get("upgraded", false))):
		draw_count = int(card.get("upgraded_draw", draw_count))
	if effect == "draw_each_file" or (effect == "file_draw" and bool(card.get("forged", card.get("upgraded", false)))):
		_draw_from_each_file(next)
	elif effect == "file_draw":
		next["pending_pile_draw_count"] = mini(int(next.get("pending_pile_draw_count", 0)) + int(card.get("draw", 0)), available_draws)
	elif effect == "draw_entire_file" and available_draws > 0:
		next["pending_entire_file_draws"] = int(next.get("pending_entire_file_draws", 0)) + 1
		next["pending_pile_draw_count"] = SolitaireRules.MAX_FILE_HEIGHT
	elif draw_count > 0 and effect != "foresight" and effect != "saeongjima":
		if bool(card.get("draw_randomly", false)) and not next.get("blessings", []).has("knowledge"):
			if available_draws > 0:
				var drawn := _draw_random_cards(next, draw_count)
				next["message"] += " · 카드를 무작위로 %d장 뽑음" % drawn
		else:
			next["pending_draws"] = mini(int(next.get("pending_draws", 0)) + draw_count, available_draws)
	if bool(card.get("discard_pile_top", false)) or effect == "boomerang":
		var has_cards := false
		for pile in next["piles"]:
			if not pile.is_empty():
				has_cards = true
				break
		if has_cards:
			var discard_top := bool(card.get("discard_pile_top", false))
			next["pending_pile_operation"] = "discardTop" if discard_top else "moveTopToBottom"
			next["pending_pile_operation_count"] = int(next.get("pending_pile_operation_count", 0)) + 1


static func _exhaust_card(state: Dictionary, card: Dictionary, installed := false) -> void:
	state.exhausted.append(card)
	# Installed rules share the exhaust ledger, but remain in play.
	if installed:
		return
	for rule in state.get("active_rule_cards", []):
		if rule.get("effect") == "requiem":
			state.player_block += int(rule.value)


static func _finalize_card_destination_and_draws(next: Dictionary, card: Dictionary, effect: String) -> void:
	if bool(next.get("double_next_attack_damage", false)) and _is_attack_card(card):
		next["double_next_attack_damage"] = false
	next["pending_play_card_id"] = -1
	next["pending_discard_count"] = 0
	if not card.get("token", false) and str(card.get("rarity", "")) == "permanent":
		var consumed: Dictionary = next.get("permanent_consumed", {})
		var editions: Array = next.get("deck_editions", [])
		var recycle_first_card := editions.has("recycle") \
				and not bool(next.get("recycle_used", false))
		if recycle_first_card:
			next["recycle_used"] = true
		else:
			var origin := int(card.get("permanent_origin_id", card.get("id", -1)))
			if origin > 0:
				consumed[origin] = true
		next["permanent_consumed"] = consumed
		_exhaust_card(next, card)
	elif card.get("exhaust", false) and not card.get("rule", false) and not card.get("token", false) \
			and next.get("deck_editions", []).has("rebirth") and not next.get("rebirth_used", false):
		next["rebirth_used"] = true
		next.discard.append(card)
	elif bool(card.get("exhaust", false)) or bool(card.get("rule", false)) or bool(card.get("token", false)):
		_exhaust_card(next, card, bool(card.get("rule", false)))
	else:
		next["discard"].append(card)
	var available_draws := _available_draw_card_count(next)
	if _all_enemies_defeated(next) or int(next.get("player_hp", 0)) <= 0:
		next["pending_draws"] = 0
		next["pending_pile_draw_count"] = 0
		next["pending_entire_file_draws"] = 0
		next["pending_pile_operation"] = ""
		next["pending_pile_operation_count"] = 0
		return
	next["pending_draws"] = mini(int(next.get("pending_draws", 0)), available_draws)
	if int(next.get("pending_pile_draw_count", 0)) > 0:
		next["message"] += " · 카드를 뽑을 파일을 선택하세요."
	elif int(next.get("pending_draws", 0)) > 0:
		next["message"] += " · 드로우할 파일을 선택하세요."
	elif int(card.get("draw", 0)) > 0 and effect not in ["foresight", "saeongjima", "draw_each_file", "file_draw"] \
		and available_draws == 0:
		next["message"] += " · 드로우할 카드가 없습니다."
	if str(next.get("pending_pile_operation", "")) != "":
		var discard_top := str(next.get("pending_pile_operation", "")) == "discardTop"
		next["message"] += " · 맨 위 카드를 %s 파일을 선택하세요." % ("버릴" if discard_top else "맨 밑으로 옮길")


static func _resolve_post_play_outcomes(next: Dictionary, card: Dictionary, card_id: int, effect: String, thorn_damage_total: int, was_confused: bool, play_view: Variant) -> Dictionary:
	_save_enemy_aliases(next)
	_resolve_enemy_death_effects(next, play_view)
	_ensure_living_target(next)
	if play_view is Dictionary:
		play_view["resolved_message"] = str(next.get("message", ""))
	if next.has("phoenix_pending"):
		# Lethal card costs, thorns and explosions end the player's turn.
		return end_turn(next)
	if int(next["player_hp"]) <= 0:
		next["status"] = "lost"
		if effect == "adrenaline" and thorn_damage_total == 0:
			next["message"] = "아드레날린의 체력 손실로 쓰러졌습니다."
		elif effect == "blood_struggle" and thorn_damage_total == 0:
			next["message"] = "혈투의 체력 손실로 쓰러졌습니다."
		elif thorn_damage_total > 0:
			next["message"] = "가시 피해로 쓰러졌습니다."
		else:
			next["message"] = "폭발 피해로 쓰러졌습니다."
	elif _all_enemies_defeated(next):
		next["status"] = "won"
		next["message"] = "승리! 모든 적을 쓰러뜨렸습니다."
	else:
		_refresh_enemy_intent(next)
	next["pending_after_play_card_id"] = card_id if was_confused else -1
	next = _auto_resolve_forced_pile_discard(next, play_view)
	next = _finish_card_effects(next, play_view)
	if play_view is Dictionary:
		play_view["resolved_message"] = str(next.get("message", ""))
	return next


static func _finish_card_effects(state: Dictionary, play_view: Variant = null) -> Dictionary:
	state = _finish_confusion(state, play_view)
	if state.has("ammo_hits"):
		_blessing_hits(state, play_view)
	return _jackpot(state)


static func _finish_confusion(state: Dictionary, play_view: Variant) -> Dictionary:
	sync_hand_stats(state)
	var played_id := int(state.get("pending_after_play_card_id", -1))
	if played_id < 0:
		return state
	if int(state.get("pending_draws", 0)) > 0 or int(state.get("pending_pile_draw_count", 0)) > 0 \
			or int(state.get("pending_smuggle", 0)) > 0 \
			or str(state.get("pending_pile_operation", "")) != "" or int(state.get("pending_play_card_id", -1)) >= 0:
		return state
	state["pending_after_play_card_id"] = -1
	if state.get("status") != "playing" or int(state.get("player_confusion", 0)) <= 0:
		return state
	var candidates: Array[int] = []
	for index in state.get("hand", []).size():
		if int(state["hand"][index].get("id", -1)) != played_id:
			candidates.append(index)
	if candidates.is_empty():
		return state
	var random := RandomNumberGenerator.new()
	random.seed = int(state.get("battle_seed", 0)) + 15485863
	if state.has("confusion_random_state"):
		random.state = int(state["confusion_random_state"])
	var index := candidates[random.randi_range(0, candidates.size() - 1)]
	state["confusion_random_state"] = random.state
	var discarded: Dictionary = state["hand"].pop_at(index)
	var draws := _discard_card(state, discarded, false, true, true, play_view)
	state["confusion_sequence"] = int(state.get("confusion_sequence", 0)) + 1
	state["last_confusion_discard_id"] = int(discarded.get("id", -1))
	state["message"] += " · 혼란: %s 버림" % discarded.get("name", "카드")
	if draws > 0:
		_draw_random_cards(state, draws)
	_refresh_enemy_intent(state)
	return state


static func _auto_resolve_forced_pile_discard(state: Dictionary, play_view: Variant = null) -> Dictionary:
	if str(state.get("pending_pile_operation", "")) != "discardTop":
		return state
	var files: Array = state.get("piles", [])
	var eligible_file_index := -1
	for file_index in range(files.size()):
		if files[file_index].is_empty():
			continue
		if eligible_file_index >= 0:
			return state
		eligible_file_index = file_index
	if eligible_file_index >= 0:
		return resolve_pile_operation(state, eligible_file_index, play_view)
	var next := state.duplicate(true)
	next["pending_pile_operation"] = ""
	next["pending_pile_operation_count"] = 0
	next["pending_sweep"] = false
	next["message"] = "버릴 파일 맨 위 카드가 없습니다."
	return _finish_card_effects(next, play_view)


static func preview_attack_hit(state: Dictionary, target_index: int, base_damage: int, weak_override: int = -1) -> int:
	var enemies: Array = state.get("enemies", [])
	if target_index < 0 or target_index >= enemies.size():
		return 0
	var enemy: Dictionary = enemies[target_index]
	if int(enemy.get("hp", 0)) <= 0:
		return 0
	var strength := int(state.get("strength", 0)) + hand_stat_bonus_delta(state)
	var solitaire_bonus := int(enemy.get("solitaire_hit_bonus", 0)) * int(enemy.get("solitaire_hit_bonus_stacks", 0))
	var raw_damage := base_damage + strength + solitaire_bonus
	var weak := int(state.get("player_weak", 0)) if weak_override < 0 else weak_override
	var damage := StatusRules.attack_damage(
		raw_damage, weak, int(enemy.get("vulnerable", 0)), bool(state.get("double_next_attack_damage", false))
	)
	var mitigation := _attack_mitigation(raw_damage, damage, bool(enemy.get("quickness_ready", false)),
		int(enemy.get("boon", 0)), int(enemy.get("sturdy_threshold", 0)))
	match mitigation:
		AttackMitigation.QUICKNESS, AttackMitigation.BOON:
			return 0
		AttackMitigation.STURDY:
			return 1
	return damage - mini(damage, int(enemy.get("physical_block", 0)))


enum AttackMitigation { NONE, QUICKNESS, BOON, STURDY }


static func _attack_mitigation(raw_damage: int, damage: int, quickness: bool, boon: int, sturdy: int) -> AttackMitigation:
	if quickness:
		return AttackMitigation.QUICKNESS
	if raw_damage > 0 and boon > 0:
		return AttackMitigation.BOON
	if sturdy > 0 and damage > 0 and damage <= sturdy:
		return AttackMitigation.STURDY
	return AttackMitigation.NONE


static func _resolve_attack_hit(state: Dictionary, target_index: int, base_damage: int) -> Dictionary:
	sync_hand_stats(state)
	_load_enemy_aliases(state, target_index)
	if int(state.get("enemy_hp", 0)) <= 0:
		return {"damage": 0, "thorns": 0}
	var solitaire_bonus := int(state.get("enemy_solitaire_hit_bonus", 0)) * int(state.get("enemy_solitaire_hit_bonus_stacks", 0))
	var raw_attack_damage := base_damage + int(state.get("strength", 0)) + solitaire_bonus
	var hit_damage := StatusRules.attack_damage(
		raw_attack_damage,
		int(state.get("player_weak", 0)),
		int(state.get("enemy_vulnerable", 0)),
		bool(state.get("double_next_attack_damage", false))
	)
	var mitigation := _attack_mitigation(raw_attack_damage, hit_damage, bool(state.get("enemy_quickness_ready", false)),
		int(state.get("enemy_boon", 0)), int(state.get("enemy_sturdy_threshold", 0)))
	if mitigation == AttackMitigation.QUICKNESS:
		state["enemy_quickness_ready"] = false
		_save_enemy_aliases(state)
		return {"damage": 0, "thorns": 0}
	var thorn_damage := int(state.get("enemy_thorns", 0)) if raw_attack_damage > 0 else 0
	if mitigation == AttackMitigation.BOON:
		state["enemy_boon"] = int(state.get("enemy_boon", 0)) - 1
		_save_enemy_aliases(state)
		return {"damage": 0, "thorns": thorn_damage}
	if mitigation == AttackMitigation.STURDY:
		state["enemy_hp"] = maxi(0, int(state.get("enemy_hp", 0)) - 1)
		_save_enemy_aliases(state)
		_check_enemy_half_hp_passive(state, target_index)
		return {"damage": 1, "thorns": thorn_damage}
	var enemy_blocked := mini(hit_damage, int(state.get("enemy_physical_block", 0)))
	state["enemy_physical_block"] = int(state.get("enemy_physical_block", 0)) - enemy_blocked
	var dealt := hit_damage - enemy_blocked
	state["enemy_hp"] = maxi(0, int(state.get("enemy_hp", 0)) - dealt)
	_save_enemy_aliases(state)
	_check_enemy_half_hp_passive(state, target_index)
	return {"damage": dealt, "thorns": thorn_damage}


static func _begin_eclipse_draw(state: Dictionary, draw_view: Variant, opening: bool, allow_clear := false) -> bool:
	var count := _available_draw_card_count(state)
	var indexes := unsealed_file_indexes(state)
	# A hand that would empty the board pauses for CLEAR before the first choice.
	# Never reshuffle a sealed card or repeat CLEAR when the player resumes.
	if allow_clear and count <= ECLIPSE_DRAWS and not state.discard.is_empty() \
			and sealed_file_indexes(state).all(func(i): return state.piles[i].is_empty()):
		var returning := {}
		_draw_from_file_indexes(state, indexes, draw_view, returning)
		_refill_files(state, returning, draw_view)
		state["refill_draw_files"] = unsealed_file_indexes(state)
		_refresh_enemy_intent(state)
		return true
	_record_draw_start(state, indexes, draw_view)
	if count == 0:
		state["message"] = "드로우할 카드가 없습니다."
		return false
	state["pending_draws"] = mini(ECLIPSE_DRAWS, count)
	state["eclipse_opening"] = opening
	state["message"] = "드로우할 파일을 선택하세요. (남은 %d장)" % state.pending_draws
	_refresh_enemy_intent(state)
	return true


static func _draw_from_files(state: Dictionary, draw_view: Variant = null, defer_refill := false) -> void:
	var hand: Array = state["hand"]
	var files: Array = state["piles"]
	var file_indexes := unsealed_file_indexes(state)
	var empty_file_indexes: Array[int] = []
	var can_clear: bool = defer_refill and not state["discard"].is_empty()
	for index in files.size():
		if files[index].is_empty():
			if index in file_indexes:
				empty_file_indexes.append(index)
		elif files[index].size() > 1 or index not in file_indexes:
			can_clear = false
	var returning := {}
	_draw_from_file_indexes(state, file_indexes, draw_view, returning if can_clear else null)
	var any_files_remaining := false
	for pile in state["piles"]:
		if not pile.is_empty():
			any_files_remaining = true
			break
	if any_files_remaining:
		if not hand.is_empty():
			state["message"] = "각 파일의 맨 위 카드를 손패로 가져왔습니다."
		else:
			state["message"] = "남은 파일이 봉인되어 카드를 가져오지 못했습니다."
		return
	if not state["discard"].is_empty():
		_refill_files(state, returning, draw_view)
		if defer_refill:
			state["refill_draw_files"] = unsealed_file_indexes(state)
		else:
			_draw_from_file_indexes(state, empty_file_indexes)
		return
	if hand.is_empty():
		state["message"] = "드로우할 카드가 없습니다."
	else:
		state["message"] = "각 파일의 맨 위 카드를 손패로 가져왔습니다."


static func _refill_files(state: Dictionary, returning: Dictionary, draw_view: Variant) -> void:
	if draw_view is Dictionary:
		var cleared: Dictionary = state.duplicate(true)
		_refresh_enemy_intent(cleared)
		draw_view["cleared"] = cleared
		draw_view["returning"] = returning
	var reshuffle_count := int(state.get("reshuffle_count", 0)) + 1
	state["reshuffle_count"] = reshuffle_count
	var random := RandomNumberGenerator.new()
	random.seed = int(state.get("battle_seed", 0)) + reshuffle_count * 104729 + int(state.get("turn", 1)) * 7919
	_reshuffle_discard_into_files(state, random, returning)
	_queue_full_files(state)
	state["message"] = "버린 카드를 파일로 다시 섞었습니다."


static func _record_draw_start(state: Dictionary, file_indexes: Array[int], draw_view: Variant) -> void:
	if draw_view is Dictionary and not draw_view.has("before"):
		var before_draw: Dictionary = state.duplicate(true)
		_refresh_enemy_intent(before_draw)
		draw_view["before"] = before_draw
		draw_view["file_indexes"] = file_indexes


static func _draw_from_file_indexes(state: Dictionary, file_indexes: Array[int], draw_view: Variant = null,
		returning: Variant = null) -> void:
	_record_draw_start(state, file_indexes, draw_view)
	var files: Array = state["piles"]
	var blocked := sealed_file_indexes(state)
	for file_index in file_indexes:
		if file_index < 0 or file_index >= files.size() or blocked.has(file_index):
			continue
		var pile: Array = files[file_index]
		if pile.is_empty():
			continue
		if returning is Dictionary:
			returning[file_index] = pile.pop_back()
			continue
		_draw_from_file(state, pile)
	if state["hand"].is_empty():
		state["message"] = "드로우할 카드가 없습니다."


static func _refresh_enemy_intent(state: Dictionary) -> void:
	sync_hand_stats(state)
	if state.get("enemy_stunned", false):
		state["enemy_intent"] = "행동 취소"
		state["enemy_attack"] = 0
		return
	var enemy := {
		"name": state.get("enemy_name", ""),
		"actions": state["enemy_actions"],
		"action_index": state["enemy_action_index"],
		"strength": state["enemy_strength"],
		"physical_block": state.get("enemy_physical_block", 0),
		"weak": state.get("enemy_weak", 0),
		"vulnerable": state.get("enemy_vulnerable", 0),
		"player_vulnerable": state.get("player_vulnerable", 0),
		"first_action_completed": state.get("enemy_first_action_completed", false),
		"hand_strength_gain": state.get("enemy_hand_strength_gain", 0),
		"empty_energy_strength_gain": state.get("enemy_empty_energy_strength_gain", 0),
	}
	state["enemy_intent"] = EnemyCatalog.intent_text(enemy, int(state.get("energy", STARTING_ENERGY)), state.get("hand", []).size())
	state["enemy_attack"] = 0
	var actions: Array = state["enemy_actions"]
	if not actions.is_empty():
		if int(state.get("player_invulnerability_turns", 0)) > 0:
			state["enemy_intent"] += " · 무적"
		var action: Dictionary = actions[int(state["enemy_action_index"])]
		if int(action.get("damage", 0)) <= 0:
			return
		var temporary_strength := _temporary_enemy_strength(state)
		var raw_per_hit := EnemyCatalog.attack_base_damage(action, enemy.physical_block) + int(state["enemy_strength"]) + temporary_strength
		for _hit_index in range(maxi(1, int(action.get("hits", 1)))):
			state["enemy_attack"] += StatusRules.attack_damage(
				raw_per_hit,
				int(state.get("enemy_weak", 0)),
				int(state.get("player_vulnerable", 0))
			)
		if state.get("blessings", []).has("slow"):
			state.enemy_attack *= 2


static func _discard_card(state: Dictionary, card: Dictionary, is_discard_x: bool = false, explicit_discard: bool = false, from_hand: bool = false, view: Variant = null) -> int:
	sync_hand_stats(state)
	if from_hand:
		_last_card(state)
	var triggers_discard := is_discard_x or explicit_discard
	if triggers_discard:
		state["discard_count"] = int(state.get("discard_count", 0)) + 1
		for rule_card in state.get("active_rule_cards", []):
			if str(rule_card.get("effect", "")) == "recycling":
				state["strength"] = int(state.get("strength", 0)) + int(rule_card.get("value", 1))
				state["message"] += " · %s: 힘 1 획득" % CardCatalog.RECYCLING_NAME
	if not bool(card.get("token", false)) and not state.get("extracted_card_ids", {}).has(card.get("id")):
		state["discard"].append(card)
	if triggers_discard and from_hand and not state.get("cycle_used", false):
		var cycle := DeckEditions.tier(state.get("deck_editions", []), "cycle")
		if cycle > 0:
			state["cycle_used"] = true
			_draw_random_cards(state, 3 if cycle == 3 else 2)
			if cycle == 3:
				state["energy"] += 1
	if triggers_discard and card.get("effect") == "dice_keepsake":
		DiceRules.gain_dice(state, 3, view)
	if triggers_discard and str(card.get("effect", "")) == "saeongjima":
		return int(card.get("draw", 2))
	return 0


static func _discard_turn_end_hand(state: Dictionary, original_hand: Array) -> void:
	if state.get("blessings", []).has("white"):
		return
	var discarded_ids: Dictionary = {}
	var saeongjima_draw_count := 0
	for card in original_hand:
		if bool(card.get("preserve", false)) or bool(card.get("retain", false)):
			continue
		var card_id := int(card.get("id", -1))
		discarded_ids[card_id] = true
		saeongjima_draw_count += _discard_card(state, card)
	var remaining_hand: Array = []
	for card in state["hand"]:
		if not discarded_ids.has(int(card.get("id", -1))):
			remaining_hand.append(card)
	state["hand"] = remaining_hand
	sync_hand_stats(state)
	if saeongjima_draw_count > 0:
		_draw_random_cards(state, saeongjima_draw_count)


static func _temporary_enemy_strength(state: Dictionary) -> int:
	var strength := int(state.get("enemy_empty_energy_strength_gain", 0)) if int(state.get("energy", 0)) <= 0 else 0
	if not state.get("hand", []).is_empty():
		strength += int(state.get("enemy_hand_strength_gain", 0))
	return strength


static func _draw_from_file(state: Dictionary, pile: Array) -> void:
	var card: Dictionary = pile.pop_back()
	card["revealed"] = true
	_reveal_file_top(pile)
	_add_drawn_card(state, card)


static func _add_drawn_card(state: Dictionary, card: Dictionary) -> void:
	state["hand"].append(card)
	sync_hand_stats(state)


static func _apply_afterglow(state: Dictionary, spent: int) -> void:
	if spent <= 0:
		return
	for rule_card in state.get("active_rule_cards", []):
		if rule_card.get("effect") == "force_field":
			state["player_block"] = int(state.get("player_block", 0)) + spent * int(rule_card["value"])


static func _draw_random_cards(state: Dictionary, count: int) -> int:
	if state.get("blessings", []).has("knowledge"):
		_blessing_draws(state, count)
		return 0
	var random := RandomNumberGenerator.new()
	var sequence := int(state.get("random_draw_sequence", 0))
	random.seed = int(state.get("battle_seed", 0)) + int(state.get("turn", 1)) * 104729 + sequence * 7919
	state["random_draw_sequence"] = sequence + 1
	var drawn_count := 0
	for _draw_index in range(maxi(0, count)):
		var files: Array = state["piles"]
		var available_files: Array[int] = []
		var blocked := sealed_file_indexes(state)
		for file_index in range(files.size()):
			if not files[file_index].is_empty() and not blocked.has(file_index):
				available_files.append(file_index)
		if available_files.is_empty():
			break
		var chosen_file := available_files[random.randi_range(0, available_files.size() - 1)]
		var pile: Array = state["piles"][chosen_file]
		_draw_from_file(state, pile)
		drawn_count += 1
	return drawn_count


static func _available_draw_card_count(state: Dictionary) -> int:
	var count := 0
	var files: Array = state.get("piles", [])
	var blocked := sealed_file_indexes(state)
	for file_index in range(files.size()):
		if not blocked.has(file_index):
			count += files[file_index].size()
	return count


static func _draw_from_each_file(state: Dictionary) -> int:
	var drawn_count := 0
	var blocked := sealed_file_indexes(state)
	for file_index in range(state["piles"].size()):
		var pile: Array = state["piles"][file_index]
		if blocked.has(file_index):
			continue
		if pile.is_empty():
			continue
		_draw_from_file(state, pile)
		drawn_count += 1
	state["message"] += " · 각 파일에서 %d장 드로우" % drawn_count
	return drawn_count


static func _reshuffle_discard_into_files(state: Dictionary, random: RandomNumberGenerator, returning: Dictionary = {}) -> void:
	var discard: Array = state["discard"]
	var excluded_ids: Dictionary = {}
	for card in returning.values():
		excluded_ids[int(card.get("id", -1))] = true
	for card in state.get("exhausted", []):
		excluded_ids[int(card.get("id", -1))] = true
	for card in state.get("hand", []):
		excluded_ids[int(card.get("id", -1))] = true
	for pile in state.get("piles", []):
		for card in pile:
			excluded_ids[int(card.get("id", -1))] = true
	var eligible: Array = []
	for card in discard:
		if not bool(card.get("token", false)) and not excluded_ids.has(int(card.get("id", -1))):
			eligible.append(card)
	if eligible.is_empty() and returning.is_empty():
		state["discard"] = []
		return
	_shuffle(eligible, random)
	state["discard"] = []
	var cards_per_file := int(state.get("cards_per_file", CARDS_PER_FILE))
	var pile_count := maxi(1, state.get("piles", []).size())
	if eligible.size() - (pile_count - 1) * cards_per_file > SolitaireRules.MAX_FILE_HEIGHT:
		pile_count = ceili(float(eligible.size() - SolitaireRules.MAX_FILE_HEIGHT) / cards_per_file) + 1
	var new_files: Array = []
	for _pile_index in range(pile_count):
		new_files.append([])
	for card_index in range(eligible.size()):
		var pile_index := mini(int(card_index / cards_per_file), pile_count - 1)
		var card: Dictionary = eligible[card_index]
		card["revealed"] = false
		new_files[pile_index].append(card)
	# Only reveal the final top once the interrupted draw has returned.
	for index in returning:
		var pile: Array = new_files[index]
		# Eclipse can reach CLEAR with several undrawn cards in the same file.
		pile.append_array(state.piles[index])
		var overflow := pile.size() + 1 - SolitaireRules.MAX_FILE_HEIGHT
		if overflow > 0:
			new_files.append(pile.slice(0, overflow))
			pile = pile.slice(overflow)
			new_files[index] = pile
		pile.append(returning[index])
	for pile in new_files:
		_reveal_file_top(pile)
	state["piles"] = new_files


static func _apply_before_turn_draw(state: Dictionary) -> void:
	state["file_plays"] = 0
	var evolution := 0
	var star_spring_bonus := 0
	for rule in state.get("active_rule_cards", []):
		match rule.get("effect", ""):
			"evolution_theory":
				evolution += int(rule.get("value", 1))
			"osiris_sun":
				star_spring_bonus += int(rule.get("value", 1))
	if evolution > 0:
		state["strength"] = int(state.get("strength", 0)) + evolution
		state["agility"] = int(state.get("agility", 0)) + evolution
		state["message"] = "%s: 힘·강인함 %d 획득" % [CardCatalog.EVOLUTION_THEORY_NAME, evolution]
	var pending_battery := int(state.get("pending_battery_energy", 0))
	if pending_battery > 0:
		state["energy"] = int(state.get("energy", 0)) + pending_battery
		state["pending_battery_energy"] = 0
	state["energy"] = int(state["energy"]) - int(state.get("pending_energy_loss", 0))
	state["pending_energy_loss"] = 0
	state["stars"] = int(state.get("stars", 0)) + star_spring_bonus
	if star_spring_bonus > 0:
		state["message"] = "별의 샘: ★ %d 획득" % star_spring_bonus


static func _apply_after_turn_draw(state: Dictionary, draw_view: Variant) -> void:
	# Repeated defense benefits from both evolution and books in the new hand.
	var pending_songs: Array = state.get("pending_iron_song", [])
	var next_songs: Array = []
	for song in pending_songs:
		var turns_left := int(song.get("turns", 0))
		if turns_left <= 0:
			continue
		var base_amount := int(song.get("amount", 0))
		var defense := maxi(0, base_amount + int(state.get("agility", 0)))
		state["player_block"] = int(state.get("player_block", 0)) + defense
		turns_left -= 1
		if turns_left > 0:
			next_songs.append({"name": song.get("name", "철의 노래"), "turns": turns_left, "amount": base_amount})
		state["message"] = "%s: 방어 %d 반복" % [song.get("name", "철의 노래"), defense]
	state["pending_iron_song"] = next_songs
	var turn_start_librarian_draws := 0
	var turn_start_radiance := 0
	for rule_card in state.get("active_rule_cards", []):
		var rule_effect := str(rule_card.get("effect", ""))
		if rule_effect == "librarians_privilege":
			turn_start_librarian_draws += int(rule_card.get("value", 2))
		elif rule_effect == "optics_research":
			turn_start_radiance += int(rule_card.get("value", 1))
		elif rule_effect == "dice_wheel":
			var boost := int(rule_card.get("value", 3))
			if DiceRules.boost_random(state, boost):
				state["message"] = "수레바퀴: 무작위 주사위 눈 +%d" % boost
			else:
				DiceRules.gain_die(state, -1, draw_view)
				state["message"] = "수레바퀴: 주사위 1개 획득"
	for _radiance_index in range(turn_start_radiance):
		var optics_radiance := _create_battle_radiance(state)
		state["hand"].append(optics_radiance)
		sync_hand_stats(state)
	if turn_start_radiance > 0:
		state["message"] = "%s: 광채 %d장 생성" % [CardCatalog.OPTICS_RESEARCH_NAME, turn_start_radiance]
	var pending_radiance: Array = state.get("pending_radiance", [])
	var next_radiance: Array = []
	var radiance_created := 0
	for event in pending_radiance:
		var turns_left := int(event.get("turns", 0)) - 1
		if turns_left > 0:
			next_radiance.append({"turns": turns_left, "count": int(event.get("count", 0))})
			continue
		for _radiance_index in range(int(event.get("count", 0))):
			var radiance := _create_battle_radiance(state)
			state["hand"].append(radiance)
			sync_hand_stats(state)
			radiance_created += 1
	state["pending_radiance"] = next_radiance
	if radiance_created > 0:
		state["message"] = "%s: 광채 %d장 생성" % [CardCatalog.LIGHT_TRAVEL_TIME_NAME, radiance_created]
	var random_draws := int(state.get("pending_random_turn_draws", 0))
	if random_draws > 0:
		state["pending_random_turn_draws"] = 0
		_draw_random_cards(state, random_draws)
	var foresight_draws := int(state.get("pending_foresight_draws", 0))
	state["pending_foresight_draws"] = 0

	var scheduled_file_draws := foresight_draws + turn_start_librarian_draws
	if scheduled_file_draws > 0:
		state["pending_draws"] = mini(
			int(state.get("pending_draws", 0)) + scheduled_file_draws,
			_available_draw_card_count(state)
		)
		if int(state["pending_draws"]) > 0:
			var draw_source := "예지와 사서의 특권" if foresight_draws > 0 and turn_start_librarian_draws > 0 \
				else "예지" if foresight_draws > 0 else "사서의 특권"
			state["message"] = "%s: 드로우할 파일을 선택하세요. (남은 %d장)" % [draw_source, int(state["pending_draws"])]


static func _decay_status(value: int) -> int:
	return value - signi(value)


static func _decay_enemy_statuses(state: Dictionary) -> void:
	var enemies: Array = state.get("enemies", [])
	for enemy_index in range(enemies.size()):
		var enemy: Dictionary = enemies[enemy_index]
		enemy["vulnerable"] = _decay_status(int(enemy.get("vulnerable", 0)))
		enemy["weak"] = _decay_status(int(enemy.get("weak", 0)))
		enemies[enemy_index] = enemy
	state["enemies"] = enemies
	_load_enemy_aliases(state)


static func _apply_enemy_turn_start(state: Dictionary) -> void:
	var enemies: Array = state.get("enemies", [])
	for enemy_index in range(enemies.size()):
		var enemy: Dictionary = enemies[enemy_index]
		if int(enemy.get("hp", 0)) <= 0:
			continue
		var berserk := int(enemy.get("berserk", 0))
		if berserk > 0:
			enemy["strength"] = int(enemy.get("strength", 0)) + berserk
			enemies[enemy_index] = enemy
	state["enemies"] = enemies
	_load_enemy_aliases(state)


static func _enemy_energy_recovery_penalty(enemies: Array) -> int:
	var penalty := 0
	for enemy in enemies:
		if int(enemy.get("hp", 0)) > 0:
			penalty = maxi(penalty, int(enemy.get("energy_recovery_penalty", 0)))
	return penalty


static func _recover_battle_energy(state: Dictionary) -> int:
	if state.get("blessings", []).has("deadline"):
		return int(state.energy)
	var maximum_energy := maxi(1, int(state.get("max_energy", STARTING_ENERGY)))
	var recovered_energy := maxi(1, maximum_energy - _enemy_energy_recovery_penalty(state.get("enemies", [])))
	if state.get("blessings", []).has("reserve"):
		return int(state.energy) + recovered_energy
	return mini(int(state.get("energy", 0)) + recovered_energy, maximum_energy)


static func _place_at_first_file_bottom(piles: Array, card: Dictionary) -> void:
	if piles.is_empty() or piles[0].size() >= SolitaireRules.MAX_FILE_HEIGHT:
		piles.push_front([])
	piles[0].push_front(card)


static func _add_encounter_start_cards(state: Dictionary) -> void:
	var enemies: Array = state.get("enemies", [])
	var piles: Array = state.get("piles", [])
	var hand: Array = state.get("hand", [])
	var generated_id := int(state.get("next_generated_card_id", 2000000000))
	var toxic_added := false
	for enemy in enemies:
		if int(enemy.get("hp", 0)) <= 0:
			continue
		if str(enemy.get("variant", "")) == "goblin" and not piles.is_empty():
			var relic := CardCatalog.create_relic_card(generated_id)
			generated_id -= 1
			_place_at_first_file_bottom(piles, relic)
			_reveal_file_top(piles[0])
		var toxic_count := maxi(0, int(enemy.get("toxic_slime_count", 1 if bool(enemy.get("gives_toxic_slime", false)) else 0)))
		if toxic_count > 0 and not toxic_added:
			for _toxic_index in range(toxic_count):
				hand.append(CardCatalog.create_toxic_slime_card(generated_id))
				generated_id -= 1
			toxic_added = true
		var fermented_count := maxi(0, int(enemy.get("fermented_slime_count", 0)))
		for _fermented_index in range(fermented_count):
			hand.append(CardCatalog.create_fermented_slime_card(generated_id))
			generated_id -= 1
	state["piles"] = piles
	state["hand"] = hand
	state["next_generated_card_id"] = generated_id
	state["toxic_slime_added"] = toxic_added


static func _confiscate_rare_cards(state: Dictionary, random: RandomNumberGenerator, confiscation_view: Variant) -> void:
	var enemies: Array = state.get("enemies", [])
	var piles: Array = state.get("piles", [])
	for enemy_index in range(enemies.size()):
		var enemy: Dictionary = enemies[enemy_index]
		if int(enemy.get("hp", 0)) <= 0 or not bool(enemy.get("confiscates_rare", false)):
			continue
		var candidates: Array[Dictionary] = []
		for pile_index in range(piles.size()):
			for card_index in range(piles[pile_index].size()):
				if str(piles[pile_index][card_index].get("rarity", "")) == "rare":
					candidates.append({"pile": pile_index, "card": card_index})
		if candidates.is_empty():
			continue
		var selected: Dictionary = candidates[random.randi_range(0, candidates.size() - 1)]
		var selected_pile: Array = piles[int(selected["pile"])]
		var confiscated: Dictionary = selected_pile.pop_at(int(selected["card"]))
		confiscated["revealed"] = true
		if confiscation_view is Array:
			confiscation_view.append({"card": confiscated, "pile_index": selected["pile"],
				"card_index": selected["card"], "enemy_index": enemy_index})
		_reveal_file_top(selected_pile)
		piles[int(selected["pile"])] = selected_pile
		enemy["confiscated_cards"] = [confiscated]
		enemies[enemy_index] = enemy
	state["enemies"] = enemies
	state["piles"] = piles


static func _prepare_enemy_pile_seals(state: Dictionary, supplied_random: RandomNumberGenerator = null) -> void:
	var random: RandomNumberGenerator = supplied_random
	if random == null:
		random = RandomNumberGenerator.new()
		random.seed = int(state.get("battle_seed", 0)) + int(state.get("turn", 1)) * 65537
	var candidates: Array[int] = []
	for pile_index in range(state.get("piles", []).size()):
		if not state["piles"][pile_index].is_empty():
			candidates.append(pile_index)
	var enemies: Array = state.get("enemies", [])
	for enemy_index in range(enemies.size()):
		var enemy: Dictionary = enemies[enemy_index]
		if int(enemy.get("hp", 0)) <= 0 or Bless.skipped(state, enemy) or not bool(enemy.get("seals_pile", false)):
			continue
		if int(enemy.get("sealed_turn", -1)) == int(state.get("turn", 1)):
			continue
		enemy["sealed_turn"] = int(state.get("turn", 1))
		enemy["sealed_pile_index"] = candidates[random.randi_range(0, candidates.size() - 1)] if not candidates.is_empty() else -1
		enemies[enemy_index] = enemy
	state["enemies"] = enemies


static func unsealed_file_indexes(state: Dictionary) -> Array[int]:
	var blocked := sealed_file_indexes(state)
	var available: Array[int] = []
	for file_index in range(state.get("piles", []).size()):
		if not blocked.has(file_index):
			available.append(file_index)
	return available


static func sealed_file_indexes(state: Dictionary) -> Array[int]:
	var blocked: Array[int] = []
	for enemy in state.get("enemies", []):
		var file_index := int(enemy.get("sealed_pile_index", -1))
		if (
			int(enemy.get("hp", 0)) > 0
			and bool(enemy.get("seals_pile", false))
			and int(enemy.get("sealed_turn", -1)) == int(state.get("turn", 1))
			and file_index >= 0
			and not blocked.has(file_index)
		):
			blocked.append(file_index)
	return blocked


static func _clear_enemy_physical_blocks(state: Dictionary) -> Array[int]:
	var enemies: Array = state.get("enemies", [])
	var expired: Array[int] = []
	for enemy_index in range(enemies.size()):
		var enemy: Dictionary = enemies[enemy_index]
		expired.append(int(enemy.get("physical_block", 0)))
		enemy["physical_block"] = 0
		enemies[enemy_index] = enemy
	state["enemies"] = enemies
	return expired


static func _arm_solitaire_enemy_bonuses(state: Dictionary) -> void:
	var enemies: Array = state.get("enemies", [])
	for enemy_index in range(enemies.size()):
		var enemy: Dictionary = enemies[enemy_index]
		if (
			int(enemy.get("hp", 0)) > 0
			and int(enemy.get("solitaire_hit_bonus", 0)) > 0
		):
			enemy["solitaire_hit_bonus_stacks"] = int(enemy.get("solitaire_hit_bonus_stacks", 0)) + 1
			enemies[enemy_index] = enemy
			if enemy_index == int(state.get("target_enemy_index", 0)):
				state["enemy_solitaire_hit_bonus_stacks"] = int(enemy["solitaire_hit_bonus_stacks"])
	state["enemies"] = enemies


static func _reset_solitaire_enemy_bonuses(state: Dictionary) -> void:
	var enemies: Array = state.get("enemies", [])
	for enemy_index in range(enemies.size()):
		var enemy: Dictionary = enemies[enemy_index]
		enemy["solitaire_hit_bonus_stacks"] = 0
		enemies[enemy_index] = enemy
	state["enemies"] = enemies
	state["enemy_solitaire_hit_bonus_stacks"] = 0


static func _check_enemy_half_hp_passive(state: Dictionary, enemy_index: int) -> void:
	var enemies: Array = state.get("enemies", [])
	if enemy_index < 0 or enemy_index >= enemies.size():
		return
	var enemy: Dictionary = enemies[enemy_index]
	while int(enemy.get("chains", 0)) > 0 and enemy.hp > 0 and enemy.hp <= 120 * enemy.chains:
		enemy.chains -= 1
		enemy.strength += 4
		enemy.stunned = true
		enemy["chain_skips"] = int(enemy.get("chain_skips", 0)) + 1
		if enemy_index == state.target_enemy_index:
			state.enemy_strength = enemy.strength
			state.enemy_stunned = true
		state.message += " · 사슬 파괴 · 힘 +4 · 행동 취소"
	var gain := int(enemy.get("half_hp_strength_gain", 0))
	var max_hp := int(enemy.get("max_hp", 0))
	if (
		int(enemy.get("hp", 0)) > 0
		and gain > 0
		and not bool(enemy.get("enraged", false))
		and max_hp > 0
		and int(enemy["hp"]) * 2 <= max_hp
	):
		enemy["strength"] = int(enemy.get("strength", 0)) + gain
		enemy["enraged"] = true
		enemies[enemy_index] = enemy
		state["message"] += " · %s: 힘 +%d" % [enemy.get("name", "적"), gain]
		state["enemies"] = enemies


static func _spawn_enemy_minions(state: Dictionary) -> void:
	var pending: Array = state.get("pending_summoners", [])
	if pending.is_empty():
		return
	var enemies: Array = state.get("enemies", [])
	var next_id := 1
	for enemy in enemies:
		next_id = maxi(next_id, int(enemy.get("id", 0)) + 1)
	for raw_parent_index in pending:
		var parent_index := int(raw_parent_index)
		if parent_index < 0 or parent_index >= enemies.size():
			continue
		var parent: Dictionary = enemies[parent_index]
		if int(parent.get("hp", 0)) <= 0:
			continue
		var mirage := bool(parent.get("mirage", false))
		var count := EnemyCatalog.ROACH_SUMMON_COUNT
		var summon_stats: Dictionary
		if mirage:
			count = EnemyCatalog.MIRAGE_LIMIT
			for child in enemies:
				if child.get("summoner_id") == parent.id and child.hp > 0:
					count -= 1
			summon_stats = {"hp": 1, "damage": EnemyCatalog.MIRAGE_DAMAGE}
		else:
			summon_stats = EnemyCatalog.roach_summon_stats(parent)
		if count <= 0:
			continue
		parent["summons_created"] = int(parent.get("summons_created", 0)) + count
		enemies[parent_index] = parent
		for _summon_index in count:
			var minion := {
				"id": next_id,
				"name": "신기루 분신" if mirage else "새끼 바퀴",
				"hp": summon_stats.hp,
				"max_hp": summon_stats.hp,
				"strength": 0,
				"vulnerable": 0,
				"weak": 0,
				"physical_block": 0,
				"actions": [{"damage": summon_stats.damage, "cycle": true}],
				"action_index": 0,
				"first_action_completed": false,
				"death_resolved": false,
				"summoner_id": parent.get("id"),
				"trait": "",
			}
			# Refill vacant slots without changing any living target's index.
			var slot := -1
			if mirage:
				slot = enemies.find_custom(func(e): return e.get("summoner_id") == parent.id and e.hp <= 0)
			if slot >= 0:
				enemies[slot] = minion
			else:
				enemies.append(minion)
			next_id += 1
		state["message"] += " · 분신 %d기 소환" % count if mirage else " · " + EnemyCatalog.roach_summon_description(parent)
	state["enemies"] = enemies
	state["pending_summoners"] = []
	_ensure_living_target(state)


static func _apply_shared_turn_end_strength(state: Dictionary) -> void:
	var player_gain := 0
	var enemies: Array = state.get("enemies", [])
	for enemy_index in range(enemies.size()):
		var enemy: Dictionary = enemies[enemy_index]
		if int(enemy.get("hp", 0)) <= 0:
			continue
		if enemy.has("ally_strength_gain") and enemies.any(func(e): return e.id != enemy.id and e.hp > 0):
			enemy.strength += enemy.ally_strength_gain
		var shared_gain := int(enemy.get("shared_turn_end_strength_gain", 0))
		if shared_gain > 0:
			player_gain += shared_gain
			enemy["strength"] = int(enemy.get("strength", 0)) + shared_gain
			enemies[enemy_index] = enemy
	if player_gain > 0:
		state["strength"] = int(state.get("strength", 0)) + player_gain
		state["message"] += " · 플레이어·적 힘 +%d" % player_gain
	state["enemies"] = enemies


static func _add_enemy_intent_tokens_to_files(state: Dictionary) -> void:
	var enemies: Array = state.get("enemies", [])
	var piles: Array = state.get("piles", [])
	var soil_added := 0
	var rocks_added := 0
	for enemy in enemies:
		if int(enemy.get("hp", 0)) <= 0 or Bless.skipped(state, enemy):
			continue
		var actions: Array = enemy.get("actions", [])
		if actions.is_empty():
			continue
		var action_index := clampi(int(enemy.get("action_index", 0)), 0, actions.size() - 1)
		var action: Dictionary = actions[action_index]
		var soil_count := maxi(0, int(action.get("soil_count", 0)))
		var rock_count := maxi(0, int(action.get("rock_count", 0)))
		if not bool(enemy.get("first_action_completed", false)) and action.has("first_action_rock_count"):
			rock_count = maxi(0, int(action["first_action_rock_count"]))
		for file_index in range(piles.size()):
			var pile: Array = piles[file_index]
			for _soil_index in range(soil_count):
				if pile.size() >= SolitaireRules.MAX_FILE_HEIGHT:
					break
				var soil := CardCatalog.create_soil_card(int(state.get("next_generated_card_id", -1)))
				state["next_generated_card_id"] = int(state.get("next_generated_card_id", -1)) - 1
				pile.append(soil)
				soil_added += 1
			for _rock_index in range(rock_count):
				if pile.size() >= SolitaireRules.MAX_FILE_HEIGHT:
					break
				var rock := CardCatalog.create_rock_card(int(state.get("next_generated_card_id", -1)))
				state["next_generated_card_id"] = int(state.get("next_generated_card_id", -1)) - 1
				pile.append(rock)
				rocks_added += 1
			_reveal_file_top(pile)
			piles[file_index] = pile
	state["piles"] = piles
	if soil_added > 0 or rocks_added > 0:
		_queue_full_files(state)
		var token_notes: Array[String] = []
		if soil_added > 0:
			token_notes.append("흙 %d장 추가" % soil_added)
		if rocks_added > 0:
			token_notes.append("바위 %d장 추가" % rocks_added)
		state["message"] += " · " + " · ".join(token_notes)


static func _prepare_enemy_discard_targets(state: Dictionary) -> void:
	var files: Array = state.get("piles", [])
	var non_empty_file_indexes: Array[int] = []
	var all_file_indexes: Array[int] = []
	for file_index in range(files.size()):
		all_file_indexes.append(file_index)
		if not files[file_index].is_empty():
			non_empty_file_indexes.append(file_index)
	var fallback_candidates := non_empty_file_indexes if not non_empty_file_indexes.is_empty() else all_file_indexes
	var rarity_rank := {"status": 0, "starter": 1, "basic": 2, "special": 3, "permanent": 4, "rare": 5, "legendary": 6}
	var random := RandomNumberGenerator.new()
	random.seed = int(state.get("battle_seed", 0)) + int(state.get("turn", 1)) * 104729 + 1618033
	var enemies: Array = state.get("enemies", [])
	for enemy_index in range(enemies.size()):
		var enemy: Dictionary = enemies[enemy_index]
		enemy.erase("discard_pile_index")
		var actions: Array = enemy.get("actions", [])
		var action_index := int(enemy.get("action_index", 0))
		if int(enemy.get("hp", 0)) > 0 and action_index >= 0 and action_index < actions.size():
			var action: Dictionary = actions[action_index]
			if int(action.get("discard_count", 0)) + int(enemy.get("action_discard_count", 0)) > 0 and not fallback_candidates.is_empty():
				var candidates: Array[int] = fallback_candidates.duplicate()
				if str(action.get("discard_priority", enemy.get("discard_priority", ""))) == "rarity" and not non_empty_file_indexes.is_empty():
					var highest_rarity_candidates: Array[int] = []
					var highest_rarity := -1
					for file_index in non_empty_file_indexes:
						var top_card: Dictionary = files[file_index].back()
						var rank := int(rarity_rank.get(str(top_card.get("rarity", "basic")), 2))
						if rank > highest_rarity:
							highest_rarity = rank
							highest_rarity_candidates.clear()
						if rank == highest_rarity:
							highest_rarity_candidates.append(file_index)
					if not highest_rarity_candidates.is_empty():
						candidates = highest_rarity_candidates
				enemy["discard_pile_index"] = candidates[random.randi_range(0, candidates.size() - 1)]
		enemies[enemy_index] = enemy
	state["enemies"] = enemies


static func _discard_targeted_file_top(state: Dictionary, enemy_index: int, discard_count: int, discard_view: Variant = null) -> String:
	if discard_view is Dictionary:
		discard_view.clear()
	var enemies: Array = state.get("enemies", [])
	if enemy_index < 0 or enemy_index >= enemies.size():
		return ""
	var file_index := int(enemies[enemy_index].get("discard_pile_index", -1))
	var files: Array = state.get("piles", [])
	if file_index < 0 or file_index >= files.size():
		return ""
	if discard_view is Dictionary:
		discard_view["file_index"] = file_index
	var pile: Array = files[file_index]
	var triggered_draws := 0
	var discarded_names: Array[String] = []
	var discarded_count := 0
	for _discard_index in range(maxi(0, discard_count)):
		if pile.is_empty():
			break
		var discarded: Dictionary = pile.pop_back()
		triggered_draws += _discard_card(state, discarded, false, true, false, discard_view)
		discarded_names.append(str(discarded.get("name", "카드")))
		discarded_count += 1
	_reveal_file_top(pile)
	files[file_index] = pile
	state["piles"] = files
	if triggered_draws > 0:
		_draw_random_cards(state, triggered_draws)
	if discard_view is Dictionary:
		discard_view["count"] = discarded_count
	return ", ".join(discarded_names)


static func _clear_enemy_discard_target(state: Dictionary, enemy_index: int) -> void:
	var enemies: Array = state.get("enemies", [])
	if enemy_index < 0 or enemy_index >= enemies.size():
		return
	var enemy: Dictionary = enemies[enemy_index]
	enemy.erase("discard_pile_index")
	enemies[enemy_index] = enemy
	state["enemies"] = enemies


static func _hand_card_index(hand: Array, card_id: int) -> int:
	for index in range(hand.size()):
		if int(hand[index].get("id", -1)) == card_id:
			return index
	return -1


static func _reveal_file_top(pile: Array) -> void:
	if not pile.is_empty():
		pile[-1]["revealed"] = true


static func _shuffle(cards: Array, random: RandomNumberGenerator) -> void:
	for index in range(cards.size() - 1, 0, -1):
		var target := random.randi_range(0, index)
		var temporary = cards[index]
		cards[index] = cards[target]
		cards[target] = temporary


static func _with_message(state: Dictionary, message: String) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	sync_hand_stats(next)
	next["message"] = message
	return next


static func effective_card_cost(state: Dictionary, card: Dictionary) -> int:
	if not state.get("free_card_contracts", []).is_empty():
		return 0
	var cost := int(card.get("cost", 0))
	if int(card.get("battle_cost_discount", 0)) > 0:
		cost = maxi(0, cost - int(card["battle_cost_discount"]))
	var effect := str(card.get("effect", ""))
	if effect == "odin_spear":
		cost -= int(state.get("forge_count", 0))
	elif effect == "landslide":
		cost = maxi(0, cost - int(state.get("discard_count", 0)))
	if bool(card.get("rule", false)):
		for rule_card in state.get("active_rule_cards", []):
			if str(rule_card.get("effect", "")) == "law_research":
				cost -= int(rule_card.get("value", 1))
	return cost


static func sort_hand(state: Dictionary, hand: Array) -> Array[Dictionary]:
	var sorted := preload("res://scripts/deck_card_view.gd").sorted_cards(hand,
		func(card: Dictionary) -> int: return effective_card_cost(state, card))
	return sorted.duplicate(true)


static func can_pay_card_cost(state: Dictionary, card: Dictionary) -> bool:
	var economics_research_count := 0
	for rule_card in state.get("active_rule_cards", []):
		if str(rule_card.get("effect", "")) == "economics_research":
			economics_research_count += 1
	return int(state.get("energy", 0)) - effective_card_cost(state, card) >= -3 * economics_research_count


static func _create_battle_radiance(state: Dictionary) -> Dictionary:
	var card := CardCatalog.create_radiance_card(int(state["next_generated_card_id"]))
	state["next_generated_card_id"] = int(state["next_generated_card_id"]) - 1
	return card
