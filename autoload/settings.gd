extends Node
## Player preferences (language, volumes, text speed), stored in user://settings.cfg.

const PATH := "user://settings.cfg"

var locale := "es"
var text_speed := 1.0
var touch_scale := 1.0
var volumes := {"Master": 1.0, "Music": 0.8, "SFX": 1.0, "Voice": 1.0}


func _ready() -> void:
	load_settings()
	apply()


func apply() -> void:
	TranslationServer.set_locale(locale)
	for bus_name in volumes:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, linear_to_db(volumes[bus_name]))


func set_locale(value: String) -> void:
	locale = value
	apply()
	save_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	locale = cfg.get_value("general", "locale", locale)
	text_speed = cfg.get_value("general", "text_speed", text_speed)
	touch_scale = cfg.get_value("general", "touch_scale", touch_scale)
	volumes = cfg.get_value("audio", "volumes", volumes)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("general", "locale", locale)
	cfg.set_value("general", "text_speed", text_speed)
	cfg.set_value("general", "touch_scale", touch_scale)
	cfg.set_value("audio", "volumes", volumes)
	cfg.save(PATH)
