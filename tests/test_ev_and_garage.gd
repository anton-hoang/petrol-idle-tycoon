class_name TestEvAndGarage
extends TestBase


func run_all() -> void:
	var econ_script: GDScript = load("res://scripts/core/EconomyManager.gd") as GDScript

	# 1. Tire & Oil Garage fee & duration scaling
	assert_approx(econ_script.compute_garage_service_fee(75.0, 0, 0.20, 1.0), 0.0, 0.01, "Lv0 garage pays $0")
	assert_approx(econ_script.compute_garage_service_fee(75.0, 1, 0.20, 1.0), 75.0, 0.01, "Lv1 garage fee = $75")
	assert_approx(econ_script.compute_garage_service_fee(75.0, 6, 0.20, 2.0), 75.0 * 2.0 * 2.0, 0.01, "Lv6 garage fee with 2x mult = $300")
	assert_approx(econ_script.compute_garage_service_duration(7.5, 1, 0.09, 2.0), 7.5, 0.01, "Lv1 garage duration = 7.5s")
	assert_approx(econ_script.compute_garage_service_duration(7.5, 99, 0.09, 2.0), 2.0, 0.01, "Garage duration respects min cap 2.0s")

	# 2. EV Supercharger bay count (including Cảng Xanh free eco bay!)
	assert_eq(econ_script.compute_ev_bay_count(0, 4, false), 0, "Lv0 normal branch = 0 EV bays")
	assert_eq(econ_script.compute_ev_bay_count(0, 4, true), 1, "Lv0 Eco-Port grants 1 free EV bay")
	assert_eq(econ_script.compute_ev_bay_count(1, 4, false), 1, "Lv1 normal branch = 1 EV bay")
	assert_eq(econ_script.compute_ev_bay_count(1, 4, true), 2, "Lv1 Eco-Port grants 2 EV bays")
	assert_eq(econ_script.compute_ev_bay_count(4, 4, false), 2, "Lv4 normal branch unlocks 2 EV bays")

	# 3. EV Supercharger high fee & slow strategic charge scaling + Eco-Port 1.5x bonus
	assert_approx(econ_script.compute_ev_charge_fee(140.0, 1, 0.24, 1.0, 1.0), 140.0, 0.01, "Lv1 EV fee = $140")
	assert_approx(econ_script.compute_ev_charge_fee(140.0, 1, 0.24, 1.0, 1.5), 210.0, 0.01, "Eco-Port 1.5x EV fee = $210")
	assert_approx(econ_script.compute_ev_charge_duration(14.0, 1, 0.08, 4.5, 1.0), 14.0, 0.01, "Lv1 EV slow charge = 14.0s")
	assert_approx(econ_script.compute_ev_charge_duration(14.0, 1, 0.08, 4.5, 1.5), 14.0 / 1.5, 0.02, "Eco-Port 1.5x EV charge speed")
	assert_approx(econ_script.compute_ev_charge_duration(14.0, 99, 0.08, 4.5, 1.5), 4.5, 0.01, "EV charge respects min cap 4.5s")
