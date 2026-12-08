extends RefCounted
class_name PortCardKeywords

const CardUse = preload("res://scripts/card_use.gd")
const CardStickers = preload("res://scripts/stickers.gd")
const StatusRules = preload("res://scripts/battle_status_rules.gd")

const DESCRIPTIONS := {
	"룰": "사용하면 카드가 소멸하고, 그 효과는 이번 전투 동안 지속됩니다.",
	"소멸": "사용 시 이번 전투 동안 사라집니다.",
	"영구 소멸": "사용하면 이 카드가 덱에서 영구적으로 제거됩니다.",
	"보존": "턴이 끝나도 손패에서 버려지지 않습니다.",
	"토큰": "전투 중 생성되는 임시 카드입니다. 사용하거나 버리면 사라집니다.",
	"재련": "조건에 맞는 카드 위에 놓으면 강화됩니다. [ ]는 재련 조건이나 재련 후 효과를 나타냅니다.",
	"사용 불가": "손패에서 사용할 수 없습니다. 옮길 수는 있습니다.",
	"★": "솔리테어 행동 자원입니다. 사용하여 손패에서 파일로, 혹은 파일에서 다른 파일로 카드를 옮길 수 있습니다. 턴이 끝나도 사라지지 않습니다.",
	"에너지": "카드를 사용할 때 소모하는 자원입니다. 턴 시작 시 기본적으로 최대 에너지만큼 회복합니다. 이 회복으로는 최대 에너지를 넘지 않습니다.",
	"버리기 X": "사용 시 손패의 다른 카드 X장을 버립니다. 버릴 카드가 X장보다 적으면 사용할 수 없습니다.",
	"힘 X": "공격의 각 타격에 피해를 X만큼 추가합니다. 직접 카드를 낼 때만 적용됩니다.",
	"강인함 X": "방어를 얻을 때 X만큼 추가로 얻습니다. 직접 카드를 낼 때만 적용됩니다.",
	"취약": "받는 공격 피해가 50% 증가합니다.",
	"약화": StatusRules.DESCRIPTIONS.weak,
	"마법 저항 X": "해로운 효과를 얻을 때마다 X만큼 덜 얻습니다.",
	"부식": "내 턴 종료 시 방어가 절반이 됩니다.",
	"마비": "한 턴에 카드를 3장까지만 사용할 수 있습니다.",
	"혼란": "카드 효과 처리 후 손패의 카드 1장을 무작위로 버립니다.",
	"무적": "피해를 받지 않습니다.",
	"광채": "피해를 4 줍니다. 이번 턴 동안 광채의 피해량이 4 증가합니다. 토큰.",
	"주사위": "1~20 사이의 눈을 가지며, 기본 최대 6개까지 보유할 수 있습니다. 넘치는 주사위는 사라집니다.",
}
const PREVIEWS := {"광채": "radiance"}
# Each explicit marker supplies the span's label and optional tooltip title.
const MARKERS := {
	"rule": ["룰", "룰"],
	"exhaust": ["소멸", "소멸"],
	"permanent": ["영구 소멸", "영구 소멸"],
	"retain": ["보존", "보존"],
	"token": ["토큰", "토큰"],
	"forge": ["재련", "재련"],
	"forge_done": ["재련됨", "재련"],
	"unusable": ["사용 불가", "사용 불가"],
	"star": ["★", "★"],
	"energy": ["에너지", "에너지"],
	"discard": ["버리기", "버리기 X"],
	"strength": ["힘", "힘 X"],
	"toughness": ["강인함", "강인함 X"],
	"vulnerable": ["취약", "취약"],
	"weak": ["약화", "약화"],
	"resist": ["마법 저항", "마법 저항 X"],
	"corrosion": ["부식", "부식"],
	"paralysis": ["마비", "마비"],
	"confusion": ["혼란", "혼란"],
	"invincible": ["무적", "무적"],
	"radiance": ["광채", "광채"],
	"die": ["주사위", "주사위"],
	"defense": ["방어", ""],
	"damage": ["피해", ""],
}
static var _marker_pattern: RegEx


static func marked_spans(source: String) -> Array[Dictionary]:
	if _marker_pattern == null:
		_marker_pattern = RegEx.create_from_string("\\{([a-z_]+)\\}")
	var spans: Array[Dictionary] = []
	for matched in _marker_pattern.search_all(source):
		var marker: Array = MARKERS.get(matched.get_string(1), [])
		if marker.is_empty():
			continue
		var label: String = marker[0]
		if source.substr(matched.get_end(), label.length()) != label:
			continue
		spans.append({"start": matched.get_start(), "end": matched.get_end() + label.length(),
			"label": label, "title": marker[1]})
	return spans


static func plain_text(source: String) -> String:
	var output := ""
	var offset := 0
	for span in marked_spans(source):
		output += source.substr(offset, int(span.start) - offset) + str(span.label)
		offset = int(span.end)
	return output + source.substr(offset)


static func tooltip_sections(card: Dictionary, display_description: String = "") -> Array[Dictionary]:
	var description := str(card.get("description", "")) if display_description.is_empty() else display_description
	var keywords: Array[String] = []
	# Intrinsic properties also explain cards whose source omits the printed marker.
	if str(card.get("rarity", "")) == "permanent":
		_add_keyword(keywords, "영구 소멸")
	if bool(card.get("rule", false)):
		_add_keyword(keywords, "룰")
	elif bool(card.get("exhaust", false)) or str(card.get("effect", "")) == "obsidian_dagger":
		_add_keyword(keywords, "소멸")
	if bool(card.get("token", false)):
		_add_keyword(keywords, "토큰")
	if bool(card.get("retain", false)):
		_add_keyword(keywords, "보존")
	if not CardUse.is_playable(card):
		_add_keyword(keywords, "사용 불가")
	if card.has("discard_cost"):
		_add_keyword(keywords, "버리기 X")
	for span in marked_spans(description):
		var title := str(span.title)
		if DESCRIPTIONS.has(title):
			_add_keyword(keywords, title)

	var sections: Array[Dictionary] = []
	for keyword in keywords:
		var section := {"title": keyword, "description": DESCRIPTIONS[keyword], "kind": "keyword"}
		if PREVIEWS.has(keyword):
			section["preview"] = PREVIEWS[keyword]
		sections.append(section)
	for sticker_id in CardStickers.card_sticker_ids(card):
		var sticker: Dictionary = CardStickers.STICKERS.get(sticker_id, {})
		if not sticker.is_empty():
			sections.append({"title": str(sticker.get("name", "")),
				"description": str(sticker.get("description", "")), "kind": "sticker"})
	return sections


static func tooltip_text(card: Dictionary) -> String:
	var sections := PackedStringArray()
	for section in tooltip_sections(card):
		sections.append("%s\n%s" % [section.get("title", ""), section.get("description", "")])
	return "\n\n".join(sections)


static func _add_keyword(keywords: Array[String], keyword: String) -> void:
	if not keywords.has(keyword):
		keywords.append(keyword)
