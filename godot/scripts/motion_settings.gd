extends RefCounted

static var screen_shake := true
static var hit_flash := true


static func load_settings(config: ConfigFile) -> void:
	screen_shake = config.get_value("game", "screen_shake", true) != false
	hit_flash = config.get_value("game", "hit_flash", true) != false


static func save_settings(config: ConfigFile) -> void:
	config.set_value("game", "screen_shake", screen_shake)
	config.set_value("game", "hit_flash", hit_flash)
