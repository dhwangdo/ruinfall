extends RefCounted

const PRETENDARD: FontFile = preload("res://assets/fonts/PretendardVariable.woff2")

static var _cache: Dictionary = {}
static var _weight_axis := -1


static func make(weight: float = 400.0) -> FontVariation:
	var cached: Variant = _cache.get(weight)
	if cached != null:
		return cached
	if _weight_axis < 0:
		_weight_axis = TextServerManager.get_primary_interface().name_to_tag("wght")
	var font := FontVariation.new()
	font.base_font = PRETENDARD
	font.variation_opentype = {_weight_axis: weight}
	_cache[weight] = font
	return font
