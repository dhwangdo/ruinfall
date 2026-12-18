extends RefCounted

const PAPER := Color("#10162e")
const FRAME := Color("#8895c8")
const TITLE := Color("#ffda83")
const COST := Color("#d0dafe")
const TEXT := Color("#f3f3f7")
const SKIES := {
	"leo": preload("res://assets/cards/legendary/leo.svg"),
	"horologium": preload("res://assets/cards/legendary/horologium.svg"),
	"phoenix": preload("res://assets/cards/legendary/phoenix.svg"),
	"taurus": preload("res://assets/cards/legendary/taurus.svg"),
	"virgo": preload("res://assets/cards/legendary/virgo.svg"),
	"eridanus": preload("res://assets/cards/legendary/eridanus.svg"),
	"crux": preload("res://assets/cards/legendary/crux.svg"),
	"vela": preload("res://assets/cards/legendary/vela.svg"),
}


static func texture_for(card: Dictionary) -> Texture2D:
	if card.get("rarity", "") != "legendary":
		return null
	return SKIES.get(card.get("effect", ""), SKIES["eridanus"])
