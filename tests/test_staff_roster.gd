class_name TestStaffRoster
extends TestBase


func run_all() -> void:
	var econ_script: GDScript = load("res://scripts/core/EconomyManager.gd") as GDScript
	var save_script: GDScript = load("res://scripts/core/SaveManager.gd") as GDScript

	# 1. Named Hero skill bonus scaling & Fever 1.5x boost
	assert_approx(econ_script.compute_hero_bonus(0.25, 0.12, 0, false, 1.5), 0.0, 0.001, "Unhired hero gives 0% bonus")
	assert_approx(econ_script.compute_hero_bonus(0.25, 0.12, 1, false, 1.5), 0.25, 0.001, "Lv1 Bác Ba gives +25%")
	assert_approx(econ_script.compute_hero_bonus(0.25, 0.12, 1, true, 1.5), 0.375, 0.001, "Lv1 Bác Ba in FEVER gives +37.5%")
	assert_approx(econ_script.compute_hero_bonus(0.50, 0.20, 4, false, 1.5), 1.10, 0.001, "Lv4 Bé Na gives +110% car wash fee")

	# 2. Tea Bar stamina drain & Fever duration scaling
	assert_approx(econ_script.compute_stamina_drain_rate(2.1, 0.10, 0), 2.1, 0.01, "Lv0 Tea Bar base drain 2.1/s")
	assert_approx(econ_script.compute_stamina_drain_rate(2.1, 0.10, 5), 1.05, 0.01, "Lv5 Tea Bar halves stamina drain")
	assert_approx(econ_script.compute_fever_duration(20.0, 3.0, 0), 20.0, 0.01, "Lv0 Tea Bar Fever = 20s")
	assert_approx(econ_script.compute_fever_duration(20.0, 3.0, 4), 32.0, 0.01, "Lv4 Tea Bar Fever = 32s")

	# 3. Save v3 -> v5 migration preserves branches and initializes staff roster + store shelves
	var v3_save: Dictionary = {
		"save_version": 3,
		"state": {
			"money": 1500.0,
			"branch_levels": {"branch_village": 2, "branch_town": 1}
		}
	}
	var v5: Dictionary = save_script.migrate_save_data(v3_save)
	assert_eq(int(v5.get("save_version", 0)), 5, "Migrates v3 -> v5")
	var st: Dictionary = v5.get("state", {}) as Dictionary
	assert_true(st.has("staff_roster_levels"), "v5 state has staff_roster_levels")
	assert_eq(int(st.get("tea_bar_level", -1)), 0, "v5 state initializes tea_bar_level to 0")
	assert_true(st.has("store_shelf_levels"), "v5 state has store_shelf_levels")
