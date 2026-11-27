class_name TestMetaSystems
extends TestBase


func run_all() -> void:
	var gs_script: GDScript = load("res://scripts/core/GameState.gd") as GDScript
	var state: Node = gs_script.new()
	state.money = 500000.0
	state.run_revenue = 4000000.0
	state.lifetime_revenue = 4000000.0
	state.upgrade_levels["pump_count"] = 4
	state.upgrade_levels["manager"] = 2
	state.skill_levels["budget_traffic"] = 2
	state.sfx_volume = 0.4

	# Verify Prestige Reset vs Keep invariant
	var econ_script: GDScript = load("res://scripts/core/EconomyManager.gd") as GDScript
	var earned: int = econ_script.compute_prestige_badges(state.run_revenue)
	assert_eq(earned, 2, "4M revenue grants 2 Gold Badges")
	state.reset_for_prestige(earned)

	assert_eq(state.gold_badges, 2, "Badges accumulated on prestige")
	assert_eq(state.prestige_count, 1, "Prestige count incremented")
	assert_approx(state.run_revenue, 0.0, 0.01, "Run revenue resets to 0")
	assert_approx(state.lifetime_revenue, 4000000.0, 0.01, "Lifetime revenue preserved")
	assert_eq(state.get_upgrade_level("pump_count"), 1, "Pump count resets to 1")
	assert_eq(state.get_upgrade_level("manager"), 0, "Manager resets to 0")
	assert_eq(state.get_skill_level("budget_traffic"), 2, "Skill tree preserved across prestige")
	assert_approx(state.sfx_volume, 0.4, 0.001, "Settings preserved across prestige")

	# Verify serialization round-trip preserves meta + settings
	var saved: Dictionary = state.to_save_dict()
	var state2: Node = gs_script.new()
	state2.from_save_dict(saved)
	assert_eq(state2.gold_badges, 2, "Round-trip badges preserved")
	assert_eq(state2.get_skill_level("budget_traffic"), 2, "Round-trip skills preserved")
	assert_approx(state2.sfx_volume, 0.4, 0.001, "Round-trip audio setting preserved")

	state.free()
	state2.free()
