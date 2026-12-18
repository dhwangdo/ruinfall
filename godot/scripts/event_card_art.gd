extends RefCounted

const BAND := Color("#254567")
const PAPER := Color("#f2f2ed")
const INK := Color("#204569", 0.175)

# Visual classification only. Existing saves and deck rules keep their original rarity.
const ILLUSTRATIONS := {
	"gate_key": preload("res://assets/cards/event/gate_key.svg"),
	"god_heart": preload("res://assets/cards/event/god_heart.svg"),
	"true_discard": preload("res://assets/cards/event/true_discard.svg"),
	"egg": preload("res://assets/cards/event/egg.svg"),
	"hunting_journal": preload("res://assets/cards/event/hunting_journal.svg"),
	"play_script": preload("res://assets/cards/event/play_script.svg"),
	"genius_invention": preload("res://assets/cards/event/genius_invention.svg"),
	"smuggle": preload("res://assets/cards/event/smuggle.svg"),
	"kaleidoscope": preload("res://assets/cards/event/kaleidoscope.svg"),
}

static func applies_to(card: Dictionary) -> bool:
	return ILLUSTRATIONS.has(card.get("effect", ""))
