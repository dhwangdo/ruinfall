extends RefCounted

# Permanent IDs are saved; labels and effects are presentation data.
const TIERS := [
	["vigor", "sight", "bag", "rush", "prepared", "spark", "space", "pilgrim", "legacy", "eye", "spirit", "nebula", "lucky", "smuggle", "keys", "overload", "compact", "loaded", "iron", "awaken", "inertia", "future", "fortress", "crown", "myopia", "growth", "mature", "promise", "last", "extreme", "support", "exchange", "falling"],
	["defy", "icarus", "haste", "insight", "reserve", "vision", "holy", "ascend", "promise", "auto_rule", "cradle", "meteor", "auto_rare", "contract", "release", "fate", "whim", "wax", "knowledge", "ink", "void", "excerpt", "ammo"],
	["revelation", "flight", "freedom", "eternity", "dual", "promise", "pioneer", "white", "alignment", "absolute", "laplace", "armor", "tome", "frenzy", "curse", "jackpot", "deadline", "night", "slow"],
]
const COST := ["eye", "overload", "compact", "crown", "myopia", "defy", "icarus", "contract", "fate", "wax", "ink", "frenzy", "deadline", "slow"]
const SPECIALIZED := ["spark", "lucky", "extreme", "exchange", "auto_rule", "auto_rare", "knowledge", "ammo", "pioneer", "laplace", "tome", "jackpot"]
const INSTANT := ["vigor", "legacy", "keys", "future", "defy", "revelation"]
const DATA := {
	"vigor": ["강건", "최대 체력 +20."],
	"sight": ["천리안", "시야 반경 +3. 벽 너머를 볼 수 있다."],
	"bag": ["여분의 가방", "덱 소지 한도 +1."],
	"rush": ["속전속결", "첫 턴 에너지 +1."],
	"prepared": ["준비", "첫 손패를 뽑을 때 무작위 드로우 2."],
	"spark": ["착화", "전투마다 첫 재련 시 에너지 1과 드로우 2를 얻는다."],
	"space": ["여백", "전투 시 빈 파일이 하나 추가된다."],
	"pilgrim": ["순례자", "지역 진입 시 모든 특수지형의 위치를 밝힌다."],
	"legacy": ["유산", "무작위 희귀 카드 4장을 얻는다."],
	"eye": ["외눈", "시야 반경 −2. 매 턴 무작위 드로우 1."],
	"spirit": ["투지", "전투 시작 시 힘과 강인함을 1씩 얻는다."],
	"nebula": ["성운", "전투 시작 시 별 3개를 얻는다."],
	"lucky": ["행운아", "전투 시작 시 눈이 20인 주사위 1개를 얻는다."],
	"smuggle": ["밀수", "모든 덱의 희귀 슬롯 +1."],
	"keys": ["열쇠지기", "열쇠 3장을 얻는다."],
	"overload": ["과부하", "턴 시작 시 임시 별 1개를 에너지 1로 전환한다."],
	"compact": ["축소", "인벤토리 −6칸. 매 턴 무작위 드로우 1."],
	"loaded": ["장전", "전투마다 처음 사용하는 공격 카드의 피해가 두 배가 된다."],
	"iron": ["무쇠심장", "매 턴 시작 시 방어 4를 얻는다."],
	"awaken": ["각성", "세 번째 턴 시작 시 힘과 강인함을 3씩 얻는다."],
	"inertia": ["관성", "턴 종료 시 방어를 최대 10까지 보존한다."],
	"future": ["미래에서 온 선물", "시간의 방처럼 두 지역 뒤의 덱 하나를 얻는다."],
	"fortress": ["철옹성", "한 번에 받는 피해가 15를 넘지 않는다."],
	"crown": ["왕관", "덱 소지 한도 −1. 다음 지역에 진입할 때마다 힘과 강인함이 1씩 영구 증가한다."],
	"myopia": ["근시", "시야 반경 −2. 모든 파일의 내부를 볼 수 있다."],
	"growth": ["성장통", "다음 지역에 진입할 때마다 최대 체력 +7."],
	"mature": ["숙성", "세 지역을 더 진행하면 무작위 전설 카드 1장을 얻는다."],
	"promise": ["약속", "다음 관문의 축복을 모두 얻을 수 있다."],
	"last": ["마지막 한 장", "전투마다 처음으로 손패가 비면 드로우 3."],
	"extreme": ["극단주의", "주사위에서 8, 9, 10, 11, 12가 나오지 않는다."],
	"support": ["지원군", "전투 시작 시 소지한 다른 덱마다 무작위 카드 1장을 토큰으로 복사해 손으로 가져온다."],
	"exchange": ["교환의 법칙", "매 턴 처음으로 손패에서 파일에 카드를 놓으면 드로우 1."],
	"falling": ["낙성", "매 턴 임시 별 대신 영구 별을 얻는다."],
	"defy": ["역천", "최대 체력이 절반으로 감소한다. 무작위 전설 카드 1장을 얻는다."],
	"icarus": ["이카루스", "최대 체력이 절반으로 감소한다. 비행을 얻는다."],
	"haste": ["가속", "매 턴 에너지 +1."],
	"insight": ["통찰", "매 턴 드로우 1."],
	"reserve": ["축적", "남은 에너지가 다음 턴으로 이월된다."],
	"vision": ["전지", "모든 파일의 내부를 볼 수 있다."],
	"holy": ["신성", "전투 시작 시 마법 저항 1을 얻는다."],
	"ascend": ["초월", "모든 덱의 희귀 슬롯 +2."],
	"auto_rule": ["오토 룰", "전투 시작 시 덱의 무작위 룰 카드 1장을 손으로 가져오고 비용을 1 낮춘다."],
	"cradle": ["별의 요람", "전투 시작 시 별 6개를 얻는다."],
	"meteor": ["운석", "전투 시작 시 무작위 적 하나에게 피해 50을 주고 약화와 취약을 2씩 부여한다."],
	"auto_rare": ["오토 레어", "전투 시작 시 덱의 무작위 희귀 카드 2장을 손으로 가져온다."],
	"contract": ["계약", "최대 체력 −30%. 매 턴 에너지 1과 무작위 드로우 1을 추가로 얻는다."],
	"release": ["해방", "전투 시작 시 모든 적의 힘이 3 감소한다."],
	"fate": ["운명에의 복종", "무작위 전설 카드 1장을 얻는다. 이후 모든 관문에는 축복이 하나만 제시된다."],
	"whim": ["변덕", "매 턴 주사위 1개를 굴려 얻는다. 홀수면 에너지 1, 짝수면 드로우 1."],
	"wax": ["밀랍 날개", "비행을 얻는다. 낭떠러지를 한 칸 이동할 때마다 체력을 1 잃는다."],
	"knowledge": ["금단의 지식", "모든 무작위 드로우를 드로우로 바꾼다."],
	"ink": ["피의 잉크", "자유 편집 구역 밖에서도 체력 3을 지불하면 덱에서 카드 1장을 회수할 수 있다."],
	"void": ["무에서 유를", "매 턴 시작 시 빈 파일마다 무작위 일반 카드 1장을 토큰으로 뽑는다."],
	"excerpt": ["발췌", "발견한 덱마다 카드 한 장을 자유롭게 꺼낼 수 있다."],
	"ammo": ["탄환", "주사위를 굴릴 때마다 나온 눈만큼 모든 적에게 피해를 준다. 전투 시작 시 주사위 2개를 굴린다."],
	"revelation": ["계시", "무작위 전설 카드 1장을 얻는다."],
	"flight": ["비행", "낭떠러지를 건널 수 있다."],
	"freedom": ["자유", "어디서든 덱을 자유롭게 편집할 수 있다."],
	"eternity": ["영겁", "턴 종료 시 방어가 사라지지 않는다."],
	"dual": ["이중성", "매 턴 처음 사용하는 카드가 두 번 발동한다."],
	"pioneer": ["선구자", "전투 시작 시 덱의 무작위 룰 카드 2장을 즉시 설치한다."],
	"white": ["백야", "턴 종료 시 손패를 버리지 않는다."],
	"alignment": ["천체 정렬", "매 턴 에너지 1, 임시 별 1, 드로우 1을 추가로 얻는다."],
	"absolute": ["절대방어", "한 번에 받는 피해가 7을 넘지 않는다."],
	"laplace": ["라플라스의 악마", "매 턴 처음 얻는 주사위의 눈이 20이 된다. 전투 시작 시 주사위 1개를 얻는다."],
	"armor": ["신의 갑옷", "전투마다 처음 세 번의 체력 손실을 막는다."],
	"tome": ["대마도서", "룰 카드를 설치할 때마다 동일한 룰을 하나 더 설치한다."],
	"frenzy": ["폭주", "매 턴 에너지 +3. 턴 종료 시 남은 에너지 1당 체력을 5 잃는다."],
	"curse": ["신성모독", "전투 시작 시 모든 적에게 약화와 취약을 5씩 부여한다."],
	"jackpot": ["잭팟", "파일에 카드가 7장 쌓이면 위에서부터 전부 비용 없이 사용한다."],
	"deadline": ["시한부", "에너지 20으로 전투를 시작한다. 남은 에너지는 보존되지만 매 턴 기본 에너지를 얻지 않는다."],
	"night": ["영원한 밤", "전투 시작 시 모든 적에게 잠 5를 부여한다. 잠든 적은 행동하지 않는다. 자신의 턴이 끝나거나 플레이어가 카드를 쓸 때마다 잠이 1 감소한다."],
	"slow": ["느린 세계", "적은 짝수 턴에만 행동한다. 적의 공격 피해가 두 배가 된다."],
}


static func has(state: Dictionary, id: String) -> bool:
	return state.get("blessings", []).has(id)


static func offers(state: Dictionary, region: int) -> Array:
	if region < 1 or region > 6:
		return []
	var pool: Array = TIERS[(region - 1) >> 1].duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([state.get("map_seed", 0), region, "blessings"])
	var result := []
	var cost := false
	var specialized := false
	while not pool.is_empty() and result.size() < (1 if has(state, "fate") else 3):
		var id: String = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		if has(state, id) or state.get("blessing_seen", []).has(id):
			continue
		if id == "promise" and region % 2 == 0:
			continue
		if (cost and id in COST) or (specialized and id in SPECIALIZED):
			continue
		if id == "flight" and has(state, "icarus") or id == "vision" and has(state, "myopia"):
			continue
		if id == "wax" and has(state, "icarus"):
			continue
		result.append(id)
		cost = cost or id in COST
		specialized = specialized or id in SPECIALIZED
	return result
