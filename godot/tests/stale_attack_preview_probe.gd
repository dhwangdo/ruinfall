extends SceneTree

const PlainCards = preload("res://tests/fixtures/plain_battle_cards.gd")

const Rules = preload("res://scripts/battle_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Preview = preload("res://scripts/battle_card_preview.gd")

func _initialize() -> void:
	var game := preload("res://scripts/main.gd").new()
	game.screen_name = "battle"
	var state := Rules.start_battle([], 70, {"enemies": [
		{"hp": 100, "actions": [{"damage": 0}]},
		{"hp": 100, "actions": [{"damage": 0}]}
	]}, 70)
	var strike: Dictionary = PlainCards.CARDS[0].duplicate(true)
	strike.id = 101
	state.player_weak = 2
	state.enemies[0].hp = 0
	state.preview_target_enemy_index = 0
	state.target_enemy_index = 1
	Rules._load_enemy_aliases(state, 1)
	game.battle_state = state
	var shown: String = game._card_description(strike)
	print("Previously selected dead enemy, strength 0, weak 2: ", shown)
	if not shown.contains("피해를 4 줍니다."):
		push_error("Stale enemy preview turns normal Strike damage into zero")
		game.free()
		quit(1)
		return
	# A living enemy with defense must not affect ordinary file/hand descriptions.
	state.enemies[0].hp = 100
	state.enemies[0].physical_block = 100
	assert(game._card_description(strike).contains("피해를 4 줍니다."))
	assert(Preview.describe(strike, strike.description, state).contains("피해를 0 줍니다."), "Explicit enemy hover still includes block")
	state.strength = 4
	state.pending_strength_loss = 4
	assert(game._card_description(strike).contains("피해를 6 줍니다."))
	Rules._expire_temporary_bonuses(state)
	assert(state.strength == 0)
	assert(game._card_description(strike).contains("피해를 4 줍니다."))
	var manual: Dictionary = Catalog.SPECIAL_CARDS.filter(func(c): return c.effect == "combat_manual")[0].duplicate(true)
	state.hand = [strike, manual]
	assert(game._card_description(strike).contains("피해를 6 줍니다."))
	state.hand = [strike]
	assert(game._card_description(strike).contains("피해를 4 줍니다."))
	state = Rules.select_enemy_target(state, 1)
	var result := Rules.play_card(state, strike.id)
	assert(result.enemies[1].hp == 96, "Actual damage remains four after temporary/held strength is gone")
	_check_weakness_paths(game, strike)
	_check_target_mitigation(strike)
	game.free()
	print("PASS: stale dead/blocked targets cannot alter ordinary card text; explicit target preview and strength expiry/weakness damage remain correct")
	quit()


func _check_weakness_paths(game, strike: Dictionary) -> void:
	var cases := 0
	for weak in [0, 1, 2, 8]:
		for strength in [0, 1, 5, 12]:
			for vulnerable in [0, 2]:
				var state := Rules.start_battle([], 70, {"enemies": [
					{"hp": 1000, "vulnerable": vulnerable, "actions": [{"damage": 0}]}
				]}, 70)
				state.hand = [strike.duplicate(true)]
				state.player_weak = weak
				state.strength = strength
				var base_damage: int = 6 + strength
				var ordinary := floori(float(base_damage * 2) / 3.0) if weak > 0 else base_damage
				var targeted := ordinary
				if vulnerable > 0:
					targeted = base_damage if weak > 0 else floori(float(base_damage) * 1.5)
				game.battle_state = state
				var source: String = strike.description
				var targeted_state: Dictionary = state.duplicate(true)
				targeted_state.preview_target_enemy_index = 0
				# Re-entering rendering/hover updates must always restart from base
				# damage, even when its input text already contains reduced damage.
				for repeat in 20:
					assert(game._card_description(strike).contains("피해를 %d 줍니다." % ordinary))
					source = Preview.describe(strike, source, targeted_state)
					assert(source.contains("피해를 %d 줍니다." % targeted))
				assert(strike.value == 6 and state.hand[0].value == 6)
				var trace := {}
				var after := Rules.play_card(state, strike.id, trace)
				assert(1000 - int(after.enemies[0].hp) == targeted)
				assert(trace.hits.size() == 1 and trace.hits[0].damage == targeted)
				cases += 1
	# Multiple enemy debuff applications stack duration, not separate damage modifiers.
	var stacked := Rules.start_battle([], 70, {"enemies": [
		{"hp": 100, "actions": [{"player_weak_gain": 2}]},
		{"hp": 100, "actions": [{"player_weak_gain": 2}]}
	]}, 70)
	Rules._resolve_enemies_turn(stacked)
	assert(stacked.player_weak == 4)
	assert(Preview._damage_per_hit(strike, stacked) == 4)
	print("PASS: ", cases, " weakness/strength/vulnerability cases, repeated preview updates, actual damage, two enemy weakness applications")


func _check_target_mitigation(strike: Dictionary) -> void:
	var manual: Dictionary = Catalog.SPECIAL_CARDS.filter(func(card): return card.effect == "combat_manual")[0]
	var state := Rules.start_battle([], 70, {"enemies": [
		{"hp": 100, "actions": [{"damage": 0}]},
		{"hp": 100, "actions": [{"damage": 0}]}
	]}, 70)
	state.hand = [strike, manual]
	state.strength = 2
	state.player_weak = 2
	var enemy: Dictionary = state.enemies[1]
	enemy.merge({"vulnerable": 2, "physical_block": 4, "solitaire_hit_bonus": 2, "solitaire_hit_bonus_stacks": 1}, true)
	for scenario in [
		[{}, 9],
		[{"quickness_ready": true}, 0],
		[{"boon": 1}, 0],
		[{"sturdy_threshold": 13}, 1],
		[{"hp": 0}, 0],
	]:
		var current := state.duplicate(true)
		current.enemies[1].merge(scenario[0], true)
		var resolved := current.duplicate(true)
		var original := current.duplicate(true)
		assert(Rules.preview_attack_hit(current, 1, 6) == scenario[1])
		assert(Rules._resolve_attack_hit(resolved, 1, 6).damage == scenario[1])
		assert(current == original, "Hover damage does not touch hand stats, block, or mitigation")
	var cleansing_strike := strike.duplicate(true)
	cleansing_strike["remove_player_debuffs"] = {"weak": 2}
	assert(Preview.describe(cleansing_strike, strike.description, state, 1).contains("피해를 15 줍니다."))
	assert(state.player_weak == 2)
