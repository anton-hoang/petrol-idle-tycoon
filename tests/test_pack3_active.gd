class_name TestPack3Active
extends TestBase


func run_all() -> void:
	var econ_script: GDScript = load("res://scripts/core/EconomyManager.gd") as GDScript
	var save_script: GDScript = load("res://scripts/core/SaveManager.gd") as GDScript

	# 1. Store Shelf value & Featured (+25%) bonus
	assert_approx(econ_script.compute_shelf_value(22.0, 11.0, 0, false, 1.25), 0.0, 0.01, "Locked shelf yields $0")
	assert_approx(econ_script.compute_shelf_value(22.0, 11.0, 1, false, 1.25), 22.0, 0.01, "Lv1 Phin Coffee = $22")
	assert_approx(econ_script.compute_shelf_value(22.0, 11.0, 1, true, 1.25), 27.5, 0.01, "Featured Lv1 Phin Coffee (+25%) = $27.5")
	assert_approx(econ_script.compute_shelf_value(55.0, 26.0, 3, true, 1.25), (55.0 + 52.0) * 1.25, 0.01, "Featured Lv3 Banh Mi")

	# 2. Convoy Chest reward scales with income/s and respects floor
	assert_approx(econ_script.compute_convoy_chest_reward(4.0, 25.0, 450.0), 450.0, 0.01, "Low income uses $450 floor")
	assert_approx(econ_script.compute_convoy_chest_reward(60.0, 25.0, 450.0), 1500.0, 0.01, "High income scales to 25s = $1500")

	# 3. Save v4 -> v5 migration preserves v4 roster and adds store shelves
	var v4_save: Dictionary = {
		"save_version": 4,
		"state": {
			"money": 3200.0,
			"staff_roster_levels": {"staff_bac_ba": 2},
			"tea_bar_level": 1
		}
	}
	var v5: Dictionary = save_script.migrate_save_data(v4_save)
	assert_eq(int(v5.get("save_version", 0)), 5, "Migrates v4 -> v5")
	var st: Dictionary = v5.get("state", {}) as Dictionary
	assert_true(st.has("store_shelf_levels"), "v5 state has store_shelf_levels")
	assert_eq(str(st.get("featured_shelf_id", "bad")), "", "v5 state initializes featured_shelf_id")
