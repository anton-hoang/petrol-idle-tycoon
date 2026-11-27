class_name TestEconomy
extends TestBase


func run_all() -> void:
	var econ_script: GDScript = load("res://scripts/core/EconomyManager.gd") as GDScript

	# 1. Cost formula: cost(n) = base * growth ^ n
	var c0: float = econ_script.compute_level_cost(100.0, 1.15, 0)
	var c1: float = econ_script.compute_level_cost(100.0, 1.15, 1)
	var c5: float = econ_script.compute_level_cost(100.0, 1.15, 5)
	assert_approx(c0, 100.0, 0.001, "Level 0 cost")
	assert_approx(c1, 115.0, 0.001, "Level 1 cost")
	assert_approx(c5, 100.0 * pow(1.15, 5.0), 0.01, "Level 5 cost")

	# 2. Bulk cost equals manual sum of 10 levels
	var manual_sum: float = 0.0
	for i: int in range(3, 13):
		manual_sum += econ_script.compute_level_cost(50.0, 1.15, i)
	var bulk_sum: float = econ_script.compute_bulk_cost(50.0, 1.15, 3, 10)
	assert_approx(bulk_sum, manual_sum, 0.01, "Bulk x10 geometric sum matches loop sum")

	# 3. Max affordable levels
	var budget_for_10: float = bulk_sum + 0.05
	var max_n: int = econ_script.compute_max_affordable_levels(50.0, 1.15, 3, budget_for_10, 100)
	assert_eq(max_n, 10, "Max affordable equals exact count for budget")
	var max_capped: int = econ_script.compute_max_affordable_levels(50.0, 1.15, 3, 1e12, 7)
	assert_eq(max_capped, 7, "Max affordable respects max_addable cap")

	# 4. Prestige badges & multiplier
	assert_eq(econ_script.compute_prestige_badges(999999.0), 0, "Below threshold gives 0 badges")
	assert_eq(econ_script.compute_prestige_badges(1000000.0), 1, "1M revenue gives 1 badge")
	assert_eq(econ_script.compute_prestige_badges(4000000.0), 2, "4M revenue gives 2 badges")
	assert_eq(econ_script.compute_prestige_badges(9000000.0), 3, "9M revenue gives 3 badges")
	assert_eq(econ_script.compute_prestige_badges(4000000.0, 1000000.0, 1.5), 3, "Badge gain skill mult applies")
	assert_approx(econ_script.compute_prestige_multiplier(5, 0.10), 1.50, 0.001, "5 badges = +50% (1.5x)")

	# 5. Offline earnings & anti-rollback
	assert_approx(econ_script.compute_offline_earnings(100.0, 3600.0, false, 8.0, 0.50), 0.0, 0.001, "No manager = 0 offline")
	assert_approx(econ_script.compute_offline_earnings(100.0, 3600.0, true, 8.0, 0.50), 180000.0, 0.1, "1h @ 100/s * 50% = 180K")
	assert_approx(econ_script.compute_offline_earnings(100.0, 20.0 * 3600.0, true, 8.0, 0.50), 100.0 * 8.0 * 3600.0 * 0.50, 0.1, "Capped at 8 hours")
	assert_approx(TimeManager.compute_safe_elapsed_seconds(1000.0, 900.0), 0.0, 0.001, "Clock rollback returns 0 elapsed")
	assert_approx(TimeManager.compute_safe_elapsed_seconds(1000.0, 1600.0), 600.0, 0.001, "Normal elapsed time")
