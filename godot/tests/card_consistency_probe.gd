extends SceneTree

const Catalog = preload("res://scripts/card_catalog.gd")
const Rules = preload("res://scripts/battle_rules.gd")
const Use = preload("res://scripts/card_use.gd")
const Formatter = preload("res://scripts/card_description_formatter.gd")
const Text = preload("res://scripts/card_description_text.gd")
const Preview = preload("res://scripts/card_mechanic_preview.gd")
const CONDITIONS := {
	"야수화": "소멸 카드",
	"금속화": "사용 불가 카드", "철의 노래": "사용 불가 카드",
	"청동 철퇴": "2 또는 3코스트",
	"치환 합금": "비용이 있는 카드", "회전 베기": "1코스트",
	"황금 주사위": "3코스트", "흑요석 단검": "공격 카드",
}


func _eligible(condition: String, target: Dictionary) -> bool:
	match condition:
		"공격 카드": return Use.role(target) == Use.Role.ATTACK
		"소멸 카드": return target.get("exhaust", false)
		"사용 불가 카드": return not Use.is_playable(target)
		"비용이 있는 카드": return target.has("cost")
		"2 또는 3코스트": return target.get("cost") in [2, 3]
		_: return target.get("cost") == int(condition.trim_suffix("코스트"))


func _initialize() -> void:
	var pool := Catalog.BASIC_CARDS + Catalog.SPECIAL_CARDS + Catalog.RARE_CARDS + Catalog.LEGENDARY_CARDS
	for blueprint in Catalog.PERMANENT_CARDS:
		pool.append(Catalog._make_permanent_card(blueprint, 1))
	pool.append_array([Catalog.create_rock_card(1), Catalog.create_soil_card(2),
		Catalog.create_toxic_slime_card(3), Catalog.create_fermented_slime_card(4),
		Catalog.create_relic_card(5), Catalog.create_radiance_card(6)])
	var demo := Preview.new()
	var cards := {}
	var forge_count := 0
	for card in pool:
		assert(not cards.has(card.name), card.name)
		cards[card.name] = card
		var printed := Formatter.format(card)
		assert(not printed.contains("{") and not printed.contains("}"), card.name + " " + printed)
		assert(printed.count("[") == printed.count("]"), card.name)
		var condition: String = CONDITIONS.get(card.name, "")
		var prefix := "재련 x99: " if card.name == "흑요석 단검" else "재련: "
		if condition.is_empty():
			assert(not printed.contains("재련:") and not printed.contains("재련 x"), card.name)
			assert(not card.has("forge_cost") and not card.has("forge_costs") and not card.has("forge_target_name") and not card.get("forge_any", false), card.name)
			continue
		forge_count += 1
		var clause := prefix + "[" + condition + "]"
		assert(printed.count(clause) == 1 and Formatter.format(card, {}, true).contains(clause), card.name + " " + printed)
		demo.configure(card, null)
		assert(demo._can_demo_drop("forge", 2), card.name)
		assert(_eligible(condition, demo._find_forge_target(card)), card.name)
		for target in pool:
			var applied: Dictionary = Rules._resolve_forge_placement({}, card, target)
			assert(applied.applied == _eligible(condition, target), card.name + " / " + target.name)
			if not applied.applied:
				continue
			var after := Formatter.format(applied.card)
			assert(not after.contains(clause) and after.contains("재련됨."), card.name + " " + after)
			if card.name == "흑요석 단검":
				assert(after.contains("재련 x98: [공격 카드]") and applied.consumes_target)
	assert(forge_count == CONDITIONS.size())
	for name in ["안전책", "승부수", "행운의 칼날", "분광 렌즈"]:
		assert(Rules.has_play_resources({"dice": []}, cards[name]), name)
		assert(Formatter.format(cards[name]).contains("주사위가 있다면 소모하고"), name)
	for name in ["분해 광선", "손금 보기", "운수대통", "파국", "메아리"]:
		assert(not Rules.has_play_resources({"dice": []}, cards[name]), name)
		assert(Formatter.format(cards[name]).contains("주사위를 소모해"), name)
	for name in ["빈틈 찌르기", "기요틴"]:
		var damage: int = cards[name].value
		var conditional := Formatter.format(cards[name], {"strength": 2}, true)
		assert(conditional.begins_with("피해를 %d 줍니다." % (damage + 2)), name)
		assert(conditional.ends_with("대신 피해를 %d 줍니다." % (damage * 2 + 2)), name)
	var hit: Dictionary = cards["청동 철퇴"].duplicate(true)
	var preview := Formatter.format(hit, {"strength": 2}, true)
	assert(preview.begins_with("피해를 %d 줍니다.\n[한 번 더 공격합니다.]\n" % (hit.value + 2)))
	assert(Formatter.format_compact(hit).contains("씩 1[2]번 줍니다."))
	hit.forged = true
	assert(Formatter.format(hit, {"strength": 2}, true) == "피해를 %d씩 2번 줍니다.\n재련됨." % (hit.value + 2))
	assert(Formatter.format(cards["기초 연격"]) == "피해를 4씩 2번 줍니다.")
	for name in ["진압", "삼중투척", "전화위복"]:
		assert(cards.has(name))
	var dagger: Dictionary = cards["흑요석 단검"].duplicate(true)
	dagger.forge_costs_completed = range(Use.MAX_OBSIDIAN_FORGES)
	assert(not Rules._resolve_forge_placement({}, dagger, cards["휩쓸기"]).applied)
	assert(not Formatter.format(dagger).contains("재련 x"))
	var discounted: Dictionary = cards["위압"].duplicate(true)
	discounted.battle_cost_discount = 1
	assert(Rules._resolve_forge_placement({}, cards["회전 베기"], discounted).applied)
	assert(Text.for_card("{toughness}강인함").contains("강\u2060인\u2060함"))
	assert(Text.keep_words("카드를 2장 뽑습니다.").contains("2\u2060장"))
	demo.free()
	print("PASS: %d catalog cards, %d forge conditions and %d target pairs" % [pool.size(), forge_count, pool.size() * forge_count])
	quit()
