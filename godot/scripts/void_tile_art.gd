extends RefCounted
class_name PortVoidTileArt

const TILE_PX := 32
const LIT_REGIONS := [1, 2, 3, 4, 5, 6]
const BOSS_TILE_COLOR := Color("#713ca7")
const ATLAS_PAD := 1
const ATLAS_STRIDE := TILE_PX + ATLAS_PAD * 2 # 34px padded slot -> 1px clamped border eliminates UV bleed
const ATLAS_COLS := 30 # 30 * 34 = 1020 <= 1024px width
const ATLAS_WIDTH := 1024
const ATLAS_INIT_HEIGHT := 512 # 15 rows * 30 cols = 450 slots (~2 MB VRAM per region, max unique/region ~280)
const FACE_H := 12 # 2.5D vertical front cliff height in pixels (y = 20..31 on south-facing walls)
const FACE_TOP := TILE_PX - FACE_H # 20

const FLOOR_BUCKET_VARIANTS := [7, 7, 7, 0, 0, 3, 3, 5, 5, 1, 1, 2, 2, 4, 4, 6]
const FLOOR_TONE_SHIFTS := [0.0, -0.045, 0.035, -0.075]
const FLOOR_OB_TONE_SHIFTS := [0.0, -0.008, 0.012, -0.012]

# Depth of windblown sand along a wall. Both ends taper into the normal contact shadow.
const SAND_BANKS := [
	[0, 1, 2, 3, 5, 6, 7, 7, 7, 6, 6, 5, 4, 4, 4, 5, 5, 5, 5, 5, 4, 4, 3, 3, 3, 3, 2, 2, 1, 1, 0, 0],
	[0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 4, 5, 6, 6, 7, 7, 8, 8, 9, 9, 9, 9, 8, 8, 7, 5, 3, 2, 1, 1, 0, 0],
]

# Faint spore flecks on a few Colony slabs. Dots leave the stone unchanged.
const SPORE_FLECKS := [
	"......2..10",
	"..330..2",
	".23100....220",
	"..100..2..10",
	"....2",
	".210..330",
	"......100..2",
	"....2",
	"........21",
]
const SPORE_OPACITY := [0.39, 0.22, 0.28, 0.51]

# Decorate the existing atlas variants. Dots preserve the masonry underneath.
const IRON := [Color("#110f12"), Color("#3c241c"), Color("#753c25"), Color("#995033"), Color("#ac8566")]
const RUSTED_RING := [
	"...0000",
	"..042210",
	"..030110",
	"..00200",
	".0433320",
	"04000.020",
	"030...010",
	"020...020",
	".0200030",
	"..12210",
	"...000",
]
const RUSTED_CHAIN := [
	".0000.................0000",
	"043210...............043210",
	"032010...............020210",
	".00220..............03200",
	"..04020............03020",
	"...012030........030120",
	"....004020......040200",
	"......0130043200220",
	".......00330002300",
	".........0123200",
	"..........0000",
]
const TISSUE := [Color("#210e1b"), Color("#481425"), Color("#792239"), Color("#9a3346"), Color("#ba5456")]
const WALL_VEINS := [
	"..........1",
	"....1......21......1",
	".....212...321....21",
	".......131132110021.....21",
	".........343323321...1231",
	".....122221231002343221",
	"..13210...320....12001121",
	".210.....231.....12.....1",
	"1.....123110......21",
	".......21.1........1",
	"......1....1",
]
const WALL_GROWTH := [
	".............1....1",
	"..1......11221...21",
	"...11...2343321.12",
	"....12213433221221..12",
	".....1323222113343221",
	"...12332111102332221...1",
	"13221012000001221112321",
	".10...21...110001...12321",
	"......1...12....1.....121",
	".....21...1......1......1",
	".....1...1",
]

# Hairline fractures have a dark edge and a broken glint on the lower lip.
const ICE_FISSURE := [
	".......................2",
	"......................02",
	"....................002",
	"...................031",
	"...................02",
	".......2..........02",
	"........01......003",
	"..........0000.031",
	"............0302",
	".............02",
	"...........003",
	"..........031",
	".......0002",
	"......03102",
	".....02...0",
	".....0....02",
	"...002....02",
	"..02.......1",
	".1.........0",
	"............1",
]
const ICE_FORK := [
	"................1",
	"1..............01",
	".002...........0",
	"...01........001",
	"....002......02......1",
	"......000...02....001",
	"........3000030000",
	"..........302.3",
	"..........02",
	"........003",
	".......03",
	".......0",
	"......1",
]

# Partial carvings, worn through to bare stone in places.
const TOMB_WINGS := [
	".........1",
	"........0.0",
	"1......0...1.....0",
	".00....1...0...00",
	"..2001..0.0..102",
	"..1..00..0..00",
	"...00.20.0.0..01",
	".....01..0..00",
	"......20.0.02",
	"........1.0",
	".........0",
	".........0",
	".........1",
]
const TOMB_ARCH := [
	"......10001",
	"....00.....0",
	"...0.20001..0",
	"..0..0...20..1",
	"..1.0.....0",
	"....0..1..1..0",
	"..0....0.....0",
	"..0....0..0..1",
	"..0.1..0..0",
	"....0..0..1",
	".......1.....0",
	"1000.10000..001",
	"..22..2..22",
]

# 8 asymmetric ancient masonry courses for 2.5D south-facing walls (varied stone widths, staggered joints, course heights).
const WALL_UPPER_JOINTS := [
	[9, 23],
	[6, 17, 27],
	[12, 25],
	[5, 19],
	[10, 21, 28],
	[7, 22],
	[14, 26],
	[4, 15, 25],
]
const WALL_LOWER_JOINTS := [
	[4, 15, 27],
	[11, 22],
	[6, 18, 29],
	[12, 25],
	[5, 15, 24],
	[13, 27],
	[8, 19],
	[10, 21],
]
const WALL_COURSE_Y := [
	[5, 6, 5],
	[6, 5, 6, 5],
	[4, 5, 6],
	[6, 5, 5],
	[5, 4, 6, 5],
	[6, 6, 5],
	[5, 6, 4],
	[4, 5, 5, 6],
]
const WALL_TOP_NOTCHES := [
	[6, 7, 21, 22],
	[3, 14, 15, 26],
	[10, 11, 24, 25],
	[4, 5, 18, 28],
	[8, 9, 19, 20, 29],
	[5, 13, 22, 23],
	[12, 13, 25, 26],
	[3, 4, 15, 23, 24],
]

# Jade crystals are baked into the wall atlas. Dots leave the stone underneath intact.
const SHOW_WALL_CRYSTALS := false
const CRYSTAL_COLORS := [
	Color("#0d203b"), Color("#155264"), Color("#278689"),
	Color("#42b498"), Color("#88e0bb"), Color("#d2f7d1"),
]
const TALL_CRYSTAL := [
	".........0..........",
	"........050.........",
	".......05410........",
	".......04410........",
	"......0454210.......",
	"......0443310...00..",
	".00...0433210..040..",
	".040..0433210.05410.",
	".0340.0332210043310.",
	".05330.33121043210..",
	"..0433032121033210..",
	"..034203212043210...",
	"...03220212032210...",
	"00.032201103211000..",
	"040.022012032104310.",
	".03201001102103210..",
	"..011102201102110...",
	"....00011111100.....",
]
const SMALL_CRYSTAL := [
	"....0.........",
	"...050........",
	"...0430...00..",
	"...04310.0410.",
	"00.0321005410.",
	"040033104320..",
	"032032103210..",
	".032021032000.",
	"..02101010310.",
	"...010011110..",
	"....000000....",
]

# 8 craggy, richly zigzagged fractured-bedrock silhouettes (32px wide, depth 3..11px):
# high contrast between sharp notches (3-4px) & hanging crags (9-11px) with mixed angles (0°/1:2/45°/2:1/90°).
const CHASM_DROP_PROFILES := [
	[6, 7, 9, 10, 9, 7, 5, 4, 4, 6, 8, 8, 10, 11, 10, 8, 6, 6, 6, 4, 4, 7, 9, 9, 8, 6, 5, 6, 8, 9, 7, 6],
	[8, 8, 4, 4, 6, 7, 5, 3, 4, 6, 7, 8, 10, 11, 10, 8, 5, 5, 7, 9, 9, 7, 6, 4, 5, 7, 8, 8, 6, 5, 7, 7],
	[7, 9, 9, 7, 5, 4, 6, 8, 8, 8, 6, 4, 3, 5, 7, 9, 10, 9, 7, 7, 5, 4, 4, 6, 8, 10, 9, 7, 5, 6, 7, 6],
	[7, 10, 11, 9, 5, 5, 7, 8, 8, 6, 6, 8, 9, 8, 7, 5, 3, 4, 6, 6, 8, 10, 10, 8, 5, 4, 6, 9, 9, 7, 5, 6],
	[6, 4, 4, 6, 7, 6, 4, 5, 8, 9, 9, 6, 6, 8, 10, 11, 10, 7, 5, 5, 7, 8, 7, 4, 4, 6, 8, 7, 5, 5, 7, 7],
	[7, 8, 10, 10, 8, 5, 4, 6, 7, 5, 3, 4, 7, 8, 8, 6, 5, 7, 9, 11, 11, 9, 6, 4, 4, 7, 8, 6, 5, 7, 8, 7],
	[8, 10, 10, 8, 6, 4, 4, 6, 6, 4, 3, 5, 7, 6, 5, 5, 8, 9, 10, 9, 7, 5, 5, 8, 9, 8, 6, 4, 6, 7, 7, 6],
	[6, 5, 7, 8, 6, 4, 4, 7, 9, 8, 6, 5, 3, 5, 7, 7, 5, 4, 6, 9, 10, 9, 7, 5, 6, 8, 8, 6, 4, 5, 7, 6],
]
# Primary long splits (3 variants) & mid-branching/forked cracks (3 variants); 2 variants have short cracks only.
const CHASM_DEEP_SPLITS := [
	# v0: downward fork splitting midway into left & right branches inside the 10-11px crag
	[[12, 0], [12, 1], [12, 2], [11, 3], [11, 4], [10, 5], [13, 3], [14, 4], [14, 5]],
	# v1: single long crooked split down the deep crag
	[[13, 0], [13, 1], [13, 2], [14, 3], [14, 4], [14, 5], [13, 6], [13, 7]],
	# v2: short cracks only
	[],
	# v3: asymmetric upward fork rising inside the 10px crag
	[[22, 8], [22, 7], [22, 6], [22, 5], [21, 4], [21, 3], [23, 4], [23, 3], [24, 2]],
	# v4: single long crooked split down the 11px peak
	[[15, 0], [15, 1], [15, 2], [16, 3], [16, 4], [15, 5], [15, 6], [15, 7]],
	# v5: deep rock crack branching sideways midway into a left fracture arm
	[[20, 1], [20, 2], [20, 3], [20, 4], [20, 5], [21, 6], [21, 7], [19, 4], [18, 5], [17, 5]],
	# v6: single long crooked split down the 10px crag
	[[18, 0], [18, 1], [19, 2], [19, 3], [19, 4], [18, 5], [18, 6]],
	# v7: short cracks only
	[],
]
# Short crisp cracks (2-3px: top notches, bottom-up chips, mid-body fractures) across all 8 variants.
const CHASM_SHORT_CRACKS := [
	[[3, 5], [3, 6], [4, 7], [22, 1], [22, 2], [23, 3], [28, 4], [29, 5]],
	[[2, 0], [2, 1], [2, 2], [19, 4], [20, 5], [20, 6], [26, 2], [27, 3]],
	[[8, 1], [8, 2], [9, 3], [16, 5], [16, 6], [15, 7], [25, 2], [25, 3], [26, 4]],
	[[2, 1], [2, 2], [3, 3], [12, 4], [12, 5], [13, 6], [28, 3], [28, 4]],
	[[9, 2], [9, 3], [10, 4], [21, 4], [21, 5], [22, 5], [26, 1], [26, 2]],
	[[3, 2], [3, 3], [2, 4], [13, 3], [14, 4], [26, 2], [26, 3]],
	[[2, 3], [2, 4], [3, 5], [12, 1], [12, 2], [24, 4], [24, 5], [25, 6]],
	[[8, 1], [8, 2], [9, 3], [20, 4], [20, 5], [21, 6], [26, 2], [26, 3], [25, 4]],
]

# Shattered Pixel Dungeon-inspired 4-tier elevation palettes:
# - Wall top/face: PALE BRIGHT stone (highest elevation, catches overhead light -> unmistakable vs chasm)
# - Floor slab:    MID-TONE rich biome stone (vivid region identity + high pop for white cards, gold & sprites)
# - Chasm abyss:   DEEP DARK tinted pit (drops below floor with ragged underbelly under BOTH floors & walls)
# - Void/Unseen:   PITCH BLACK (#050608)
const REGION_PALETTES := [
	# Region 0 (Bleached Entrance — neutral chalk-white stone and grey shadows)
	{
		"ink": Color("#101010"), "chasm": Color("#202020"),
		"floor": Color("#b8b8b8"), "floor_dark": Color("#929292"), "floor_hi": Color("#d1d1d1"),
		"wall_face": Color("#cacaca"), "wall_top": Color("#e5e5e5"), "wall_hi": Color("#fafafa"),
	},
	# Region 1 (Landing — ivory slabs and dark jade masonry)
	{
		"ink": Color("#091822"), "chasm": Color("#0c1c26"), "ledge": Color("#286368"),
		"floor": Color("#b8b5a3"), "floor_dark": Color("#8e9184"), "floor_hi": Color("#d2cab3"),
		"wall_face": Color("#214845"), "wall_top": Color("#447c70"), "wall_hi": Color("#a8cfac"),
	},
	# Region 2 (Rusted Prison — worn iron and warm torchlight)
	{
		"ink": Color("#110f13"), "chasm": Color("#0e121b"), "ledge": Color("#583a2b"),
		"floor": Color("#827a73"), "floor_dark": Color("#5e5854"), "floor_hi": Color("#a09586"),
		"wall_face": Color("#333339"), "wall_top": Color("#5d504a"), "wall_hi": Color("#ab734e"),
	},
	# Region 3 (Dry Sea — windblown sand and ochre sandstone)
	{
		"ink": Color("#302017"), "chasm": Color("#1c1513"), "ledge": Color("#865029"),
		"floor": Color("#dcae58"), "floor_dark": Color("#a46229"), "floor_hi": Color("#ffe4a0"),
		"wall_face": Color("#82512e"), "wall_top": Color("#ae703a"), "wall_hi": Color("#e5b86b"),
	},
	# Region 4 (Crystal Forest — cobalt ice and midnight-blue stone)
	{
		"ink": Color("#090f25"), "chasm": Color("#070d1d"), "ledge": Color("#253e75"),
		"floor": Color("#476cae"), "floor_dark": Color("#2d4785"), "floor_hi": Color("#7499ce"),
		"wall_face": Color("#1e2f53"), "wall_top": Color("#39528b"), "wall_hi": Color("#88b5eb"),
	},
	# Region 5 (Colony — dusty rose stone and wine-red shadows)
	{
		"ink": Color("#1b101b"), "chasm": Color("#130d18"), "ledge": Color("#722d49"),
		"floor": Color("#985b78"), "floor_dark": Color("#663b52"), "floor_hi": Color("#bc8195"),
		"wall_face": Color("#422332"), "wall_top": Color("#70374b"), "wall_hi": Color("#b96776"),
	},
	# Region 6 (Tomb of the Gods — ash violet stone)
	{
		"ink": Color("#0b0811"), "chasm": Color("#120e1a"), "ledge": Color("#41344f"),
		"floor": Color("#625275"), "floor_dark": Color("#403350"), "floor_hi": Color("#78668d"),
		"wall_face": Color("#9f8eb3"), "wall_top": Color("#c4b5d6"), "wall_hi": Color("#ddd2ed"),
	},
	# Region 7 (Abyssal Void — true pitch-black obsidian tiles framed by stark bone-silver walls)
	{
		"ink": Color("#010102"), "chasm": Color("#020204"),
		"floor": Color("#060709"), "floor_dark": Color("#020203"), "floor_hi": Color("#1d202b"),
		"wall_face": Color("#9ea4b2"), "wall_top": Color("#d4d8e2"), "wall_hi": Color("#eff2f9"),
	},
	# The gateway and Time Room keep the original unlit stone.
	{
		"ink": Color("#041b17"), "chasm": Color("#082c25"),
		"floor": Color("#a9cdb9"), "floor_dark": Color("#83ab94"), "floor_hi": Color("#bddbc9"),
		"wall_face": Color("#185b47"), "wall_top": Color("#36946b"), "wall_hi": Color("#83e6ad"),
	},
	{
		"ink": Color("#080a0e"), "chasm": Color("#0f141c"),
		"floor": Color("#5d6a7a"), "floor_dark": Color("#3b4552"), "floor_hi": Color("#758496"),
		"wall_face": Color("#99a7b8"), "wall_top": Color("#c4d1e0"), "wall_hi": Color("#dfe9f5"),
	},
]
const MINT_STONE := 8
const FORGED_IRON := 9
const UNLIT_PALETTES := {1: MINT_STONE, 2: FORGED_IRON}

static var _floor_cache: Dictionary = {}
static var _floor_shadow_cache: Dictionary = {}
static var _wall_cache: Dictionary = {}
static var _chasm_cache: Dictionary = {}
static var _chasm_ledge_overlay_cache: Dictionary = {}
static var _special_cache: Dictionary = {}
static var _fog_feather_cache: Dictionary = {}
static var _region_atlases: Dictionary = {}
static var _wall_template_cache: Dictionary = {}
static var _wall_pal_bytes_cache: Dictionary = {}


static func palette_for(region_index: int) -> Dictionary:
	var idx := region_index if region_index >= 0 and region_index < REGION_PALETTES.size() else 0
	return REGION_PALETTES[idx]


static func void_background_color() -> Color:
	return Color("#050608")


static func _pos_hash(position: Vector2i, salt: int = 0) -> int:
	var h := (((position.x + salt * 13) * 0x45d9f3b) & 0xffffffff) ^ (((position.y - salt * 29) * 0x119de1f3) & 0xffffffff)
	h = ((h ^ (h >> 16)) * 0x45d9f3b) & 0xffffffff
	return h ^ (h >> 16)


static func _canonical_wall_mask(floor_mask_8bit: int) -> int:
	var mask := floor_mask_8bit & 255
	# A diagonal neighbor can never shrink the Chebyshev distance d when either adjacent cardinal bit is already set.
	if (mask & 3) != 0:
		mask &= ~16 # N or E makes NE redundant
	if (mask & 6) != 0:
		mask &= ~32 # E or S makes SE redundant
	if (mask & 12) != 0:
		mask &= ~64 # S or W makes SW redundant
	if (mask & 9) != 0:
		mask &= ~128 # W or N makes NW redundant
	return mask


static func _canonical_chasm_mask(edge_mask: int) -> int:
	# Chasms render pure abyss except for the organic broken rock drop-off beneath north floor/rock ledges.
	return 1 if (edge_mask & 17) != 0 else 0


# --- Per-Region Padded Single-Texture Atlas (1 OpenGL draw call per entire region!) ---

static func _get_or_create_atlas(pal_idx: int) -> Dictionary:
	if _region_atlases.has(pal_idx):
		return _region_atlases[pal_idx]
	var img := Image.create(ATLAS_WIDTH, ATLAS_INIT_HEIGHT, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var atlas: Dictionary = {
		"image": img,
		"texture": null,
		"slots": {},
		"count": 0,
		"height": ATLAS_INIT_HEIGHT,
		"dirty": false,
		"size_changed": true,
	}
	_region_atlases[pal_idx] = atlas
	return atlas


static func _pack_tile_into_atlas(pal_idx: int, slot_key: int, tile_img: Image) -> Rect2:
	var atlas := _get_or_create_atlas(pal_idx)
	var slots: Dictionary = atlas["slots"]
	if slots.has(slot_key):
		return slots[slot_key]
	var idx: int = int(atlas["count"])
	var col := idx % ATLAS_COLS
	var row := idx / ATLAS_COLS
	var needed_h := (row + 1) * ATLAS_STRIDE
	var cur_h: int = int(atlas["height"])
	var img: Image = atlas["image"]
	if needed_h > cur_h:
		var next_h := cur_h * 2
		while next_h < needed_h:
			next_h *= 2
		var expanded := Image.create(ATLAS_WIDTH, next_h, false, Image.FORMAT_RGBA8)
		expanded.fill(Color(0.0, 0.0, 0.0, 0.0))
		expanded.blit_rect(img, Rect2i(0, 0, ATLAS_WIDTH, cur_h), Vector2i.ZERO)
		img = expanded
		atlas["image"] = img
		atlas["height"] = next_h
		atlas["size_changed"] = true
	var sx := col * ATLAS_STRIDE + ATLAS_PAD
	var sy := row * ATLAS_STRIDE + ATLAS_PAD
	img.blit_rect(tile_img, Rect2i(0, 0, TILE_PX, TILE_PX), Vector2i(sx, sy))
	# Extrude 1px edge border into the padding gutter to guarantee zero UV bleeding at any scale.
	img.blit_rect(tile_img, Rect2i(0, 0, TILE_PX, 1), Vector2i(sx, sy - 1))
	img.blit_rect(tile_img, Rect2i(0, TILE_PX - 1, TILE_PX, 1), Vector2i(sx, sy + TILE_PX))
	img.blit_rect(tile_img, Rect2i(0, 0, 1, TILE_PX), Vector2i(sx - 1, sy))
	img.blit_rect(tile_img, Rect2i(TILE_PX - 1, 0, 1, TILE_PX), Vector2i(sx + TILE_PX, sy))
	img.set_pixel(sx - 1, sy - 1, tile_img.get_pixel(0, 0))
	img.set_pixel(sx + TILE_PX, sy - 1, tile_img.get_pixel(TILE_PX - 1, 0))
	img.set_pixel(sx - 1, sy + TILE_PX, tile_img.get_pixel(0, TILE_PX - 1))
	img.set_pixel(sx + TILE_PX, sy + TILE_PX, tile_img.get_pixel(TILE_PX - 1, TILE_PX - 1))
	var rect := Rect2(float(sx), float(sy), float(TILE_PX), float(TILE_PX))
	slots[slot_key] = rect
	atlas["count"] = idx + 1
	atlas["dirty"] = true
	return rect


static func flush_region_atlas(region_index: int) -> ImageTexture:
	var pal_idx := region_index if region_index >= 0 and region_index < REGION_PALETTES.size() else 0
	var atlas := _get_or_create_atlas(pal_idx)
	var tex: ImageTexture = atlas["texture"]
	if tex == null or bool(atlas["size_changed"]):
		tex = ImageTexture.create_from_image(atlas["image"])
		atlas["texture"] = tex
		atlas["dirty"] = false
		atlas["size_changed"] = false
	elif bool(atlas["dirty"]):
		tex.update(atlas["image"])
		atlas["dirty"] = false
	return tex


static func get_region_atlas_texture(region_index: int) -> ImageTexture:
	return flush_region_atlas(region_index)


static func get_floor_atlas_rect(region_index: int, position: Vector2i = Vector2i.ZERO) -> Rect2:
	var pal_idx := region_index if region_index >= 0 and region_index < REGION_PALETTES.size() else 0
	var h := _pos_hash(position, 1)
	var variant: int = int(FLOOR_BUCKET_VARIANTS[h & 15])
	var tone_idx := (h >> 4) & 3
	var slot_key := 0x10000 | (variant << 2) | tone_idx
	var atlas := _get_or_create_atlas(pal_idx)
	var slots: Dictionary = atlas["slots"]
	if slots.has(slot_key):
		return slots[slot_key]
	var img := _build_floor_image(pal_idx, variant, tone_idx)
	return _pack_tile_into_atlas(pal_idx, slot_key, img)


static func get_floor_shadow_atlas_rect(region_index: int, wall_mask_8bit: int,
		position := Vector2i(-1, -1)) -> Rect2:
	var mask := wall_mask_8bit & 255
	if mask == 0:
		return Rect2()
	var pal_idx := region_index if region_index >= 0 and region_index < REGION_PALETTES.size() else 0
	# Adjacent slabs share a weathering patch. Never mark the edit-area threshold.
	var wear := 0
	if position.x >= 0 and mask < 16:
		if pal_idx == 3:
			wear = _pos_hash(position, 79) % 3
		elif _pos_hash(position / 2, 79) % 5 == 0:
			wear = 1 + (_pos_hash(position, 80) & 1)
	var slot_key := 0x20000 | (wear << 8) | mask
	var atlas := _get_or_create_atlas(pal_idx)
	var slots: Dictionary = atlas["slots"]
	if slots.has(slot_key):
		return slots[slot_key]
	var img := _build_floor_shadow_image(pal_idx, mask)
	if wear and pal_idx == 3:
		_draw_sand_drift(img, mask, wear)
	elif wear:
		_weather_edge(img, pal_idx, mask, wear)
	return _pack_tile_into_atlas(pal_idx, slot_key, img)


static func _draw_sand_drift(img: Image, mask: int, wear: int) -> void:
	var pal: Dictionary = REGION_PALETTES[3]
	var edge := mask & -mask
	var profile: Array = SAND_BANKS[wear - 1]
	var sunlit := Color(pal.floor_hi, 0.32)
	var shaded := Color(pal.floor_dark, 0.23)
	var lip := Color(pal.floor_dark, 0.38)
	for x in range(1, TILE_PX - 1):
		var h := _pos_hash(Vector2i(x, wear), 87)
		var depth: int = profile[x]
		for y in range(2, depth + 1):
			var p := Vector2i(x, y)
			match edge:
				2: p = Vector2i(TILE_PX - 1 - y, x)
				4: p = Vector2i(x, TILE_PX - 1 - y)
				8: p = Vector2i(y, x)
			var crest := y == depth - 1 and (h & 6) != 0
			img.set_pixelv(p, sunlit if crest else (lip if y == depth else shaded))


static func _weather_edge(img: Image, pal_idx: int, mask: int, wear: int) -> void:
	var palette: Dictionary = REGION_PALETTES[pal_idx]
	var stone: Color = palette.floor_dark
	var shade := stone.lerp(palette.ink, 0.46)
	var moss := stone.lerp(Color("#657e45"), 0.32 if pal_idx in [1, MINT_STONE] else 0.08)
	var edge := mask & -mask
	for x in range(2, 30):
		var h := _pos_hash(Vector2i(x, wear), 18)
		var depth := maxi(0, 5 - absi(x - (9 if wear == 1 else 22)) / 2) + (h & 1)
		for y in range(1, depth + 1):
			if ((h >> (y * 2)) & 3) == 0:
				continue
			var p := Vector2i(x, y)
			match edge:
				2: p = Vector2i(31 - y, x)
				4: p = Vector2i(x, 31 - y)
				8: p = Vector2i(y, x)
			img.set_pixelv(p, Color(shade if y < 3 else moss, 0.50 if y < depth else 0.31))


static func _wall_variant_for(mask: int, position: Vector2i) -> int:
	if mask == 0:
		return 0
	var h := _pos_hash(position, 2)
	if mask == 4:
		return h & 7 # 8 distinct organic stone masonry faces on straight south walls
	if (mask & 4) != 0:
		return h & 3 # 4 distinct faces on corner/pillar south walls
	if mask == 1 or mask == 2 or mask == 8:
		return h & 3 # 4 distinct rim wear patterns on straight N/E/W walls
	return h & 1


static func get_wall_atlas_rect(region_index: int, floor_mask_8bit: int, position: Vector2i = Vector2i.ZERO) -> Rect2:
	var mask := _canonical_wall_mask(floor_mask_8bit)
	if mask == 0:
		return Rect2()
	var pal_idx := region_index if region_index >= 0 and region_index < REGION_PALETTES.size() else 0
	var variant := _wall_variant_for(mask, position)
	var slot_key := 0x30000 | (variant << 8) | mask
	var atlas := _get_or_create_atlas(pal_idx)
	var slots: Dictionary = atlas["slots"]
	if slots.has(slot_key):
		return slots[slot_key]
	var img := _build_wall_image(pal_idx, mask, variant)
	return _pack_tile_into_atlas(pal_idx, slot_key, img)


static func get_chasm_atlas_rect(region_index: int, edge_mask_9bit: int, position: Vector2i = Vector2i.ZERO) -> Rect2:
	var mask := _canonical_chasm_mask(edge_mask_9bit)
	var pal_idx := region_index if region_index >= 0 and region_index < REGION_PALETTES.size() else 0
	var variant := (_pos_hash(position, 3) & 7) if (mask & 1) != 0 else 0
	var slot_key := 0x40000 | (variant << 8) | mask
	var atlas := _get_or_create_atlas(pal_idx)
	var slots: Dictionary = atlas["slots"]
	if slots.has(slot_key):
		return slots[slot_key]
	var img := _build_chasm_image(pal_idx, mask, variant)
	return _pack_tile_into_atlas(pal_idx, slot_key, img)


static func get_special_atlas_rect(region_index: int, kind: String, position: Vector2i = Vector2i.ZERO) -> Rect2:
	var pal_idx := region_index if region_index >= 0 and region_index < REGION_PALETTES.size() else 0
	var slot_key := 0
	var variant := 0
	var tone_idx := 0
	if kind == "safe_area":
		var h := _pos_hash(position, 5)
		variant = h & 3
		tone_idx = (h >> 2) & 3
		slot_key = 0x51000 | (variant << 2) | tone_idx
	elif kind == "choice_altar":
		var h := _pos_hash(position, 7)
		variant = h & 3
		tone_idx = (h >> 2) & 3
		slot_key = 0x52000 | (variant << 2) | tone_idx
	else:
		var kind_id := 0
		if kind == "enemy_tile":
			kind_id = 3
		elif kind == "boss_tile":
			kind_id = 5
		else:
			kind_id = 4
		slot_key = 0x50000 | kind_id
	var atlas := _get_or_create_atlas(pal_idx)
	var slots: Dictionary = atlas["slots"]
	if slots.has(slot_key):
		return slots[slot_key]
	var img: Image
	if kind == "safe_area":
		img = _build_safe_area_image(pal_idx, variant, tone_idx)
	elif kind == "choice_altar":
		img = _build_choice_altar_image(pal_idx, variant, tone_idx)
	else:
		img = _build_special_tile_image(pal_idx, kind)
	return _pack_tile_into_atlas(pal_idx, slot_key, img)


# --- Standalone Texture Accessors (backward compatible for time room & unit tests) ---

static func get_floor_texture(region_index: int, position: Vector2i = Vector2i.ZERO) -> ImageTexture:
	var pal_idx := region_index if region_index >= 0 and region_index < REGION_PALETTES.size() else 0
	var h := _pos_hash(position, 1)
	var variant: int = int(FLOOR_BUCKET_VARIANTS[h & 15])
	var tone_idx := (h >> 4) & 3
	var key := (pal_idx << 5) | (variant << 2) | tone_idx
	if _floor_cache.has(key):
		return _floor_cache[key]
	var tex := ImageTexture.create_from_image(_build_floor_image(pal_idx, variant, tone_idx))
	_floor_cache[key] = tex
	return tex


static func get_floor_shadow_texture(region_index: int, wall_mask_8bit: int) -> ImageTexture:
	var mask := wall_mask_8bit & 255
	if mask == 0:
		return null
	var pal_idx := region_index if region_index >= 0 and region_index < REGION_PALETTES.size() else 0
	var key := (pal_idx << 8) | mask
	if _floor_shadow_cache.has(key):
		return _floor_shadow_cache[key]
	var tex := ImageTexture.create_from_image(_build_floor_shadow_image(pal_idx, mask))
	_floor_shadow_cache[key] = tex
	return tex


static func get_wall_texture(region_index: int, floor_mask_8bit: int, position: Vector2i = Vector2i.ZERO) -> ImageTexture:
	var mask := _canonical_wall_mask(floor_mask_8bit)
	var pal_idx := region_index if region_index >= 0 and region_index < REGION_PALETTES.size() else 0
	var variant := _wall_variant_for(mask, position)
	var key := (pal_idx << 11) | (variant << 8) | mask
	if _wall_cache.has(key):
		return _wall_cache[key]
	var tex := ImageTexture.create_from_image(_build_wall_image(pal_idx, mask, variant))
	_wall_cache[key] = tex
	return tex


static func get_chasm_texture(region_index: int, edge_mask_9bit: int, position: Vector2i = Vector2i.ZERO) -> ImageTexture:
	var mask := _canonical_chasm_mask(edge_mask_9bit)
	var pal_idx := region_index if region_index >= 0 and region_index < REGION_PALETTES.size() else 0
	var variant := (_pos_hash(position, 3) & 7) if (mask & 1) != 0 else 0
	var key := (pal_idx << 11) | (variant << 8) | mask
	if _chasm_cache.has(key):
		return _chasm_cache[key]
	var tex := ImageTexture.create_from_image(_build_chasm_image(pal_idx, mask, variant))
	_chasm_cache[key] = tex
	return tex


static func get_chasm_ledge_overlay_texture(region_index: int, position: Vector2i = Vector2i.ZERO) -> ImageTexture:
	# Transparent-backed broken rock overhang for floating chasm drop-offs (e.g. Time Room bottom edge over cosmos).
	var pal_idx := region_index if region_index >= 0 and region_index < REGION_PALETTES.size() else 0
	var variant := _pos_hash(position, 3) & 7
	var key := (pal_idx << 4) | variant
	if _chasm_ledge_overlay_cache.has(key):
		return _chasm_ledge_overlay_cache[key]
	var tex := ImageTexture.create_from_image(_build_chasm_image(pal_idx, 1, variant, true))
	_chasm_ledge_overlay_cache[key] = tex
	return tex


static func get_special_tile_texture(region_index: int, kind: String, position: Vector2i = Vector2i.ZERO) -> ImageTexture:
	var pal_idx := region_index if region_index >= 0 and region_index < REGION_PALETTES.size() else 0
	if kind == "safe_area":
		var h := _pos_hash(position, 5)
		var variant := h & 3
		var tone_idx := (h >> 2) & 3
		var skey := "%d:safe_area:%d:%d" % [pal_idx, variant, tone_idx]
		if _special_cache.has(skey):
			return _special_cache[skey]
		var stex := ImageTexture.create_from_image(_build_safe_area_image(pal_idx, variant, tone_idx))
		_special_cache[skey] = stex
		return stex
	var key := "%d:%s" % [pal_idx, kind]
	if _special_cache.has(key):
		return _special_cache[key]
	var tex := ImageTexture.create_from_image(_build_special_tile_image(pal_idx, kind))
	_special_cache[key] = tex
	return tex


# --- Core Image Builders (shared by both Atlas and Standalone APIs) ---

static func _build_floor_image(pal_idx: int, variant: int, tone_idx: int) -> Image:
	var pal: Dictionary = REGION_PALETTES[pal_idx]
	var floor_base: Color = pal["floor"]
	var floor_dark: Color = pal["floor_dark"]
	var floor_hi: Color = pal["floor_hi"]

	var is_obsidian := floor_base.get_luminance() < 0.18
	var tone_shift: float = float(FLOOR_TONE_SHIFTS[tone_idx])
	var slab := floor_base.darkened(-tone_shift) if tone_shift < 0.0 else floor_base.lightened(tone_shift)
	if is_obsidian:
		var ob_tone: float = float(FLOOR_OB_TONE_SHIFTS[tone_idx])
		slab = floor_base.darkened(-ob_tone) if ob_tone < 0.0 else floor_base.lightened(ob_tone)
	var grid_col := Color("#1a1d26") if is_obsidian else floor_dark.lerp(slab, 0.25)
	var worn_grid := Color("#101218") if is_obsidian else floor_dark.lerp(slab, 0.58)
	var hi_col := Color("#11131a") if is_obsidian else floor_hi.lerp(slab, 0.35)
	var crack_col := Color("#010102") if is_obsidian else floor_dark.darkened(0.18)
	var scuff_col := Color("#12141c") if is_obsidian else floor_dark.lerp(slab, 0.45)
	var chip_col := Color("#191c25") if is_obsidian else floor_dark.lerp(slab, 0.20)
	if pal_idx == 3:
		# The buried joints still indicate the extent of each walkable cell.
		slab = slab.lerp(floor_base, 0.65)
		grid_col = slab.lerp(floor_dark, 0.33)
		worn_grid = slab.lerp(floor_dark, 0.13)
		hi_col = slab.lerp(floor_hi, 0.17)
		crack_col = slab.lerp(floor_dark, 0.57)

	var img := Image.create(TILE_PX, TILE_PX, false, Image.FORMAT_RGBA8)
	img.fill(slab)

	for i in range(TILE_PX - 1):
		if ((i + variant * 5) % 13) != 0:
			img.set_pixel(i, 0, hi_col)
		if ((i + variant * 7) % 11) != 0:
			img.set_pixel(0, i, hi_col)

	for i in range(TILE_PX):
		var right_mod := (i + variant * 3) % 15
		var bot_mod := (i + variant * 5) % 17
		img.set_pixel(TILE_PX - 1, i, worn_grid if (right_mod == 6 or right_mod == 7) else grid_col)
		img.set_pixel(i, TILE_PX - 1, worn_grid if (bot_mod == 9 or bot_mod == 10) else grid_col)
	img.set_pixel(TILE_PX - 1, TILE_PX - 1, chip_col)

	match variant:
		0:
			img.set_pixel(29, 30, scuff_col)
			img.set_pixel(30, 29, scuff_col)
			img.set_pixel(30, 30, chip_col)
		1:
			img.set_pixel(6, 0, scuff_col)
			img.set_pixel(6, 1, crack_col)
			img.set_pixel(7, 2, crack_col)
			img.set_pixel(7, 3, scuff_col)
			img.set_pixel(8, 4, scuff_col)
			img.set_pixel(9, 4, scuff_col)
			img.set_pixel(10, 5, scuff_col)
		2:
			img.set_pixel(4, 24, scuff_col)
			img.set_pixel(5, 25, crack_col)
			img.set_pixel(6, 25, scuff_col)
			img.set_pixel(7, 26, crack_col)
			img.set_pixel(8, 27, scuff_col)
			img.set_pixel(8, 28, scuff_col)
			img.set_pixel(11, 28, chip_col)
		3:
			img.set_pixel(21, 7, scuff_col)
			img.set_pixel(22, 7, chip_col)
			img.set_pixel(22, 8, scuff_col)
			img.set_pixel(23, 8, scuff_col)
			img.set_pixel(19, 10, scuff_col)
			img.set_pixel(24, 5, scuff_col)
		4:
			img.set_pixel(25, 0, scuff_col)
			img.set_pixel(25, 1, scuff_col)
			img.set_pixel(26, 2, crack_col)
			img.set_pixel(27, 3, crack_col)
			img.set_pixel(28, 3, scuff_col)
			img.set_pixel(29, 4, scuff_col)
			img.set_pixel(30, 5, scuff_col)
		5:
			var pit_col := slab.darkened(0.08)
			for y in range(13, 17):
				for x in range(11, 16):
					if (x == 11 and y == 13) or (x == 15 and y == 16):
						continue
					img.set_pixel(x, y, pit_col)
			img.set_pixel(2, 2, scuff_col)
			img.set_pixel(3, 2, chip_col)
		6:
			img.set_pixel(18, 30, scuff_col)
			img.set_pixel(18, 29, crack_col)
			img.set_pixel(17, 28, crack_col)
			img.set_pixel(17, 27, scuff_col)
			img.set_pixel(16, 26, scuff_col)
			img.set_pixel(19, 27, scuff_col)
			img.set_pixel(20, 26, scuff_col)
		7:
			img.set_pixel(14, 30, scuff_col)
			img.set_pixel(15, 30, chip_col)
			img.set_pixel(30, 12, scuff_col)

	if pal_idx == 5 and variant in [2, 4, 5, 6]:
		_draw_spore_flecks(img, variant, tone_idx, floor_dark, floor_hi)
	# Variant 6 occupies one of the 16 floor buckets. Keep the original grout intact.
	if variant == 6 and pal_idx == 4:
		var ice := [slab.lerp(floor_dark, 0.48), slab.lerp(floor_dark, 0.23),
			slab.lerp(floor_hi, 0.42), slab.lerp(Color("#b8def4"), 0.41)]
		if tone_idx % 2 == 0:
			_stamp_detail(img, Vector2i(4, 5), ICE_FISSURE, ice, tone_idx)
		else:
			_stamp_detail(img, Vector2i(7, 9), ICE_FORK, ice, tone_idx)
	elif variant == 6 and pal_idx == 6:
		var cut := [slab.lerp(floor_dark, 0.57), slab.lerp(floor_dark, 0.28), slab.lerp(floor_hi, 0.48)]
		var carving := TOMB_WINGS if tone_idx < 2 else TOMB_ARCH
		var origin := Vector2i(5, 7) if tone_idx % 2 == 0 else Vector2i(10, 12)
		_stamp_detail(img, origin, carving, cut)
	return img


static func _stamp_detail(img: Image, origin: Vector2i, rows: Array, colors: Array, flip: int = 0) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] == ".":
				continue
			var p := origin + Vector2i(x, y)
			if flip & 1:
				p.x = TILE_PX - 1 - p.x
			if flip & 2:
				p.y = TILE_PX - 1 - p.y
			img.set_pixelv(p, colors[int(row[x])])


static func _draw_spore_flecks(img: Image, variant: int, tone_idx: int, dark: Color, bright: Color) -> void:
	var start := Vector2i(2 + (variant * 9 + tone_idx * 7) % 14, 3 + (variant + tone_idx * 7) % 13)
	for y in SPORE_FLECKS.size():
		var row: String = SPORE_FLECKS[y]
		for x in row.length():
			if row[x] == ".":
				continue
			var p := start + Vector2i(x, y)
			if (tone_idx & 1) != 0:
				p.x = TILE_PX - 1 - p.x
			if (tone_idx & 2) != 0:
				p.y = TILE_PX - 1 - p.y
			var index := int(row[x])
			var tint := dark if index < 2 else bright
			img.set_pixelv(p, img.get_pixelv(p).lerp(tint, SPORE_OPACITY[index]))


static func _build_floor_shadow_image(pal_idx: int, mask: int) -> Image:
	var pal: Dictionary = REGION_PALETTES[pal_idx]
	var ink: Color = pal["ink"]

	var img := Image.create(TILE_PX, TILE_PX, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var wall_n := (mask & 1) != 0
	var wall_e := (mask & 2) != 0
	var wall_s := (mask & 4) != 0
	var wall_w := (mask & 8) != 0
	var thresh_n := (mask & 16) != 0
	var thresh_e := (mask & 32) != 0
	var thresh_s := (mask & 64) != 0
	var thresh_w := (mask & 128) != 0

	if wall_n:
		var s0 := Color(ink.r, ink.g, ink.b, 0.52)
		var s1 := Color(ink.r, ink.g, ink.b, 0.34)
		var s2 := Color(ink.r, ink.g, ink.b, 0.18)
		var s3 := Color(ink.r, ink.g, ink.b, 0.12)
		for x in range(TILE_PX):
			img.set_pixel(x, 0, s0)
			img.set_pixel(x, 1, s1)
			img.set_pixel(x, 2, s2)
			if ((x * 7 + 3) % 11) < 4:
				img.set_pixel(x, 3, s3)
	if wall_w:
		var sw0 := Color(ink.r, ink.g, ink.b, 0.34)
		var sw1 := Color(ink.r, ink.g, ink.b, 0.16)
		for y in range(TILE_PX):
			if img.get_pixel(0, y).a < sw0.a:
				img.set_pixel(0, y, sw0)
			if img.get_pixel(1, y).a < sw1.a:
				img.set_pixel(1, y, sw1)
	if wall_e:
		var se := Color(ink.r, ink.g, ink.b, 0.24)
		for y in range(TILE_PX):
			if img.get_pixel(TILE_PX - 1, y).a < se.a:
				img.set_pixel(TILE_PX - 1, y, se)
	if wall_s:
		var ss := Color(ink.r, ink.g, ink.b, 0.32)
		for x in range(TILE_PX):
			if img.get_pixel(x, TILE_PX - 1).a < ss.a:
				img.set_pixel(x, TILE_PX - 1, ss)
	if wall_n and wall_w:
		img.set_pixel(0, 0, Color(ink.r, ink.g, ink.b, 0.64))
		img.set_pixel(1, 0, Color(ink.r, ink.g, ink.b, 0.50))
		img.set_pixel(0, 1, Color(ink.r, ink.g, ink.b, 0.48))

	if pal_idx in LIT_REGIONS:
		# Broader contact shadows, baked once into the cached shadow tiles.
		for y in TILE_PX:
			var vertical := 0.46 * pow(maxf(0.0, 1.0 - y / 10.0), 2.0) if wall_n else 0.0
			if wall_s:
				vertical += 0.23 * pow(maxf(0.0, 1.0 - (TILE_PX - 1 - y) / 5.0), 2.0)
			for x in TILE_PX:
				var shade := vertical
				if wall_w and x < 6:
					shade += 0.29 * pow(1.0 - x / 6.0, 2.0)
				if wall_e and x >= TILE_PX - 5:
					shade += 0.26 * pow(1.0 - (TILE_PX - 1 - x) / 5.0, 2.0)
				if shade > 0.0:
					var alpha := img.get_pixel(x, y).a
					img.set_pixel(x, y, Color(ink, lerpf(alpha, 1.0, shade)))

	# 1px crisp ink threshold where a normal floor meets a dark safe_area room,
	# aligning the doorway flush with the adjacent walls' 1px ink outline.
	if thresh_n or thresh_e or thresh_s or thresh_w:
		var solid_ink := Color(ink.r, ink.g, ink.b, 1.0)
		if thresh_n:
			for x in range(TILE_PX):
				img.set_pixel(x, 0, solid_ink)
		if thresh_e:
			for y in range(TILE_PX):
				img.set_pixel(TILE_PX - 1, y, solid_ink)
		if thresh_s:
			for x in range(TILE_PX):
				img.set_pixel(x, TILE_PX - 1, solid_ink)
		if thresh_w:
			for y in range(TILE_PX):
				img.set_pixel(0, y, solid_ink)

	return img


static func _wall_palette_bytes(pal_idx: int) -> PackedByteArray:
	if _wall_pal_bytes_cache.has(pal_idx):
		return _wall_pal_bytes_cache[pal_idx]
	var pal: Dictionary = REGION_PALETTES[pal_idx]
	var ink: Color = pal["ink"]
	var wall_face: Color = pal["wall_face"]
	var wall_top: Color = pal["wall_top"]
	var wall_hi: Color = pal["wall_hi"]
	var cols: Array[Color] = [
		Color(0.0, 0.0, 0.0, 0.0),         # 0: clear
		ink,                                # 1: ink
		wall_face.darkened(0.32),           # 2: rim_dark
		wall_top,                           # 3: wall_top (lit NW body)
		wall_hi,                            # 4: wall_hi (lit NW catchlight)
		wall_top.darkened(0.14),            # 5: rim_worn (lit NW wear)
		wall_face,                          # 6: wall_face
		wall_top.lerp(wall_hi, 0.35),       # 7: face_hi
		wall_face.lerp(wall_top, 0.32),     # 8: face_mid_hi
		wall_face.darkened(0.28),           # 9: face_crag
		wall_face.darkened(0.52),           # 10: face_deep
		wall_top.darkened(0.11),            # 11: rim_shd_hi (shaded SE lip)
		wall_top.darkened(0.22),            # 12: rim_shd_body (shaded SE body)
		wall_top.darkened(0.32),            # 13: rim_shd_worn (shaded SE wear)
	]
	var bytes := PackedByteArray()
	bytes.resize(cols.size() * 4)
	for i in range(cols.size()):
		var c: Color = cols[i]
		bytes[i * 4] = c.r8
		bytes[i * 4 + 1] = c.g8
		bytes[i * 4 + 2] = c.b8
		bytes[i * 4 + 3] = c.a8
	_wall_pal_bytes_cache[pal_idx] = bytes
	return bytes


static func _get_wall_template(mask: int, variant: int) -> PackedInt32Array:
	# Region-independent sparse pixel template: each entry packs (pixel_byte_offset << 4) | color_id.
	var tkey := (variant << 8) | mask
	if _wall_template_cache.has(tkey):
		return _wall_template_cache[tkey]
	var entries := PackedInt32Array()
	if mask == 0:
		_wall_template_cache[tkey] = entries
		return entries
	var fl_n := (mask & 1) != 0
	var fl_e := (mask & 2) != 0
	var fl_s := (mask & 4) != 0
	var fl_w := (mask & 8) != 0
	var fl_ne := (mask & 16) != 0
	var fl_se := (mask & 32) != 0
	var fl_sw := (mask & 64) != 0
	var fl_nw := (mask & 128) != 0

	if fl_s:
		var notches: Array = WALL_TOP_NOTCHES[variant & 7]
		for y in range(FACE_TOP, TILE_PX):
			var fy := y - FACE_TOP
			var row_off := y * TILE_PX * 4
			for x in range(TILE_PX):
				var cid := 6
				if fy == FACE_H - 1:
					cid = 1
				elif (fl_w and x == 0) or (fl_e and x == TILE_PX - 1):
					cid = 1
				elif fy == 0:
					var top_break := (((x * 19 + variant * 37) ^ (x * 7)) & 31) == 0
					cid = 1 if top_break else 2
				elif fy == 1:
					var chipped := notches.has(x)
					var soft_wear := (((x * 13 + variant * 29) ^ (x * 5)) & 15) == 3
					cid = 9 if chipped else (6 if soft_wear else 7)
				elif fy == FACE_H - 2:
					var rb := ((x * 23 + variant * 41) ^ (x * 11 + variant * 3)) & 31
					cid = 8 if rb < 5 else (9 if rb < 14 else 10)
				else:
					cid = _ruin_cliff_cid(x, fy, variant)
				entries.append(((row_off + x * 4) << 4) | cid)

	var rim_y_end := FACE_TOP if fl_s else TILE_PX
	for y in range(rim_y_end):
		if not fl_e and not fl_w:
			var row_near := false
			if (fl_n or fl_ne or fl_nw) and y < 6:
				row_near = true
			elif (fl_s or fl_se or fl_sw) and (FACE_TOP - y) <= 6:
				row_near = true
			if not row_near:
				continue
		var row_off := y * TILE_PX * 4
		for x in range(TILE_PX):
			# Split rim distance into NW-facing (lit: N/W edges catching top-left light) vs
			# SE-facing (shaded: S/E edges facing away from top-left light), with clean 45-deg miters.
			var d_lit := 999
			var d_shd := 999
			if fl_n:
				d_lit = mini(d_lit, y + 1)
			if fl_w:
				d_lit = mini(d_lit, x + 1)
			if fl_nw:
				d_lit = mini(d_lit, maxi(x + 1, y + 1))
			if fl_s:
				d_shd = mini(d_shd, FACE_TOP - y)
			if fl_e:
				d_shd = mini(d_shd, TILE_PX - x)
			if fl_se:
				var se_y := FACE_TOP - y
				d_shd = mini(d_shd, maxi(TILE_PX - x, se_y if se_y > 0 else 0))
			if fl_ne:
				var ne_x := TILE_PX - x
				var ne_y := y + 1
				if ne_y >= ne_x:
					d_lit = mini(d_lit, ne_y)
				else:
					d_shd = mini(d_shd, ne_x)
			if fl_sw:
				var sw_x := x + 1
				var sw_y := FACE_TOP - y
				var sw_yc := sw_y if sw_y > 0 else 0
				if sw_x >= sw_yc:
					d_lit = mini(d_lit, sw_x)
				else:
					d_shd = mini(d_shd, sw_yc)
			var d := mini(d_lit, d_shd)
			if d > 6:
				continue
			var is_lit := d_lit <= d_shd
			var rh := ((x * 29 + y * 47 + variant * 71) ^ (x * 13 + y * 7 + variant * 19)) & 63
			var cid := 0
			if d == 1:
				cid = 1
			elif d == 2:
				cid = 2
			elif d == 3:
				if is_lit:
					cid = 3 if rh < 9 else 4
				else:
					cid = 3 if rh >= 48 else 11
			elif d == 4 or d == 5:
				if is_lit:
					if rh < 5:
						cid = 5
					elif d == 4 and (rh == 17 or rh == 38):
						cid = 4
					elif d == 5 and rh == 52:
						cid = 5
					else:
						cid = 3
				else:
					if rh < 6:
						cid = 13
					elif d == 4 and (rh == 17 or rh == 38):
						cid = 11
					elif d == 5 and rh == 52:
						cid = 13
					else:
						cid = 12
			else:
				# Irregular weathered outer edge breaks (non-periodic across tiles).
				cid = 1 if rh < (7 if is_lit else 10) else 2
			entries.append(((row_off + x * 4) << 4) | cid)

	_wall_template_cache[tkey] = entries
	return entries


static func _build_wall_image(pal_idx: int, mask: int, variant: int) -> Image:
	var bytes := PackedByteArray()
	bytes.resize(TILE_PX * TILE_PX * 4)
	if mask == 0:
		return Image.create_from_data(TILE_PX, TILE_PX, false, Image.FORMAT_RGBA8, bytes)
	var pal_bytes := _wall_palette_bytes(pal_idx)
	var tmpl := _get_wall_template(mask, variant)
	for packed in tmpl:
		var cid := packed & 15
		var off := packed >> 4
		var p := cid * 4
		bytes[off] = pal_bytes[p]
		bytes[off + 1] = pal_bytes[p + 1]
		bytes[off + 2] = pal_bytes[p + 2]
		bytes[off + 3] = pal_bytes[p + 3]
	var img := Image.create_from_data(TILE_PX, TILE_PX, false, Image.FORMAT_RGBA8, bytes)
	if mask == 4 and variant == 7:
		# A split joint and a chip on a straight, south-facing course of stone.
		var face: Color = REGION_PALETTES[pal_idx].wall_face
		var fissure := [12, 13, 13, 14, 15, 15, 14, 14, 13, 12]
		for i in range(fissure.size()):
			img.set_pixel(fissure[i], 20 + i, face.darkened(0.61))
			img.set_pixel(fissure[i] + 1, 20 + i, face.lightened(0.10))
		img.fill_rect(Rect2i(11, 19, 4, 2), face.darkened(0.4))
	# Only the front course has room for fixtures. Never extend into a walkable cell.
	if mask & 4:
		if pal_idx == 2:
			if variant == 1:
				_stamp_detail(img, Vector2i(13, 19), RUSTED_RING, IRON)
			elif variant == 5:
				_stamp_detail(img, Vector2i(3, 19), RUSTED_CHAIN, IRON)
		elif pal_idx == 5:
			if variant == 2:
				_stamp_detail(img, Vector2i(2, 20), WALL_VEINS, TISSUE)
			elif variant == 6:
				_stamp_detail(img, Vector2i(4, 20), WALL_GROWTH, TISSUE)
	if SHOW_WALL_CRYSTALS and pal_idx == 4:
		_draw_wall_crystals(img, mask, variant)
	return img


static func _draw_wall_crystals(img: Image, mask: int, variant: int) -> void:
	var tall := mask == 4 and variant in [4, 6]
	var side := mask in [2, 8] and variant == 1
	var small := (mask == 4 and variant == 1) or (mask in [6, 12] and variant == 2)
	if not (tall or small or side):
		return
	var pixels := TALL_CRYSTAL if tall else SMALL_CRYSTAL
	var width: int = pixels[0].length()
	var left := 11 if variant == 1 else 5
	var top := FACE_TOP + (4 if tall else 1) - pixels.size()
	for y in pixels.size():
		for x in width:
			var value: String = pixels[y][x]
			if value == ".":
				continue
			var px := left + (width - 1 - x if variant == 6 else x)
			var py := top + y
			if side:
				# Turn the cluster outwards so its base stays on the narrow ledge.
				px = 12 - y if mask == 8 else 19 + y
				py = 9 + x
			img.set_pixel(px, py, CRYSTAL_COLORS[int(value)])


static func _ruin_cliff_cid(x: int, fy: int, variant: int) -> int:
	# Color IDs: 6=base, 8=hi, 9=crag, 10=deep
	var v := variant & 7
	var upper_joints: Array = WALL_UPPER_JOINTS[v]
	var lower_joints: Array = WALL_LOWER_JOINTS[v]
	var course_ys: Array = WALL_COURSE_Y[v]

	# Determine which upper block x sits in -> gives per-block asymmetric horizontal seam height!
	var block_idx := 0
	for jx_raw in upper_joints:
		if x >= int(jx_raw):
			block_idx += 1
	var seam_y: int = int(course_ys[mini(block_idx, course_ys.size() - 1)])
	# Slight organic wobble along the horizontal mortar seam so it never reads like a ruler line.
	var seam_h := ((x * 17 + v * 31) ^ (x * 5)) & 15
	if seam_h == 2 and seam_y > 4:
		seam_y -= 1
	elif seam_h == 11 and seam_y < 7:
		seam_y += 1

	# Horizontal weathered mortar seam (with worn breaks so stones feel organically fused in spots).
	if fy == seam_y and seam_h != 7 and seam_h != 13:
		return 10 if (seam_h < 4) else 9
	# Subtle light bevel catching the top lip of the lower stone course right below the seam.
	if fy == seam_y + 1 and seam_h >= 5 and seam_h <= 11:
		return 8

	# Upper-course vertical stone joints (with 1px organic step-off near the seam).
	if fy < seam_y:
		for jx_raw in upper_joints:
			var jx: int = int(jx_raw)
			var jx_eff := jx + (1 if (fy >= seam_y - 1 and ((jx + v) & 1) == 1) else 0)
			if x == jx_eff:
				return 10 if fy <= 3 else 9
			if x == jx_eff + 1 and fy >= 2 and fy <= seam_y - 1 and ((jx + fy) & 1) == 0:
				return 8
	else:
		# Lower-course staggered vertical joints.
		for jx_raw in lower_joints:
			var jx: int = int(jx_raw)
			var jx_eff := jx + (-1 if (fy >= 8 and ((jx + v) & 1) == 1) else 0)
			if x == jx_eff and fy > seam_y:
				return 9 if fy <= 7 else 10
			if x == jx_eff + 1 and fy > seam_y and fy <= 8 and ((jx + v) & 1) == 0:
				return 8

	# Unique weathered cracks, chipped cavities & stone scars per variant (8 distinct silhouettes).
	match v:
		0:
			if (x == 16 and fy == 3) or (x == 17 and fy == 4) or (x == 17 and fy == 5):
				return 10
			if x == 26 and (fy == 7 or fy == 8):
				return 10
			if x == 27 and fy == 7:
				return 8
		1:
			if x >= 3 and x <= 5 and fy == 7:
				return 10
			if x >= 3 and x <= 5 and fy == 8:
				return 8
			if (x == 21 and fy == 2) or (x == 22 and fy == 3):
				return 9
		2:
			if (x == 14 and fy == 7) or (x == 15 and fy == 8) or (x == 16 and fy == 9):
				return 10
			if x == 16 and fy == 8:
				return 8
			if (x == 5 or x == 6) and fy == 3:
				return 9
		3:
			if (x == 10 and fy == 2) or (x == 11 and fy == 3) or (x == 11 and fy == 4) or (x == 12 and fy == 5):
				return 10
			if (x == 11 and fy == 2) or (x == 12 and fy == 4):
				return 8
			if x >= 26 and x <= 28 and fy == 8:
				return 9
		4:
			if (x == 16 and fy == 7) or (x == 17 and fy == 7) or (x == 17 and fy == 8):
				return 10
			if x == 18 and fy == 7:
				return 8
			if x == 6 and fy >= 2 and fy <= 4:
				return 9
		5:
			if (x == 24 and fy == 3) or (x == 25 and fy == 4) or (x == 26 and fy == 5):
				return 10
			if x == 25 and fy == 3:
				return 8
			if (x == 9 or x == 10) and fy == 8:
				return 10
		6:
			if (x == 4 and fy == 3) or (x == 5 and fy == 4) or (x == 5 and fy == 5):
				return 9
			if x >= 22 and x <= 24 and fy == 7:
				return 10
			if x >= 22 and x <= 24 and fy == 8:
				return 8
		7:
			if (x == 19 and fy == 2) or (x == 18 and fy == 3) or (x == 18 and fy == 4):
				return 10
			if x == 19 and fy == 3:
				return 8
			if (x == 27 or x == 28) and (fy == 7 or fy == 8):
				return 9

	# Subtle per-stone weathered grain (irregular non-periodic hash).
	var block_tone := ((block_idx * 13 + (1 if fy > seam_y else 0) * 7 + v * 5) & 7)
	var noise := ((x * 23 + fy * 41 + v * 59) ^ (x * 11 + fy * 7)) & 63
	if noise < 5 or (fy >= 8 and noise < 11):
		return 9
	if block_tone == 0 and noise < 16:
		return 9
	if block_tone == 3 and (noise == 19 or noise == 41) and fy <= 7:
		return 8
	if noise == 29 or noise == 53:
		return 8
	return 6


static func _build_chasm_image(pal_idx: int, mask: int, variant: int, transparent_bg: bool = false) -> Image:
	# Canonical bits: 1=north ledge (floor or rock). No artificial outer rim around chasm edges.
	var pal: Dictionary = REGION_PALETTES[pal_idx]
	var ink: Color = pal["ink"]
	var chasm_base: Color = pal["chasm"]
	var floor_col: Color = pal["floor"]
	var floor_dark: Color = pal["floor_dark"]
	var is_obsidian_floor := floor_col.get_luminance() < 0.18

	var under_face := Color("#353b4b") if is_obsidian_floor else floor_dark.darkened(0.22)
	var under_crag := Color("#212532") if is_obsidian_floor else floor_dark.darkened(0.48)
	var under_hi := Color("#50576b") if is_obsidian_floor else floor_dark.darkened(0.04)

	var north_ledge := (mask & 1) != 0

	var img := Image.create(TILE_PX, TILE_PX, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0) if transparent_bg else chasm_base)

	if north_ledge:
		if pal.has("ledge") and not transparent_bg:
			var ledge_color: Color = pal["ledge"]
			for y in TILE_PX:
				var fade := 0.7 * pow(1.0 - float(y) / TILE_PX, 2.4)
				img.fill_rect(Rect2i(0, y, TILE_PX, 1), chasm_base.lerp(ledge_color, fade))
		var v := variant & 7
		var prof: Array = CHASM_DROP_PROFILES[v]
		var deep_splits: Array = CHASM_DEEP_SPLITS[v]
		var short_cracks: Array = CHASM_SHORT_CRACKS[v]
		var under_mid := under_face.lerp(under_crag, 0.45)
		var under_soft_hi := under_face.lerp(under_hi, 0.55)
		var short_crack_col := under_crag.lerp(ink, 0.65)
		for x in range(TILE_PX):
			var drop_len: int = int(prof[x])
			var left_len: int = int(prof[maxi(0, x - 1)])
			var right_len: int = int(prof[mini(TILE_PX - 1, x + 1)])
			# Natural horizontal stone bedding follows each slab's thickness rather than a fixed x-grid.
			var strata_y := clampi(drop_len >> 1, 2, 5)
			for y in range(0, drop_len):
				var col := under_face if y < strata_y else under_mid
				if y == drop_len - 1:
					# Darkened underside rim for 2.5D overhanging weight along ledges, bevels & tips.
					col = under_crag
				elif y >= left_len:
					# Exposed left-facing bevel or sheer rock flank catches subtle top-left light.
					col = under_hi if (y <= left_len + 1 and y <= 6) else under_face
				elif y >= right_len:
					# Exposed right-facing bevel or sheer flank falls into shadow.
					col = under_crag
				elif y == strata_y and (((x * 19 + v * 37) ^ (x * 7)) & 15) < 4:
					# Sparse intermittent horizontal bedding seam (never a continuous ruler line).
					col = under_crag
				else:
					var grain := ((x * 23 + y * 37 + v * 53) ^ (x * 11 + y * 5)) & 31
					if grain < 3:
						col = under_crag
					elif grain == 17 and y < strata_y:
						col = under_soft_hi
				img.set_pixel(x, y, col)
			img.set_pixel(x, drop_len, ink)
			if drop_len + 1 < TILE_PX and drop_len >= 8 and ((x + v) & 1) == 0:
				var shadow_col := Color(ink.r, ink.g, ink.b, 0.45) if transparent_bg else ink.lerp(chasm_base, 0.45)
				img.set_pixel(x, drop_len + 1, shadow_col)
		for pt in short_cracks:
			var hx: int = int(pt[0])
			var hy: int = int(pt[1])
			var hdrop: int = int(prof[hx])
			if hy >= 0 and hy < hdrop:
				var deep_tip := hy >= hdrop - 2
				img.set_pixel(hx, hy, under_crag if hy == 0 else (ink if deep_tip else short_crack_col))
		for pt in deep_splits:
			var sx: int = int(pt[0])
			var sy: int = int(pt[1])
			var sdrop: int = int(prof[sx])
			if sy >= 0 and sy < sdrop:
				img.set_pixel(sx, sy, under_crag if sy == 0 else ink)
				if sx + 1 < TILE_PX and sy >= 1 and sy <= 3 and sy < int(prof[sx + 1]) - 1:
					var right_col := img.get_pixel(sx + 1, sy)
					if right_col != ink and right_col != under_crag:
						img.set_pixel(sx + 1, sy, under_soft_hi)

	return img


static func _build_safe_area_image(pal_idx: int, variant: int, tone_idx: int) -> Image:
	var pal: Dictionary = REGION_PALETTES[pal_idx]
	var floor_col: Color = pal["floor"]
	var base := Color("#131519").lerp(floor_col, 0.025)
	var tone_shift: float = float(FLOOR_TONE_SHIFTS[tone_idx & 3])
	var slab := base.darkened(-tone_shift) if tone_shift < 0.0 else base.lightened(tone_shift * 0.65)

	var hi_col := slab.lightened(0.08)
	var grid_col := slab.darkened(0.46)
	var worn_grid := slab.darkened(0.28)
	var scuff_col := slab.darkened(0.22)
	var chip_col := slab.darkened(0.36)
	var crack_col := slab.darkened(0.55)

	var img := Image.create(TILE_PX, TILE_PX, false, Image.FORMAT_RGBA8)
	img.fill(slab)

	# Consistent 2.5D top-left directional bevel (matching _build_floor_image):
	# bright top/left edges, dark bottom/right mortar grooves.
	for i in range(TILE_PX - 1):
		if ((i + variant * 5) % 13) != 0:
			img.set_pixel(i, 0, hi_col)
		if ((i + variant * 7) % 11) != 0:
			img.set_pixel(0, i, hi_col)

	for i in range(TILE_PX):
		var right_mod := (i + variant * 3) % 15
		var bot_mod := (i + variant * 5) % 17
		img.set_pixel(TILE_PX - 1, i, worn_grid if (right_mod == 6 or right_mod == 7) else grid_col)
		img.set_pixel(i, TILE_PX - 1, worn_grid if (bot_mod == 9 or bot_mod == 10) else grid_col)
	img.set_pixel(TILE_PX - 1, TILE_PX - 1, chip_col)

	# Understated perimeter stone wear (keeps the central padlock glyph clean).
	match variant & 3:
		0:
			img.set_pixel(29, 30, scuff_col)
			img.set_pixel(30, 29, scuff_col)
			img.set_pixel(30, 30, chip_col)
			img.set_pixel(3, 2, scuff_col)
		1:
			img.set_pixel(5, 0, scuff_col)
			img.set_pixel(5, 1, crack_col)
			img.set_pixel(6, 2, crack_col)
			img.set_pixel(7, 3, scuff_col)
			img.set_pixel(26, 30, scuff_col)
			img.set_pixel(27, 29, chip_col)
		2:
			img.set_pixel(3, 26, scuff_col)
			img.set_pixel(4, 27, crack_col)
			img.set_pixel(5, 28, crack_col)
			img.set_pixel(6, 28, scuff_col)
			img.set_pixel(27, 3, scuff_col)
			img.set_pixel(28, 3, chip_col)
		3:
			img.set_pixel(25, 0, scuff_col)
			img.set_pixel(25, 1, crack_col)
			img.set_pixel(26, 2, crack_col)
			img.set_pixel(27, 3, scuff_col)
			img.set_pixel(4, 29, scuff_col)
			img.set_pixel(5, 30, chip_col)

	return img


static var _service_groove_texture: ImageTexture


## Gray inner groove for non-modal service slots.
static func get_service_groove_texture() -> ImageTexture:
	if _service_groove_texture != null:
		return _service_groove_texture

	var img := Image.create(TILE_PX, TILE_PX, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var hi_col := Color("#343945", 0.82)
	var lo_col := Color("#272b35", 0.78)

	for i in range(4, TILE_PX - 4):
		img.set_pixel(i, 4, lo_col)
		img.set_pixel(4, i, lo_col)
		img.set_pixel(i, TILE_PX - 5, hi_col)
		img.set_pixel(TILE_PX - 5, i, hi_col)
	img.set_pixel(4, 4, hi_col)
	img.set_pixel(TILE_PX - 5, 4, hi_col)
	img.set_pixel(4, TILE_PX - 5, hi_col)
	img.set_pixel(TILE_PX - 5, TILE_PX - 5, hi_col)

	_service_groove_texture = ImageTexture.create_from_image(img)
	return _service_groove_texture


static func _build_choice_altar_image(pal_idx: int, variant: int, tone_idx: int) -> Image:
	var pal: Dictionary = REGION_PALETTES[pal_idx]
	var floor_col: Color = pal["floor"]
	var dark_floor := floor_col.get_luminance() < 0.18
	var base := Color("#181b23") if dark_floor else Color("#14161b").lerp(floor_col, 0.03)
	var tone_shift: float = float(FLOOR_TONE_SHIFTS[tone_idx & 3])
	var slab := base.darkened(-tone_shift) if tone_shift < 0.0 else base.lightened(tone_shift * 0.65)

	var hi_col := Color("#3a4052") if dark_floor else slab.lightened(0.14)
	var grid_col := slab.darkened(0.56)
	var worn_grid := slab.darkened(0.32)
	var scuff_col := slab.darkened(0.24)
	var chip_col := slab.darkened(0.42)
	var crack_col := slab.darkened(0.62)

	var recess_col := slab.darkened(0.24)
	var recess_shadow := slab.darkened(0.60)
	var recess_hi := Color("#2c3140") if dark_floor else slab.lightened(0.08)

	var img := Image.create(TILE_PX, TILE_PX, false, Image.FORMAT_RGBA8)
	img.fill(slab)

	# 1. Outer 2.5D top-left directional bevel (same art rule as floor & safe_area tiles).
	for i in range(TILE_PX - 1):
		if ((i + variant * 5) % 13) != 0:
			img.set_pixel(i, 0, hi_col)
		if ((i + variant * 7) % 11) != 0:
			img.set_pixel(0, i, hi_col)

	for i in range(TILE_PX):
		var right_mod := (i + variant * 3) % 15
		var bot_mod := (i + variant * 5) % 17
		img.set_pixel(TILE_PX - 1, i, worn_grid if (right_mod == 6 or right_mod == 7) else grid_col)
		img.set_pixel(i, TILE_PX - 1, worn_grid if (bot_mod == 9 or bot_mod == 10) else grid_col)
	img.set_pixel(TILE_PX - 1, TILE_PX - 1, chip_col)

	# 2. Carved sunken altar bed (inset 4..27) with inverted 2.5D recess lighting:
	# dark carved shadow on inner top/left walls, subtle caught-light lip on inner bottom/right.
	for y in range(5, TILE_PX - 5):
		for x in range(5, TILE_PX - 5):
			img.set_pixel(x, y, recess_col)
	for i in range(4, TILE_PX - 4):
		if ((i + variant * 3) % 11) != 0:
			img.set_pixel(i, 4, recess_shadow)
		else:
			img.set_pixel(i, 4, scuff_col)
		if ((i + variant * 5) % 13) != 0:
			img.set_pixel(4, i, recess_shadow)
		else:
			img.set_pixel(4, i, scuff_col)
	for i in range(5, TILE_PX - 4):
		if ((i + variant * 7) % 11) != 0:
			img.set_pixel(i, TILE_PX - 5, recess_hi)
		if ((i + variant * 5) % 13) != 0:
			img.set_pixel(TILE_PX - 5, i, recess_hi)
	img.set_pixel(4, 4, crack_col)

	# 3. Subtle asymmetric stone wear on the outer rim so adjacent altar tiles look hand-cut.
	match variant & 3:
		0:
			img.set_pixel(29, 30, scuff_col)
			img.set_pixel(30, 29, scuff_col)
			img.set_pixel(30, 30, chip_col)
			img.set_pixel(2, 2, scuff_col)
			img.set_pixel(11, 2, scuff_col)
		1:
			img.set_pixel(6, 0, scuff_col)
			img.set_pixel(6, 1, crack_col)
			img.set_pixel(7, 2, crack_col)
			img.set_pixel(8, 3, scuff_col)
			img.set_pixel(28, 29, chip_col)
		2:
			img.set_pixel(2, 26, scuff_col)
			img.set_pixel(3, 27, crack_col)
			img.set_pixel(28, 2, scuff_col)
			img.set_pixel(29, 2, chip_col)
			img.set_pixel(22, 29, scuff_col)
		3:
			img.set_pixel(24, 0, scuff_col)
			img.set_pixel(24, 1, crack_col)
			img.set_pixel(25, 2, crack_col)
			img.set_pixel(26, 3, scuff_col)
			img.set_pixel(3, 29, scuff_col)
			img.set_pixel(4, 30, chip_col)

	return img


static func _build_special_tile_image(pal_idx: int, kind: String) -> Image:
	var pal: Dictionary = REGION_PALETTES[pal_idx]
	var floor_col: Color = pal["floor"]
	var floor_dark: Color = pal["floor_dark"]
	var floor_hi: Color = pal["floor_hi"]

	var img := Image.create(TILE_PX, TILE_PX, false, Image.FORMAT_RGBA8)

	if kind == "choice_altar":
		return _build_choice_altar_image(pal_idx, 0, 0)
	elif kind == "safe_area":
		return _build_safe_area_image(pal_idx, 0, 0)
	elif kind == "enemy_tile" or kind == "boss_tile":
		var boss := kind == "boss_tile"
		var base := BOSS_TILE_COLOR if boss else Color("#962d26")
		var rim := Color("#32174e") if boss else Color("#471210")
		var hi := Color("#9a65cf") if boss else Color("#b5433b")
		var wear := Color("#542880") if boss else Color("#78211c")
		img.fill(base)
		for i in range(TILE_PX - 1):
			img.set_pixel(i, 0, hi)
			img.set_pixel(0, i, hi)
		for i in range(TILE_PX):
			img.set_pixel(TILE_PX - 1, i, rim)
			img.set_pixel(i, TILE_PX - 1, rim)
		for i in range(1, TILE_PX - 2):
			if (i % 7) != 0:
				img.set_pixel(i, TILE_PX - 2, wear)
				img.set_pixel(TILE_PX - 2, i, wear)
	else:
		img.fill(floor_col)
		var grid_col := floor_dark.lerp(floor_col, 0.25)
		var hi_col := floor_hi.lerp(floor_col, 0.35)
		for i in range(TILE_PX - 1):
			img.set_pixel(i, 0, hi_col)
			img.set_pixel(0, i, hi_col)
		for i in range(TILE_PX):
			img.set_pixel(TILE_PX - 1, i, grid_col)
			img.set_pixel(i, TILE_PX - 1, grid_col)

	return img


static func get_fog_feather_texture(unseen_mask_8bit: int) -> ImageTexture:
	# Smooth Euclidean-distance blurry fog veil drawn with TEXTURE_FILTER_LINEAR along
	# seen -> unseen frontiers so unexplored shadow edges look velvety blurry (never confused with crisp chasms).
	# Bits: 1=N, 2=E, 4=S, 8=W, 16=NE, 32=SE, 64=SW, 128=NW.
	var mask := _canonical_wall_mask(unseen_mask_8bit)
	if mask == 0:
		return null
	if _fog_feather_cache.has(mask):
		return _fog_feather_cache[mask]

	var bg := void_background_color()
	var img := Image.create(TILE_PX, TILE_PX, false, Image.FORMAT_RGBA8)
	var feather_r := 0.42
	var has_n := (mask & 1) != 0
	var has_e := (mask & 2) != 0
	var has_s := (mask & 4) != 0
	var has_w := (mask & 8) != 0
	var has_ne := (mask & 16) != 0
	var has_se := (mask & 32) != 0
	var has_sw := (mask & 64) != 0
	var has_nw := (mask & 128) != 0

	for y in range(TILE_PX):
		var v := (float(y) + 0.5) / float(TILE_PX)
		var inv_v := 1.0 - v
		for x in range(TILE_PX):
			var u := (float(x) + 0.5) / float(TILE_PX)
			var inv_u := 1.0 - u
			var min_d := 2.0
			if has_n:
				min_d = minf(min_d, v)
			if has_e:
				min_d = minf(min_d, inv_u)
			if has_s:
				min_d = minf(min_d, inv_v)
			if has_w:
				min_d = minf(min_d, u)
			if has_ne:
				min_d = minf(min_d, sqrt(inv_u * inv_u + v * v))
			if has_se:
				min_d = minf(min_d, sqrt(inv_u * inv_u + inv_v * inv_v))
			if has_sw:
				min_d = minf(min_d, sqrt(u * u + inv_v * inv_v))
			if has_nw:
				min_d = minf(min_d, sqrt(u * u + v * v))
			var alpha := 0.0
			if min_d < feather_r:
				var t := 1.0 - (min_d / feather_r)
				alpha = t * t * (3.0 - 2.0 * t)
			img.set_pixel(x, y, Color(bg.r, bg.g, bg.b, alpha))

	var tex := ImageTexture.create_from_image(img)
	_fog_feather_cache[mask] = tex
	return tex
