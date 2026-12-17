extends RefCounted
class_name PortDeckEditions

const CardStickers = preload("res://scripts/stickers.gd")
const BASE_IDS: Array[String] = [
	"firstSolitaire", "quickHammer", "sharpLight", "cycle",
	"ace", "openingRoll", "ambush", "starBarrier",
	"gambit", "bigPocket", "reverse", "eclipse", "firstSolitaire2", "quickHammer2", "sharpLight2",
	"fantastic", "freeEdit", "royal", "arcana", "recycle", "rebirth", "gambit3", "cycle3",
]
const STICKER_IDS: Array[String] = ["prism"]
const IDS := BASE_IDS + STICKER_IDS if CardStickers.ENABLED else BASE_IDS
const UPGRADES := {
	"firstSolitaire": "firstSolitaire2", "quickHammer": "quickHammer2", "sharpLight": "sharpLight2",
	"gambit": "gambit3", "cycle": "cycle3",
}
const SCORES := {
	"ambush": 1, "starBarrier": 1,
	"reverse": 2, "eclipse": 2, "firstSolitaire2": 2, "quickHammer2": 2, "sharpLight2": 2,
	"rebirth": 3, "gambit3": 3, "cycle3": 3,
	"firstSolitaire": 1, "quickHammer": 1, "sharpLight": 1, "cycle": 1,
	"ace": 1, "openingRoll": 1,
	"gambit": 2, "prism": 2, "bigPocket": 2,
	"fantastic": 3, "recycle": 3,
	"freeEdit": 3, "royal": 3, "arcana": 3,
	"giftFromFuture": 0,
}
const NAMES := {
	"ambush": "매복", "starBarrier": "별의 결계", "reverse": "역행", "eclipse": "일식",
	"firstSolitaire2": "추가 솔리테어 행동", "quickHammer2": "자동망치", "sharpLight2": "날카로운 빛",
	"rebirth": "윤회", "gambit3": "갬빗", "cycle3": "순환",
	"firstSolitaire": "추가 솔리테어 행동", "quickHammer": "자동망치",
	"sharpLight": "날카로운 빛", "cycle": "순환", "gambit": "갬빗",
	"prism": "프리즘",
	"fantastic": "압축",
	"freeEdit": "자유 편집", "royal": "로열",
	"ace": "에이스", "openingRoll": "오프닝 롤", "bigPocket": "큰 주머니", "arcana": "아르카나",
	"giftFromFuture": "미래에서 온 선물", "recycle": "리사이클",
}
const DESCRIPTIONS := {
	"ambush": "전투 시작 시 모든 적에게 취약을 1 부여합니다.",
	"starBarrier": "턴 종료 시 임시 ★을 포함한 모든 ★을 소모하고 하나당 방어를 5 얻습니다.",
	"reverse": "손패에서 파일로 카드를 옮길 때 ★을 소모하는 대신 1개 얻습니다.",
	"eclipse": "매 턴 기본 드로우 대신 원하는 파일에서 카드를 총 4장 뽑습니다.",
	"firstSolitaire2": "매 턴 시작 시 임시 ★을 2개 더 얻습니다.",
	"quickHammer2": "전투 시작 시 재련 가능한 카드 4장을 무작위로 재련합니다.",
	"sharpLight2": "내 광채의 피해량이 6 증가합니다.",
	"rebirth": "매 턴 처음 사용하는 소멸 카드는 소멸하는 대신 버린 카드 더미로 갑니다. 룰, 토큰, 영구 소멸 카드는 제외합니다.",
	"gambit3": "전투 시작 시 무작위 카드 6장을 뽑고 에너지 3을 얻습니다. 덱 용량 -20.",
	"cycle3": "매 턴 처음으로 손패에서 카드를 버리면 무작위 카드 3장을 뽑고 에너지 1을 얻습니다.",
	"firstSolitaire": "매 턴 시작 시 임시 ★을 1개 더 얻습니다.",
	"quickHammer": "전투 시작 시 재련 가능한 카드 2장을 무작위로 재련합니다.",
	"sharpLight": "내 광채의 피해량이 3 증가합니다.",
	"cycle": "매 턴 처음으로 손패에서 카드를 버리면 무작위 카드 2장을 뽑습니다.",
	"gambit": "전투 시작 시 무작위 카드 4장을 뽑고 에너지 2를 얻습니다. 덱 용량 -20.",
	"prism": "내 광채가 무작위 스티커를 얻습니다.",
	"fantastic": "파일에 카드를 4장씩 놓습니다. 덱 용량 -20%.",
	"freeEdit": "안전 구역 밖에서도 이 덱을 자유롭게 편집할 수 있습니다.",
	"royal": "모든 슬롯이 희귀 슬롯으로 바뀝니다.",
	"ace": "주사위 눈 1을 20으로 취급합니다.",
	"openingRoll": "전투 시작 시 주사위 3개를 얻고 눈이 가장 낮은 1개를 버립니다.",
	"bigPocket": "전투 시작 시 주사위 3개를 얻습니다. 주사위 용량이 4개 늘어납니다.",
	"arcana": "전투 시작 시 주사위 5개를 굴려 얻습니다. 주사위가 넘치면 눈이 가장 낮은 주사위 1개를 버립니다.",
	"giftFromFuture": "정말 괜찮은 걸까요?",
	"recycle": "전투마다 처음 사용한 영구 소멸 카드는 이번 전투에서만 소멸합니다.",
}
const TIER_COLORS := {1: "#00c8ff", 2: "#e040fb", 3: "#ffc400"}
const PERSISTENT_BATTLE_IDS := ["firstSolitaire", "sharpLight", "cycle", "ace", "bigPocket", "arcana", "recycle",
	"starBarrier", "reverse", "eclipse", "firstSolitaire2", "sharpLight2", "rebirth", "cycle3"] + \
	(STICKER_IDS if CardStickers.ENABLED else [])
const COLORS := {
	"ambush": TIER_COLORS[1], "starBarrier": TIER_COLORS[1],
	"reverse": TIER_COLORS[2], "eclipse": TIER_COLORS[2], "firstSolitaire2": TIER_COLORS[2],
	"quickHammer2": TIER_COLORS[2], "sharpLight2": TIER_COLORS[2],
	"rebirth": TIER_COLORS[3], "gambit3": TIER_COLORS[3], "cycle3": TIER_COLORS[3],
	"firstSolitaire": TIER_COLORS[1], "quickHammer": TIER_COLORS[1],
	"sharpLight": TIER_COLORS[1], "cycle": TIER_COLORS[1], "gambit": TIER_COLORS[2],
	"prism": TIER_COLORS[2],
	"fantastic": TIER_COLORS[3],
	"freeEdit": TIER_COLORS[3], "royal": TIER_COLORS[3], "recycle": TIER_COLORS[3],
	"ace": TIER_COLORS[1], "openingRoll": TIER_COLORS[1], "bigPocket": TIER_COLORS[2], "arcana": TIER_COLORS[3],
	"giftFromFuture": "#4d6fd6",
}


static func family(id: String) -> String:
	var base = UPGRADES.find_key(id)
	return id if base == null else str(base)


static func tier(editions: Array, base: String) -> int:
	var upgrade: String = UPGRADES.get(base, "")
	if not upgrade.is_empty() and editions.has(upgrade):
		return int(SCORES[upgrade])
	return int(SCORES[base]) if editions.has(base) else 0


static func active_ids(editions: Array) -> Array:
	return editions.filter(func(id): return id in IDS or id == "giftFromFuture")


static func is_future_gift(deck: Dictionary) -> bool:
	return deck.get("editions", []).has("giftFromFuture") or bool(deck.get("is_future_gift", false))


static func rare_slot_capacity(deck: Dictionary) -> int:
	if deck.get("editions", []).has("royal"):
		return int(deck.get("capacity", 0))
	return int(deck.get("rare_slot_capacity", deck.get("rareSlotCapacity", 0)))


static func roll(budget: int, random: RandomNumberGenerator) -> Array[String]:
	var selected: Array[String] = []
	var remaining := budget
	var used := {}
	while remaining > 0:
		var tiers: Array[int] = []
		var total_weight := 0
		for tier in range(1, mini(3, remaining) + 1):
			for edition in IDS:
				if int(SCORES[edition]) == tier and not used.has(family(edition)):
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
			if int(SCORES[edition]) == chosen_tier and not used.has(family(edition)):
				candidates.append(edition)
		var chosen := candidates[random.randi_range(0, candidates.size() - 1)]
		selected.append(chosen)
		used[family(chosen)] = true
		remaining -= chosen_tier
	return selected


static func label(edition: String) -> String:
	return str(NAMES.get(edition, edition))


static func description(edition: String) -> String:
	return str(DESCRIPTIONS.get(edition, ""))


static func tooltip_title(edition: String) -> String:
	var score := int(SCORES.get(edition, 0))
	if score <= 0:
		return label(edition)
	return "%s(%s)" % [label(edition), "★".repeat(score)]
