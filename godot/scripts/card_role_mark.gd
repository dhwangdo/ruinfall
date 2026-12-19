extends RefCounted

const CardUse = preload("res://scripts/card_use.gd")
const EventArt = preload("res://scripts/event_card_art.gd")
const PERMANENT := Color("#59282b")
const TOKEN := Color("#1a6560")
const DEFENSE := Color("#68bef5")

const COST_INK := Color("#fff8ed")

# Keep CardUse.Role indices for ordinary cards. Extra prints are visual only.
enum Arc { NONE = -1, EVENT = CardUse.Role.RULE + 1, PERMANENT, TOKEN }
const COST_COLORS := [Color("#a64230"), Color("#326c90"), Color("#94651d"), Color("#6c4b81")]
const FRAMES := [
	preload("res://assets/cards/frames/attack.png"),
	preload("res://assets/cards/frames/defense.png"),
	preload("res://assets/cards/frames/skill.png"),
	preload("res://assets/cards/frames/rule.png"),
	preload("res://assets/cards/frames/event.png"),
	preload("res://assets/cards/frames/permanent.png"),
	preload("res://assets/cards/frames/token.png"),
]
const SMALL_FRAMES := [
	preload("res://assets/cards/frames/attack_small.png"),
	preload("res://assets/cards/frames/defense_small.png"),
	preload("res://assets/cards/frames/skill_small.png"),
	preload("res://assets/cards/frames/rule_small.png"),
	preload("res://assets/cards/frames/event_small.png"),
	preload("res://assets/cards/frames/permanent_small.png"),
	preload("res://assets/cards/frames/token_small.png"),
]
const COSTS = preload("res://assets/cards/frames/costs.png")
const COST_CENTER := Vector2(17.5, 22.5)
const GLYPH_SIZE := Vector2(20, 24)


static func cost_ink(arc: int) -> Color:
	match arc:
		Arc.EVENT: return EventArt.BAND
		Arc.PERMANENT: return PERMANENT
		Arc.TOKEN: return TOKEN
		Arc.NONE: return Color.TRANSPARENT
		_: return COST_COLORS[arc].darkened(0.1)


static func draw_cost(canvas: CanvasItem, arc: int, value: String) -> void:
	# Draw in the frame's own transform, including when rotating a hand or drag copy.
	var factor := minf(1.0, 1.6 / maxi(1, value.length()))
	var step := 13.0 * factor
	# Atlas cell centers are offset by half a design pixel for a sharp 1:1 draw.
	var origin := COST_CENTER - (GLYPH_SIZE + Vector2.ONE) * 0.5 * factor
	origin.x -= step * (value.length() - 1) * 0.5
	for i in value.length():
		var digit := int(value[i]) if value[i].is_valid_int() else 10
		canvas.draw_texture_rect_region(COSTS, Rect2(origin, GLYPH_SIZE * factor),
			Rect2(80 * digit, 0, 80, 96), cost_ink(arc))
		origin.x += step


static func is_native_token(card: Dictionary) -> bool:
	return card.get("rarity", "") == "status" and bool(card.get("token", false))


static func arc_for(card: Dictionary) -> int:
	# Event illustrations take precedence, including permanent keys.
	if EventArt.applies_to(card):
		return Arc.EVENT
	if card.get("rarity") == "permanent":
		return Arc.PERMANENT
	if is_native_token(card):
		return Arc.TOKEN
	if card.get("rarity", "") in ["starter", "basic", "common"]:
		return CardUse.role(card)
	return Arc.NONE
