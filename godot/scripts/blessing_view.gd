extends RefCounted

const Catalog = preload("res://scripts/blessing_catalog.gd")
const Fonts = preload("res://scripts/game_fonts.gd")
const Bindings = preload("res://scripts/tooltip_bindings.gd")
const INK := Color("#141b21")
const GOLD := Color("#e9c985")
const TINTS := [Color("#86e2c9"), Color("#94caff"), Color("#edb4ff")]
# The same sigil is used on the altar, comparison panel and persistent status badge.
# A–Y index a 5 by 5 grid.
const SIGILS := {
	"vigor": "WHBJOWKFBIH",
	"sight": "KGIOMKOMCW",
	"bag": "MFKPUYTONMIEGMC",
	"rush": "CEKOUE",
	"prepared": "CMUCWE",
	"spark": "KUYOK",
	"space": "AFPUTYOJEA",
	"pilgrim": "CGKQWSOICMW",
	"legacy": "UPMTX",
	"eye": "KCGIOQWK",
	"spirit": "CMQOW",
	"nebula": "GINEHMG",
	"lucky": "AEYUAM",
	"smuggle": "AHNWTIECM",
	"keys": "BAGLHBMSWXSY",
	"overload": "QTJMPGDCQ",
	"compact": "GNQWIGNC",
	"loaded": "GRSIHQC",
	"iron": "FAEOTWPKF",
	"awaken": "COKCGQC",
	"inertia": "CHMKRWTO",
	"future": "AKWECMW",
	"fortress": "AJUEC",
	"crown": "UFAKMCONEYU",
	"myopia": "LGCIMWR",
	"growth": "WCGMJEM",
	"mature": "KGCIOWK",
	"promise": "HNRSQH",
	"last": "BDXVB",
	"extreme": "CQWSEHC",
	"support": "EKNWYC",
	"exchange": "HJFHCEQXTQW",
	"falling": "CIKOPQWW",
	"defy": "CFBTKO",
	"icarus": "CKYUEC",
	"haste": "WPKADDMTOLW",
	"insight": "WCFMWTH",
	"reserve": "BCMWSIEK",
	"vision": "CUYECM",
	"holy": "CWMRHFKOJ",
	"ascend": "EUICWB",
	"auto_rule": "LQNSFP",
	"cradle": "FQWSJCM",
	"meteor": "EMKPUWRMJ",
	"auto_rare": "CIWKCO",
	"contract": "CMAGXK",
	"release": "HCKIEYWSMC",
	"fate": "CHSTUK",
	"whim": "RLIOTF",
	"wax": "NKWCOJ",
	"knowledge": "MUGIMSW",
	"ink": "CGKQWSOC",
	"void": "HNFCWJQ",
	"excerpt": "LCGKOUC",
	"ammo": "CKUWYOCM",
	"revelation": "ECHMKWUEM",
	"flight": "MWKAFGMEJOM",
	"freedom": "UKFGMJOYE",
	"eternity": "MFKQMITOM",
	"dual": "WPHCJRM",
	"pioneer": "CJPXFGC",
	"white": "YCUMKY",
	"alignment": "AEYUAMYCW",
	"absolute": "CWAEKYOUB",
	"laplace": "QCIWGMK",
	"armor": "UCMWEOH",
	"tome": "AMWEYWMUAK",
	"frenzy": "CIHSMRGKC",
	"curse": "KQCOWK",
	"jackpot": "AEWMO",
	"deadline": "AEUYA",
	"night": "DGFPUTYSMHD",
	"slow": "CWMOM",
}


static func glyph(canvas: CanvasItem, id: String, rect: Rect2, pedestal := false) -> void:
	var u := rect.size.x / 32.0
	var middle := rect.get_center()
	var tier := 0
	while tier < 2 and not Catalog.TIERS[tier].has(id):
		tier += 1
	var tint: Color = TINTS[tier]
	if pedestal:
		middle.y -= u * 3
		for i in 3:
			var origin := middle + Vector2(-10 - 2 * i, 8 + 3 * i) * u
			var step := Rect2(origin, Vector2(20 + 4 * i, 4) * u)
			canvas.draw_rect(step, Color("#414048"))
			canvas.draw_rect(step, Color("#18151b"), false, u)
			canvas.draw_line(origin + Vector2.ONE * u, origin + Vector2(19 + 4*i, 1) * u, GOLD, u)
	canvas.draw_circle(middle, u * 13, INK)
	canvas.draw_arc(middle, 12*u, 0, TAU, 8, GOLD, maxf(1, u), true)
	var points := PackedVector2Array()
	var code: String = SIGILS[id]
	for i in code.length():
		var cell := code.unicode_at(i) - 65
		points.append(middle + (Vector2(cell % 5, cell / 5) - Vector2(2, 2)) * 3.35 * u)
	canvas.draw_polyline(points, tint, maxf(1.5, u * 1.7), true)
	canvas.draw_circle(points[0], 1.7 * u, Color.WHITE)


static func badges(container: Container, run: Dictionary) -> void:
	for id in run.get("blessings", []):
		if not Catalog.DATA.has(id) or id in Catalog.INSTANT:
			continue
		if id == "mature" and not run.has("mature_region") or id == "promise" and not run.has("promise_region"):
			continue
		var icon := Control.new()
		icon.name = "Blessing_" + id
		icon.custom_minimum_size = Vector2(42, 42)
		icon.mouse_filter = Control.MOUSE_FILTER_PASS
		container.add_child(icon)
		icon.draw.connect(glyph.bind(icon, id, Rect2(0, 0, 42, 42)))
		var desc: String = Catalog.DATA[id][1]
		var count := 0
		if id == "crown":
			count = run.get("crown_level", 0)
		if id == "mature":
			count = run.mature_region - int(run.get("blessing_region", run.get("blessing_gateway", 1)))
		if count > 0:
			var number := Label.new()
			number.mouse_filter = Control.MOUSE_FILTER_IGNORE
			number.text = str(count)
			number.position = Vector2(30, 22)
			number.add_theme_constant_override("outline_size", 5)
			icon.add_child(number)
		Bindings.bind_status(icon, Catalog.DATA[id][0], desc)


static func nearby(world: Dictionary, pos: Vector2i) -> bool:
	for tile: Vector2i in world.get("blessing_altars", {}):
		if (pos - tile).length_squared() <= 2:
			return true
	return false


static func comparison(surface: Control, run: Dictionary) -> void:
	if not nearby(run.map, run.position):
		return
	var panel := VBoxContainer.new()
	panel.name = "BlessingChoices"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.offset_left = 20
	panel.offset_right = 20
	panel.add_theme_constant_override("separation", 5)
	surface.add_child(panel)
	var altars: Dictionary = run.map.blessing_altars
	var bundled : bool = run.get("promise_region", -1) == run.blessing_gateway
	for tile in altars:
		var id: String = altars[tile]
		var row := PanelContainer.new()
		row.set_meta("tile", tile)
		row.set_meta("bundle", bundled)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.055, 0.078, 0.10, 0.96)
		box.border_color = Color("#79694d")
		box.set_border_width_all(1)
		box.set_corner_radius_all(5)
		box.set_content_margin_all(10)
		row.add_theme_stylebox_override("panel", box)
		panel.add_child(row)
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(line)
		var icon := Control.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.custom_minimum_size = Vector2(44, 44)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.draw.connect(glyph.bind(icon, id, Rect2(0, 0, 44, 44)))
		line.add_child(icon)
		var words := VBoxContainer.new()
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(words)
		for part in 2:
			var label := Label.new()
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.custom_minimum_size.x = clampf(surface.get_viewport_rect().size.x * 0.31 - 70, 165, 320)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.text = Catalog.DATA[id][part]
			if bundled and part == 0:
				label.text += "  ·  약속"
			label.add_theme_font_override("font", Fonts.make(800 if part == 0 else 500))
			label.add_theme_font_size_override("font_size", 18 if part == 0 else 16)
			label.add_theme_color_override("font_color", GOLD if part == 0 else Color("#eee8db"))
			words.add_child(label)


static func highlight(surface: Control, tile: Vector2i) -> void:
	if not is_instance_valid(surface):
		return
	var panel := surface.get_node_or_null("BlessingChoices")
	if panel:
		for row in panel.get_children():
			var lit: bool = tile.x >= 0 and (tile == row.get_meta("tile") or row.get_meta("bundle"))
			row.get_theme_stylebox("panel").border_color = GOLD if lit else Color("#79694d")
