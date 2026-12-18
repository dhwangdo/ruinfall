extends RefCounted

const IDS := ["normal", "fast", "very_fast"]
const MULTIPLIERS := [1.0, 1.5, 2.0]
static var preset := "normal"


static func label(index: int) -> String:
	return "x%.1f" % MULTIPLIERS[index]


static func select(value: String) -> void:
	preset = value if IDS.has(value) else "normal"


static func multiplier() -> float:
	return MULTIPLIERS[IDS.find(preset)]


static func seconds(normal_seconds: float) -> float:
	return normal_seconds / multiplier()


static func advance(delta: float) -> float:
	return delta * multiplier()


static func load_settings(config: ConfigFile) -> void:
	select(str(config.get_value("game", "battle_animation_speed", "normal")))


static func save_settings(config: ConfigFile) -> void:
	config.set_value("game", "battle_animation_speed", preset)
