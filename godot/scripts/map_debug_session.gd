extends RefCounted

const ALL_DECK_ID := "debug-all-cards"
const STICKER_DECK_ID := "debug-sticker-catalog"

var active := false
var previous_active_deck_id := ""


static func is_temporary_deck(deck_id: String) -> bool:
	return deck_id in [ALL_DECK_ID, STICKER_DECK_ID]


func enter(state: Dictionary) -> Dictionary:
	if active:
		return state
	var next := state.duplicate()
	previous_active_deck_id = str(state.get("active_deck_id", ""))
	active = true
	return next


func leave(state: Dictionary) -> Dictionary:
	if not active:
		return state
	var next := state.duplicate()
	var decks: Array = []
	var selected: Dictionary = {}
	for owned in state.get("owned_decks", []):
		if is_temporary_deck(str(owned.get("id", ""))):
			continue
		decks.append(owned)
		if str(owned.get("id", "")) == previous_active_deck_id:
			selected = owned
	if selected.is_empty() and not decks.is_empty():
		selected = decks[0]
	next["owned_decks"] = decks
	next["active_deck_id"] = str(selected.get("id", ""))
	next["deck"] = selected.get("cards", []).duplicate(true)
	active = false
	previous_active_deck_id = ""
	return next


func reset() -> void:
	active = false
	previous_active_deck_id = ""
