extends RefCounted

# Source paths and licensing are recorded in assets/enemies/dcss/PROVENANCE.md.
const TILES := {
	"사형집행인": preload("res://assets/enemies/dcss/death_knight.png"),
	"사슬에 묶인 용": preload("res://assets/enemies/dcss/swamp_dragon.png"),
	"폭군": preload("res://assets/enemies/dcss/vault_guard.png"),
	"저주의 석상": preload("res://assets/enemies/dcss/air_elementalist_statue.png"),
	"전쟁의 석상": preload("res://assets/enemies/dcss/fire_elementalist_statue.png"),
	"태양왕": preload("res://assets/enemies/dcss/seraph.png"),
	"달의 여왕": preload("res://assets/enemies/dcss/enchantress.png"),
	"황금 갑주": preload("res://assets/enemies/dcss/daeva.png"),
	"좌초한 레비아탄": preload("res://assets/enemies/dcss/jormungandr.png"),
	"유리 기사": preload("res://assets/enemies/dcss/deep_elf_knight.png"),
	"유리 벌": preload("res://assets/enemies/dcss/simulacrum_bee.png"),
	"주황 슬라임": preload("res://assets/enemies/dcss/jelly.png"),
	"쥐": preload("res://assets/enemies/dcss/rat.png"),
	"하수구 쥐": preload("res://assets/enemies/dcss/river_rat.png"),
	"실을 짜는 거미": preload("res://assets/enemies/dcss/wolf_spider.png"),
	"알집 바퀴": preload("res://assets/enemies/dcss/giant_cockroach.png"),
	"새끼 바퀴": preload("res://assets/enemies/dcss/giant_cockroach.png"),
	"골렘": preload("res://assets/enemies/dcss/iron_golem.png"),
	"문지기 골렘": preload("res://assets/enemies/dcss/guardian_golem.png"),
	"굶주린 들개": preload("res://assets/enemies/dcss/hound.png"),
	"수색견": preload("res://assets/enemies/dcss/war_dog.png"),
	"썩은 송장": preload("res://assets/enemies/dcss/necrophage.png"),
	"해골 궁수": preload("res://assets/enemies/dcss/skeleton_humanoid_small.png"),
	"녹슨 갑옷": preload("res://assets/enemies/dcss/vault_warden.png"),
	"채찍 간수": preload("res://assets/enemies/dcss/ironbrand_convoker.png"),
	"부식성 슬라임": preload("res://assets/enemies/dcss/acid_blob.png"),
	"도깨비": preload("res://assets/enemies/dcss/goblin.png"),
	"저주술사": preload("res://assets/enemies/dcss/necromancer.png"),
	"미라 전사": preload("res://assets/enemies/dcss/guardian_mummy.png"),
	"가시 딱정벌레": preload("res://assets/enemies/dcss/boulder_beetle.png"),
	"산성 딱정벌레": preload("res://assets/enemies/dcss/boring_beetle.png"),
	"도굴꾼": preload("res://assets/enemies/dcss/big_kobold.png"),
	"모래 거인": preload("res://assets/enemies/dcss/stone_giant.png"),
	"태양 사제": preload("res://assets/enemies/dcss/deep_elf_high_priest.png"),
	"신기루": preload("res://assets/enemies/dcss/rakshasa.png"),
	"자칼": preload("res://assets/enemies/dcss/jackal.png"),
	"사막 전갈": preload("res://assets/enemies/dcss/emperor_scorpion.png"),
	"아누비스 근위병": preload("res://assets/enemies/dcss/anubis_guard.png"),
	"독사": preload("res://assets/enemies/dcss/mana_viper.png"),
	"모래 정령": preload("res://assets/enemies/dcss/air_elemental.png"),
	"분노의 나방": preload("res://assets/enemies/dcss/moth_of_wrath.png"),
	"보물 항아리": preload("res://assets/enemies/dcss/misc_bottle.png"),
	"신기루 분신": preload("res://assets/enemies/dcss/rakshasa.png"),
	"청소부": preload("res://assets/enemies/dcss/ogre.png"),
	"간수": preload("res://assets/enemies/dcss/vault_guard.png"),
	"거대 지룡": preload("res://assets/enemies/dcss/swamp_dragon.png"),
	"진흙 인형": preload("res://assets/enemies/dcss/earth_elemental.png"),
	"꼭두각시 거병": preload("res://assets/enemies/dcss/guardian_golem.png"),
	"인형술사": preload("res://assets/enemies/dcss/deep_elf_sorcerer.png"),
	"핏빛 광전사": preload("res://assets/enemies/dcss/orc_warrior.png"),
	"족쇄 간수": preload("res://assets/enemies/dcss/death_knight.png"),
	"피의 기수": preload("res://assets/enemies/dcss/hell_knight.png"),
	"칼잡이": preload("res://assets/enemies/dcss/orc.png"),
	"도깨비불": preload("res://assets/enemies/dcss/will_o_the_wisp.png"),
	"화약 운반병": preload("res://assets/enemies/dcss/deep_dwarf_artificer.png"),
	"대형 망치병": preload("res://assets/enemies/dcss/hill_giant.png"),
	"봉인 파수꾼": preload("res://assets/enemies/dcss/crystal_guardian.png"),
	"발효 슬라임": preload("res://assets/enemies/dcss/azure_jelly.png"),
	"압수관": preload("res://assets/enemies/dcss/orc_knight.png"),
}


const EQUIPMENT := {
	"해골 궁수": preload("res://assets/enemies/dcss/bow.png"),
	"채찍 간수": preload("res://assets/enemies/dcss/whip.png"),
}
static var _equipped_tiles := {}


static func texture_for(enemy: Dictionary) -> Texture2D:
	var enemy_name := str(enemy.get("name", ""))
	if not EQUIPMENT.has(enemy_name):
		return TILES.get(enemy_name)
	if not _equipped_tiles.has(enemy_name):
		var base: Image = TILES[enemy_name].get_image().duplicate()
		var weapon: Image = EQUIPMENT[enemy_name].get_image()
		base.blend_rect(weapon, Rect2i(Vector2i.ZERO, weapon.get_size()), Vector2i.ZERO)
		_equipped_tiles[enemy_name] = ImageTexture.create_from_image(base)
	return _equipped_tiles[enemy_name]


static func battle_rect(enemy: Dictionary, available: Vector2) -> Rect2:
	var side := 48.0 if str(enemy.get("name", "")) in ["새끼 바퀴", "신기루 분신"] else 64.0
	return Rect2(((available - Vector2.ONE * side) * 0.5).round(), Vector2.ONE * side)


static func map_rects(cell: Rect2, count: int) -> Array[Rect2]:
	var result: Array[Rect2] = []
	var side := cell.size.x * 0.56
	if count == 4:
		for index in count:
			var offset := Vector2(index % 2 - 0.5, index / 2 - 0.5) * cell.size.x * 0.46
			result.append(Rect2(cell.get_center() + offset - Vector2.ONE * side * 0.5, Vector2.ONE * side))
		return result
	var step := cell.size.x * 0.32
	for index in count:
		var offset := (index - (count - 1) * 0.5) * step
		var lift := -cell.size.y * 0.07 if count > 1 and index % 2 == 0 else 0.0
		result.append(Rect2(Vector2(cell.get_center().x - side * 0.5 + offset,
			cell.position.y + cell.size.y * 0.24 + lift), Vector2.ONE * side))
	return result
