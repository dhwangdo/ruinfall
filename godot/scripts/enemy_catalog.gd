extends RefCounted
class_name PortEnemyCatalog

const StatusRules = preload("res://scripts/battle_status_rules.gd")
const ORANGE_SLIME_ATTACK_DAMAGE := 13
const GATEWAY_BOSSES := {2: [172, 173, 174], 3: [175, 176, 177]}
const TWIN_TRAIT := "태양왕과 달의 여왕이 번갈아 행동합니다. 한쪽이 쓰러지면 남은 쪽이 매 턴 행동합니다."

const ROACH_SUMMON_COUNT := 2
const ROACH_BASE_HP := 7
const ROACH_BASE_DAMAGE := 5

# Ordered pairs, one row per candidate, skipping itself. Existing IDs belong to saved maps.
const REGION_ONE_PAIR_IDS := [
	66, 68, 69, 100, 101,
	70, 72, 73, 102, 103,
	78, 79, 81, 104, 105,
	82, 83, 85, 106, 107,
	108, 109, 110, 111, 112,
	113, 114, 115, 116, 117,
]
const REGION_TWO_PAIR_IDS := [
	120, 121, 123, 124,
	125, 42, 126, 45,
	127, 47, 128, 50,
	131, 132, 133, 135,
	136, 62, 63, 137,
]
# Preserve the other enemy and its side on saved maps.
const RETIRED_TWO_PAIRS := {
	122: 120, 43: 42, 48: 128, 134: 135, 64: 136,
	129: 125, 52: 47, 53: 133, 130: 137, 55: 124,
	38: 36, 51: 41, 54: 65, 59: 60,
}
const LEGACY_TWO_PAIR_IDS := [
	36, 37, 39, 40,
	41, 42, 44, 45,
	46, 47, 49, 50,
	56, 57, 58, 60,
	61, 62, 63, 65,
]
const LEGACY_ONE_PAIR_IDS := [66, 68, 69, 70, 72, 73, 78, 79, 81, 82, 83, 85]
const REGION_ONE_SINGLES := [1, 5, 19, 20, 25, 86]
const REGION_TWO_SINGLES := [2, 4, 6, 27, 34, 93]
const REGION_THREE_SINGLES := [11, 13, 138, 139, 140, 141]
const REGION_THREE_PAIR_IDS := [
	142, 143, 144, 145, 146,
	147, 148, 149, 150, 151,
	152, 153, 154, 155, 156,
	157, 158, 159, 160, 161,
	162, 163, 164, 165, 166,
	167, 168, 169, 170, 171,
]
const MIRAGE_LIMIT := 2
const MIRAGE_DAMAGE := 12
const REGION_HP_PERCENT := [100, 100, 122, 150, 183, 222, 268, 325]
const REGION_ATTACK_PERCENT := [100, 100, 112, 124, 141, 163, 186, 215]


static func is_composite_encounter_enemy(enemy_name: String) -> bool:
	if enemy_name in ["화약 운반병", "발효 슬라임"]:
		return true
	for candidates in [_region_one_pair_candidates(), _region_two_pair_candidates(), _region_three_pair_candidates()]:
		for enemy in candidates:
			if enemy["name"] == enemy_name:
				return true
	return false


static func pick_region_encounter(region_index: int, random: RandomNumberGenerator) -> int:
	return pick_region_encounter_from_roll(region_index, random.randf())


static func pick_region_encounter_from_roll(region_index: int, roll: float) -> int:
	var value := clampf(roll, 0.0, 0.999999999)
	var pool: Array
	if value < 0.5:
		match region_index:
			0: pool = REGION_ONE_PAIR_IDS
			1: pool = REGION_TWO_PAIR_IDS
			2: pool = REGION_THREE_PAIR_IDS
			_: pool = LEGACY_ONE_PAIR_IDS
	else:
		match region_index:
			1: pool = REGION_TWO_SINGLES
			2: pool = REGION_THREE_SINGLES
			_: pool = REGION_ONE_SINGLES
		value -= 0.5
	return int(pool[floori(value * 2.0 * pool.size())])


static func create_encounter(encounter_index: int = 1, random: RandomNumberGenerator = null,
		region_number: int = 1) -> Dictionary:
	var rng := random
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	encounter_index = RETIRED_TWO_PAIRS.get(encounter_index, encounter_index)
	var blueprints := encounter_blueprints(encounter_index)
	# Old maps with reused region-one enemies still use their regional multiplier.
	if encounter_index in GATEWAY_BOSSES.get(region_number, []):
		region_number = 1
	if region_number == 2 and (encounter_index in REGION_TWO_SINGLES or encounter_index in REGION_TWO_PAIR_IDS):
		region_number = 1
	if region_number == 3 and (encounter_index in REGION_THREE_SINGLES or encounter_index in REGION_THREE_PAIR_IDS):
		region_number = 1
	var enemies: Array[Dictionary] = []
	for index in range(blueprints.size()):
		enemies.append(_prepare_enemy(blueprints[index], index, rng, region_number))
	for guard in enemies:
		if guard.has("opening_ally_block"):
			for ally in enemies:
				if ally.id != guard.id:
					ally.physical_block += guard.opening_ally_block
	if enemies.size() == 1:
		return enemies[0]
	var names: Array[String] = []
	for member in enemies:
		names.append(member.name)
	return {"name": " + ".join(names), "enemies": enemies}


static func encounter_blueprints(encounter_index: int) -> Array[Dictionary]:
	encounter_index = RETIRED_TWO_PAIRS.get(encounter_index, encounter_index)
	var blueprints: Array[Dictionary] = []
	if encounter_index in REGION_ONE_PAIR_IDS:
		blueprints = _ordered_pair(_region_one_pair_candidates(), REGION_ONE_PAIR_IDS.find(encounter_index))
	elif encounter_index in REGION_TWO_PAIR_IDS:
		blueprints = _ordered_pair(_region_two_pair_candidates(), REGION_TWO_PAIR_IDS.find(encounter_index))
	elif encounter_index in REGION_THREE_PAIR_IDS:
		blueprints = _ordered_pair(_region_three_pair_candidates(), REGION_THREE_PAIR_IDS.find(encounter_index))
	elif encounter_index in LEGACY_TWO_PAIR_IDS:
		blueprints = _ordered_pair(_region_two_pair_candidates(true), LEGACY_TWO_PAIR_IDS.find(encounter_index))
	elif encounter_index >= 66 and encounter_index < 86:
		# Retired bandit pairs retain their previous replacement on old maps.
		var fallback: int = LEGACY_ONE_PAIR_IDS[posmod(encounter_index - 66, LEGACY_ONE_PAIR_IDS.size())]
		blueprints = _ordered_pair(_region_one_pair_candidates(), REGION_ONE_PAIR_IDS.find(fallback))
	else:
		blueprints = _single_encounter_blueprints(encounter_index)
	if blueprints.is_empty():
		blueprints.append(_enemy("주황 슬라임", 58, [{"damage": ORANGE_SLIME_ATTACK_DAMAGE, "random_no_repeat": true}]))
	return blueprints


static func _single_encounter_blueprints(encounter_index: int) -> Array[Dictionary]:
	match encounter_index:
		172:
			return [_enemy("사형집행인", 350, [
				{"damage": 15, "cycle": true},
				{"player_vulnerable_gain": 1, "player_paralysis_gain": 2, "cycle": true},
				{"damage": 9, "hits": 2, "cycle": true, "execution": true},
			], {"is_boss": true, "executioner": true, "opening_action_index": 0,
				"trait": "세 번째 행동인 처형을 사용할 때마다 다음 처형의 타격 횟수가 1회 늘어납니다."})]
		173:
			return [_enemy("사슬에 묶인 용", 360, [
				{"damage": 20, "random_no_repeat": true},
				{"damage": 9, "hits": 2, "random_no_repeat": true},
				{"player_corrosion_gain": 2, "player_weak_gain": 1, "strength_gain": 3, "random_no_repeat": true},
			], {"is_boss": true, "chains": 2, "opening_action_index": 2,
				"trait": "체력이 240, 120 이하가 될 때마다 사슬이 하나 끊어져 힘을 4 얻고 행동을 한 번 건너뜁니다."})]
		174:
			return [
				_enemy("저주의 석상", 85, [
					{"player_weak_gain": 2, "player_vulnerable_gain": 1, "cycle": true},
					{"cycle": true},
					{"player_corrosion_gain": 1, "player_confusion_gain": 1, "cycle": true},
					{"cycle": true},
				], {"fixed_max_hp": true, "statue": true, "opening_action_index": 0}),
				_enemy("폭군", 300, [
					{"damage": 20, "random_no_repeat": true},
					{"damage": 8, "hits": 2, "random_no_repeat": true},
					{"strength_gain": 4, "block_gain": 15, "random_no_repeat": true},
				], {"is_boss": true, "opening_action_index": 2, "tyrant": true,
					"trait": "폭군을 쓰러뜨리면 석상이 남아 있어도 승리합니다."}),
				_enemy("전쟁의 석상", 85, [
					{"cycle": true}, {"damage": 10, "cycle": true},
				], {"fixed_max_hp": true, "statue": true, "opening_action_index": 0}),
			]
		175:
			return [
				_enemy("태양왕", 240, [
					{"player_vulnerable_gain": 2, "player_paralysis_gain": 2, "strength_gain": 4, "cycle": true},
					{"twin_rest": true, "cycle": true},
					{"damage": 36, "cycle": true},
					{"twin_rest": true, "cycle": true},
				], {"is_boss": true, "twin": true, "trait": TWIN_TRAIT}),
				_enemy("달의 여왕", 220, [
					{"twin_rest": true, "cycle": true},
					{"damage": 5, "hits": 3, "strength_gain": 1, "cycle": true},
				], {"is_boss": true, "twin": true, "trait": TWIN_TRAIT}),
			]
		176:
			return [_enemy("황금 갑주", 400, [
				{"damage": 24, "cycle": true},
				{"player_weak_gain": 2, "player_confusion_gain": 3, "block_gain": 40, "cycle": true},
				{"damage": 16, "shield_bash": true, "cycle": true},
				{"damage": 9, "hits": 3, "strength_gain": 3, "cycle": true},
			], {"is_boss": true, "shield_bash": true,
				"trait": "세 번째 행동인 방패 밀치기는 남은 방어만큼 추가 피해를 줍니다."})]
		177:
			return [_enemy("좌초한 레비아탄", 720, [
				{"damage": 26, "random_no_repeat": true},
				{"damage": 11, "hits": 2, "random_no_repeat": true},
				{"player_corrosion_gain": 3, "player_confusion_gain": 1, "random_no_repeat": true},
			], {"is_boss": true, "opening_action_index": 2, "turn_end_hp_loss": 40, "turn_end_strength_gain": 2,
				"trait": "적 턴 종료 시 체력을 40 잃고 힘을 2 얻습니다."})]
		1:
			return [_enemy("주황 슬라임", 58, [
				{"damage": ORANGE_SLIME_ATTACK_DAMAGE, "random_no_repeat": true},
				{"player_corrosion_gain": 2, "random_no_repeat": true},
				{"damage": 9, "toxic_slime_count": 1, "random_no_repeat": true},
			], {"gives_toxic_slime": true, "trait": "전투 시작 시 유독성 점액을 손패에 넣습니다."})]
		2:
			return [_enemy("골렘", 129, [
				{"player_weak_gain": 2, "cycle": true},
				{"player_paralysis_gain": 2, "cycle": true},
				{"damage": 29, "strength_gain": 6, "cycle": true},
			])]
		4:
			return [_enemy("도깨비", 94, [
				{"damage": 9, "hits": 2, "random_no_repeat": true},
				{"damage": 8, "hits": 3, "random_no_repeat": true},
				{"player_vulnerable_gain": 2, "random_no_repeat": true},
			], {"variant": "goblin", "turn_end_strength_gain": 1, "trait": "적 턴 종료 시 힘을 1 얻습니다."})]
		5, 92:
			var rats: Array[Dictionary] = []
			var passives := {"tutorial_skip_enabled": true} if encounter_index == 92 else {}
			for _rat_index in range(3):
				rats.append(_enemy("쥐", 18, [
					{"damage": 5, "random_no_repeat": true},
					{"damage": 7, "random_no_repeat": true},
					{"strength_gain": 5, "random_no_repeat": true},
				], passives))
			return rats
		6:
			return [_enemy("저주술사", 85, [
				{"damage": 15, "random_no_repeat": true},
				{"damage": 4, "hits": 3, "random_no_repeat": true},
				{"player_confusion_gain": 2, "strength_gain": 2, "random_no_repeat": true},
			], {"opening_action_index": 2})]
		93:
			var armor: Array[Dictionary] = []
			for _index in 2:
				armor.append(_enemy("녹슨 갑옷", 48, [
					{"damage": 8, "cycle": true},
					{"player_corrosion_gain": 1, "cycle": true},
					{"damage": 11, "strength_gain": 2, "cycle": true},
				]))
			return armor
		11:
			return [_enemy("미라 전사", 144, [
				{"damage": 6, "hits": 3, "cycle": true},
				{"player_vulnerable_gain": 2, "cycle": true},
				{"damage": 19, "cycle": true},
			], {"berserk": 1, "trait": "턴 시작 시 힘 1을 얻습니다."})]
		13:
			return [_beetle("가시 딱정벌레", "weak"), _beetle("산성 딱정벌레", "corrosion")]
		138:
			var robbers: Array[Dictionary] = []
			for i in 2:
				robbers.append(_enemy("도굴꾼", 58, [
					{"damage": 10, "random_no_repeat": true},
					{"damage": 6, "hits": 2, "random_no_repeat": true},
					{"player_weak_gain": 1, "strength_gain": 3, "random_no_repeat": true},
				]))
			robbers.append(_enemy("보물 항아리", 8, [{}], {"fixed_max_hp": true, "treasure_jar": true,
				"trait": "파괴하면 에너지를 2 얻고 카드 2장을 뽑습니다. 도굴꾼이 모두 쓰러지면 전투가 끝납니다."}))
			return robbers
		139:
			return [_enemy("모래 거인", 160, [{"damage": 12, "strength_gain": 6, "cycle": true}])]
		140:
			return [_enemy("태양 사제", 136, [
				{"damage": 22, "cycle": true},
				{"player_paralysis_gain": 2, "strength_gain": 4, "cycle": true},
				{"damage": 9, "hits": 3, "cycle": true},
			])]
		141:
			return [_enemy("신기루", 116, [
				{"player_confusion_gain": 2, "summon": "mirage", "random_no_repeat": true},
				{"damage": 20, "random_no_repeat": true},
				{"damage": 11, "hits": 2, "random_no_repeat": true},
			], {"opening_action_index": 0, "mirage": true, "trait": "분신은 본체가 쓰러지면 사라집니다."})]
		19:
			return [_enemy("진흙 인형", 58, [
				{"damage": 12, "strength_gain": 3, "random_no_repeat": true},
				{"damage": 10, "heal_gain": 10, "random_no_repeat": true},
				{"player_vulnerable_gain": 2, "random_no_repeat": true},
			])]
		20:
			return [_enemy("꼭두각시 거병", 71, [
				{"damage": 10, "player_weak_gain": 1, "random_no_repeat": true},
				{"damage": 13, "player_vulnerable_gain": 1, "random_no_repeat": true},
				{"damage": 10, "strength_gain": 5, "random_no_repeat": true},
			]), _enemy("인형술사", 6, [{}], {"fixed_max_hp": true, "stun_ally_on_death": "puppetColossus", "trait": "쓰러지면 꼭두각시 거병의 다음 행동을 취소합니다."})]
		22:
			return [_enemy("실을 짜는 거미", 69, [
				{"player_vulnerable_gain": 2, "random_no_repeat": true},
				{"damage": 7, "hits": 2, "random_no_repeat": true},
				{"damage": 9, "strength_gain": 3, "random_no_repeat": true},
		], {"solitaire_hit_bonus": 3, "solitaire_hit_bonus_stacks": 0, "trait": "이번 턴 솔리테어 행동을 할 때마다 받는 피해가 3 증가합니다."})]
		25:
			return [_enemy("알집 바퀴", 55, [
				{"damage": 12, "random_no_repeat": true},
				{"summon": "roachHatchling", "random_no_repeat": true},
				{"player_weak_gain": 2, "random_no_repeat": true},
		], {"opening_action_index": 1, "trait": "첫 행동으로 새끼 바퀴 2마리를 소환합니다. 새끼 바퀴는 소환된 턴에 행동하지 않습니다."})]
		27:
			return [_enemy("핏빛 광전사", 101, [
				{"damage": 13, "random_no_repeat": true},
				{"damage": 7, "hits": 2, "random_no_repeat": true},
				{"damage": 18, "weak_gain": 1, "random_no_repeat": true},
			], {"half_hp_strength_gain": 8, "trait": "체력이 절반 이하가 되면 한 번만 힘을 8 얻습니다."})]
		30:
			return [_enemy("족쇄 간수", 83, [
				{"damage": 6, "hits": 2, "random_no_repeat": true},
				{"damage": 7, "player_weak_gain": 1, "random_no_repeat": true},
				{"player_vulnerable_gain": 2, "random_no_repeat": true},
			], {"energy_recovery_penalty": 1, "trait": "살아 있는 동안 플레이어의 매 턴 기본 에너지 회복량이 1 감소합니다."})]
		34:
			return [_enemy("피의 기수", 104, [
				{"damage": 7, "hits": 2, "random_no_repeat": true},
				{"damage": 3, "hits": 3, "vulnerable_gain": 1, "random_no_repeat": true},
				{"player_vulnerable_gain": 2, "random_no_repeat": true},
			], {"shared_turn_end_strength_gain": 2, "trait": "적 턴 종료 시 자신과 플레이어가 힘을 2씩 얻습니다."})]
		86:
			return [_enemy("유리 기사", 30, [{"damage": 20, "cycle": true}], {"fixed_max_hp": true})]
		87:
			# Previously generated maps can still contain the retired swarm.
			var swarm: Array[Dictionary] = []
			for _bee in range(4):
				swarm.append(_enemy("유리 벌", 5, [{"damage": 6, "cycle": true}], {"fixed_max_hp": true}))
			return swarm
		90:
			var pair_rats: Array[Dictionary] = []
			for _rat_index in range(2):
				pair_rats.append(_enemy("쥐", 15, [{"damage": 5, "cycle": true}], {"tutorial_skip_enabled": true}))
			return pair_rats
		_:
			return []


static func _ordered_pair(candidates: Array[Dictionary], pair: int) -> Array[Dictionary]:
	var width := candidates.size() - 1
	var first := int(pair / width)
	var second := pair % width
	if second >= first:
		second += 1
	return [candidates[first], candidates[second]]


static func _region_one_pair_candidates() -> Array[Dictionary]:
	return [
		_enemy("굶주린 들개", 33, [
			{"damage": 11, "random_no_repeat": true},
			{"damage": 8, "strength_gain": 3, "random_no_repeat": true},
			{"player_vulnerable_gain": 2, "random_no_repeat": true},
		]),
		_enemy("칼잡이", 28, [
			{"damage": 9, "random_no_repeat": true},
			{"damage": 5, "hits": 2, "random_no_repeat": true},
			{"damage": 7, "strength_gain": 3, "random_no_repeat": true},
		]),
		_enemy("도깨비불", 41, [
			{"damage": 7, "cycle": true},
			{"damage": 7, "cycle": true},
			{"damage": 7, "cycle": true},
			{"damage": 20, "self_destruct": true, "loop_to": 3},
		]),
		_enemy("하수구 쥐", 37, [
			{"player_weak_gain": 2, "strength_gain": 2, "random_no_repeat": true},
			{"damage": 4, "hits": 2, "random_no_repeat": true},
			{"damage": 8, "random_no_repeat": true},
		], {"action_discard_count": 1, "discard_priority": "rarity",
			"trait": "행동할 때마다 지정한 파일의 맨 위 카드 1장을 버립니다."}),
		_enemy("썩은 송장", 45, [
			{"damage": 9, "random_no_repeat": true},
			{"damage": 6, "strength_gain": 2, "random_no_repeat": true},
			{"player_corrosion_gain": 1, "random_no_repeat": true},
		]),
		_enemy("해골 궁수", 24, [
			{"damage": 8, "cycle": true},
			{"player_weak_gain": 1, "player_vulnerable_gain": 1, "cycle": true},
			{"damage": 14, "cycle": true},
		]),
	]


static func _region_two_pair_candidates(legacy := false) -> Array[Dictionary]:
	return [
		_enemy("화약 운반병", 46, [
			{"damage": 6, "random_no_repeat": true},
			{"damage": 3, "hits": 2, "random_no_repeat": true},
			{"damage": 5, "powder_gain": 2, "random_no_repeat": true},
		], {"powder": 6, "trait": "사망 시 자신을 제외한 모두에게 화약 수치만큼 피해를 줍니다."}) if legacy else
		_enemy("채찍 간수", 45, [
			{"damage": 10, "random_no_repeat": true},
			{"damage": 4, "hits": 3, "random_no_repeat": true},
			{"player_weak_gain": 2, "strength_gain": 2, "random_no_repeat": true},
		]),
		_enemy("수색견", 52, [{"damage": 6, "cycle": true}], {"hand_strength_gain": 5, "trait": "플레이어의 손패에 카드가 있으면 임시 힘 5를 얻습니다."}),
		_enemy("대형 망치병", 62, [
			{"damage": 12, "loop_to": 0},
			{"strength_gain": 1, "loop_to": 0},
		], {"opening_action_index": 0, "rests_when_blocked": true, "trait": "공격이 완전히 막히면 다음 행동에 쉬면서 힘을 1 얻습니다."}),
		_enemy("발효 슬라임", 63, [
			{"damage": 12, "random_no_repeat": true},
			{"damage": 6, "hits": 2, "random_no_repeat": true},
			{"player_vulnerable_gain": 2, "player_weak_gain": 2, "random_no_repeat": true},
		], {"fermented_slime_count": 1, "trait": "전투 시작 시 발효 점액을 손패에 넣습니다."}) if legacy else
		_enemy("부식성 슬라임", 58, [
			{"damage": 9, "random_no_repeat": true},
			{"damage": 7, "strength_gain": 3, "random_no_repeat": true},
			{"player_corrosion_gain": 2, "random_no_repeat": true},
		]),
		_enemy("압수관", 52, [
			{"damage": 8, "strength_gain": 2, "random_no_repeat": true},
			{"block_gain": 10, "player_weak_gain": 1, "random_no_repeat": true},
			{"player_vulnerable_gain": 2, "random_no_repeat": true},
		], {"confiscates_rare": true, "trait": "파일 배치 후 첫 드로우 전에 파일의 무작위 희귀 카드 1장을 압수합니다. 처치하면 즉시 손패로 돌려줍니다."}),
	]


static func _region_three_pair_candidates() -> Array[Dictionary]:
	return [
		_enemy("자칼", 64, [
			{"damage": 12, "random_no_repeat": true},
			{"damage": 7, "hits": 2, "random_no_repeat": true},
			{"player_vulnerable_gain": 2, "random_no_repeat": true},
		], {"ally_strength_gain": 1, "trait": "적 턴 종료 시 동료가 살아 있으면 힘을 1 얻습니다."}),
		_enemy("사막 전갈", 68, [
			{"damage": 14, "random_no_repeat": true},
			{"damage": 9, "strength_gain": 3, "random_no_repeat": true},
			{"player_corrosion_gain": 3, "random_no_repeat": true},
		]),
		_enemy("아누비스 근위병", 72, [
			{"damage": 13, "random_no_repeat": true},
			{"damage": 6, "hits": 2, "random_no_repeat": true},
			{"player_weak_gain": 2, "strength_gain": 3, "random_no_repeat": true},
		], {"opening_ally_block": 20, "trait": "전투 시작 시 동료에게 방어를 20 줍니다."}),
		_enemy("독사", 60, [
			{"player_paralysis_gain": 1, "random_no_repeat": true},
			{"damage": 12, "strength_gain": 2, "random_no_repeat": true},
			{"damage": 9, "hits": 2, "random_no_repeat": true},
		], {"opening_action_index": 0}),
		_enemy("모래 정령", 76, [
			{"player_weak_gain": 2, "player_vulnerable_gain": 2, "random_no_repeat": true},
			{"damage": 14, "random_no_repeat": true},
			{"damage": 8, "hits": 2, "random_no_repeat": true},
		], {"opening_action_index": 0, "cleanse_on_death": true, "trait": "쓰러지면 플레이어의 약화와 취약을 모두 제거합니다."}),
		_enemy("분노의 나방", 54, [
			{"damage": 9, "random_no_repeat": true},
			{"damage": 5, "hits": 2, "random_no_repeat": true},
			{"player_confusion_gain": 1, "team_strength_gain": 2, "random_no_repeat": true},
		]),
	]


static func _beetle(enemy_name: String, kind: String) -> Dictionary:
	return _enemy(enemy_name, 64, [
		{"damage": 10, "strength_gain": 2, "random_no_repeat": true},
		{"damage": 5, "hits": 2, "random_no_repeat": true},
		{"player_" + kind + "_gain": 1, "random_no_repeat": true},
	], {"thorns": 4, "trait": "공격받을 때마다 피해 4로 반격합니다."})


static func _enemy(enemy_name: String, hp: int, actions: Array, passives: Dictionary = {}) -> Dictionary:
	var blueprint := {
		"name": enemy_name,
		"hp": hp,
		"actions": actions,
	}
	blueprint.merge(passives, true)
	return blueprint


static func _prepare_enemy(blueprint: Dictionary, enemy_id: int, random: RandomNumberGenerator,
		region_number: int = 1) -> Dictionary:
	var enemy: Dictionary = blueprint.duplicate(true)
	var region := clampi(region_number, 0, REGION_HP_PERCENT.size() - 1)
	var hp_percent: int = REGION_HP_PERCENT[region]
	var attack_percent: int = REGION_ATTACK_PERCENT[region]
	var base_hp := roundi(int(enemy["hp"]) * hp_percent / 100.0)
	var fixed_hp := bool(enemy.get("fixed_max_hp", false)) or bool(enemy.get("is_boss", false))
	var minimum_hp := maxi(1, roundi(float(base_hp) * 0.95))
	var maximum_hp := maxi(minimum_hp, roundi(float(base_hp) * 1.05))
	var rolled_hp := base_hp if fixed_hp else random.randi_range(minimum_hp, maximum_hp)
	enemy["id"] = enemy_id
	enemy["hp"] = rolled_hp
	enemy["max_hp"] = rolled_hp
	enemy["physical_block"] = int(enemy.get("physical_block", 0))
	enemy["strength"] = int(enemy.get("strength", 0))
	enemy["vulnerable"] = int(enemy.get("vulnerable", 0))
	enemy["weak"] = int(enemy.get("weak", 0))
	enemy["first_action_completed"] = false
	enemy["action_index"] = int(enemy.get("opening_action_index", -1))
	var actions: Array = enemy.get("actions", [])
	if region >= 2:
		for action: Dictionary in actions:
			if action.has("damage"):
				action["damage"] = roundi(int(action["damage"]) * attack_percent / 100.0)
			if action.get("summon") == "roachHatchling":
				enemy["summon_base_hp"] = roundi(ROACH_BASE_HP * hp_percent / 100.0)
				enemy["summon_base_damage"] = roundi(ROACH_BASE_DAMAGE * attack_percent / 100.0)
	if int(enemy["action_index"]) < 0:
		enemy["action_index"] = 0 if actions.is_empty() or bool(actions[0].get("cycle", false)) else random.randi_range(0, actions.size() - 1)
	enemy["death_resolved"] = false
	return enemy


static func attack_base_damage(action: Dictionary, block: int) -> int:
	return int(action.get("damage", 0)) + (block if action.get("shield_bash", false) else 0)


static func intent_text(enemy: Dictionary, player_energy: int = 3, hand_count: int = 0) -> String:
	var actions: Array = enemy.get("actions", [])
	if actions.is_empty():
		return "다음 행동 없음"
	var action_index := clampi(int(enemy.get("action_index", 0)), 0, actions.size() - 1)
	var action: Dictionary = actions[action_index]
	if action.get("twin_rest", false):
		return "교대 대기"
	var parts := PackedStringArray()
	var rock_count := int(action.get("rock_count", 0))
	if not bool(enemy.get("first_action_completed", false)) and action.has("first_action_rock_count"):
		rock_count = int(action["first_action_rock_count"])
	if rock_count > 0:
		parts.append("모든 파일에 바위 %d장" % rock_count)
	var temporary_strength := int(enemy.get("empty_energy_strength_gain", 0)) if player_energy <= 0 else 0
	if hand_count > 0:
		temporary_strength += int(enemy.get("hand_strength_gain", 0))
	var base := attack_base_damage(action, int(enemy.get("physical_block", 0)))
	var damage := base + int(enemy.get("strength", 0)) + temporary_strength if base > 0 else 0
	if damage > 0:
		var hits := maxi(1, int(action.get("hits", 1)))
		var total_damage := StatusRules.attack_damage(damage,
			int(enemy.get("weak", 0)), int(enemy.get("player_vulnerable", 0))) * hits
		var hit_suffix := " ×%d" % hits if hits > 1 else ""
		parts.append("피해 %d%s" % [total_damage, hit_suffix])
	for key in ["strength_gain", "boon_gain", "strength_loss", "agility_loss", "powder_gain", "soil_count", "heal_gain", "block_gain"]:
		var value := int(action.get(key, 0))
		if value == 0:
			continue
		var label: String = str({
			"strength_gain": "힘 +%d", "boon_gain": "가호 +%d", "strength_loss": "플레이어 힘 -%d",
			"agility_loss": "플레이어 강인함 -%d",
			"powder_gain": "화약 +%d", "soil_count": "모든 파일에 흙 %d장", "heal_gain": "체력 +%d", "block_gain": "방어 +%d",
		}[key])
		parts.append(label % value)
	for kind in ["weak", "vulnerable", "corrosion", "paralysis", "confusion"]:
		var label: String = StatusRules.LABELS[kind]
		var own_amount := int(action.get(kind + "_gain", 0))
		if own_amount > 0:
			parts.append("자신에게 %s %d" % [label, own_amount])
		var amount := int(action.get("player_" + kind + "_gain", action.get("next_turn_player_" + kind + "_gain", 0)))
		if amount > 0:
			parts.append("%s %d 부여" % [label, amount])
	if str(action.get("summon", "")) == "roachHatchling":
		parts.append(roach_summon_description(enemy))
	if action.get("summon") == "mirage":
		parts.append("분신 %d기까지 소환 (체력 1, 피해 %d)" % [MIRAGE_LIMIT, MIRAGE_DAMAGE])
	if action.has("team_strength_gain"):
		parts.append("자신과 동료 힘 +%d" % action.team_strength_gain)
	var toxic_slime_count := maxi(0, int(action.get("toxic_slime_count", 0)))
	if toxic_slime_count > 0:
		parts.append("손패에 유독성 점액 %d장 추가" % toxic_slime_count)
	if bool(action.get("self_destruct", false)):
		parts.append("자폭")
	if action.has("preview"):
		parts.append(str(action["preview"]))
	return "다음 행동 없음" if parts.is_empty() else " · ".join(parts)


static func roach_summon_stats(parent: Dictionary) -> Dictionary:
	var hp := int(parent.get("summon_base_hp", ROACH_BASE_HP))
	return {
		"hp": floori(hp * float(parent.get("summon_hp_multiplier", 1.0))),
		"damage": int(parent.get("summon_base_damage", ROACH_BASE_DAMAGE)),
	}


static func roach_summon_description(parent: Dictionary) -> String:
	var stats := roach_summon_stats(parent)
	return "새끼 바퀴 %d마리 소환 (체력 %d, 피해 %d)" % [ROACH_SUMMON_COUNT, stats.hp, stats.damage]
