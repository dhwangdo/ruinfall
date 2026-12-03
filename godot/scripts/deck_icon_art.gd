extends RefCounted

const NORMAL = preload("res://assets/ui/dcss/misc_deck.png")
const RARE = preload("res://assets/ui/dcss/misc_deck_rare.png")
const PALETTE = preload("res://shaders/deck_palette.gdshader")
const DECK_COLOR := Color("#db8a3d")


static func floor_rect(cell: Rect2) -> Rect2:
	return Rect2(cell.get_center() - cell.size * 0.36, cell.size * 0.72)


static func palette_material(color: Color = DECK_COLOR) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = PALETTE
	result.set_shader_parameter("cover_color", color)
	return result
