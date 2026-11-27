class_name TestRecommendedUpgrade
extends TestBase
## Unit tests for "NÊN MUA TIẾP" (Best Next Buy) ROI benefit-per-cost selection logic.


func run_all() -> void:
	var econ_script: Script = load("res://scripts/core/EconomyManager.gd") as Script

	# 1. Higher ROI (delta_ips / cost) wins when both are affordable
	var cands_roi: Array[Dictionary] = [
		{"id": "low_roi", "cost": 100.0, "delta_ips": 5.0, "is_maxed": false},   # ROI = 0.05
		{"id": "high_roi", "cost": 200.0, "delta_ips": 30.0, "is_maxed": false}, # ROI = 0.15
		{"id": "mid_roi", "cost": 150.0, "delta_ips": 15.0, "is_maxed": false}   # ROI = 0.10
	]
	assert_eq(
		econ_script.pick_best_upgrade_by_roi(cands_roi, 500.0),
		"high_roi",
		"Should pick upgrade with highest benefit/cost (ROI)"
	)

	# 2. Tie-breaker: equal ROI picks lower cost upgrade
	var cands_tie: Array[Dictionary] = [
		{"id": "expensive_same_roi", "cost": 400.0, "delta_ips": 40.0, "is_maxed": false}, # ROI = 0.10
		{"id": "cheap_same_roi", "cost": 100.0, "delta_ips": 10.0, "is_maxed": false}      # ROI = 0.10
	]
	assert_eq(
		econ_script.pick_best_upgrade_by_roi(cands_tie, 500.0),
		"cheap_same_roi",
		"Should prefer lower cost when ROI is equal"
	)

	# 3. Affordable upgrade wins over unaffordable higher-ROI upgrade so player has immediate action
	var cands_aff: Array[Dictionary] = [
		{"id": "can_buy_now", "cost": 80.0, "delta_ips": 4.0, "is_maxed": false},
		{"id": "too_expensive", "cost": 500.0, "delta_ips": 200.0, "is_maxed": false}
	]
	assert_eq(
		econ_script.pick_best_upgrade_by_roi(cands_aff, 100.0),
		"can_buy_now",
		"Should prefer affordable upgrade over unaffordable one"
	)

	# 4. Maxed upgrades are always excluded
	var cands_max: Array[Dictionary] = [
		{"id": "already_max", "cost": 10.0, "delta_ips": 999.0, "is_maxed": true},
		{"id": "next_valid", "cost": 250.0, "delta_ips": 12.0, "is_maxed": false}
	]
	assert_eq(
		econ_script.pick_best_upgrade_by_roi(cands_max, 1000.0),
		"next_valid",
		"Should ignore maxed upgrades"
	)

	# 5. When nothing is affordable, picks highest ROI unaffordable goal
	var cands_saving: Array[Dictionary] = [
		{"id": "bad_goal", "cost": 500.0, "delta_ips": 10.0, "is_maxed": false},  # ROI = 0.02
		{"id": "good_goal", "cost": 300.0, "delta_ips": 45.0, "is_maxed": false}  # ROI = 0.15
	]
	assert_eq(
		econ_script.pick_best_upgrade_by_roi(cands_saving, 50.0),
		"good_goal",
		"When saving up, should pick unaffordable upgrade with best ROI"
	)

	# 6. Empty or all-maxed list returns empty string safely
	var cands_all_max: Array[Dictionary] = [
		{"id": "m1", "cost": 10.0, "delta_ips": 5.0, "is_maxed": true}
	]
	assert_eq(
		econ_script.pick_best_upgrade_by_roi(cands_all_max, 500.0),
		"",
		"All-maxed candidates should return empty string"
	)

	# 7. Live EconomyManager integration check (when autoloads are active)
	if EconomyManager != null and GameState != null:
		var prev_money: float = GameState.money
		GameState.money = 120.0
		var info: Dictionary = EconomyManager.get_recommended_upgrade_info(["pump_speed", "signage_lights", "canopy"])
		assert_true(not str(info.get("upgrade_id", "")).is_empty(), "Live recommendation returns non-empty upgrade_id")
		assert_true(float(info.get("income_gain_pct", 0.0)) > 0.0, "Live recommendation computes positive % income gain")
		assert_true(float(info.get("progress_ratio", 0.0)) >= 0.0 and float(info.get("progress_ratio", 0.0)) <= 1.0, "Progress ratio stays in [0, 1]")
		var zone_info: Dictionary = EconomyManager.get_recommended_upgrade_info(["tire_garage", "parking_lot"])
		var z_id: String = str(zone_info.get("upgrade_id", ""))
		assert_true(z_id == "tire_garage" or z_id == "parking_lot", "Zone filter restricts recommendation to active zone")
		GameState.money = prev_money
