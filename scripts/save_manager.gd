extends RefCounted
## Saves progress. Old saves from the echolocation version are ignored.

const SAVE_PATH := "user://echo_of_the_fallen_v2.save"

static func write_progress(data: Dictionary) -> void:
	var config := ConfigFile.new()
	for key in data.keys():
		config.set_value("progress", str(key), data[key])
	config.set_value("meta", "version", 2)
	config.save(SAVE_PATH)

static func read_progress() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK or not config.has_section("progress"):
		return {}
	var result: Dictionary = {}
	for key in config.get_section_keys("progress"):
		result[key] = config.get_value("progress", key)
	return result

static func erase() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
