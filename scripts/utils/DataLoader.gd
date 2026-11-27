class_name DataLoader
extends RefCounted
## Utility for loading and caching JSON data files under res://data/.

static var _cache: Dictionary = {}


static func load_json(path: String, use_cache: bool = true) -> Dictionary:
	if use_cache and _cache.has(path):
		return (_cache[path] as Dictionary).duplicate(true)

	if not FileAccess.file_exists(path):
		push_error("DataLoader: File not found: %s" % path)
		return {}

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("DataLoader: Could not open file: %s" % path)
		return {}

	var text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("DataLoader: Invalid JSON object in %s" % path)
		return {}

	var result: Dictionary = parsed as Dictionary
	if use_cache:
		_cache[path] = result
	return result.duplicate(true)


static func clear_cache() -> void:
	_cache.clear()
