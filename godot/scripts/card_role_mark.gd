extends RefCounted

const EventArt = preload("res://scripts/event_card_art.gd")
const PERMANENT := Color("#892b48")
const TOKEN := Color("#1a6560")
const DEFENSE := Color("#68bef5")

const FRAME_COLOR := Color("#555555")
const FRAME_WIDTH := 3
const COST_INK := Color("#fff8ed")

# Both sizes use the same cost blocks and rules, in CardUse.Role order.
const COST_COLORS := [Color("#a64230"), Color("#326c90"), Color("#94651d"), Color("#6c4b81")]
const COLORS := [Color("#b73f2f"), Color("#236f9f"), Color("#b57c15"), Color("#794da0")]


static func shows_on(card: Dictionary) -> bool:
	return card.get("rarity", "") in ["starter", "basic", "special"] and not EventArt.applies_to(card)


static func is_native_token(card: Dictionary) -> bool:
	return card.get("rarity", "") == "status" and bool(card.get("token", false))


# These families use their own ink instead of the attack/defense/skill/rule colors.
static func family_ink(card: Dictionary) -> Color:
	if EventArt.applies_to(card):
		return EventArt.BAND
	if card.get("rarity") == "permanent":
		return PERMANENT
	if is_native_token(card):
		return TOKEN
	return Color.TRANSPARENT


static func uses_tile(card: Dictionary) -> bool:
	return shows_on(card) or family_ink(card) != Color.TRANSPARENT
