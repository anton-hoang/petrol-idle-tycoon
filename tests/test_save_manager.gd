class_name TestSaveManager
extends TestBase


func run_all() -> void:
	var save_script: GDScript = load("res://scripts/core/SaveManager.gd") as GDScript
	var sm: Node = save_script.new()
	sm.auto_save_enabled = false
	sm.save_path = "user://test_save_unit.json"
	sm.backup_path = "user://test_save_unit.json.bak"
	sm.tmp_path = "user://test_save_unit.json.tmp"
	sm.delete_save()

	# 1. Save and Load round-trip
	var sample_state: Dictionary = {
		"current_stage_id": "stage_1",
		"money": 12345.5,
		"gold_badges": 7,
		"upgrade_levels": {"pump_count": 3, "pump_speed": 12}
	}
	assert_true(sm.save_game(sample_state), "First save succeeds")
	var loaded: Dictionary = sm.load_game(false)
	assert_eq(int(loaded.get("save_version", 0)), 5, "Save version is 5")
	var st: Dictionary = loaded.get("state", {}) as Dictionary
	assert_approx(float(st.get("money", 0.0)), 12345.5, 0.01, "Money persisted accurately")
	assert_eq(int(st.get("gold_badges", 0)), 7, "Badges persisted accurately")

	# 2. Second save creates backup; corrupting primary recovers from backup
	var second_state: Dictionary = sample_state.duplicate(true)
	second_state["money"] = 99999.0
	assert_true(sm.save_game(second_state), "Second save succeeds and writes backup")
	var corrupt_file: FileAccess = FileAccess.open(sm.save_path, FileAccess.WRITE)
	corrupt_file.store_string("{corrupted_json!!!")
	corrupt_file.close()

	var recovered: Dictionary = sm.load_game(false)
	var rec_state: Dictionary = recovered.get("state", {}) as Dictionary
	assert_approx(float(rec_state.get("money", 0.0)), 12345.5, 0.01, "Corrupted primary recovers previous valid backup")

	# 3. Migration v1 -> v5
	var legacy_v1: Dictionary = {
		"save_version": 1,
		"state": {
			"cash": 555.0,
			"badges": 4
		}
	}
	var migrated: Dictionary = save_script.migrate_save_data(legacy_v1)
	assert_eq(int(migrated.get("save_version", 0)), 5, "Migrated version becomes 5")
	var mig_state: Dictionary = migrated.get("state", {}) as Dictionary
	assert_approx(float(mig_state.get("money", 0.0)), 555.0, 0.01, "Legacy cash migrated to money")
	assert_eq(int(mig_state.get("gold_badges", 0)), 4, "Legacy badges migrated to gold_badges")
	assert_true(mig_state.has("settings"), "Settings initialized on migration")
	assert_true(mig_state.has("branch_levels"), "City branch_levels initialized on v3 migration")
	assert_true(mig_state.has("staff_roster_levels"), "Staff roster initialized on v4 migration")
	assert_true(mig_state.has("store_shelf_levels"), "Store shelves initialized on v5 migration")

	sm.delete_save()
	sm.free()
