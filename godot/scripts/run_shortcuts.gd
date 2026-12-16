extends RefCounted
class_name PortRunShortcuts


static func rows() -> Array:
	var result := []
	for section in sections():
		result.append_array(section.rows)
	return result


static func sections() -> Array:
	return [
		{"title": "탐험", "rows": [
			["WASD · 방향키 · 1~9", "이동"],
			["O", "자동 탐사 시작 · 중단"],
			["G", "현재 칸의 물품 모두 줍기"],
			["E · >", "상호작용"],
			["I · Tab", "인벤토리 열기 · 닫기"],
		]},
		{"title": "전투", "rows": [
			["1~9", "손패 카드 선택 · 버릴 카드 선택"],
			["Space", "손패를 희귀도·종류·비용·이름순으로 정렬"],
			["E", "턴 종료"],
		]},
		{"title": "진행", "rows": [
			["Esc", "창 닫기 · 자동 탐사 중단"],
			["R", "새 탐험 시작"],
			["F5", "마지막 저장점 불러오기"],
		]},
	]
