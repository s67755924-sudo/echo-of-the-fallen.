extends RefCounted
class_name SaveManager

const SAVE_PATH := "user://echo_of_the_fallen.save"

static func write_progress(data: Dictionary) -> void:
	var config := ConfigFile.new()
	for key in data.keys():
		config.set_value("progress", str(key), data[key])
	config.set_value("meta", "version", 1)
	config.save(SAVE_PATH)

static func read_progress() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return {}
	var result: Dictionary = {}
	for key in config.get_section_keys("progress"):
		result[key] = config.get_value("progress", key)
	return result

static func erase() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
