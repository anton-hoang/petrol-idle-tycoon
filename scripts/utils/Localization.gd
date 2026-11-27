extends Node
## Autoload: Localization
## Loads Vietnamese (vi) and English (en) JSON translation tables.

const SUPPORTED_LANGUAGES: Array[String] = ["vi", "en"]
const LOCALE_PATH_TEMPLATE: String = "res://data/localization/%s.json"

var current_language: String = "vi"
var _tables: Dictionary = {}


func _ready() -> void:
	_load_all_tables()
	var os_lang: String = OS.get_locale_language().to_lower()
	if os_lang in SUPPORTED_LANGUAGES:
		current_language = os_lang
	else:
		current_language = "en"


func _load_all_tables() -> void:
	for lang: String in SUPPORTED_LANGUAGES:
		var path: String = LOCALE_PATH_TEMPLATE % lang
		_tables[lang] = DataLoader.load_json(path)


func set_language(lang: String) -> void:
	var target: String = lang.to_lower()
	if not (target in SUPPORTED_LANGUAGES):
		target = "en"
	if target == current_language:
		return
	current_language = target
	if EventBus != null:
		EventBus.language_changed.emit(current_language)


func tr_key(key: String, params: Dictionary = {}) -> String:
	var table: Dictionary = _tables.get(current_language, {}) as Dictionary
	var text: String = str(table.get(key, ""))
	if text.is_empty():
		var fallback: Dictionary = _tables.get("en", {}) as Dictionary
		text = str(fallback.get(key, key))
	for p_key: Variant in params.keys():
		var token: String = "{%s}" % str(p_key)
		text = text.replace(token, str(params[p_key]))
	return text
