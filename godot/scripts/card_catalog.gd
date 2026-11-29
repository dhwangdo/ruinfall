extends RefCounted
class_name PortCardCatalog

const GenerationModel = preload("res://scripts/deck_generation_model.gd")

const CardStickers = preload("res://scripts/stickers.gd")
const DeckEditions = preload("res://scripts/deck_editions.gd")
const SINGLE_CARD_DECK_CHANCE := 0.01
const SINGLE_CARD_DECK_NAMES := ["돌격!!", "늑대 부적", "거북이 부적"]
const ROYAL_SINGLE_CARD_DECK_NAMES := ["소원"]

const DECK_NAME_SYLLABLES: Array[String] = [
	"아", "에", "이", "오", "우", "야", "예", "요", "유",
	"라", "레", "리", "로", "루", "르", "란", "렌", "린", "론", "룬",
	"카", "케", "키", "코", "쿠", "크", "칸", "켄", "킨", "콘", "쿤",
	"타", "테", "티", "토", "투", "트", "탄", "텐", "틴", "톤", "툰",
	"파", "페", "피", "포", "푸", "프", "판", "펜", "핀", "폰", "푼",
	"사", "세", "시", "소", "수", "스", "산", "센", "신", "손", "순",
	"자", "제", "지", "조", "주", "즈", "잔", "젠", "진", "존", "준",
	"나", "네", "니", "노", "누", "느", "난", "넨", "닌", "논", "눈",
	"마", "메", "미", "모", "무", "므", "만", "멘", "민", "몬", "문",
	"바", "베", "비", "보", "부", "브", "반", "벤", "빈", "본", "분",
	"다", "데", "디", "도", "두", "드", "단", "덴", "딘", "돈", "둔",
	"하", "헤", "히", "호", "후", "흐", "한", "헨", "힌", "혼", "훈",
	"엘", "알", "일", "올", "울", "벨", "델", "셀", "젤", "첼", "켈", "텔", "펠", "헬",
]

const STARTER_CARDS: Array[Dictionary] = [
	{
		"name": "타격",
		"kind": "strike",
		"effect": "strike", "use_mode": "targeted",
		"rarity": "starter",
		"cost": 1,
		"value": 6,
		"description": "피해를 6 줍니다.",
	},
	{
		"name": "수비",
		"kind": "skill",
		"effect": "defend", "use_mode": "untargeted",
		"rarity": "starter",
		"cost": 1,
		"value": 5,
		"description": "방어를 5 얻습니다.",
	},
]

const BASIC_CARDS: Array[Dictionary] = [
	{"name": "연속 베기", "kind": "strike", "effect": "double_hit", "use_mode": "targeted", "rarity": "basic", "cost": 1, "value": 6, "forge_cost": 1, "description": "피해를 6 줍니다.\n[한 번 더 공격합니다.]\n재련: [1코스트]"},
	{
		"name": "몸 사리기", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "rarity": "basic",
		"cost": 1, "value": 8, "discard_cost": 1,
		"description": "버리기 1.\n방어를 8 얻습니다.",
	},
	{
		"name": "잽", "kind": "strike", "effect": "strike", "use_mode": "targeted", "rarity": "basic",
		"cost": 0, "value": 6, "description": "피해를 6 줍니다.",
	},
	{
		"name": "자와 컴퍼스", "kind": "strike", "effect": "ruler_compass", "use_mode": "targeted", "rarity": "basic",
		"cost": 1, "value": 6, "description": "피해를 6 줍니다.\n★을 얻습니다.",
	},
	{
		"name": "기회 포착", "kind": "strike", "effect": "strike", "use_mode": "targeted", "rarity": "basic",
		"cost": 1, "value": 9, "discard_pile_top": true,
		"description": "피해를 9 줍니다.\n파일에서 카드를 1장 버립니다.",
	},
	{
		"name": "돌진", "kind": "strike", "effect": "strike", "use_mode": "targeted", "rarity": "basic",
		"cost": 2, "value": 15, "discard_cost": 1,
		"description": "버리기 1.\n피해를 15 줍니다.",
	},
	{
		"name": "기회 창출", "kind": "skill", "effect": "deflect", "use_mode": "untargeted", "rarity": "basic",
		"cost": 1, "value": 5, "discard_pile_top": true,
		"description": "방어를 5 얻습니다.\n파일에서 카드를 1장 버립니다.",
	},
	{
		"name": "별의 장막", "kind": "skill", "effect": "star_guard", "use_mode": "untargeted", "rarity": "basic",
		"cost": 2, "value": 10,
		"description": "방어를 10 얻습니다.\n★을 얻습니다.",
	},
	{
		"name": "전투 교본", "kind": "skill", "effect": "combat_manual", "use_mode": "unplayable", "rarity": "basic",
		"value": 2, "playable": false,
		"description": "사용 불가.\n손패에 있는 동안 힘과 강인함을 2 얻습니다.",
	},
	{"name": "빈틈 메우기", "kind": "skill", "effect": "patch_gap", "use_mode": "untargeted", "rarity": "basic", "cost": 1, "remove_player_debuffs": {"vulnerable": 2}, "description": "취약을 2 제거합니다."},
	{"name": "날 세우기", "kind": "skill", "effect": "sharpen_edge", "use_mode": "untargeted", "rarity": "basic", "cost": 1, "remove_player_debuffs": {"weak": 2}, "description": "약화를 2 제거합니다."},
]

# Legacy special cards remain excluded from normal rewards and generated pools.
const LEGACY_SPECIAL_CARDS: Array[Dictionary] = [
	{
		"name": "무쇠 난동",
		"kind": "strike",
		"effect": "iron_rampage", "use_mode": "untargeted",
		"rarity": "special",
		"cost": 2,
		"value": 8,
		"draw": 0,
		"damage_type": "physical",
		"playable": true,
		"description": "모든 적에게 피해를 8 줍니다.\n방어를 8 얻습니다.",
	},
]

const SPECIAL_CARDS: Array[Dictionary] = [
	{"name": "돌격!!", "kind": "strike", "effect": "strike", "use_mode": "targeted", "rarity": "special", "cost": 0, "value": 12, "self_debuffs": {"vulnerable": 1}, "description": "피해를 12 줍니다.\n취약을 1 얻습니다."},
	{"name": "광학 연구", "kind": "skill", "effect": "optics_research", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 1, "exhaust": true, "rule": true, "playable": true, "description": "룰. 턴 시작 시 광채 1장을 얻습니다."},
	{"name": "빛무리", "kind": "skill", "effect": "light_cluster", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 1, "playable": true, "description": "광채 1장을 얻습니다."},
	{"name": "파쇄", "kind": "strike", "effect": "shatter", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 6, "playable": true, "description": "피해를 6 줍니다.\n취약을 1 부여합니다."},
	{"name": "무릎차기", "kind": "strike", "effect": "knee_strike", "use_mode": "targeted", "rarity": "special", "cost": 2, "value": 12, "playable": true, "description": "피해를 12 줍니다.\n약화를 1 부여합니다."},
	{"name": "위압", "kind": "skill", "effect": "scale_armor", "use_mode": "targeted", "rarity": "special", "cost": 2, "value": 8, "playable": true, "description": "방어를 8 얻습니다.\n약화를 1 부여합니다."},
	{"name": "야수화", "kind": "skill", "effect": "beastification", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 3, "upgraded_value": 6, "exhaust": true, "playable": true, "forge_target_name": "소멸 카드", "description": "힘을 3[6] 얻습니다.\n소멸.\n재련: [소멸 카드]"},
	{"name": "금속화", "kind": "skill", "effect": "metalization", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 2, "upgraded_value": 4, "exhaust": true, "playable": true, "forge_target_name": "사용 불가 카드", "description": "강인함을 2[4] 얻습니다.\n소멸.\n재련: [사용 불가 카드]"},
	{"name": "모래 뿌리기", "kind": "skill", "effect": "sand_toss", "use_mode": "targeted", "rarity": "special", "cost": 0, "value": 1, "discard_cost": 1, "playable": true, "description": "버리기 1.\n약화를 1 부여합니다."},
	{"name": "탁월수", "kind": "skill", "effect": "saeongjima", "use_mode": "unplayable", "rarity": "special", "value": 2, "draw": 2, "playable": false, "description": "사용 불가.\n이 카드가 버려지면 카드를 무작위로 2장 뽑습니다."},
	{"name": "철의 노래", "kind": "skill", "effect": "iron_song", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 5, "forge_target_name": "사용 불가 카드", "playable": true, "description": "방어를 5 얻습니다.\n다음 턴[과 다다음 턴] 시작 시 반복합니다.\n재련: [사용 불가 카드]"},
	{"name": "별의 샘", "kind": "skill", "effect": "osiris_sun", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 1, "exhaust": true, "rule": true, "playable": true, "description": "룰. 턴 시작 시 ★을 얻습니다."},
	{"name": "백스텝", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 5, "playable": true, "description": "방어를 5 얻습니다."},
	{"name": "정리 타격", "kind": "strike", "effect": "boomerang", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 9, "draw": 1, "discard_pile_top": true, "playable": true, "description": "피해를 9 줍니다.\n파일에서 카드를 1장 버립니다.\n카드를 1장 뽑습니다."},
	{"name": "낡은 노심", "kind": "skill", "effect": "plate_armor", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 1, "upgraded_value": 3, "forge_cost": 3, "playable": true, "description": "에너지를 1[3] 얻습니다.\n재련: [3코스트]"},
	{"name": "청동 철퇴", "kind": "strike", "effect": "double_hit", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 12, "forge_costs": [2, 3], "playable": true, "description": "피해를 12씩 1[2]번 줍니다.\n재련: [2 또는 3코스트]"},
	{"name": "휩쓸기", "kind": "skill", "effect": "sweep", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 6, "playable": true, "description": "모든 적에게 피해를 6 줍니다."},
	{"name": "재주넘기", "kind": "skill", "effect": "star_guard", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 9, "playable": true, "description": "방어를 9 얻습니다.\n★을 얻습니다."},
	{"name": "돌파구", "kind": "strike", "effect": "ruler_compass", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 9, "draw": 1, "playable": true, "description": "피해를 9 줍니다.\n★을 얻습니다.\n카드를 1장 뽑습니다."},
	{"name": "전략가", "kind": "skill", "effect": "battle_plan", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 2, "draw": 1, "playable": true, "description": "★★을 얻습니다.\n카드를 1장 뽑습니다."},
	{"name": "과감한 결단", "kind": "skill", "effect": "pruning", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 2, "discard_cost": 1, "discard_energy_gain": 2, "playable": true, "description": "버리기 1.\n에너지를 2 얻습니다."},
	{"name": "과감한 돌진", "kind": "strike", "effect": "strike", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 15, "discard_cost": 1, "playable": true, "description": "버리기 1.\n피해를 15 줍니다."},
	{"name": "과감한 회피", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 15, "discard_cost": 2, "playable": true, "description": "버리기 2.\n방어를 15 얻습니다."},
	{"name": "묵직한 한 방", "kind": "strike", "effect": "strike", "use_mode": "targeted", "rarity": "special", "cost": 3, "value": 30, "playable": true, "description": "피해를 30 줍니다."},
	{"name": "대형 프리즘", "kind": "skill", "effect": "large_prism", "use_mode": "untargeted", "rarity": "special", "cost": 3, "value": 3, "playable": true, "description": "광채 3장을 얻습니다."},
	{"name": "성운", "kind": "skill", "effect": "nebula", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 2, "playable": true, "description": "광채 1장을 얻습니다.\n★★을 얻습니다."},
	{"name": "별빛", "kind": "skill", "effect": "starlight", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 2, "playable": true, "description": "★★을 얻습니다."},
	{"name": "준비 운동", "kind": "skill", "effect": "warm_up", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 4, "playable": true, "description": "힘을 5 얻습니다.\n턴 종료 시 힘을 4 잃습니다."},
	{"name": "퀵스텝", "kind": "skill", "effect": "quick_step", "use_mode": "untargeted", "rarity": "special", "cost": 1, "draw": 2, "playable": true, "description": "카드를 2장 뽑습니다."},
	{"name": "5연격", "kind": "strike", "effect": "five_hit", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 2, "playable": true, "description": "피해를 2씩 5번 줍니다."},
	{"name": "진압", "kind": "strike", "effect": "suppression", "use_mode": "targeted", "rarity": "special", "cost": 3, "value": 12, "playable": true, "description": "피해를 12 줍니다.\n준 피해만큼 방어를 얻습니다."},
	{"name": "사서의 특권", "kind": "skill", "effect": "librarians_privilege", "use_mode": "untargeted", "rarity": "special", "cost": 2, "value": 1, "exhaust": true, "rule": true, "playable": true, "description": "룰. 턴 시작 시 카드를 1장 뽑습니다."},
	{"name": "질주", "kind": "skill", "effect": "dash", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 0, "forge_cost": 3, "playable": true, "description": "카드를 무작위로 2[3]장 뽑습니다.\n재련: [3코스트]"},
	{"name": "치환 합금", "kind": "strike", "effect": "exchange", "use_mode": "targeted", "rarity": "special", "cost": 3, "value": 15, "forge_any": true, "playable": true, "description": "피해를 15 줍니다.\n[밑패와 비용을 교환합니다.]\n재련: [아무거나]"},
	{"name": "늑대 부적", "kind": "skill", "effect": "wolf_talisman", "use_mode": "unplayable", "rarity": "special", "value": 1, "playable": false, "description": "사용 불가.\n전투 덱에 있는 동안 힘을 1 얻습니다."},
	{"name": "거북이 부적", "kind": "skill", "effect": "turtle_talisman", "use_mode": "unplayable", "rarity": "special", "value": 1, "playable": false, "description": "사용 불가.\n전투 덱에 있는 동안 강인함을 1 얻습니다."},
	{"name": "가호", "kind": "skill", "effect": "blessing", "use_mode": "untargeted", "rarity": "special", "cost": 1, "temporary_magic_resistance": 2, "description": "이번 턴 동안 마법 저항을 2 얻습니다."},
	{"name": "은검", "kind": "strike", "effect": "silver_sword", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 10, "temporary_magic_resistance": 1, "description": "피해를 10 줍니다.\n이번 턴 동안 마법 저항을 1 얻습니다."},
	{"name": "얼음 방패", "kind": "skill", "effect": "ice_shield", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 9, "grants_block": true, "temporary_magic_resistance": 1, "description": "방어를 9 얻습니다.\n이번 턴 동안 마법 저항을 1 얻습니다."},
	{"name": "수호", "kind": "skill", "effect": "safeguard", "use_mode": "untargeted", "rarity": "special", "cost": 2, "value": 10, "grants_block": true, "temporary_magic_resistance": 2, "description": "방어를 10 얻습니다.\n이번 턴 동안 마법 저항을 2 얻습니다."},
	{"name": "평정", "kind": "skill", "effect": "composure", "use_mode": "untargeted", "rarity": "special", "cost": 0, "remove_player_debuffs": {"weak": 1, "vulnerable": 1}, "description": "약화와 취약을 1 제거합니다."},
	{"name": "약점 보완", "kind": "skill", "effect": "cover_weakness", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 6, "grants_block": true, "remove_player_debuffs": {"vulnerable": 2}, "description": "방어를 6 얻습니다.\n취약을 2 제거합니다."},
	{"name": "용맹한 일격", "kind": "strike", "effect": "brave_strike", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 12, "remove_player_debuffs": {"weak": 3}, "description": "약화를 3 제거합니다.\n피해를 12 줍니다."},
	{"name": "예지", "kind": "skill", "effect": "foresight", "use_mode": "untargeted", "rarity": "special", "cost": 0, "draw": 2, "playable": true, "description": "다음 턴 시작 시 카드를 2장 뽑습니다."},
	{"name": "무리한 방어", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 11, "grants_block": true, "self_debuffs": {"weak": 1}, "playable": true, "description": "방어를 11 얻습니다.\n약화를 1 얻습니다."},
	{"name": "광란의 일격", "kind": "strike", "effect": "strike", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 18, "self_debuffs": {"confusion": 1}, "playable": true, "description": "피해를 18 줍니다.\n혼란을 1 얻습니다."},
	{"name": "철벽", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "rarity": "special", "cost": 3, "value": 24, "grants_block": true, "playable": true, "description": "방어를 24 얻습니다."},
	{"name": "방패 밀치기", "kind": "strike", "effect": "shield_bash", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 0, "playable": true, "description": "현재 방어만큼 피해를 줍니다."},
	{"name": "회전 베기", "kind": "strike", "effect": "spinning_slash", "use_mode": "targeted", "rarity": "special", "cost": 2, "value": 20, "forge_cost": 1, "playable": true, "description": "피해를 20 줍니다.\n[모든 적을 공격합니다.]\n재련: [1코스트]"},
	{"name": "산사태", "kind": "strike", "effect": "landslide", "use_mode": "targeted", "rarity": "special", "cost": 5, "value": 30, "playable": true, "description": "피해를 30 줍니다.\n카드를 버릴 때마다 이 카드의 비용이 1 감소합니다."},
	{"name": "혈투", "kind": "strike", "effect": "blood_struggle", "use_mode": "targeted", "rarity": "special", "cost": 0, "value": 15, "playable": true, "description": "체력을 3 잃습니다.\n피해를 15 줍니다."},
	{"name": "축전지", "kind": "skill", "effect": "battery", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 3, "playable": true, "description": "다음 턴 시작 시 에너지를 3 얻습니다."},
	{"name": "빈틈 찌르기", "kind": "strike", "effect": "exploit_opening", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 11, "playable": true, "description": "피해를 11 줍니다.\n적이 공격할 예정이 아니라면 피해를 22 줍니다."},
	{"name": "던지기", "kind": "strike", "effect": "dice_throw", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 10, "playable": true, "description": "피해를 10 줍니다.\n10 주사위를 얻습니다."},
	{"name": "보물 주머니", "kind": "skill", "effect": "dice_treasure_pouch", "use_mode": "untargeted", "rarity": "special", "cost": 1, "playable": true, "description": "5와 15 주사위를 얻습니다."},
	{"name": "황동 주사위", "kind": "skill", "effect": "dice_brass_die", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 6, "grants_block": true, "playable": true, "description": "방어를 6 얻습니다.\n12 주사위를 얻습니다."},
	{"name": "운 시험", "kind": "skill", "effect": "dice_luck_test", "use_mode": "untargeted", "rarity": "special", "cost": 1, "draw": 1, "playable": true, "description": "주사위를 2개 얻습니다.\n카드를 1장 뽑습니다."},
	{"name": "롤 롤 롤", "kind": "skill", "effect": "dice_cascade", "use_mode": "untargeted", "rarity": "special", "cost": 1, "playable": true, "description": "주사위를 3개 얻습니다.\n가장 낮은 주사위를 버립니다."},
	{"name": "대담한 일격", "kind": "strike", "effect": "dice_bold_strike", "use_mode": "targeted", "rarity": "special", "cost": 2, "value": 18, "playable": true, "description": "피해를 18 줍니다.\n8, 10, 15 주사위를 얻습니다."},
	{"name": "과감한 투척", "kind": "skill", "effect": "dice_daring_toss", "use_mode": "untargeted", "rarity": "special", "cost": 0, "discard_cost": 1, "playable": true, "description": "버리기 1.\n주사위를 2개 얻습니다."},
	{"name": "되치기", "kind": "strike", "effect": "dice_counter_roll", "use_mode": "targeted", "rarity": "special", "cost": 0, "value": 6, "playable": true, "description": "피해를 6 줍니다.\n5+ 주사위를 소모해\n주사위를 1개 얻습니다."},
	{"name": "안전책", "kind": "skill", "effect": "dice_safety_net", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 6, "grants_block": true, "playable": true, "description": "방어를 6 얻습니다.\n5+ 주사위를 소모해\n방어를 6 더 얻습니다."},
	{"name": "승부수", "kind": "strike", "effect": "dice_gamble_strike", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 10, "playable": true, "description": "피해를 10 줍니다.\n8+ 주사위를 소모해\n피해를 15 더 줍니다."},
	{"name": "서프라이즈", "kind": "strike", "effect": "dice_lucky_punch", "use_mode": "targeted", "rarity": "special", "cost": 0, "value": 7, "playable": true, "description": "피해를 7 줍니다.\n15+ 주사위를 소모해\n약화와 취약을 2 부여합니다."},
	{"name": "손금 보기", "kind": "skill", "effect": "dice_palm_reading", "use_mode": "untargeted", "rarity": "special", "cost": 1, "playable": true, "description": "10+ 주사위를 소모해\n카드를 3장 뽑습니다."},
	{"name": "굴절 광선", "kind": "skill", "effect": "dice_refracted_ray", "use_mode": "untargeted", "rarity": "special", "cost": 1, "playable": true, "description": "광채 1장을 얻습니다.\n15+ 주사위를 소모해\n광채 2장을 더 얻습니다."},
	{"name": "천운", "kind": "skill", "effect": "dice_godsend", "use_mode": "untargeted", "rarity": "special", "cost": 0, "playable": true, "description": "16+ 주사위를 소모해\n에너지를 2 얻고 카드를 2장 뽑습니다."},
	{"name": "기세 꺾기", "kind": "skill", "effect": "dice_break_spirit", "use_mode": "targeted", "rarity": "special", "cost": 1, "playable": true, "description": "약화를 1 부여합니다.\n16+ 주사위를 소모해\n대상의 힘을 4 감소시킵니다."},
	{"name": "파국", "kind": "skill", "effect": "dice_catastrophe", "use_mode": "untargeted", "rarity": "special", "cost": 1, "playable": true, "description": "18+ 주사위를 소모해\n모든 적에게 약화와 취약을 3 부여합니다."},
	{"name": "크리티컬", "kind": "skill", "effect": "dice_critical", "use_mode": "untargeted", "rarity": "special", "cost": 0, "playable": true, "description": "17+ 주사위를 소모해\n다음 공격 카드의 피해가 2배가 됩니다."},
	{"name": "버림수", "kind": "skill", "effect": "dice_discard_lowest", "use_mode": "untargeted", "rarity": "special", "cost": 0, "playable": true, "description": "주사위를 모두 버리고\n그 수만큼 ★을 얻습니다."},
	{"name": "융합", "kind": "skill", "effect": "dice_fusion", "use_mode": "untargeted", "rarity": "special", "cost": 0, "playable": true, "description": "모든 주사위 눈의 합이 20 이하라면, 모두 합쳐 주사위 1개로 만듭니다."},
	{"name": "양극화", "kind": "skill", "effect": "dice_polarize", "use_mode": "untargeted", "rarity": "special", "cost": 1, "playable": true, "description": "가장 낮은 주사위 눈을 2 낮추고, 가장 높은 주사위 눈을 2 높입니다."},
	{"name": "황금 주사위", "kind": "skill", "effect": "dice_golden_die", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 2, "upgraded_value": 4, "forge_cost": 3, "playable": true, "description": "가장 높은 주사위의 눈을 2[4] 높입니다.\n재련: [3코스트]"},
	{"name": "갬블링", "kind": "skill", "effect": "dice_gambling", "use_mode": "untargeted", "rarity": "special", "cost": 1, "playable": true, "description": "보유한 주사위를 모두 다시 굴립니다."},
	{"name": "운명 뒤집기", "kind": "skill", "effect": "dice_flip_fate", "use_mode": "untargeted", "rarity": "special", "cost": 1, "exhaust": true, "playable": true, "description": "가장 낮은 주사위를 뒤집습니다. (21에서 그 눈을 뺍니다.)\n소멸."},
	{"name": "수레바퀴", "kind": "skill", "effect": "dice_wheel", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 1, "exhaust": true, "rule": true, "playable": true, "description": "룰. 턴 시작 시 주사위를 1개 얻습니다."},
	{"name": "운명 조작", "kind": "skill", "effect": "dice_rig_fate", "use_mode": "untargeted", "rarity": "special", "cost": 2, "exhaust": true, "rule": true, "playable": true, "description": "룰. 내가 얻는 모든 주사위는 이점으로 굴립니다."},
]

const RARE_CARDS: Array[Dictionary] = [
	{"name": "이계의 힘", "kind": "skill", "effect": "recycling", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "value": 1, "exhaust": true, "rule": true, "playable": true, "description": "룰. 카드를 버릴 때마다 힘을 1 얻습니다."},
	{"name": "개박살", "kind": "strike", "effect": "demolish", "use_mode": "targeted", "rarity": "rare", "cost": 3, "value": 20, "playable": true, "description": "피해를 20 줍니다.\n취약과 약화를 2 부여합니다."},
	{"name": "아드레날린", "kind": "skill", "effect": "adrenaline", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "value": 2, "draw": 2, "exhaust": true, "playable": true, "description": "체력을 3 잃습니다.\n에너지를 2 얻고 카드를 2장 뽑습니다.\n소멸."},
	{"name": "과부하", "kind": "skill", "effect": "overload", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "value": 3, "exhaust": true, "self_debuffs": {"paralysis": 1}, "playable": true, "description": "에너지를 3 얻습니다.\n마비를 1 얻습니다.\n소멸."},
	{"name": "초월", "kind": "skill", "effect": "transcend", "use_mode": "untargeted", "rarity": "rare", "cost": 4, "value": 2, "exhaust": true, "playable": true, "description": "무적을 2 얻습니다.\n소멸."},
	{"name": "강철의 폭풍", "kind": "skill", "effect": "steel_storm", "use_mode": "untargeted", "rarity": "rare", "cost": 3, "value": 0, "exhaust": true, "rule": true, "playable": true, "description": "룰. 턴 종료 시 모든 적에게 현재 방어만큼 피해를 줍니다."},
	{"name": "평행 거울", "kind": "skill", "effect": "parallel_mirror", "use_mode": "untargeted", "rarity": "rare", "cost": 3, "exhaust": true, "playable": true, "description": "손패의 광채를 모두 복사합니다.\n소멸."},
	{"name": "견고한 태세", "kind": "skill", "effect": "sturdy_stance", "use_mode": "untargeted", "rarity": "rare", "cost": 2, "value": 0, "exhaust": true, "rule": true, "playable": true, "description": "룰. 턴 종료 시 방어를 절반 보존합니다."},
	{"name": "흑요석 단검", "kind": "strike", "effect": "obsidian_dagger", "use_mode": "targeted", "rarity": "rare", "cost": 1, "value": 11, "playable": true, "description": "피해를 11 줍니다.\n[밑패를 소멸시키고 이 카드의 공격 횟수가 1회 증가합니다.]"},
	{"name": "DIY", "kind": "skill", "effect": "diy", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "playable": true, "description": "서로 다른 스티커를 3개까지 붙일 수 있습니다."},
	{"name": "초신성", "kind": "skill", "effect": "supernova", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "value": 3, "exhaust": true, "playable": true, "description": "★★★을 소모하고 에너지를 3 얻습니다.\n소멸."},
	{"name": "책 펼치기", "kind": "skill", "effect": "draw_each_file", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "playable": true, "description": "각 파일에서 카드를 1장씩 뽑습니다."},
	{"name": "대전략가", "kind": "skill", "effect": "super_strategist", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "value": 3, "draw": 2, "exhaust": true, "playable": true, "description": "★★★을 얻습니다.\n카드를 2장 뽑습니다.\n소멸."},
	{"name": "소원", "kind": "skill", "effect": "wish", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "value": 3, "exhaust": true, "playable": true, "description": "무작위 희귀 카드 3장을 토큰으로 얻습니다.\n소멸."},
	{"name": "연사", "kind": "skill", "effect": "rapid_fire", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "exhaust": true, "playable": true, "description": "다음 공격 카드가 2번 발동합니다.\n소멸."},
	{"name": "광행시간", "kind": "skill", "effect": "light_travel_time", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "value": 3, "playable": true, "description": "다다음 턴 시작 시 광채 3장을 얻습니다."},
	{"name": "오딘의 창", "kind": "skill", "effect": "odin_spear", "use_mode": "untargeted", "rarity": "rare", "cost": 6, "value": 3, "all_targets": true, "playable": true, "description": "모든 적에게 약화와 취약을 3 부여합니다.\n카드를 재련할 때마다 이 카드의 비용이 1 감소합니다."},
	{"name": "병법서", "kind": "skill", "effect": "strategy_book", "use_mode": "untargeted", "rarity": "rare", "cost": 2, "value": 4, "exhaust": true, "playable": true, "description": "힘과 강인함을 4 얻습니다.\n이 효과는 손패에 있는 동안에도 적용됩니다.\n소멸."},
	{"name": "진화론", "kind": "skill", "effect": "evolution_theory", "use_mode": "untargeted", "rarity": "rare", "cost": 2, "value": 1, "exhaust": true, "rule": true, "playable": true, "description": "힘과 강인함을 1 얻습니다.\n룰. 턴 시작 시 반복합니다."},
	{"name": "유성우", "kind": "strike", "effect": "meteor", "use_mode": "untargeted", "rarity": "rare", "cost": 2, "value": 9, "playable": true, "description": "★을 모두 소모하고, 그 수만큼 무작위 적에게 피해를 9 줍니다."},
	{"name": "법학 연구", "kind": "skill", "effect": "law_research", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "value": 1, "exhaust": true, "rule": true, "playable": true, "description": "룰. 내 룰 카드의 비용이 1 감소합니다."},
	{"name": "경제학 연구", "kind": "skill", "effect": "economics_research", "use_mode": "untargeted", "rarity": "rare", "cost": 2, "value": 3, "exhaust": true, "rule": true, "playable": true, "description": "룰. 에너지가 -3이 될 때까지 카드를 사용할 수 있습니다."},
	{"name": "저항력", "kind": "skill", "effect": "resilience", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "magic_resistance": 1, "exhaust": true, "description": "마법 저항을 1 얻습니다.\n소멸."},
	{"name": "금과 은", "kind": "skill", "effect": "dice_gold_and_silver", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "exhaust": true, "playable": true, "description": "1과 20 주사위를 얻습니다.\n소멸."},
	{"name": "올인", "kind": "strike", "effect": "dice_all_in", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "value": 0, "playable": true, "description": "주사위를 모두 소모해\n각 주사위의 눈만큼 무작위 적에게 피해를 줍니다."},
	{"name": "기연", "kind": "skill", "effect": "dice_serendipity", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "playable": true, "description": "19+ 주사위를 소모해\n무작위 전설 카드 1장을 토큰으로 얻습니다."},
	{"name": "메아리", "kind": "skill", "effect": "dice_echo", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "playable": true, "description": "20 주사위를 소모해\n이번 턴에 사용하는 다음 카드가 3번 발동합니다."},
]

const LEGENDARY_CARDS: Array[Dictionary] = [
	{"name": "카시오페이아", "kind": "skill", "effect": "cassiopeia", "use_mode": "untargeted", "rarity": "legendary", "cost": -3, "value": 0, "playable": true, "description": "에너지를 3 얻습니다."},
	{"name": "레오", "kind": "skill", "effect": "leo", "use_mode": "untargeted", "rarity": "legendary", "cost": 2, "value": 0, "exhaust": true, "rule": true, "playable": true, "description": "룰. 내 모든 공격 카드가 2번씩 발동합니다."},
	{"name": "호롤로지움", "kind": "skill", "effect": "horologium", "use_mode": "untargeted", "rarity": "legendary", "cost": 2, "value": 1, "exhaust": true, "playable": true, "description": "이 턴이 끝나면 추가 턴을 1번 얻습니다.\n소멸."},
]


static func create_starter_deck(_random: RandomNumberGenerator = null) -> Array[Dictionary]:
	var deck: Array[Dictionary] = []
	for blueprint in STARTER_CARDS:
		for _copy_index in range(8):
			deck.append(_make_card(blueprint, deck.size() + 1))
	return deck


## Direct Region-1 Start Deck A: capacity 20, 0 rare slots, 1 of every BASIC_CARDS (11) + 3 Strike + 3 Defend = 17 cards.
static func create_region_one_starter_deck_a(first_id: int = 1) -> Array[Dictionary]:
	var deck: Array[Dictionary] = []
	var next_id := first_id
	for blueprint in BASIC_CARDS:
		deck.append(_make_card(blueprint, next_id))
		next_id += 1
	for blueprint in STARTER_CARDS:
		for _copy_index in range(3):
			deck.append(_make_card(blueprint, next_id))
			next_id += 1
	return deck


## Direct Region-1 Start Deck B: capacity 15, 0 rare slots, single Special card '묵직한 한 방'.
static func create_region_one_starter_deck_b(first_id: int = 1) -> Array[Dictionary]:
	var deck: Array[Dictionary] = []
	for blueprint in SPECIAL_CARDS:
		if str(blueprint.get("name", "")) == "묵직한 한 방":
			deck.append(_make_card(blueprint, first_id))
			break
	return deck


static func create_reward_cards(first_id: int, random: RandomNumberGenerator, force_rare: bool = false,
		rare_chance: float = 0.05, count_override: int = -1) -> Array[Dictionary]:
	var rewards: Array[Dictionary] = []
	var reward_count := count_override if count_override > 0 else (2 if force_rare else 1)
	for reward_index in range(reward_count):
		var blueprint: Dictionary
		if force_rare or random.randf() < rare_chance:
			blueprint = RARE_CARDS[random.randi_range(0, RARE_CARDS.size() - 1)]
		elif random.randf() < 0.3 / 0.95:
			blueprint = BASIC_CARDS[random.randi_range(0, BASIC_CARDS.size() - 1)]
		else:
			blueprint = SPECIAL_CARDS[random.randi_range(0, SPECIAL_CARDS.size() - 1)]
		var reward := _make_card(blueprint, first_id + reward_index)
		rewards.append(CardStickers.with_random_sticker(reward, 1.0 if force_rare else 0.3, random))
	return rewards


static func _shuffled_pool(pool: Array, random: RandomNumberGenerator) -> Array:
	var copy: Array = pool.duplicate()
	for i in range(copy.size() - 1, 0, -1):
		var j := random.randi_range(0, i)
		var tmp = copy[i]
		copy[i] = copy[j]
		copy[j] = tmp
	return copy


static func materialize_field_card_spawns(spawns: Array, first_id: int, random: RandomNumberGenerator) -> Dictionary:
	var bags := {
		"basic": _shuffled_pool(BASIC_CARDS, random),
		"special": _shuffled_pool(SPECIAL_CARDS, random),
		"rare": _shuffled_pool(RARE_CARDS, random),
	}
	var pools := {
		"basic": BASIC_CARDS,
		"special": SPECIAL_CARDS,
		"rare": RARE_CARDS,
	}
	var group_used_names: Dictionary = {}
	var drops: Array = []
	var next_id := first_id
	for raw_spawn in spawns:
		if not (raw_spawn is Dictionary):
			continue
		var spawn: Dictionary = raw_spawn
		var pos: Vector2i = spawn.get("pos", Vector2i(-1, -1))
		if pos.x < 0 or pos.y < 0:
			continue
		var rarity := str(spawn.get("rarity", "special"))
		if not pools.has(rarity):
			rarity = "special"
		var choice_group := str(spawn.get("choice_group", ""))
		var altar_tier := str(spawn.get("altar_tier", ""))
		var sticker_chance := float(spawn.get("sticker_chance", 0.0))
		var bag: Array = bags[rarity]
		if bag.is_empty():
			bag = _shuffled_pool(pools[rarity], random)
			bags[rarity] = bag
		var pick_index := bag.size() - 1
		if not choice_group.is_empty():
			var used_names: Dictionary = group_used_names.get(choice_group, {})
			var found := false
			for idx in range(bag.size() - 1, -1, -1):
				if not used_names.has(str(bag[idx].get("name", ""))):
					pick_index = idx
					found = true
					break
			if not found:
				bag = _shuffled_pool(pools[rarity], random)
				bags[rarity] = bag
				pick_index = bag.size() - 1
				for idx in range(bag.size() - 1, -1, -1):
					if not used_names.has(str(bag[idx].get("name", ""))):
						pick_index = idx
						break
		var blueprint: Dictionary = bag.pop_at(pick_index)
		if not choice_group.is_empty():
			if not group_used_names.has(choice_group):
				group_used_names[choice_group] = {}
			group_used_names[choice_group][str(blueprint.get("name", ""))] = true
		var card := _make_card(blueprint, next_id)
		next_id += 1
		if sticker_chance > 0.0:
			card = CardStickers.with_random_sticker(card, sticker_chance, random)
		var drop := {"x": pos.x, "y": pos.y, "card": card}
		if not choice_group.is_empty():
			drop["choice_group"] = choice_group
			drop["altar_tier"] = altar_tier
		drops.append(drop)
	return {"drops": drops, "next_card_id": next_id}


static func create_region_deck(region_number: int, first_id: int, random: RandomNumberGenerator) -> Dictionary:
	var k := maxi(1, region_number)
	var shape := roll_region_shape(k, random)
	var editions := GenerationModel.editions_for(shape, random)
	# Roll once per eligible deck, not again when sticker placement retries.
	var has_bound_legend := editions.has("legendCassiopeia") or editions.has("legendLeo") or editions.has("legendHorologium")
	var single_card_deck := not has_bound_legend and random.randf() < SINGLE_CARD_DECK_CHANCE
	var single_blueprint: Dictionary = _single_card_deck_blueprint(editions, random) if single_card_deck else {}
	while true:
		var capacity := 20 + 5 * int(shape.x)
		if editions.has("gambit"):
			capacity -= 20
		if editions.has("fantastic"):
			capacity = floori(float(capacity) * 0.8)
		var bound_legend_count := int(editions.has("legendCassiopeia")) + int(editions.has("legendLeo")) + int(editions.has("legendHorologium"))
		var rare_slots := int(shape.y1) + int(shape.y2) + bound_legend_count
		if capacity <= 0 or rare_slots > capacity:
			continue
		var cards: Array[Dictionary] = []
		var next_id := first_id
		var rare_bag := RARE_CARDS.duplicate()
		for _slot in range(int(shape.y1)):
			if rare_bag.is_empty():
				rare_bag = RARE_CARDS.duplicate()
			cards.append(_make_card(rare_bag.pop_at(random.randi_range(0, rare_bag.size() - 1)), next_id))
			next_id += 1
		if editions.has("legendCassiopeia"):
			var legend := _make_card(LEGENDARY_CARDS[0], next_id)
			legend["edition_bound"] = true
			cards.append(legend)
			next_id += 1
		if editions.has("legendLeo"):
			var legend := _make_card(LEGENDARY_CARDS[1], next_id)
			legend["edition_bound"] = true
			cards.append(legend)
			next_id += 1
		if editions.has("legendHorologium"):
			var legend := _make_card(LEGENDARY_CARDS[2], next_id)
			legend["edition_bound"] = true
			cards.append(legend)
			next_id += 1
		# y2 rare slots stay empty. Only the non-rare capacity receives filler.
		for _slot in range(capacity - rare_slots):
			if single_card_deck:
				cards.append(_make_card(single_blueprint, next_id))
				next_id += 1
				continue
			var filler_roll := random.randf()
			if filler_roll < 0.15:
				continue
			var pool: Array = STARTER_CARDS if filler_roll < 0.45 else BASIC_CARDS if filler_roll < 0.75 else SPECIAL_CARDS
			cards.append(_make_card(pool[random.randi_range(0, pool.size() - 1)], next_id))
			next_id += 1
		if single_card_deck and editions.has("royal"):
			cards.clear()
			next_id = first_id
			for _slot in range(capacity):
				cards.append(_make_card(single_blueprint, next_id))
				next_id += 1
		var sticker_candidates: Array[int] = []
		for index in range(cards.size()):
			if not CardStickers.compatible_stickers(cards[index]).is_empty():
				sticker_candidates.append(index)
		while sticker_candidates.size() < int(shape.w) and cards.size() < capacity - int(shape.y2):
			var blueprint: Dictionary = BASIC_CARDS[random.randi_range(0, BASIC_CARDS.size() - 1)]
			var extra := _make_card(blueprint, next_id)
			if CardStickers.compatible_stickers(extra).is_empty():
				continue
			sticker_candidates.append(cards.size())
			cards.append(extra)
			next_id += 1
		if int(shape.w) > sticker_candidates.size():
			continue
		for _sticker in range(int(shape.w)):
			var index: int = sticker_candidates.pop_at(random.randi_range(0, sticker_candidates.size() - 1))
			cards[index] = CardStickers.with_random_sticker(cards[index], 1.0, random)
		return {
			"deck": {
				"id": "found-r%d-%d" % [k, first_id], "name": _create_deck_name(capacity, random),
				"capacity": capacity, "rare_slot_capacity": capacity if editions.has("royal") else rare_slots, "cards": cards,
				"editions": editions, "generation": shape,
			},
			"next_card_id": next_id,
		}
	return {}


static func roll_region_shape(region_number: int, random: RandomNumberGenerator) -> Dictionary:
	return GenerationModel.roll(region_number, random)


static func create_region_zero_deck(preset: int, first_id: int, random: RandomNumberGenerator) -> Dictionary:
	var capacity := 25 if preset == 0 else 20
	var rare_slots := 1 if preset == 0 else 0
	var starter_copies := 5 if preset == 0 else 4
	var basic_count := 3 if preset == 0 else 6
	var special_count := 0 if preset == 0 else 2
	var cards: Array[Dictionary] = []
	var next_id := first_id
	for blueprint in STARTER_CARDS:
		for _copy in range(starter_copies):
			cards.append(_make_card(blueprint, next_id))
			next_id += 1
	var basic_pool := BASIC_CARDS.duplicate()
	for _i in range(basic_count):
		if basic_pool.is_empty():
			basic_pool = BASIC_CARDS.duplicate()
		cards.append(_make_card(basic_pool.pop_at(random.randi_range(0, basic_pool.size() - 1)), next_id))
		next_id += 1
	var special_pool := SPECIAL_CARDS.duplicate()
	for _i in range(special_count):
		if special_pool.is_empty():
			special_pool = SPECIAL_CARDS.duplicate()
		cards.append(_make_card(special_pool.pop_at(random.randi_range(0, special_pool.size() - 1)), next_id))
		next_id += 1
	return {
		"deck": {
			"id": "found-r0-%d" % first_id,
			"name": _create_deck_name(capacity, random),
			"capacity": capacity,
			"rare_slot_capacity": rare_slots,
			"cards": cards,
			"editions": [],
		},
		"next_card_id": next_id,
	}


static func _single_card_deck_blueprint(editions: Array, random: RandomNumberGenerator) -> Dictionary:
	var royal := editions.has("royal")
	var names: Array = ROYAL_SINGLE_CARD_DECK_NAMES if royal else SINGLE_CARD_DECK_NAMES
	var chosen: String = names[random.randi_range(0, names.size() - 1)]
	var pool: Array = RARE_CARDS if royal else SPECIAL_CARDS
	for blueprint in pool:
		if str(blueprint.name) == chosen:
			return blueprint
	assert(false, "Missing single-card deck blueprint: " + chosen)
	return {}


static func _create_deck_name(capacity: int, random: RandomNumberGenerator) -> String:
	var syllable_count := clampi(roundi(float(capacity) / 10.0) + random.randi_range(-1, 1), 2, 12)
	var space_after := -1
	if syllable_count > 2 and random.randf() < 0.3:
		space_after = random.randi_range(1, syllable_count - 1)
	var deck_name := ""
	for index in range(syllable_count):
		deck_name += DECK_NAME_SYLLABLES[random.randi_range(0, DECK_NAME_SYLLABLES.size() - 1)]
		if index + 1 == space_after:
			deck_name += " "
	return deck_name


static func create_rock_card(card_id: int) -> Dictionary:
	return {
		"id": card_id,
		"name": "돌",
		"kind": "skill",
		"effect": "rock", "use_mode": "unplayable",
		"rarity": "status",
		"value": 0,
		"playable": false,
		"token": true,
		"enemy_token": true,
		"revealed": false,
		"description": "사용 불가.",
	}


static func create_soil_card(card_id: int) -> Dictionary:
	return {
		"id": card_id,
		"name": "흙",
		"kind": "skill",
		"effect": "soil", "use_mode": "unplayable",
		"rarity": "status",
		"value": 0,
		"playable": false,
		"token": true,
		"enemy_token": true,
		"revealed": false,
		"description": "사용 불가.",
	}


static func create_toxic_slime_card(card_id: int) -> Dictionary:
	return {
		"id": card_id,
		"name": "유독성 점액",
		"kind": "skill",
		"effect": "slime", "use_mode": "unplayable",
		"rarity": "status",
		"value": 1,
		"playable": false,
		"token": true,
		"enemy_token": true,
		"revealed": true,
		"description": "사용 불가.\n턴 종료 시 손패에 있다면 피해를 12 받습니다.",
	}


static func create_fermented_slime_card(card_id: int) -> Dictionary:
	return {
		"id": card_id,
		"name": "발효 점액",
		"kind": "skill",
		"effect": "fermented_slime", "use_mode": "untargeted",
		"rarity": "status",
		"cost": 0,
		"value": 1,
		"playable": true,
		"token": true,
		"enemy_token": true,
		"retain": true,
		"revealed": true,
		"description": "에너지를 1 얻습니다. 보존.",
	}


static func create_relic_card(card_id: int) -> Dictionary:
	return {
		"id": card_id,
		"name": "유물",
		"kind": "skill",
		"effect": "relic", "use_mode": "untargeted",
		"rarity": "status",
		"cost": 0,
		"value": 4,
		"playable": true,
		"token": true,
		"enemy_token": true,
		"revealed": true,
		"description": "도깨비의 힘을 4 감소시킵니다.",
	}


static func create_radiance_card(card_id: int) -> Dictionary:
	return {
		"id": card_id,
		"name": "광채",
		"kind": "strike",
		"effect": "radiance", "use_mode": "targeted",
		"rarity": "status",
		"cost": 0,
		"value": 4,
		"playable": true,
		"token": true,
		"revealed": true,
		"description": "피해를 4 줍니다.\n이번 턴 동안 광채의 피해량이 4 증가합니다.",
	}


static func create_random_rare_token(card_id: int, random: RandomNumberGenerator) -> Dictionary:
	var card: Dictionary = RARE_CARDS[random.randi_range(0, RARE_CARDS.size() - 1)].duplicate(true)
	card["id"] = card_id
	card["revealed"] = true
	card["token"] = true
	return card


static func create_random_legendary_token(card_id: int, random: RandomNumberGenerator) -> Dictionary:
	var card: Dictionary = LEGENDARY_CARDS[random.randi_range(0, LEGENDARY_CARDS.size() - 1)].duplicate(true)
	card["id"] = card_id
	card["revealed"] = true
	card["token"] = true
	return card


static func create_adrenaline_card(card_id: int) -> Dictionary:
	for blueprint in RARE_CARDS:
		if str(blueprint.get("effect", "")) == "adrenaline":
			return _make_card(blueprint, card_id)
	return {}


static func _make_card(blueprint: Dictionary, card_id: int) -> Dictionary:
	var card: Dictionary = blueprint.duplicate(true)
	card["id"] = card_id
	card["revealed"] = false
	return card
