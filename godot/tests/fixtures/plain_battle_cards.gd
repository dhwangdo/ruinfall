extends RefCounted

## Neutral fixtures isolate battle/input probes from changing playable card pools.
## These cards are not part of the game's catalogue or any reward generator.
const CARDS: Array[Dictionary] = [
	{"name": "타격", "kind": "strike", "effect": "strike", "use_mode": "targeted", "rarity": "basic", "cost": 1, "value": 6, "description": "피해를 6 줍니다."},
	{"name": "수비", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "rarity": "basic", "cost": 1, "value": 5, "description": "방어를 5 얻습니다."},
]

const HAND_DISCARD_BLOCK := {
	"name": "버리기 방어 검사", "kind": "skill", "effect": "defend", "use_mode": "untargeted", "rarity": "basic",
	"cost": 1, "value": 8, "discard_cost": 1, "description": "버리기 1.\n방어를 8 얻습니다.",
}


static func deck() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for blueprint in CARDS:
		for copy in range(8):
			var card := blueprint.duplicate(true)
			card.id = result.size() + 1
			card.revealed = false
			result.append(card)
	return result
