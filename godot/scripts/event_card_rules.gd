extends RefCounted

const JOURNAL_BASE := 8
const JOURNAL_GAIN := 5
const JOURNAL_DESCRIPTION := "{damage}피해를 %d 줍니다.\n이 카드로 적을 처치할 때마다 피해가 영구히 %d 증가합니다.\n{exhaust}소멸."

# Each draw is independent. Repeated facets resolve in the order shown.
const FACETS := ["hit", "block", "star", "die", "sweep", "draw", "weak", "vulnerable",
	"strength", "agility", "energy", "invincible"]
const WEIGHTS := [10, 10, 10, 10, 5, 5, 5, 5, 2, 2, 2, 1]
const LABELS := {
	"hit": "{damage}피해 5", "block": "{defense}방어 5", "star": "{star}★ 1개",
	"die": "{die}주사위 1개", "sweep": "모든 적에게 {damage}피해 3", "draw": "카드 1장 뽑기",
	"weak": "{weak}약화 1 부여", "vulnerable": "{vulnerable}취약 1 부여",
	"strength": "{strength}힘 1", "agility": "{toughness}강인함 1", "energy": "{energy}에너지 1",
	"invincible": "{invincible}무적 1",
}


static func roll_facets(card: Dictionary, random: RandomNumberGenerator) -> void:
	var facets: Array[String] = []
	var weights := PackedFloat32Array(WEIGHTS)
	for i in 5:
		facets.append(FACETS[random.rand_weighted(weights)])
	set_facets(card, facets)


static func set_facets(card: Dictionary, facets: Array) -> void:
	card["facets"] = facets.duplicate()
	card["kind"] = "strike" if "hit" in facets or "sweep" in facets else "skill"
	card["use_mode"] = "targeted" if "hit" in facets or "weak" in facets or "vulnerable" in facets else "untargeted"
	card["draw"] = facets.count("draw")
	var lines := PackedStringArray()
	for facet in facets:
		lines.append(LABELS[facet])
	card["description"] = "\n".join(lines)


static func reroll_on_move(state: Dictionary, card: Dictionary) -> void:
	var random := RandomNumberGenerator.new()
	var roll := int(state.get("kaleidoscope_roll", 0))
	random.seed = hash([state.battle_seed, card.id, roll, "kaleidoscope"])
	state["kaleidoscope_roll"] = roll + 1
	roll_facets(card, random)
	if not card.get("token", false):
		state.get_or_add("facet_updates", {})[card.id] = card.facets.duplicate()


static func record_kill(state: Dictionary, card: Dictionary) -> void:
	card.kill_log.append(state.enemy_name)
	card.value += JOURNAL_GAIN
	if not card.get("token", false):
		state.get_or_add("journal_updates", {})[card.id] = card.kill_log.duplicate()


static func commit_victory(run: Dictionary, battle: Dictionary) -> void:
	var journals: Dictionary = battle.get("journal_updates", {})
	var rolls: Dictionary = battle.get("facet_updates", {})
	if journals.is_empty() and rolls.is_empty():
		return
	# Smuggled originals live in the inventory. Never persist combat discounts or forges.
	for cards in [run.deck, run.get("inventory_cards", [])]:
		for card in cards:
			if card.get("effect") == "hunting_journal" and journals.has(card.id):
				card.kill_log = journals[card.id].duplicate()
				card.value = JOURNAL_BASE + JOURNAL_GAIN * card.kill_log.size()
			if card.get("effect") == "kaleidoscope" and rolls.has(card.id):
				set_facets(card, rolls[card.id])
