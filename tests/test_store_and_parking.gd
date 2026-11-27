class_name TestStoreAndParking
extends TestBase


func run_all() -> void:
	var econ_script: GDScript = load("res://scripts/core/EconomyManager.gd") as GDScript

	# 1. Hourly parking fee calculation
	assert_approx(econ_script.compute_parking_fee(1, 16.0, 1.0), 16.0, 0.01, "1 hour parking @ $16/h")
	assert_approx(econ_script.compute_parking_fee(3, 16.0, 1.0), 48.0, 0.01, "3 hours parking @ $16/h = $48")
	assert_approx(econ_script.compute_parking_fee(4, 20.0, 1.5), 120.0, 0.01, "4 hours @ $20/h * 1.5x prestige = $120")

	# 2. Parking bay unlock scaling (2 -> 6 slots)
	assert_eq(econ_script.compute_parking_slots_for_level(1, 2, 6), 2, "Lv1 unlocks 2 parking bays")
	assert_eq(econ_script.compute_parking_slots_for_level(3, 2, 6), 3, "Lv3 unlocks 3 parking bays")
	assert_eq(econ_script.compute_parking_slots_for_level(5, 2, 6), 4, "Lv5 unlocks 4 parking bays")
	assert_eq(econ_script.compute_parking_slots_for_level(8, 2, 6), 5, "Lv8 unlocks 5 parking bays")
	assert_eq(econ_script.compute_parking_slots_for_level(12, 2, 6), 6, "Lv12 unlocks max 6 parking bays")

	# 3. Car Wash fee & speed scaling
	assert_approx(econ_script.compute_car_wash_fee(45.0, 1, 0.18, 1.0), 45.0, 0.01, "Lv1 car wash fee = $45")
	assert_approx(econ_script.compute_car_wash_fee(45.0, 6, 0.18, 2.0), 45.0 * 1.90 * 2.0, 0.01, "Lv6 car wash fee with 2x mult")
	assert_approx(econ_script.compute_car_wash_duration(5.5, 1, 0.10, 1.4), 5.5, 0.01, "Lv1 wash duration = 5.5s")
	assert_approx(econ_script.compute_car_wash_duration(5.5, 11, 0.10, 1.4), 2.75, 0.01, "Lv11 wash duration halved to 2.75s")
	assert_approx(econ_script.compute_car_wash_duration(5.5, 99, 0.10, 1.4), 1.4, 0.01, "Wash duration respects min cap")
