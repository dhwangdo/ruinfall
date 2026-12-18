extends Control

const Fonts = preload("res://scripts/game_fonts.gd")
const Icons = preload("res://scripts/battle_indicator_badge.gd").ICONS
const OUTLINE := Color("#061012")
const ATTACK := Color("#ff8778")
const BUFF := Color("#83ffd0")
const HARM := Color("#ffac99")
const SPECIAL := Color("#ffe193")
const DAMAGE_SIZE := 26
const COUNT_SIZE := 20
const BLADE := [
	Vector2(25, 4), Vector2(24, 11), Vector2(12, 21), Vector2(16, 25),
	Vector2(14, 27), Vector2(9, 23), Vector2(4, 29), Vector2(1, 26),
	Vector2(7, 21), Vector2(3, 16), Vector2(5, 14), Vector2(9, 18), Vector2(18, 5),
]

var has_attack := false
var has_block := false
var damage := 0
var hits := 1
var consumed_hits := 0
var effects: Array[Effect] = []
var portrait_scale := 1.0
var count_x := 0.0


func configure(enemy: Dictionary, state: Dictionary) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var actions: Array = enemy.get("actions", [])
	var action: Dictionary = actions[clampi(int(enemy.get("action_index", 0)), 0, actions.size() - 1)] if not actions.is_empty() else {}
	hits = maxi(1, int(action.get("hits", 1)))
	has_attack = not bool(enemy.get("stunned", false)) and int(action.get("damage", 0)) > 0
	has_block = not bool(enemy.get("stunned", false)) and int(action.get("block_gain", 0)) > 0
	damage = maxi(0, int(state.get("enemy_attack", 0)) / hits) if has_attack else 0
	effects = _effects(action, enemy)
	if int(enemy.get("sleep", 0)) > 0:
		effects.push_front(Effect.new("잠", str(enemy.sleep), null, SPECIAL))
	if state.get("blessings", []).has("slow") and int(state.turn) % 2 == 1:
		effects.push_front(Effect.new("다음 턴", "", null, SPECIAL))
	count_x = 30.0 + Fonts.make(800).get_string_size(str(damage), HORIZONTAL_ALIGNMENT_LEFT, -1, DAMAGE_SIZE).x
	var width := count_x
	if hits > 1:
		width += 4.0 + Fonts.make(650).get_string_size("× %d" % hits, HORIZONTAL_ALIGNMENT_LEFT, -1, COUNT_SIZE).x
	custom_minimum_size = Vector2(width, 34) * portrait_scale if has_attack else Vector2.ZERO
	visible = has_attack
	size = custom_minimum_size
	queue_redraw()


func set_consumed_hits(count: int) -> void:
	consumed_hits = clampi(count, 0, hits)
	visible = has_attack and consumed_hits < hits
	queue_redraw()


# Keep the original wording for step matching, independent of the visual columns.
class Effect:
	var title: String
	var amount: String
	var suffix: String
	var icon: Texture2D
	var tint: Color

	func _init(label: String, value: String, texture: Texture2D, color: Color, ending := "") -> void:
		title = label
		amount = value
		icon = texture
		tint = color
		suffix = ending

	func text() -> String:
		return title + (" " + amount if amount else "") + (" " + suffix if suffix else "")


static func description(action: Dictionary, enemy: Dictionary) -> String:
	var parts: Array[String] = []
	for effect in _effects(action, enemy):
		parts.append(effect.text())
	return " · ".join(parts)


static func _effects(action: Dictionary, enemy: Dictionary) -> Array[Effect]:
	var parts: Array[Effect] = []
	if bool(enemy.get("stunned", false)):
		parts.append(Effect.new("행동 취소", "", Icons.stunned, SPECIAL))
		return parts
	if action.get("twin_rest", false):
		parts.append(Effect.new("교대 대기", "", Icons.twin_sovereigns, SPECIAL))
		return parts
	for key in ["strength_gain", "boon_gain", "block_gain", "heal_gain", "strength_loss", "agility_loss",
			"weak_gain", "vulnerable_gain", "powder_gain", "soil_count", "rock_count", "discard_count"]:
		var count := int(action.get(key, 0))
		if key == "rock_count" and not bool(enemy.get("first_action_completed", false)):
			count = int(action.get("first_action_rock_count", count))
		if count == 0:
			continue
		match key:
			"strength_gain": parts.append(Effect.new("힘", "+%d" % count, Icons.strength, BUFF))
			"boon_gain": parts.append(Effect.new("가호", "+%d" % count, Icons.boon, SPECIAL))
			"block_gain": parts.append(Effect.new("방어", "+%d" % count, Icons.shield, Color("#9bdbff")))
			"heal_gain": parts.append(Effect.new("체력", "+%d" % count, preload("res://assets/ui/intent/heal.svg"), BUFF))
			"strength_loss": parts.append(Effect.new("플레이어 힘", str(count), Icons.strength, HARM, "감소"))
			"agility_loss": parts.append(Effect.new("플레이어 강인함", str(count), Icons.fortitude, HARM, "감소"))
			"weak_gain": parts.append(Effect.new("자신에게 약화", str(count), Icons.weak, SPECIAL))
			"vulnerable_gain": parts.append(Effect.new("자신에게 취약", str(count), Icons.vulnerable, SPECIAL))
			"powder_gain": parts.append(Effect.new("화약", "+%d" % count, Icons.powder, SPECIAL))
			"soil_count": parts.append(Effect.new("모든 파일에 흙", "%d장" % count, null, SPECIAL))
			"rock_count": parts.append(Effect.new("모든 파일에 바위", "%d장" % count, null, SPECIAL))
			"discard_count": parts.append(Effect.new("버리기", str(count), Icons.gnaw, SPECIAL))
	for kind in ["weak", "vulnerable", "corrosion", "paralysis", "confusion"]:
		var amount := int(action.get("player_" + kind + "_gain", action.get("next_turn_player_" + kind + "_gain", 0)))
		if amount > 0:
			var label: String = preload("res://scripts/battle_status_rules.gd").LABELS[kind]
			parts.append(Effect.new(label, str(amount), Icons[kind], HARM, "부여"))
	var slime_count := int(action.get("toxic_slime_count", 0))
	if slime_count > 0:
		parts.append(Effect.new("유독성 점액", "%d장" % slime_count, Icons.slime, HARM, "추가"))
	if action.has("team_strength_gain"):
		parts.append(Effect.new("자신과 동료 힘", "+%d" % action.team_strength_gain, Icons.strength, BUFF))
	if action.get("summon") == "mirage":
		parts.append(Effect.new("분신 보충", "", preload("res://assets/ui/intent/summon.svg"), SPECIAL))
	elif action.has("summon"):
		parts.append(Effect.new("소환", "", preload("res://assets/ui/intent/summon.svg"), SPECIAL))
	return parts


func _draw() -> void:
	if not has_attack or consumed_hits >= hits:
		return
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * portrait_scale)
	draw_polyline(BLADE + [BLADE[0]], OUTLINE, 3.0, true)
	draw_colored_polygon(BLADE, ATTACK)
	_draw_number(Fonts.make(800), Vector2(30, 26), str(damage), DAMAGE_SIZE)
	if hits > 1:
		_draw_number(Fonts.make(650), Vector2(count_x + 4, 25), "× %d" % (hits - consumed_hits), COUNT_SIZE)


func _draw_number(font: Font, at: Vector2, value: String, font_size: int) -> void:
	draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, OUTLINE)
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ATTACK)
