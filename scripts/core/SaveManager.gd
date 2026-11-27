extends Node
## Autoload: SaveManager
## Atomic JSON persistence with automatic backup fallback, versioning, migration, and 30s auto-save.

const SAVE_VERSION: int = 5
const DEFAULT_SAVE_PATH: String = "user://save.json"
const DEFAULT_BACKUP_PATH: String = "user://save.json.bak"
const DEFAULT_TMP_PATH: String = "user://save.json.tmp"
const AUTO_SAVE_INTERVAL_SEC: float = 30.0

var save_path: String = DEFAULT_SAVE_PATH
var backup_path: String = DEFAULT_BACKUP_PATH
var tmp_path: String = DEFAULT_TMP_PATH

var _auto_save_elapsed: float = 0.0
var auto_save_enabled: bool = true


func _process(delta: float) -> void:
	if not auto_save_enabled:
		return
	_auto_save_elapsed += delta
	if _auto_save_elapsed >= AUTO_SAVE_INTERVAL_SEC:
		_auto_save_elapsed = 0.0
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST \
		or what == NOTIFICATION_APPLICATION_PAUSED \
		or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()


func save_game(custom_state_dict: Dictionary = {}) -> bool:
	var payload: Dictionary = custom_state_dict
	if payload.is_empty():
		if GameState == null:
			return false
		payload = GameState.to_save_dict()

	var wrapper: Dictionary = {
		"save_version": SAVE_VERSION,
		"saved_at": Time.get_unix_time_from_system(),
		"state": payload
	}
	var json_text: String = JSON.stringify(wrapper, "\t")

	# 1. Write to temp file first
	var tmp_file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if tmp_file == null:
		push_error("SaveManager: Cannot open temp file %s" % tmp_path)
		if EventBus != null:
			EventBus.game_saved.emit(false)
		return false
	tmp_file.store_string(json_text)
	tmp_file.flush()
	tmp_file.close()

	# 2. Backup existing primary save if valid
	if FileAccess.file_exists(save_path):
		var old_content: String = FileAccess.get_file_as_string(save_path)
		if _parse_and_validate_json(old_content).size() > 0:
			var bak_file: FileAccess = FileAccess.open(backup_path, FileAccess.WRITE)
			if bak_file != null:
				bak_file.store_string(old_content)
				bak_file.flush()
				bak_file.close()

	# 3. Commit temp to primary save
	var main_file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if main_file == null:
		push_error("SaveManager: Cannot write primary save %s" % save_path)
		if EventBus != null:
			EventBus.game_saved.emit(false)
		return false
	main_file.store_string(json_text)
	main_file.flush()
	main_file.close()

	if EventBus != null:
		EventBus.game_saved.emit(true)
	return true


func load_game(apply_to_state: bool = true) -> Dictionary:
	var raw_dict: Dictionary = _try_read_save_file(save_path)
	if raw_dict.is_empty():
		# Fallback to backup if primary is missing or corrupted
		raw_dict = _try_read_save_file(backup_path)
		if not raw_dict.is_empty():
			push_warning("SaveManager: Recovered save from backup file.")

	if raw_dict.is_empty():
		if EventBus != null:
			EventBus.game_loaded.emit(false)
		return {}

	var migrated: Dictionary = migrate_save_data(raw_dict)
	var state_dict: Dictionary = migrated.get("state", {}) as Dictionary
	if apply_to_state and GameState != null and not state_dict.is_empty():
		GameState.from_save_dict(state_dict)
	if EventBus != null:
		EventBus.game_loaded.emit(true)
	return migrated


func delete_save() -> void:
	for path: String in [save_path, backup_path, tmp_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func has_save_file() -> bool:
	return FileAccess.file_exists(save_path) or FileAccess.file_exists(backup_path)


func _try_read_save_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	return _parse_and_validate_json(text)


static func _parse_and_validate_json(text: String) -> Dictionary:
	if text.strip_edges().is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var dict: Dictionary = parsed as Dictionary
	if not dict.has("save_version"):
		return {}
	if not dict.has("state") or typeof(dict["state"]) != TYPE_DICTIONARY:
		return {}
	return dict


static func migrate_save_data(raw_wrapper: Dictionary) -> Dictionary:
	## Upgrades older save formats safely to SAVE_VERSION without data loss.
	var data: Dictionary = raw_wrapper.duplicate(true)
	var ver: int = int(data.get("save_version", 1))
	var state: Dictionary = data.get("state", {}) as Dictionary

	# v1 -> v2 migration:
	# - Rename legacy "cash" -> "money"
	# - Rename legacy "badges" -> "gold_badges"
	# - Ensure "claimed_missions", "skill_levels", "unlocked_skins", and "settings" exist
	if ver < 2:
		if state.has("cash") and not state.has("money"):
			state["money"] = float(state["cash"])
			state.erase("cash")
		if state.has("badges") and not state.has("gold_badges"):
			state["gold_badges"] = int(state["badges"])
			state.erase("badges")
		if not state.has("claimed_missions"):
			state["claimed_missions"] = {}
		if not state.has("skill_levels"):
			state["skill_levels"] = {}
		if not state.has("unlocked_skins"):
			state["unlocked_skins"] = ["default"]
		if not state.has("settings"):
			state["settings"] = {
				"sfx_volume": 0.85,
				"music_volume": 0.65,
				"sfx_muted": false,
				"music_muted": false,
				"language_override": ""
			}
		ver = 2

	# v2 -> v3 migration:
	# - Initialize multi-branch city map state ("branch_levels", "active_branch_id", "max_branches_unlocked_total")
	if ver < 3:
		if not state.has("branch_levels"):
			state["branch_levels"] = {"branch_village": 1}
		if not state.has("active_branch_id"):
			state["active_branch_id"] = "branch_village"
		if not state.has("max_branches_unlocked_total"):
			state["max_branches_unlocked_total"] = 1
		ver = 3

	# v3 -> v4 migration:
	# - Initialize named staff roster ("staff_roster_levels") & iced tea bar ("tea_bar_level")
	if ver < 4:
		if not state.has("staff_roster_levels"):
			state["staff_roster_levels"] = {}
		if not state.has("tea_bar_level"):
			state["tea_bar_level"] = 0
		ver = 4

	# v4 -> v5 migration:
	# - Initialize Store Shelves ("store_shelf_levels", "featured_shelf_id")
	if ver < 5:
		if not state.has("store_shelf_levels"):
			state["store_shelf_levels"] = {}
		if not state.has("featured_shelf_id"):
			state["featured_shelf_id"] = ""
		ver = 5

	data["save_version"] = ver
	data["state"] = state
	return data
