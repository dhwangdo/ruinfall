extends SceneTree

const Catalog = preload("res://scripts/enemy_catalog.gd")
const Intent = preload("res://scripts/battle_enemy_intent.gd")
const Badge = preload("res://scripts/battle_indicator_badge.gd")

func _initialize() -> void:
	var game := preload("res://scripts/main.gd").new()
	var enemy: Dictionary = Catalog._region_one_pair_candidates()[2].duplicate(true)
	var countdowns := [3, 2, 1, 0]
	assert(enemy.actions.size() == countdowns.size())
	for index in countdowns.size():
		enemy.action_index = index
		assert(Intent.description(enemy.actions[index], enemy).is_empty(), "Countdown and death conditions are effects, not nonattack actions")
		var status := "자폭 %d" % countdowns[index]
		assert(game._enemy_status_text(enemy).contains(status))
		assert(not game._enemy_status_tooltip(enemy, status).is_empty())
		var badge := Badge.status(status, game._enemy_status_tooltip(enemy, status), true)
		assert(badge.category == "trait" and badge.number == str(countdowns[index]))
	var rat: Dictionary = Catalog._region_one_pair_candidates()[3]
	assert(game._enemy_self_destruct_countdown(rat) == -1)
	assert(game._enemy_status_text(rat).contains("갉아먹기"))
	assert(not Intent.description(rat.actions[1], rat).contains("버리기"))
	assert(game._enemy_status_tooltip(rat, "갉아먹기").contains("지정한 파일"))
	var goblin: Dictionary = Catalog.encounter_blueprints(4)[0]
	var effects := game._enemy_status_text(goblin).split(" · ", false)
	assert(effects.has("유물") and effects.has("성장 1"))
	var relic := Badge.status("유물", game._enemy_status_tooltip(goblin, "유물"), true)
	assert(relic.id == "placeholder_buff" and relic.tooltip.contains("왼쪽 파일"))
	var growth := game._enemy_status_tooltip(goblin, "성장 1")
	assert(growth.contains("힘") and not growth.contains("유물"))
	var seal := game._enemy_status_text({"seals_pile": true, "sealed_pile_index": 1})
	assert(seal.split(" · ", false).size() == 1 and seal.contains("2번 파일"))
	game.free()
	print("PASS: countdown and self-destruct shown only as enemy effects, remaining counts 3/2/1/0, rat passive stays out of actions")
	quit()
