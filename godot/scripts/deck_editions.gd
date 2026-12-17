extends RefCounted
class_name PortDeckEditions

const CardStickers = preload("res://scripts/stickers.gd")
const BASE_IDS: Array[String] = [
	"firstSolitaire", "quickHammer", "sharpLight", "cycle", "metallurgy",
	"ace", "openingRoll",
	"gambit", "sunkenLegend", "giant", "bigPocket",
	"fantastic", "legendLeo", "legendHorologium", "freeEdit", "royal", "arcana", "recycle",
]
const STICKER_IDS: Array[String] = ["prism"]
const IDS := BASE_IDS + STICKER_IDS if CardStickers.ENABLED else BASE_IDS
# The generation model budgets two legendary slots. Each resolves to a named edition.
const LEGEND_SLOTS := ["legendLeo", "legendHorologium"]
const SCORES := {
	"firstSolitaire": 1, "quickHammer": 1, "sharpLight": 1, "cycle": 1,
	"ace": 1, "openingRoll": 1,
	"gambit": 2, "sunkenLegend": 2, "prism": 2, "bigPocket": 2,
	"fantastic": 3, "legendLeo": 3, "legendHorologium": 3, "recycle": 3,
	"legendAries": 3, "legendPhoenix": 3, "legendTaurus": 3, "legendVirgo": 3,
	"legendEridanus": 3, "legendCrux": 3, "legendVela": 3,
	"metallurgy": 1, "giant": 2, "freeEdit": 3, "royal": 3, "arcana": 3,
	"giftFromFuture": 0,
}
const NAMES := {
	"firstSolitaire": "추가 솔리테어 행동", "quickHammer": "자동망치",
	"sharpLight": "날카로운 빛", "cycle": "순환", "gambit": "갬빗",
	"sunkenLegend": "가라앉은 전설", "prism": "프리즘",
	"fantastic": "압축", "legendLeo": "레오", "legendHorologium": "호롤로지움",
	"legendAries": "아리에스", "legendPhoenix": "피닉스", "legendTaurus": "타우루스", "legendVirgo": "비르고",
	"legendEridanus": "에리다누스", "legendCrux": "크럭스", "legendVela": "벨라",
	"metallurgy": "금속학", "giant": "거인", "freeEdit": "자유 편집", "royal": "로열",
	"ace": "에이스", "openingRoll": "오프닝 롤", "bigPocket": "큰 주머니", "arcana": "아르카나",
	"giftFromFuture": "미래에서 온 선물", "recycle": "리사이클",
}
const DESCRIPTIONS := {
	"firstSolitaire": "매 턴 시작 시 임시 ★을 1개 더 얻습니다.",
	"quickHammer": "전투 시작 시 재련 가능한 카드 2장을 무작위로 재련합니다.",
	"sharpLight": "내 광채의 피해량이 3 증가합니다.",
	"cycle": "매 턴 처음으로 손패에서 카드를 버리면 무작위 카드 1장을 뽑습니다.",
	"gambit": "전투 시작 시 무작위 카드 4장을 뽑고 에너지 2를 얻습니다. 덱 용량 -20.",
	"sunkenLegend": "전투 시작 시 첫 번째 파일 맨 아래에 무작위 전설 카드를 놓습니다.",
	"prism": "내 광채가 무작위 스티커를 얻습니다.",
	"fantastic": "파일에 카드를 4장씩 놓습니다. 덱 용량 -20%.",
	"metallurgy": "카드를 재련할 때마다 그 카드를 손패로 가져옵니다.",
	"giant": "매 턴 처음으로 비용 3 이상의 카드를 사용하면 에너지 2를 돌려받습니다.",
	"freeEdit": "안전 구역 밖에서도 이 덱을 자유롭게 편집할 수 있습니다.",
	"royal": "모든 슬롯이 희귀 슬롯으로 바뀝니다.",
	"ace": "주사위 눈 1을 20으로 취급합니다.",
	"openingRoll": "전투 시작 시 주사위 3개를 얻고 눈이 가장 낮은 1개를 버립니다.",
	"bigPocket": "주사위 용량이 4개 늘어납니다.",
	"arcana": "주사위가 넘치면 눈이 가장 낮은 주사위 1개를 버립니다.",
	"giftFromFuture": "정말 괜찮은 걸까요?",
	"recycle": "전투마다 처음 사용한 영구 소멸 카드는 이번 전투에서만 소멸합니다.",
}
const TIER_COLORS := {1: "#00c8ff", 2: "#e040fb", 3: "#ffc400"}
const PERSISTENT_BATTLE_IDS := ["firstSolitaire", "sharpLight", "cycle", "metallurgy", "giant", "ace", "bigPocket", "arcana", "recycle"] + \
	(STICKER_IDS if CardStickers.ENABLED else [])
const COLORS := {
	"firstSolitaire": TIER_COLORS[1], "quickHammer": TIER_COLORS[1],
	"sharpLight": TIER_COLORS[1], "cycle": TIER_COLORS[1], "gambit": TIER_COLORS[2],
	"sunkenLegend": TIER_COLORS[2], "prism": TIER_COLORS[2],
	"fantastic": TIER_COLORS[3], "legendLeo": TIER_COLORS[3], "legendHorologium": TIER_COLORS[3],
	"legendAries": TIER_COLORS[3], "legendPhoenix": TIER_COLORS[3], "legendTaurus": TIER_COLORS[3],
	"legendVirgo": TIER_COLORS[3], "legendEridanus": TIER_COLORS[3], "legendCrux": TIER_COLORS[3], "legendVela": TIER_COLORS[3],
	"metallurgy": TIER_COLORS[1], "giant": TIER_COLORS[2],
	"freeEdit": TIER_COLORS[3], "royal": TIER_COLORS[3], "recycle": TIER_COLORS[3],
	"ace": TIER_COLORS[1], "openingRoll": TIER_COLORS[1], "bigPocket": TIER_COLORS[2], "arcana": TIER_COLORS[3],
	"giftFromFuture": "#4d6fd6",
}


static func bound_count(editions: Array) -> int:
	var count := 0
	for id in editions:
		if str(id).begins_with("legend"):
			count += 1
	return count


static func active_ids(editions: Array) -> Array:
	if CardStickers.ENABLED:
		return editions.duplicate()
	return editions.filter(func(id): return id not in STICKER_IDS)


static func is_future_gift(deck: Dictionary) -> bool:
	return deck.get("editions", []).has("giftFromFuture") or bool(deck.get("is_future_gift", false))


static func rare_slot_capacity(deck: Dictionary) -> int:
	if deck.get("editions", []).has("royal"):
		return int(deck.get("capacity", 0))
	return int(deck.get("rare_slot_capacity", deck.get("rareSlotCapacity", 0)))


static func roll(budget: int, random: RandomNumberGenerator) -> Array[String]:
	var selected: Array[String] = []
	var remaining := budget
	while remaining > 0:
		var tiers: Array[int] = []
		var total_weight := 0
		for tier in range(1, mini(3, remaining) + 1):
			for edition in IDS:
				if int(SCORES[edition]) == tier and not selected.has(edition):
					tiers.append(tier)
					total_weight += tier
					break
		if tiers.is_empty():
			break
		var cursor := random.randi_range(1, total_weight)
		var chosen_tier: int = tiers.back()
		for tier in tiers:
			cursor -= tier
			if cursor <= 0:
				chosen_tier = tier
				break
		var candidates: Array[String] = []
		for edition in IDS:
			if int(SCORES[edition]) == chosen_tier and not selected.has(edition):
				candidates.append(edition)
		selected.append(candidates[random.randi_range(0, candidates.size() - 1)])
		remaining -= chosen_tier
	return selected


static func label(edition: String) -> String:
	return str(NAMES.get(edition, edition))


static func description(edition: String) -> String:
	if edition.begins_with("legend") and NAMES.has(edition):
		return "이 덱은 %s%s 가집니다." % [label(edition), "을" if edition == "legendHorologium" else "를"]
	return str(DESCRIPTIONS.get(edition, ""))


static func tooltip_title(edition: String) -> String:
	var score := int(SCORES.get(edition, 0))
	if score <= 0:
		return label(edition)
	return "%s(%s)" % [label(edition), "★".repeat(score)]
