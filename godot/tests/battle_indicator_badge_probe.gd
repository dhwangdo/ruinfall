extends SceneTree

const Badge = preload("res://scripts/battle_indicator_badge.gd")
const TooltipBindings = preload("res://scripts/tooltip_bindings.gd")
const CardCatalog = preload("res://scripts/card_catalog.gd")
const CardKeywords = preload("res://scripts/card_keywords.gd")
const RoleMark = preload("res://scripts/card_role_mark.gd")
const Editions = preload("res://scripts/deck_editions.gd")


func _initialize() -> void:
	var examples := [
		Badge.status("취약 2", "받는 피해 증가"),
		Badge.status("힘 2", "공격 피해 증가"),
		{"id": "edition_sharpLight", "category": "edition", "text": "날카로운 빛",
			"tooltip_kind": "edition", "edition_id": "sharpLight"},
		{"id": "rule", "category": "rule", "text": "등대지기",
			"tooltip_kind": "card", "card": {"name": "등대지기", "description": "룰 효과"}},
		Badge.status("거미줄", "솔리테어 행동에 반응", true),
		Badge.status("행동 불가 1", "행동을 건너뜁니다", true),
		Badge.status("힘 -2", "공격 피해 감소"),
	]
	for indicator in examples:
		var badge := Badge.create(indicator)
		var expected_children := 2 if indicator.has("number") and indicator["number"] != "" else 1
		if badge is PanelContainer or badge.get_child_count() != expected_children:
			push_error("Indicator still contains a box or text: %s" % indicator)
			quit(1)
			return
		var icon := badge.get_child(0) as TextureRect
		if icon == null or icon.size.x < 32:
			push_error("Indicator icon is too small: %s" % indicator)
			quit(1)
			return
		if badge.get_meta(TooltipBindings.KIND_META, "") == "":
			push_error("Indicator tooltip missing: %s" % indicator)
			quit(1)
			return
		if str(indicator.get("category", "")) == "edition":
			assert(icon.texture == Badge.ICONS.edition_sharpLight)
			assert(icon.size == Vector2(36, 36) and icon.position == Vector2.ZERO)
		if str(indicator.get("category", "")) == "debuff" \
				and badge.get_meta(TooltipBindings.KIND_META, "") != "debuff":
			push_error("Debuff tooltip is not purple: %s" % indicator)
			quit(1)
			return
		if str(indicator.get("category", "")) != "debuff" \
				and badge.get_meta(TooltipBindings.KIND_META, "") == "debuff":
			push_error("Non-core status has a purple tooltip: %s" % indicator)
			quit(1)
			return
		badge.free()
	for enemy in [false, true]:
		for text in ["취약 2", "약화 1", "부식 1", "마비 1", "혼란 1"]:
			var badge := Badge.create(Badge.status(text, "디버프", enemy))
			assert(not badge.has_node("DebuffAura"))
			var image: Image = badge.get_child(0).texture.get_image()
			assert(image.get_pixel(5, 3).is_equal_approx(Color("#ff516b")), text)
			assert(not image.get_pixel(1, 8).is_equal_approx(Color("#ff516b")), text)
			badge.free()
	assert(Badge.status("신규 효과 2", "").id == "placeholder_buff")
	for category in ["buff", "debuff"]:
		var placeholder: String = "placeholder_" + category
		var badge := Badge.create({"id": "missing_icon", "category": category, "title": "신규 효과", "number": "2"})
		assert(badge.get_child(0).texture == Badge.ICONS[placeholder])
		assert(badge.get_meta(TooltipBindings.PAYLOAD_META).icon_id == placeholder)
		assert(badge.get_child(-1).text == "2")
		badge.free()
	assert(Badge.ICONS.rule.get_image().get_pixel(18, 7).is_equal_approx(Color("#ce9aff")))
	var rule_icons := {}
	for card in CardCatalog.SPECIAL_CARDS + CardCatalog.RARE_CARDS + CardCatalog.LEGENDARY_CARDS:
		if not card.get("rule", false):
			continue
		var badge := Badge.create({"id": "rule", "category": "rule", "tooltip_kind": "card", "card": card})
		var texture: Texture2D = badge.get_child(0).texture
		var icon_id: String = badge.get_meta(TooltipBindings.PAYLOAD_META).icon_id
		assert(icon_id == "rule_" + card.effect, card.name)
		assert(texture.resource_path == "res://assets/ui/status/%s.svg" % icon_id)
		assert(not rule_icons.has(texture), card.name)
		rule_icons[texture] = true
		badge.free()
	for prefix in Badge.ENEMY_TRAITS:
		var indicator := Badge.status(prefix + " 2", "", true)
		assert(indicator.id == Badge.ENEMY_TRAITS[prefix] and Badge.ICONS.has(indicator.id))
		assert(not indicator.id.begins_with("placeholder_"), prefix)
	for text in ["힘 2", "강인함 3", "다음 카드 ×2", "다음 공격 ×2", "다음 공격 피해 ×2"]:
		var id: String = Badge.status(text, "").id
		assert(id != "placeholder_buff" and Badge.ICONS.has(id))
	for edition in Editions.PERSISTENT_BATTLE_IDS:
		var badge := Badge.create({"category": "edition", "edition_id": edition, "tooltip_kind": "edition"})
		assert(badge.get_child(0).texture == Badge.ICONS["edition_" + edition])
		badge.free()
	var radiance := CardCatalog.create_radiance_card(1)
	for edition in ["quickHammer", "gambit", "sunkenLegend", "metallurgy", "giant", "fantastic", "freeEdit", "royal"]:
		assert(not Editions.PERSISTENT_BATTLE_IDS.has(edition))
	assert(not Editions.PERSISTENT_BATTLE_IDS.has("prism"))
	for edition in ["firstSolitaire", "sharpLight", "cycle", "riggedDice", "polarization"]:
		assert(Editions.PERSISTENT_BATTLE_IDS.has(edition))
	var block := Badge.create(Badge.status("방어 6", "", true))
	assert(block.get_child(-1).get_theme_color("font_color") == RoleMark.DEFENSE)
	block.free()
	if not CardKeywords.plain_text(radiance.description).contains("이번 턴 동안 광채의 피해량이 4 증가"):
		push_error("Radiance stacking explanation missing")
		quit(1)
		return
	print("Battle indicator badge probe passed")
	quit()
