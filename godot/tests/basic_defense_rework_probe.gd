extends SceneTree

const Catalog = preload("res://scripts/card_catalog.gd")
const Rules = preload("res://scripts/battle_rules.gd")
const Formatter = preload("res://scripts/card_description_formatter.gd")
const RunSave = preload("res://scripts/run_save.gd")

const REMOVED_BASIC_NAMES := ["개척 베기", "돌진", "맞받아치기", "반격", "선제 베기",
	"자와 컴퍼스", "기회 창출", "별의 장막"]


func _initialize() -> void:
	for name in REMOVED_BASIC_NAMES:
		assert(not Catalog.BASIC_CARDS.any(func(card): return card.name == name))
	var old_cards: Array = []
	for index in range(REMOVED_BASIC_NAMES.size()):
		old_cards.append({"id": index + 1, "name": REMOVED_BASIC_NAMES[index], "rarity": "basic", "effect": "strike"})
	var saved := {"deck": old_cards.duplicate(true), "inventory_cards": old_cards.duplicate(true),
		"owned_decks": [{"id": "starter", "cards": old_cards.duplicate(true)}],
		"floor_cards": old_cards.map(func(card): return {"card": card.duplicate(true)})}
	RunSave._remove_retired_cards(saved)
	assert(saved.deck.is_empty() and saved.inventory_cards.is_empty())
	assert(saved.owned_decks[0].cards.is_empty() and saved.floor_cards.is_empty())
	var renamed := {"길 트기": "베기", "연속 베기": "기초 연격", "몸 사리기": "수비", "자세 정비": "회피"}
	for old_name in renamed:
		var card := {"id": 100, "rarity": "basic", "name": old_name}
		RunSave._update_saved_cards({"deck": [card]})
		assert(card.name == renamed[old_name] and card.id == 100)
		if card.name == "수비":
			var state := Rules.start_battle([], 70, {"name": "target", "hp": 100, "actions": [{"damage": 0}]}, 70)
			state.hand = [card]
			var after := Rules.play_card(state, card.id)
			assert(after.energy == 2 and after.hand.is_empty() and after.player_block == 6)
			assert(Formatter.format(card) == "방어를 6 얻습니다.")
	var dodge := {"id": 101, "rarity": "basic", "name": "회피", "effect": "star_guard", "cost": 1, "value": 4}
	RunSave._update_saved_cards({"deck": [dodge]})
	assert(dodge.effect == "defend" and dodge.cost == 0 and dodge.value == 3)
	print("PASS: retired cards, starter name migration and defense")
	quit()
