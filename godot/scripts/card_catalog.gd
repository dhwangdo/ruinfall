extends RefCounted
class_name PortCardCatalog

const GenerationModel = preload("res://scripts/deck_generation_model.gd")
const CardSampling = preload("res://scripts/deck_card_sampling.gd")
const EventRules = preload("res://scripts/event_card_rules.gd")

const CardStickers = preload("res://scripts/stickers.gd")
const SINGLE_CARD_DECK_CHANCE := 0.01
const SINGLE_CARD_DECK_NAMES := ["돌격!!"]
const ROYAL_SINGLE_CARD_DECK_NAMES := ["소원"]
const BLANK_CHECK_NAME := "백지 수표"
const METEOR_DESCRIPTION := "{star}★을 모두 소모하고, 그 수만큼 무작위 적에게 {damage}피해를 9 줍니다."
const STURDY_STANCE_BLOCK_LIMIT := 15
const GOD_HEART := {
	"name": "신의 심장", "kind": "skill", "effect": "god_heart", "use_mode": "untargeted", "rarity": "special",
	"cost": 0, "grants_block": true, "block_value": 20, "draw": 2, "value": 2, "playable": true,
	"exhaust": true, "free_edit": true, "innate": true, "slotless": true,
	"description": "{defense}방어를 20 얻습니다.\n카드를 2장 뽑습니다.\n{star}★{star}★을 얻습니다.\n{exhaust}소멸. {free_edit}자유 편집. {innate}선천성.",
}
const GATE_KEY_HP_LIMIT := 50
const GATE_KEY := {
	"name": "열쇠", "kind": "skill", "effect": "gate_key", "use_mode": "targeted", "cost": 0,
	"description": "게이트의 잠금이나\n체력 %d 이하 적의 목을\n땁니다." % GATE_KEY_HP_LIMIT,
}
const TRUE_DISCARD := {
	"name": "진짜 버리기", "kind": "skill", "effect": "true_discard", "use_mode": "untargeted", "rarity": "special",
	"cost": 0, "discard_cost": 1, "playable": true, "exhaust": true, "free_edit": true,
	"description": "{discard}버리기 1?\n{exhaust}소멸. {free_edit}자유 편집.",
}
const EGG_HATCH_TURNS := 10
const EGG := {
	"name": "알", "kind": "skill", "effect": "egg", "use_mode": "unplayable", "rarity": "special",
	"playable": false, "value": 0,
	"description": "{unusable}사용 불가.\n앞면인 채로 다른 카드에 덮여 %d턴을 보내면 부화합니다." % EGG_HATCH_TURNS,
}
const HUNTING_JOURNAL := {
	"name": "사냥 일지", "kind": "strike", "effect": "hunting_journal", "use_mode": "targeted", "rarity": "special",
	"cost": 1, "value": EventRules.JOURNAL_BASE, "playable": true, "exhaust": true, "kill_log": [],
	"description": EventRules.JOURNAL_DESCRIPTION % [EventRules.JOURNAL_BASE, EventRules.JOURNAL_GAIN],
}
const PLAY_SCRIPT := {
	"name": "대본", "kind": "skill", "effect": "play_script", "use_mode": "targeted", "rarity": "special",
	"cost": 0, "value": 5, "playable": true, "exhaust": true,
	"description": "적 하나의 이번 행동을\n「{strength}힘을 5 얻습니다.」로 바꿉니다.\n{exhaust}소멸.",
}
const GENIUS_INVENTION := {
	"name": "천재의 발명품", "kind": "skill", "effect": "genius_invention", "use_mode": "untargeted", "rarity": "special",
	"cost": 9, "value": 3, "draw": 3, "playable": true,
	"description": "{energy}에너지를 3 얻습니다.\n카드를 3장 뽑습니다.",
}
const SMUGGLE := {
	"name": "밀수", "kind": "skill", "effect": "smuggle", "use_mode": "untargeted", "rarity": "special",
	"cost": 0, "playable": true, "exhaust": true,
	"description": "인벤토리에서 카드 한 장을 선택해 손으로 가져옵니다.\n{exhaust}소멸.",
}
const KALEIDOSCOPE := {
	"name": "만화경", "kind": "skill", "effect": "kaleidoscope", "use_mode": "untargeted", "rarity": "special",
	"cost": 1, "playable": true, "description": "",
}
const DEBUG_EVENT_CARDS := [TRUE_DISCARD, EGG, HUNTING_JOURNAL, PLAY_SCRIPT, GENIUS_INVENTION, SMUGGLE, KALEIDOSCOPE]
const QUICK_STEP := {"name": "퀵스텝", "kind": "skill", "effect": "quick_step", "use_mode": "untargeted", "rarity": "special",
	"cost": 1, "draw": 2, "playable": true, "description": "카드를 2장 뽑습니다."}
const DASH := {"name": "질주", "kind": "skill", "effect": "dash", "use_mode": "untargeted", "rarity": "special",
	"cost": 1, "value": 3, "upgraded_value": 4, "forge_cost": 0, "playable": true,
	"description": "카드를 무작위로 3[4]장 뽑습니다.\n{forge}재련: [0코스트]"}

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

const STARTER_COPIES := {"수비": 3, "기초 연격": 3, "베기": 2, "회피": 2}
const BASIC_CARDS: Array[Dictionary] = [
	{
		"name": "기초 연격", "basic_role": "attack", "kind": "strike", "effect": "double_hit", "use_mode": "targeted", "rarity": "basic",
		"cost": 1, "value": 4, "attack_hits": 2,
		"description": "{damage}피해를 4씩 2번 줍니다.",
	},
	{
		"name": "수비", "basic_role": "defense", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "rarity": "basic",
		"cost": 1, "value": 6,
		"description": "{defense}방어를 6 얻습니다.",
	},
	{
		"name": "베기", "basic_role": "attack", "kind": "strike", "effect": "strike", "use_mode": "targeted", "rarity": "basic",
		"cost": 1, "value": 6, "draw": 1,
		"description": "{damage}피해를 6 줍니다.\n카드를 1장 뽑습니다.",
	},
	{
		"name": "회피", "basic_role": "defense", "kind": "skill", "effect": "star_guard", "use_mode": "untargeted", "rarity": "basic",
		"cost": 1, "value": 4,
		"description": "{defense}방어를 4 얻습니다.\n{star}★을 얻습니다.",
	},
]

const SPECIAL_CARDS: Array[Dictionary] = [
	{"name": "갑옷 파열", "kind": "skill", "effect": "armor_burst", "use_mode": "untargeted", "rarity": "special", "cost": 0, "playable": true, "description": "모든 적에게 현재 {defense}방어만큼 {damage}피해를 줍니다.\n{defense}방어를 모두 잃습니다."},
	{"name": "법학 연구", "kind": "skill", "effect": "law_research", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 1, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. 내 {rule}룰 카드의 비용이 1 감소합니다."},
	{"name": "일점 돌파", "kind": "strike", "effect": "breakthrough_finish", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 8, "playable": true, "description": "{damage}피해를 8 줍니다.\n이 카드로 적을 처치했다면 {energy}에너지를 3 얻고 카드를 2장 뽑습니다."},
	{"name": "이계의 힘", "kind": "skill", "effect": "recycling", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 1, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. 카드를 버릴 때마다 {strength}힘을 1 얻습니다."},
	{"name": "전투 교본", "kind": "skill", "effect": "combat_manual", "use_mode": "unplayable", "rarity": "special", "value": 3, "playable": false, "description": "{unusable}사용 불가.\n손패에 있는 동안 {strength}힘과 {toughness}강인함을 3 얻습니다."},
	{"name": "돌격!!", "kind": "strike", "effect": "strike", "use_mode": "targeted", "rarity": "special", "cost": 0, "value": 12, "self_debuffs": {"vulnerable": 1}, "description": "{damage}피해를 12 줍니다.\n{vulnerable}취약을 1 얻습니다."},
	{"name": "광학 연구", "kind": "skill", "effect": "optics_research", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 1, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. 턴 시작 시 {radiance}광채 1장을 얻습니다."},
	{"name": "빛무리", "kind": "skill", "effect": "light_cluster", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 1, "playable": true, "description": "{radiance}광채 1장을 얻습니다."},
	{"name": "파쇄", "kind": "strike", "effect": "shatter", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 6, "playable": true, "description": "{damage}피해를 6 줍니다.\n{vulnerable}취약을 1 부여합니다."},
	{"name": "무릎차기", "kind": "strike", "effect": "knee_strike", "use_mode": "targeted", "rarity": "special", "cost": 2, "value": 12, "playable": true, "description": "{damage}피해를 12 줍니다.\n{weak}약화를 2 부여합니다."},
	{"name": "위압", "kind": "skill", "effect": "scale_armor", "use_mode": "targeted", "rarity": "special", "cost": 2, "value": 7, "playable": true, "description": "{defense}방어를 7 얻습니다.\n{weak}약화를 2 부여합니다."},
	{"name": "야수화", "kind": "skill", "effect": "beastification", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 3, "upgraded_value": 6, "exhaust": true, "playable": true, "forge_target_name": "소멸 카드", "description": "{strength}힘을 3[6] 얻습니다.\n{exhaust}소멸.\n{forge}재련: [{exhaust}소멸 카드]"},
	{"name": "금속화", "kind": "skill", "effect": "metalization", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 2, "upgraded_value": 4, "exhaust": true, "playable": true, "forge_target_name": "사용 불가 카드", "description": "{toughness}강인함을 2[4] 얻습니다.\n{exhaust}소멸.\n{forge}재련: [{unusable}사용 불가 카드]"},
	{"name": "모래 뿌리기", "kind": "skill", "effect": "sand_toss", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 1, "discard_cost": 1, "playable": true, "description": "{discard}버리기 1.\n모든 적에게 {weak}약화를 1 부여합니다."},
	{"name": "전화위복", "kind": "skill", "effect": "saeongjima", "use_mode": "unplayable", "rarity": "special", "value": 2, "draw": 2, "playable": false, "description": "{unusable}사용 불가.\n이 카드가 버려지면 카드를 무작위로 2장 뽑습니다."},
	{"name": "철의 노래", "kind": "skill", "effect": "iron_song", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 5, "forge_target_name": "사용 불가 카드", "playable": true, "description": "{defense}방어를 5 얻습니다.\n다음 턴[과 다다음 턴] 시작 시 반복합니다.\n{forge}재련: [{unusable}사용 불가 카드]"},
	{"name": "별의 샘", "kind": "skill", "effect": "osiris_sun", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 1, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. 턴 시작 시 {star}★을 얻습니다."},
	{"name": "백스텝", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 5, "playable": true, "description": "{defense}방어를 5 얻습니다."},
	{"name": "허물 벗기", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 9, "exhaust": true, "playable": true, "description": "{defense}방어를 9 얻습니다.\n{exhaust}소멸."},
	{"name": "빈틈 메우기", "kind": "skill", "effect": "last_card_guard", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 3, "bonus_block": 6, "grants_block": true, "playable": true, "description": "{defense}방어를 3 얻습니다.\n손패에 다른 카드가 없다면 6 더 얻습니다."},
	{"name": "반사광", "kind": "skill", "effect": "reflected_light", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 5, "grants_block": true, "playable": true, "description": "{defense}방어를 5 얻습니다.\n{radiance}광채 1장을 얻습니다."},
	{"name": "결사 방어", "kind": "skill", "effect": "desperate_guard", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 13, "grants_block": true, "playable": true, "description": "{defense}방어를 13 얻습니다.\n다음 턴 시작 시 {energy}에너지를 1 잃습니다."},
	{"name": "주사위 갑주", "kind": "skill", "effect": "dice_armor", "use_mode": "untargeted", "rarity": "special", "cost": 1, "grants_block": true, "playable": true, "description": "가장 높은 {die}주사위의 눈만큼 {defense}방어를 얻습니다."},
	{"name": "별의 요새", "kind": "skill", "effect": "star_fortress", "use_mode": "untargeted", "rarity": "special", "cost": 2, "value": 10, "bonus_block": 4, "grants_block": true, "playable": true, "description": "{defense}방어를 10 얻습니다.\n{star}★ 하나당 4 더 얻습니다."},
	{"name": "한숨 돌리기", "kind": "skill", "effect": "catch_breath", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 3, "grants_block": true, "playable": true, "description": "{defense}방어를 3 얻습니다.\n다음 턴 시작 시 카드를 무작위로 1장 뽑습니다."},
	{"name": "반전", "kind": "skill", "effect": "reverse_vulnerability", "use_mode": "untargeted", "rarity": "special", "cost": 2, "value": 12, "grants_block": true, "playable": true, "description": "{defense}방어를 12 얻습니다.\n자신의 {vulnerable}취약을 모두 제거하고, 그만큼 모든 적에게 부여합니다."},
	{"name": "진형 유지", "kind": "skill", "effect": "hold_formation", "use_mode": "untargeted", "rarity": "special", "cost": 2, "value": 12, "bonus_block": 2, "grants_block": true, "playable": true, "description": "{defense}방어를 12 얻습니다.\n손패의 카드 한 장당 2 더 얻습니다."},
	{"name": "갈무리", "kind": "skill", "effect": "deflect", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 9, "discard_cost": 1, "draw": 1, "draw_randomly": true, "playable": true, "description": "{discard}버리기 1.\n{defense}방어를 9 얻습니다.\n카드를 무작위로 1장 뽑습니다."},
	{"name": "정리 타격", "kind": "strike", "effect": "boomerang", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 9, "draw": 1, "discard_pile_top": true, "playable": true, "description": "{damage}피해를 9 줍니다.\n파일에서 카드를 1장 버립니다.\n카드를 1장 뽑습니다."},
	{"name": "낡은 노심", "kind": "skill", "effect": "plate_armor", "use_mode": "untargeted", "rarity": "special", "cost": 0, "exhaust": true, "value": 1, "upgraded_value": 3, "forge_cost": 3, "playable": true, "description": "{energy}에너지를 1[3] 얻습니다.\n{exhaust}소멸.\n{forge}재련: [3코스트]"},
	{"name": "청동 철퇴", "kind": "strike", "effect": "double_hit", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 12, "forge_costs": [2, 3], "playable": true, "description": "{damage}피해를 12씩 1[2]번 줍니다.\n{forge}재련: [2 또는 3코스트]"},
	{"name": "휩쓸기", "kind": "skill", "effect": "sweep", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 6, "playable": true, "description": "모든 적에게 {damage}피해를 6 줍니다."},
	{"name": "재주넘기", "kind": "skill", "effect": "star_guard", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 7, "playable": true, "description": "{defense}방어를 7 얻습니다.\n{star}★을 얻습니다."},
	{"name": "돌파구", "kind": "strike", "effect": "ruler_compass", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 9, "draw": 1, "playable": true, "description": "{damage}피해를 9 줍니다.\n{star}★을 얻습니다.\n카드를 1장 뽑습니다."},
	{"name": "전략가", "kind": "skill", "effect": "battle_plan", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 2, "draw": 1, "playable": true, "description": "{star}★{star}★을 얻습니다.\n카드를 1장 뽑습니다."},
	{"name": "과감한 결단", "kind": "skill", "effect": "pruning", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 2, "discard_cost": 1, "discard_energy_gain": 2, "playable": true, "description": "{discard}버리기 1.\n{energy}에너지를 2 얻습니다."},
	{"name": "과감한 돌진", "kind": "strike", "effect": "strike", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 15, "discard_cost": 1, "playable": true, "description": "{discard}버리기 1.\n{damage}피해를 15 줍니다."},
	{"name": "과감한 회피", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 13, "discard_cost": 2, "playable": true, "description": "{discard}버리기 2.\n{defense}방어를 13 얻습니다."},
	{"name": "묵직한 한 방", "kind": "strike", "effect": "strike", "use_mode": "targeted", "rarity": "special", "cost": 3, "value": 30, "playable": true, "description": "{damage}피해를 30 줍니다."},
	{"name": "대형 프리즘", "kind": "skill", "effect": "large_prism", "use_mode": "untargeted", "rarity": "special", "cost": 3, "value": 3, "playable": true, "description": "{radiance}광채 3장을 얻습니다."},
	{"name": "성운", "kind": "skill", "effect": "nebula", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 2, "playable": true, "description": "{radiance}광채 1장을 얻습니다.\n{star}★{star}★을 얻습니다."},
	{"name": "별빛", "kind": "skill", "effect": "starlight", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 2, "playable": true, "description": "{star}★{star}★을 얻습니다."},
	{"name": "준비 운동", "kind": "skill", "effect": "warm_up", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 4, "playable": true, "description": "{strength}힘을 5 얻습니다.\n턴 종료 시 {strength}힘을 4 잃습니다."},
	QUICK_STEP,
	{"name": "5연격", "kind": "strike", "effect": "five_hit", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 2, "playable": true, "description": "{damage}피해를 2씩 5번 줍니다."},
	{"name": "진압", "kind": "strike", "effect": "suppression", "use_mode": "targeted", "rarity": "special", "cost": 3, "value": 12, "playable": true, "description": "{damage}피해를 12 줍니다.\n준 {damage}피해만큼 {defense}방어를 얻습니다."},
	{"name": "사서의 특권", "kind": "skill", "effect": "librarians_privilege", "use_mode": "untargeted", "rarity": "special", "cost": 2, "value": 2, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. 턴 시작 시 카드를 2장 뽑습니다."},
	DASH,
	{"name": "치환 합금", "kind": "strike", "effect": "exchange", "use_mode": "targeted", "rarity": "special", "cost": 3, "value": 15, "forge_any": true, "playable": true, "description": "{damage}피해를 15 줍니다.\n[밑패와 비용을 교환합니다.]\n{forge}재련: [비용이 있는 카드]"},
	{"name": "가호", "kind": "skill", "effect": "blessing", "use_mode": "untargeted", "rarity": "special", "cost": 1, "temporary_magic_resistance": 2, "description": "이번 턴 동안 {resist}마법 저항을 2 얻습니다."},
	{"name": "은검", "kind": "strike", "effect": "silver_sword", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 10, "temporary_magic_resistance": 1, "description": "{damage}피해를 10 줍니다.\n이번 턴 동안 {resist}마법 저항을 1 얻습니다."},
	{"name": "얼음 방패", "kind": "skill", "effect": "ice_shield", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 7, "grants_block": true, "temporary_magic_resistance": 1, "description": "{defense}방어를 7 얻습니다.\n이번 턴 동안 {resist}마법 저항을 1 얻습니다."},
	{"name": "수호", "kind": "skill", "effect": "safeguard", "use_mode": "untargeted", "rarity": "special", "cost": 2, "value": 10, "grants_block": true, "temporary_magic_resistance": 2, "description": "{defense}방어를 10 얻습니다.\n이번 턴 동안 {resist}마법 저항을 2 얻습니다."},
	{"name": "평정", "kind": "skill", "effect": "composure", "use_mode": "untargeted", "rarity": "special", "cost": 0, "remove_player_debuffs": {"weak": 1, "vulnerable": 1}, "description": "{weak}약화와 {vulnerable}취약을 1 제거합니다."},
	{"name": "약점 보완", "kind": "skill", "effect": "cover_weakness", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 6, "grants_block": true, "remove_player_debuffs": {"vulnerable": 2}, "description": "{defense}방어를 6 얻습니다.\n{vulnerable}취약을 2 제거합니다."},
	{"name": "용맹한 일격", "kind": "strike", "effect": "brave_strike", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 12, "remove_player_debuffs": {"weak": 3}, "description": "{weak}약화를 3 제거합니다.\n{damage}피해를 12 줍니다."},
	{"name": "무리한 방어", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "rarity": "special", "cost": 0, "value": 9, "grants_block": true, "self_debuffs": {"vulnerable": 1}, "playable": true, "description": "{defense}방어를 9 얻습니다.\n{vulnerable}취약을 1 얻습니다."},
	{"name": "광란의 일격", "kind": "strike", "effect": "strike", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 18, "self_debuffs": {"confusion": 1}, "playable": true, "description": "{damage}피해를 18 줍니다.\n{confusion}혼란을 1 얻습니다."},
	{"name": "철벽", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "rarity": "special", "cost": 3, "value": 24, "grants_block": true, "playable": true, "description": "{defense}방어를 24 얻습니다."},
	{"name": "방패 밀치기", "kind": "strike", "effect": "shield_bash", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 0, "playable": true, "description": "현재 {defense}방어만큼 {damage}피해를 줍니다."},
	{"name": "회전 베기", "kind": "strike", "effect": "spinning_slash", "use_mode": "targeted", "rarity": "special", "cost": 2, "value": 20, "forge_cost": 1, "playable": true, "description": "{damage}피해를 20 줍니다.\n[모든 적을 공격합니다.]\n{forge}재련: [1코스트]"},
	{"name": "산사태", "kind": "strike", "effect": "landslide", "use_mode": "targeted", "rarity": "special", "cost": 5, "value": 30, "playable": true, "description": "{damage}피해를 30 줍니다.\n카드를 버릴 때마다 이 카드의 비용이 1 감소합니다."},
	{"name": "혈투", "kind": "strike", "effect": "blood_struggle", "use_mode": "targeted", "rarity": "special", "cost": 0, "value": 12, "playable": true, "description": "체력을 1 잃습니다.\n{damage}피해를 12 줍니다."},
	{"name": "축전지", "kind": "skill", "effect": "battery", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 3, "playable": true, "description": "다음 턴 시작 시 {energy}에너지를 3 얻습니다."},
	{"name": "빈틈 찌르기", "kind": "strike", "effect": "exploit_opening", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 11, "playable": true, "description": "{damage}피해를 11 줍니다.\n적이 공격할 예정이 아니라면 {damage}피해를 22 줍니다."},
	{"name": "유품", "kind": "skill", "effect": "dice_keepsake", "use_mode": "unplayable", "rarity": "special", "playable": false, "description": "{unusable}사용 불가.\n이 카드가 버려지면 {die}주사위를 3개 얻습니다."},
	{"name": "행운의 숫자", "kind": "strike", "effect": "dice_lucky_seven", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 7, "block_value": 7, "grants_block": true, "playable": true, "description": "7 {die}주사위를 2개 얻습니다.\n{damage}피해를 7 줍니다.\n{defense}방어를 7 얻습니다."},
	{"name": "별똥별", "kind": "skill", "effect": "dice_shooting_star", "use_mode": "untargeted", "rarity": "special", "cost": 0, "playable": true, "description": "{star}★을 1개 얻습니다.\n{die}주사위를 1개 얻습니다."},
	{"name": "행운의 동전", "kind": "skill", "effect": "dice_lucky_coin", "use_mode": "untargeted", "rarity": "special", "cost": 0, "draw": 1, "exhaust": true, "playable": true, "description": "{die}주사위를 1개 얻습니다.\n눈이 11 이상이면 {energy}에너지를 1 얻습니다.\n카드를 1장 뽑습니다.\n{exhaust}소멸."},
	{"name": "주사위 방패", "kind": "skill", "effect": "dice_shield", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 9, "grants_block": true, "playable": true, "description": "{defense}방어를 9 얻습니다.\n{die}주사위를 1개 얻습니다."},
	{"name": "쌍둥이 송곳니", "kind": "strike", "effect": "dice_twin_fangs", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 5, "attack_hits": 2, "playable": true, "description": "{damage}피해를 5씩 2번 줍니다.\n{die}주사위를 2개 얻습니다."},
	{"name": "던지기", "kind": "strike", "effect": "dice_throw", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 12, "playable": true, "description": "{damage}피해를 12 줍니다.\n10 {die}주사위를 얻습니다."},
	{"name": "보물 주머니", "kind": "skill", "effect": "dice_treasure_pouch", "use_mode": "untargeted", "rarity": "special", "cost": 1, "playable": true, "description": "5와 15 {die}주사위를 얻습니다."},
	{"name": "황동 주사위", "kind": "skill", "effect": "dice_brass_die", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 7, "grants_block": true, "playable": true, "description": "{defense}방어를 7 얻습니다.\n12 {die}주사위를 얻습니다."},
	{"name": "운 시험", "kind": "skill", "effect": "dice_luck_test", "use_mode": "untargeted", "rarity": "special", "cost": 1, "draw": 1, "playable": true, "description": "{die}주사위를 2개 얻습니다.\n카드를 1장 뽑습니다."},
	{"name": "삼중투척", "kind": "skill", "effect": "dice_cascade", "use_mode": "untargeted", "rarity": "special", "cost": 1, "playable": true, "description": "{die}주사위를 3개 얻습니다.\n가장 낮은 {die}주사위를 버립니다."},
	{"name": "대담한 일격", "kind": "strike", "effect": "dice_bold_strike", "use_mode": "targeted", "rarity": "special", "cost": 2, "value": 18, "playable": true, "description": "{damage}피해를 18 줍니다.\n8, 10, 15 {die}주사위를 얻습니다."},
	{"name": "과감한 투척", "kind": "skill", "effect": "dice_daring_toss", "use_mode": "untargeted", "rarity": "special", "cost": 0, "discard_cost": 1, "playable": true, "description": "{discard}버리기 1.\n{die}주사위를 2개 얻습니다."},
	{"name": "되치기", "kind": "strike", "effect": "dice_counter_roll", "use_mode": "targeted", "rarity": "special", "cost": 0, "value": 6, "playable": true, "description": "{damage}피해를 6 줍니다.\n5+ {die}주사위를 소모해\n{die}주사위를 1개 얻습니다."},
	{"name": "안전책", "kind": "skill", "effect": "dice_safety_net", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 5, "bonus_block": 5, "grants_block": true, "playable": true, "description": "{defense}방어를 5 얻습니다.\n5+ {die}주사위를 소모해\n{defense}방어를 5 더 얻습니다."},
	{"name": "승부수", "kind": "strike", "effect": "dice_gamble_strike", "use_mode": "targeted", "rarity": "special", "cost": 1, "value": 10, "playable": true, "description": "{damage}피해를 10 줍니다.\n8+ {die}주사위를 소모해\n{damage}피해를 10 더 줍니다."},
	{"name": "서프라이즈", "kind": "strike", "effect": "dice_lucky_punch", "use_mode": "targeted", "rarity": "special", "cost": 0, "value": 7, "playable": true, "description": "{damage}피해를 7 줍니다.\n12+ {die}주사위를 소모해\n{weak}약화와 {vulnerable}취약을 1 부여합니다."},
	{"name": "붕괴 광선", "kind": "strike", "effect": "dice_collapse_ray", "use_mode": "targeted", "rarity": "special", "cost": 0, "value": 15, "playable": true, "description": "15+ {die}주사위를 소모해\n{damage}피해를 15 주고 {weak}약화와 {vulnerable}취약을 2 부여합니다."},
	{"name": "손금 보기", "kind": "skill", "effect": "dice_palm_reading", "use_mode": "untargeted", "rarity": "special", "cost": 1, "playable": true, "description": "10+ {die}주사위를 소모해\n카드를 무작위로 3장 뽑고 {star}★을 얻습니다."},
	{"name": "굴절 광선", "kind": "skill", "effect": "dice_refracted_ray", "use_mode": "untargeted", "rarity": "special", "cost": 1, "playable": true, "description": "{radiance}광채 1장을 얻습니다.\n15+ {die}주사위를 소모해\n{radiance}광채 2장을 더 얻습니다."},
	{"name": "천운", "kind": "skill", "effect": "dice_godsend", "use_mode": "untargeted", "rarity": "special", "cost": 0, "playable": true, "description": "16+ {die}주사위를 소모해\n{energy}에너지를 2 얻고 카드를 2장 뽑습니다."},
	{"name": "파국", "kind": "skill", "effect": "dice_catastrophe", "use_mode": "untargeted", "rarity": "special", "cost": 1, "playable": true, "description": "18+ {die}주사위를 소모해\n모든 적에게 {weak}약화와 {vulnerable}취약을 3 부여합니다."},
	{"name": "크리티컬", "kind": "skill", "effect": "dice_critical", "use_mode": "untargeted", "rarity": "special", "cost": 0, "playable": true, "description": "17+ {die}주사위를 소모해\n다음 공격 카드의 {damage}피해가 2배가 됩니다."},
	{"name": "버림수", "kind": "skill", "effect": "dice_discard_lowest", "use_mode": "untargeted", "rarity": "special", "cost": 0, "playable": true, "description": "{die}주사위를 모두 버리고\n그 수만큼 {star}★을 얻습니다."},
	{"name": "융합", "kind": "skill", "effect": "dice_fusion", "use_mode": "untargeted", "rarity": "special", "cost": 0, "playable": true, "description": "{die}주사위가 2개 이상이고 눈의 합이 20 이하일 때, 모두 합쳐 {die}주사위 1개로 만듭니다."},
	{"name": "양극화", "kind": "skill", "effect": "dice_polarize", "use_mode": "untargeted", "rarity": "special", "cost": 1, "playable": true, "description": "{die}주사위가 2개 이상일 때, 가장 낮은 눈을 3 낮추고 가장 높은 눈을 3 높입니다."},
	{"name": "황금 주사위", "kind": "skill", "effect": "dice_golden_die", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 2, "upgraded_value": 4, "forge_cost": 3, "playable": true, "description": "가장 높은 {die}주사위의 눈을 2[4] 높입니다.\n주사위가 없다면 대신 12[16] {die}주사위를 얻습니다.\n{forge}재련: [3코스트]"},
	{"name": "갬블링", "kind": "skill", "effect": "dice_gambling", "use_mode": "untargeted", "rarity": "special", "cost": 0, "playable": true, "description": "{die}주사위를 1개 얻습니다.\n보유한 {die}주사위를 모두 다시 굴립니다."},
	{"name": "운명 뒤집기", "kind": "skill", "effect": "dice_flip_fate", "use_mode": "untargeted", "rarity": "special", "cost": 0, "playable": true, "description": "가장 낮은 {die}주사위를 뒤집습니다. (21에서 그 눈을 뺍니다.)"},
	{"name": "수레바퀴", "kind": "skill", "effect": "dice_wheel", "use_mode": "untargeted", "rarity": "special", "cost": 1, "value": 3, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. 턴 시작 시 무작위 {die}주사위 눈을 3 높입니다.\n주사위가 없다면 대신 {die}주사위를 1개 얻습니다."},
	{"name": "운명 조작", "kind": "skill", "effect": "dice_rig_fate", "use_mode": "untargeted", "rarity": "special", "cost": 1, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. {die}주사위를 얻을 때 1개 더 굴려 가장 높은 눈 하나를 얻습니다."},
]

const BASE_RARE_CARDS: Array[Dictionary] = [
	{"name": "예지", "kind": "skill", "effect": "foresight", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "draw": 2, "playable": true, "description": "다음 턴 시작 시 카드를 2장 뽑습니다."},
	{"name": "법리 해석", "kind": "skill", "effect": "legal_interpretation", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "value": 1, "exhaust": true, "playable": true, "description": "파일에서 무작위 {rule}룰 카드 1장을 가져옵니다.\n그 카드의 비용이 이번 전투 동안 1 감소합니다.\n{exhaust}소멸."},
	{"name": "뽑아내기", "kind": "skill", "effect": "draw_entire_file", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "exhaust": true, "playable": true, "description": "선택한 파일의 카드를 모두 뽑습니다.\n{exhaust}소멸."},
	{"name": "분쇄", "kind": "strike", "effect": "demolish", "use_mode": "targeted", "rarity": "rare", "cost": 3, "value": 20, "playable": true, "description": "{damage}피해를 20 줍니다.\n{vulnerable}취약과 {weak}약화를 2 부여합니다."},
	{"name": "아드레날린", "kind": "skill", "effect": "adrenaline", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "value": 2, "draw": 2, "exhaust": true, "playable": true, "description": "체력을 3 잃습니다.\n{energy}에너지를 2 얻고 카드를 2장 뽑습니다.\n{exhaust}소멸."},
	{"name": "과부하", "kind": "skill", "effect": "overload", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "value": 3, "exhaust": true, "self_debuffs": {"paralysis": 1}, "playable": true, "description": "{energy}에너지를 3 얻습니다.\n{paralysis}마비를 1 얻습니다.\n{exhaust}소멸."},
	{"name": "초월", "kind": "skill", "effect": "transcend", "use_mode": "untargeted", "rarity": "rare", "cost": 4, "value": 2, "exhaust": true, "playable": true, "description": "{invincible}무적을 2 얻습니다.\n{exhaust}소멸."},
	{"name": "강철의 폭풍", "kind": "skill", "effect": "steel_storm", "use_mode": "untargeted", "rarity": "rare", "cost": 3, "value": 0, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. 턴 종료 시 현재 {defense}방어만큼의 {damage}피해를 적들에게 무작위로 나누어 줍니다."},
	{"name": "평행 거울", "kind": "skill", "effect": "parallel_mirror", "use_mode": "untargeted", "rarity": "rare", "cost": 3, "exhaust": true, "playable": true, "description": "손패의 {radiance}광채를 모두 복사합니다.\n{exhaust}소멸."},
	{"name": "견고한 태세", "kind": "skill", "effect": "sturdy_stance", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "value": 0, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. 턴 종료 시 {defense}방어도를 %d까지 보존합니다." % STURDY_STANCE_BLOCK_LIMIT},
	{"name": "흑요석 단검", "kind": "strike", "effect": "obsidian_dagger", "use_mode": "targeted", "rarity": "rare", "cost": 1, "value": 10, "playable": true, "description": "{damage}피해를 10 줍니다.\n[밑패를 {exhaust}소멸시키고 이 카드를 강화합니다.]"},
	{"name": "초신성", "kind": "skill", "effect": "supernova", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "value": 3, "exhaust": true, "playable": true, "description": "{star}★{star}★{star}★을 소모하고 {energy}에너지를 3 얻습니다.\n{exhaust}소멸."},
	{"name": "책 펼치기", "kind": "skill", "effect": "draw_each_file", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "playable": true, "description": "각 파일에서 카드를 1장씩 뽑습니다."},
	{"name": "대전략가", "kind": "skill", "effect": "super_strategist", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "value": 3, "draw": 2, "exhaust": true, "playable": true, "description": "{star}★{star}★{star}★을 얻습니다.\n카드를 2장 뽑습니다.\n{exhaust}소멸."},
	{"name": "소원", "kind": "skill", "effect": "wish", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "value": 3, "exhaust": true, "playable": true, "description": "무작위 희귀 카드 3장을 {token}토큰으로 얻습니다.\n{exhaust}소멸."},
	{"name": "연사", "kind": "skill", "effect": "rapid_fire", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "exhaust": true, "playable": true, "description": "다음 공격 카드가 2번 발동합니다.\n{exhaust}소멸."},
	{"name": "광행시간", "kind": "skill", "effect": "light_travel_time", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "value": 3, "playable": true, "description": "다다음 턴 시작 시 {radiance}광채 3장을 얻습니다."},
	{"name": "오딘의 창", "kind": "skill", "effect": "odin_spear", "use_mode": "untargeted", "rarity": "rare", "cost": 6, "value": 3, "all_targets": true, "playable": true, "description": "모든 적에게 {weak}약화와 {vulnerable}취약을 3 부여합니다.\n카드를 {forge}재련할 때마다 이 카드의 비용이 1 감소합니다."},
	{"name": "병법서", "kind": "skill", "effect": "strategy_book", "use_mode": "untargeted", "rarity": "rare", "cost": 2, "value": 4, "exhaust": true, "playable": true, "description": "{strength}힘과 {toughness}강인함을 4 얻습니다.\n이 효과는 손패에 있는 동안에도 적용됩니다.\n{exhaust}소멸."},
	{"name": "진화론", "kind": "skill", "effect": "evolution_theory", "use_mode": "untargeted", "rarity": "rare", "cost": 2, "value": 1, "exhaust": true, "rule": true, "playable": true, "description": "{strength}힘과 {toughness}강인함을 1 얻습니다.\n{rule}룰. 턴 시작 시 반복합니다."},
	{"name": "유성우", "kind": "strike", "effect": "meteor", "use_mode": "untargeted", "rarity": "rare", "cost": 2, "value": 9, "playable": true, "description": METEOR_DESCRIPTION},
	{"name": "역장", "kind": "skill", "effect": "force_field", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "value": 1, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. 카드를 뽑을 때마다 {defense}방어를 1 얻습니다."},
	{"name": "경제학 연구", "kind": "skill", "effect": "economics_research", "use_mode": "untargeted", "rarity": "rare", "cost": 2, "value": 3, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. {energy}에너지가 -3이 될 때까지 카드를 사용할 수 있습니다."},
	{"name": "저항력", "kind": "skill", "effect": "resilience", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "magic_resistance": 1, "exhaust": true, "description": "{resist}마법 저항을 1 얻습니다.\n{exhaust}소멸."},
	{"name": "금과 은", "kind": "skill", "effect": "dice_gold_and_silver", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "exhaust": true, "playable": true, "description": "1과 20 {die}주사위를 얻습니다.\n{exhaust}소멸."},
	{"name": "올인", "kind": "strike", "effect": "dice_all_in", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "value": 0, "playable": true, "description": "{die}주사위를 모두 소모해\n각 {die}주사위의 눈만큼 무작위 적에게 {damage}피해를 줍니다."},
	{"name": "메아리", "kind": "skill", "effect": "dice_echo", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "playable": true, "description": "20 {die}주사위를 소모해\n이번 턴에 사용하는 다음 카드가 3번 발동합니다."},
	{"name": "딱정벌레 부적", "kind": "skill", "effect": "beetle_talisman", "use_mode": "unplayable", "rarity": "rare", "value": 1, "playable": false, "description": "{unusable}사용 불가.\n전투 덱에 있는 동안 {strength}힘과 {toughness}강인함을 1 얻습니다."},
	{"name": "기요틴", "kind": "strike", "effect": "guillotine", "use_mode": "targeted", "rarity": "rare", "cost": 2, "value": 24, "playable": true, "description": "{damage}피해를 24 줍니다.\n적의 체력이 절반 이하라면 {damage}피해를 48 줍니다."},
	{"name": "천벌", "kind": "strike", "effect": "divine_wrath", "use_mode": "untargeted", "rarity": "rare", "cost": 3, "value": 32, "all_targets": true, "exhaust": true, "playable": true, "description": "모든 적에게 {damage}피해를 32 줍니다.\n{exhaust}소멸."},
	{"name": "절대영도", "kind": "skill", "effect": "absolute_zero", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "value": 2, "block_value": 8, "grants_block": true, "exhaust": true, "playable": true, "description": "{defense}방어를 8 얻습니다.\n모든 적에게 {weak}약화를 2 부여합니다.\n{exhaust}소멸."},
	{"name": "중갑", "kind": "skill", "effect": "heavy_armor", "use_mode": "untargeted", "rarity": "rare", "cost": 3, "value": 25, "grants_block": true, "exhaust": true, "playable": true, "description": "{defense}방어를 25 얻습니다.\n다음 턴 시작 시 반복합니다.\n{exhaust}소멸."},
	{"name": "장송곡", "kind": "skill", "effect": "requiem", "use_mode": "untargeted", "rarity": "rare", "cost": 1, "value": 6, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. 카드가 {exhaust}소멸할 때마다 {defense}방어를 6 얻습니다."},
	{"name": "성채", "kind": "skill", "effect": "citadel", "use_mode": "untargeted", "rarity": "rare", "cost": 2, "value": 2, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. 턴 종료 시 비어 있는 파일 하나당 {defense}방어를 2 얻습니다."},
]
const STICKER_RARE_CARDS: Array[Dictionary] = [
	{"name": "DIY", "kind": "skill", "effect": "diy", "use_mode": "untargeted", "rarity": "rare", "cost": 0, "playable": true, "description": "서로 다른 스티커를 3개까지 붙일 수 있습니다."},
]
const RARE_CARDS := BASE_RARE_CARDS + STICKER_RARE_CARDS if CardStickers.ENABLED else BASE_RARE_CARDS

const LEGENDARY_CARDS: Array[Dictionary] = [
	{"name": "레오", "kind": "skill", "effect": "leo", "use_mode": "untargeted", "rarity": "legendary", "cost": 1, "value": 0, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. 내 모든 공격 카드가 2번씩 발동합니다."},
	{"name": "호롤로지움", "kind": "skill", "effect": "horologium", "use_mode": "untargeted", "rarity": "legendary", "cost": 0, "value": 1, "exhaust": true, "playable": true, "description": "이 턴이 끝나면 추가 턴을 1번 얻습니다.\n{exhaust}소멸."},
	{"name": "피닉스", "kind": "skill", "effect": "phoenix", "use_mode": "unplayable", "rarity": "legendary", "value": 50, "playable": false, "description": "{unusable}사용 불가.\n전투 덱에 있는 동안 사망 시 최대 체력의 50%를 회복하고 모든 적에게 {damage}피해를 50 줍니다.\n{permanent}영구 소멸."},
	{"name": "타우루스", "kind": "skill", "effect": "taurus", "use_mode": "untargeted", "rarity": "legendary", "cost": 1, "value": 3, "playable": true, "description": "{strength}힘과 {toughness}강인함을 3 얻습니다."},
	{"name": "비르고", "kind": "skill", "effect": "virgo", "use_mode": "untargeted", "rarity": "legendary", "cost": 0, "draw": 3, "playable": true, "description": "모든 디버프를 제거합니다.\n카드를 3장 뽑습니다."},
	{"name": "에리다누스", "kind": "skill", "effect": "eridanus", "use_mode": "untargeted", "rarity": "legendary", "cost": 2, "value": 3, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. 매 턴 파일 맨 위의 카드를 총 3장까지 직접 사용할 수 있습니다."},
	{"name": "크럭스", "kind": "skill", "effect": "crux", "use_mode": "untargeted", "rarity": "legendary", "cost": 0, "value": 5, "exhaust": true, "rule": true, "playable": true, "description": "{rule}룰. 턴 시작 시 {star}★을 5개 얻습니다."},
	{"name": "벨라", "kind": "skill", "effect": "vela", "use_mode": "untargeted", "rarity": "legendary", "cost": 0, "value": 3, "exhaust": true, "playable": true, "description": "{invincible}무적을 3 얻습니다.\n{exhaust}소멸."},
]

const SOLAR_FRAGMENT := {
	"name": "태양의 파편", "kind": "skill", "effect": "solar_fragment", "use_mode": "untargeted", "all_targets": true,
	"cost": 0, "value": 4, "tier": 1,
	"description": "모든 적에게 {weak}약화와 {vulnerable}취약을 4 부여합니다.",
}
const BLANK_CHECK := {"name": BLANK_CHECK_NAME, "effect": "blank_contract", "use_mode": "untargeted",
	"cost": 0, "draw": 3, "tier": 1, "description": "다음에 사용하는 카드의 비용이 0이 됩니다.\n카드를 3장 뽑습니다."}
const STAR_CHART := {"name": "별자리판", "kind": "strike", "effect": "meteor", "use_mode": "untargeted",
	"cost": 0, "value": 9, "meteor_star_gain": 2, "tier": 1, "description": "{star}★{star}★을 얻습니다.\n" + METEOR_DESCRIPTION}
const PERMANENT_CARDS: Array[Dictionary] = [
	SOLAR_FRAGMENT,
	{"name": "불멸 부적", "effect": "transcend", "use_mode": "untargeted", "cost": 0, "value": 1, "tier": 1, "description": "{invincible}무적을 1 얻습니다."},
	BLANK_CHECK,
	STAR_CHART,
	{"name": "빛 지팡이", "effect": "large_prism", "use_mode": "untargeted", "cost": 0, "tier": 1, "description": "{radiance}광채 3장을 얻습니다."},
	{"name": "말벌 떼의 단검", "kind": "strike", "effect": "hornet_swarm_dagger", "use_mode": "targeted", "cost": 0,
		"value": 1, "attack_hits": 15, "tier": 1, "description": "{damage}피해를 1씩 15번 줍니다."},
	{"name": "스무잎클로버", "effect": "dice_twenty_leaf_clover", "use_mode": "untargeted", "cost": 0,
		"value": 20, "draw": 2, "tier": 1, "description": "20 {die}주사위를 얻습니다.\n카드를 2장 뽑습니다."},
	{"name": "사형 선고", "effect": "death_sentence", "use_mode": "targeted", "cost": 0, "tier": 2, "description": "체력이 최대 체력의 절반 이하인 적 하나를 즉시 처치합니다."},
	{"name": "금서 해방", "effect": "legal_interpretation", "use_mode": "untargeted", "cost": 0, "value": 3, "tier": 2, "description": "파일에서 {rule}룰 카드를 3장 가져옵니다.\n가져온 카드의 비용을 1 감소시킵니다."},
	{"name": "황금 모래시계", "effect": "last_hourglass", "use_mode": "untargeted", "cost": 0, "tier": 3, "description": "이 턴이 끝나면 추가 턴을 1번 얻습니다."},
]


static func _permanent_pool(tier: int) -> Array:
	return PERMANENT_CARDS.filter(func(card): return int(card.tier) == tier)


static func _make_permanent_card(blueprint: Dictionary, card_id: int) -> Dictionary:
	var card := _make_card(blueprint, card_id)
	card["kind"] = blueprint.get("kind", "skill")
	card["rarity"] = "permanent"
	card["playable"] = true
	card["permanent_origin_id"] = card_id
	card["description"] += "\n{permanent}영구 소멸."
	return card


static func create_starter_deck(random: RandomNumberGenerator = null) -> Array[Dictionary]:
	return create_region_one_starter_deck_a(1, random)


static func field_basics() -> Array[Dictionary]:
	return BASIC_CARDS.filter(func(card): return not STARTER_COPIES.has(card.name))


## Fixed starter composition, shuffled before assigning card IDs.
static func create_region_one_starter_deck_a(first_id: int = 1, random: RandomNumberGenerator = null) -> Array[Dictionary]:
	if random == null:
		random = RandomNumberGenerator.new()
		random.randomize()
	var basic_copies: Array[Dictionary] = []
	for card in BASIC_CARDS:
		for _copy in range(int(STARTER_COPIES.get(card.name, 0))):
			basic_copies.append(card)
	var deck: Array[Dictionary] = []
	for blueprint in _shuffled_pool(basic_copies, random):
		deck.append(_make_card(blueprint, first_id + deck.size()))
	for _copy in range(2):
		deck.append(_make_permanent_card(SOLAR_FRAGMENT, first_id + deck.size()))
	return deck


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
		"special": _shuffled_pool(SPECIAL_CARDS, random),
		"rare": _shuffled_pool(RARE_CARDS, random),
		"mixed": [],
	}
	var pools := {
		"special": SPECIAL_CARDS,
		"rare": RARE_CARDS,
		"mixed": SPECIAL_CARDS + RARE_CARDS,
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
		if rarity == "gate_key":
			drops.append({"x": pos.x, "y": pos.y, "card": create_gate_key(next_id)})
			next_id += 1
			continue
		var permanent_tier := int(spawn.get("permanent_tier", 0))
		if permanent_tier in [1, 2, 3]:
			var key := "permanent%d" % permanent_tier
			if not bags.has(key) or bags[key].is_empty():
				bags[key] = _shuffled_pool(_permanent_pool(permanent_tier), random)
			drops.append({"x": pos.x, "y": pos.y, "card": _make_permanent_card(bags[key].pop_back(), next_id)})
			next_id += 1
			continue
		if not pools.has(rarity):
			rarity = "special"
		var choice_group := str(spawn.get("choice_group", ""))
		var altar_tier := str(spawn.get("altar_tier", ""))
		var sticker_chance := float(spawn.get("sticker_chance", 0.0)) if CardStickers.ENABLED else 0.0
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
		if sticker_chance > 0.0 and card.get("rarity", "") in ["special", "rare", "legendary"]:
			card = CardStickers.with_random_sticker(card, sticker_chance, random)
		var drop := {"x": pos.x, "y": pos.y, "card": card}
		if not choice_group.is_empty():
			drop["choice_group"] = choice_group
			drop["altar_tier"] = altar_tier
		drops.append(drop)
	return {"drops": drops, "next_card_id": next_id}


static func create_region_deck(region_number: int, first_id: int, random: RandomNumberGenerator) -> Dictionary:
	var k := maxi(1, region_number)
	while true:
		var shape := roll_region_shape(k, random)
		var permanent_counts: Array = shape.get("permanent_counts", [])
		var permanent_count := 0
		for count in permanent_counts:
			permanent_count += int(count)
		var editions := GenerationModel.editions_for(shape, random)
		# One single-card roll applies to the whole generated deck.
		var single_card_deck := permanent_count == 0 and random.randf() < SINGLE_CARD_DECK_CHANCE
		var single_blueprint: Dictionary = _single_card_deck_blueprint(editions, random) if single_card_deck else {}
		var capacity := GenerationModel.final_capacity([shape.x], editions)
		var rare_slots := int(shape.y1) + int(shape.y2)
		if capacity <= 0 or rare_slots > capacity or (not single_card_deck and capacity - rare_slots < 2):
			continue
		var cards: Array[Dictionary] = []
		var next_id := first_id
		var rare_bag := RARE_CARDS.duplicate()
		for _slot in range(int(shape.y1)):
			if rare_bag.is_empty():
				rare_bag = RARE_CARDS.duplicate()
			cards.append(_make_card(rare_bag.pop_at(random.randi_range(0, rare_bag.size() - 1)), next_id))
			next_id += 1
		# Common fillers are absent from found decks. Keep their former slots empty.
		var filler_capacity := capacity - rare_slots - permanent_count
		if single_card_deck:
			for _slot in range(filler_capacity):
				cards.append(_make_card(single_blueprint, next_id))
				next_id += 1
		else:
			var special_count := CardSampling.roll_special_count(filler_capacity, random)
			if int(shape.w) > 0:
				special_count = maxi(special_count, int(shape.w) - cards.size())
			if special_count > filler_capacity or cards.size() + special_count + permanent_count == 0:
				continue
			for blueprint in CardSampling.special_cards(SPECIAL_CARDS, special_count, capacity, random):
				cards.append(_make_card(blueprint, next_id))
				next_id += 1
			for tier_index in range(permanent_counts.size()):
				var pool := _permanent_pool(tier_index + 1)
				for _copy in range(int(permanent_counts[tier_index])):
					var blueprint: Dictionary = pool[random.randi_range(0, pool.size() - 1)]
					cards.append(_make_permanent_card(blueprint, next_id))
					next_id += 1
		if single_card_deck and editions.has("royal"):
			cards.clear()
			next_id = first_id
			for _slot in range(capacity):
				cards.append(_make_card(single_blueprint, next_id))
				next_id += 1
		if int(shape.w) > 0:
			var sticker_candidates: Array[int] = []
			for index in range(cards.size()):
				if str(cards[index].get("rarity", "")) in ["special", "rare", "legendary"] \
						and not CardStickers.compatible_stickers(cards[index]).is_empty():
					sticker_candidates.append(index)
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
	# Found decks use the full base budget without rolling permanent cards.
	return GenerationModel.roll(region_number, random)


static func create_region_zero_deck(preset: int, first_id: int, random: RandomNumberGenerator) -> Dictionary:
	var capacity := 25 if preset == 0 else 20
	var rare_slots := 1 if preset == 0 else 0
	var special_count := 13 if preset == 0 else 16
	var cards: Array[Dictionary] = []
	var next_id := first_id
	var filler := CardSampling.special_cards(SPECIAL_CARDS, special_count, capacity, random)
	for blueprint in filler:
		cards.append(_make_card(blueprint, next_id))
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
		"description": "{unusable}사용 불가.",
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
		"description": "{unusable}사용 불가.",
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
		"description": "{unusable}사용 불가.\n턴 종료 시 손패에 있다면 {damage}피해를 12 받습니다.",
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
		"description": "{energy}에너지를 1 얻습니다. {retain}보존.",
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
		"description": "도깨비의 {strength}힘을 4 감소시킵니다.",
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
		"description": "{damage}피해를 4 줍니다.\n이번 턴 동안 {radiance}광채의 {damage}피해량이 4 증가합니다.",
	}


static func create_random_rare_token(card_id: int, random: RandomNumberGenerator) -> Dictionary:
	var card: Dictionary = RARE_CARDS[random.randi_range(0, RARE_CARDS.size() - 1)].duplicate(true)
	card["id"] = card_id
	card["revealed"] = true
	card["token"] = true
	return card


static func create_god_heart(card_id: int) -> Dictionary:
	return _make_card(GOD_HEART, card_id)


static func create_gate_key(card_id: int) -> Dictionary:
	return _make_permanent_card(GATE_KEY, card_id)


static func create_true_discard(card_id: int) -> Dictionary:
	return _make_card(TRUE_DISCARD, card_id)


static func create_egg(card_id: int) -> Dictionary:
	return _make_card(EGG, card_id)


static func hatch_egg(card_id: int, battle_seed: int) -> Dictionary:
	# A replay of the same encounter must give the same egg the same result.
	var random := RandomNumberGenerator.new()
	random.seed = hash([battle_seed, card_id, "egg"])
	return _make_card(LEGENDARY_CARDS[random.randi_range(0, LEGENDARY_CARDS.size() - 1)], card_id)


static func create_adrenaline_card(card_id: int) -> Dictionary:
	for blueprint in RARE_CARDS:
		if str(blueprint.get("effect", "")) == "adrenaline":
			return _make_card(blueprint, card_id)
	return {}


static func _make_card(blueprint: Dictionary, card_id: int) -> Dictionary:
	var card: Dictionary = blueprint.duplicate(true)
	card["id"] = card_id
	card["revealed"] = false
	if card.get("effect") == "kaleidoscope":
		EventRules.roll_facets(card, RandomNumberGenerator.new())
	return card
