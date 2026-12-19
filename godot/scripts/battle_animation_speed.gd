extends RefCounted

const BASE_SPEED := 1.5
const IDS := ["half", "three_quarters", "normal", "speed_125", "fast", "speed_175", "very_fast"]
const MULTIPLIERS := [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0]
static var preset := "normal"


static func label(index: int) -> String:
	return ("x%.2f" % MULTIPLIERS[index]).trim_suffix("0")


static func select(value: String) -> void:
	preset = value if IDS.has(value) else "normal"


static func multiplier() -> float:
	return BASE_SPEED * MULTIPLIERS[IDS.find(preset)]


static func seconds(normal_seconds: float) -> float:
	return normal_seconds / multiplier()


static func advance(delta: float) -> float:
	return delta * multiplier()


static func load_settings(config: ConfigFile) -> void:
	select(str(config.get_value("game", "battle_animation_speed", "normal")))


static func save_settings(config: ConfigFile) -> void:
	config.set_value("game", "battle_animation_speed", preset)
