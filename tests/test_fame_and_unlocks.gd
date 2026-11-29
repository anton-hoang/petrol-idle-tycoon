class_name TestFameAndUnlocks
extends TestBase
## Unit tests for:
## 1. Fresh-start lock gating (only 1 pump open; store, parking, car wash, garage, EV locked)
## 2. Reputation ("Độ Nổi Tiếng") tiers, traffic scaling, pedestrian crowd & tip bonuses


func run_all() -> void:
	var econ_script: Script = load("res://scripts/core/EconomyManager.gd") as Script

	# 1. Pure Reputation tier progression (0 -> 300+)
	var t0: Dictionary = econ_script.compute_reputation_tier(0)
	assert_eq(int(t0["tier_index"]), 0, "0 fame starts at Tier 0 (Vắng Khách)")
	assert_approx(float(t0["spawn_mult"]), 0.42, 0.01, "Tier 0 spawn_mult is slow (0.42x)")
	assert_eq(int(t0["pedestrians"]), 2, "Tier 0 starts quiet with 2 pedestrians")

	var t1: Dictionary = econ_script.compute_reputation_tier(25)
	assert_eq(int(t1["tier_index"]), 1, "25 fame reaches Tier 1 (Quen Mặt)")
	assert_true(float(t1["spawn_mult"]) > float(t0["spawn_mult"]), "Tier 1 attracts cars faster than Tier 0")
	assert_true(int(t1["pedestrians"]) > int(t0["pedestrians"]), "Tier 1 has more pedestrians than Tier 0")

	var t3: Dictionary = econ_script.compute_reputation_tier(120)
	assert_eq(int(t3["tier_index"]), 3, "120 fame reaches Tier 3 (Nổi Tiếng)")
	assert_true(float(t3["vip_mult"]) > 1.0, "Tier 3 boosts VIP attraction above 1.0x")
	assert_true(float(t3["tip_bonus"]) > 0.0, "Tier 3 grants positive tip bonus")

	var t5: Dictionary = econ_script.compute_reputation_tier(350)
	assert_eq(int(t5["tier_index"]), 5, "350 fame reaches max Tier 5 (Huyền Thoại)")
	assert_true(bool(t5["is_max_tier"]), "Tier 5 is max tier")
	assert_approx(float(t5["progress_ratio"]), 1.0, 0.001, "Max tier progress ratio is 1.0")

	# 2. Fresh-start unlock state & live Reputation scaling
	if EconomyManager != null and GameState != null:
		var saved: Dictionary = GameState.to_save_dict()
		GameState.reset_all()

		assert_eq(GameState.get_upgrade_level("pump_count"), 1, "Fresh game starts with exactly 1 pump")
		assert_eq(GameState.get_upgrade_level("convenience_store"), 0, "Mini-Mart starts locked (Lv0)")
		assert_eq(GameState.get_upgrade_level("parking_lot"), 0, "Parking Lot starts locked (Lv0)")
		assert_eq(GameState.get_upgrade_level("car_wash"), 0, "Car Wash starts locked (Lv0)")
		assert_eq(GameState.get_upgrade_level("tire_garage"), 0, "Tire Garage starts locked (Lv0)")
		assert_eq(GameState.get_upgrade_level("ev_charger"), 0, "EV Charger starts locked (Lv0)")

		assert_eq(EconomyManager.get_parking_slot_count(), 0, "Locked parking has 0 slots")
		assert_approx(EconomyManager.get_store_shop_chance(), 0.0, 0.001, "Locked store has 0% shop chance")
		assert_approx(EconomyManager.get_store_walkin_expected_income_per_sec(), 0.0, 0.001, "Locked store earns $0 walk-in")
		assert_approx(EconomyManager.get_car_wash_expected_income_per_sec(), 0.0, 0.001, "Locked car wash earns $0")

		var start_fame: int = EconomyManager.get_reputation_score()
		var start_interval: float = EconomyManager.get_spawn_interval_sec()
		assert_eq(start_fame, 0, "Fresh game starts at 0 Reputation")
		assert_true(start_interval > 6.0, "Fresh game spawns cars slowly (>6s interval)")

		# Unlock facilities & upgrade signage -> Reputation grows & traffic speeds up!
		GameState.set_upgrade_level("convenience_store", 1)
		GameState.set_upgrade_level("parking_lot", 1)
		GameState.set_upgrade_level("car_wash", 1)
		GameState.set_upgrade_level("signage_lights", 3)
		var grown_fame: int = EconomyManager.get_reputation_score()
		var grown_interval: float = EconomyManager.get_spawn_interval_sec()
		assert_true(grown_fame >= 50, "Unlocking facilities & signage raises Reputation to >=50")
		assert_true(grown_interval < start_interval * 0.55, "Higher Reputation significantly speeds up customer arrivals")
		assert_true(EconomyManager.get_parking_slot_count() >= 2, "Unlocked parking opens bays")
		assert_true(EconomyManager.get_store_shop_chance() > 0.25, "Unlocked store attracts shoppers")

		# 3-Tier Visual Progression milestones (Lv.1-5 / Lv.6-15 / Lv.16+)
		assert_eq(EconomyManager.get_visual_tier(0), 1, "Lv.0 is Visual Tier 1 (Startup)")
		assert_eq(EconomyManager.get_visual_tier(5), 1, "Lv.5 is Visual Tier 1 (Startup)")
		assert_eq(EconomyManager.get_visual_tier(6), 2, "Lv.6 evolves to Visual Tier 2 (Mid-tier)")
		assert_eq(EconomyManager.get_visual_tier(15), 2, "Lv.15 stays Visual Tier 2 (Mid-tier)")
		assert_eq(EconomyManager.get_visual_tier(16), 3, "Lv.16 evolves to Visual Tier 3 (Tycoon)")
		assert_eq(EconomyManager.get_visual_tier(30), 3, "Lv.30 stays Visual Tier 3 (Tycoon)")

		GameState.set_upgrade_level("canopy", 2)
		GameState.set_upgrade_level("pump_speed", 3)
		assert_eq(EconomyManager.get_station_ground_tier(), 1, "Ground stays Tier 1 at Lv.2/3")
		GameState.set_upgrade_level("canopy", 8)
		assert_eq(EconomyManager.get_station_ground_tier(), 2, "Ground upgrades to Tier 2 at Canopy Lv.8")
		GameState.set_upgrade_level("pump_speed", 18)
		assert_eq(EconomyManager.get_station_ground_tier(), 3, "Ground upgrades to Tier 3 at Pump Lv.18")

		# 3-Track Dynamic BGM selection (Main / Rain / Sunset)
		assert_eq(AudioManager.compute_target_bgm_key("", 0.0), "main", "Sunny daytime plays main BGM")
		assert_eq(AudioManager.compute_target_bgm_key("", 0.35), "sunset", "Sunset dusk plays sunset BGM")
		assert_eq(AudioManager.compute_target_bgm_key("", 1.0), "sunset", "Night plays sunset BGM")
		assert_eq(AudioManager.compute_target_bgm_key("rainstorm", 0.0), "rain", "Rainstorm daytime plays rain BGM")
		assert_eq(AudioManager.compute_target_bgm_key("rainstorm", 0.9), "rain", "Rainstorm overrides sunset BGM")
		assert_true(ResourceLoader.exists("res://assets/audio/music/bgm_main.mp3"), "bgm_main.mp3 exists")
		assert_true(ResourceLoader.exists("res://assets/audio/music/bgm_rain.mp3"), "bgm_rain.mp3 exists")
		assert_true(ResourceLoader.exists("res://assets/audio/music/bgm_sunset.mp3"), "bgm_sunset.mp3 exists")
		assert_true(load("res://assets/audio/music/bgm_main.mp3") is AudioStreamMP3, "bgm_main.mp3 loads as AudioStreamMP3")
		assert_true(load("res://assets/audio/music/bgm_rain.mp3") is AudioStreamMP3, "bgm_rain.mp3 loads as AudioStreamMP3")
		assert_true(load("res://assets/audio/music/bgm_sunset.mp3") is AudioStreamMP3, "bgm_sunset.mp3 loads as AudioStreamMP3")

		# Vehicle off-screen spawn/exit bounds across expanded map (-120..680)
		assert_true(VehicleSpawner.SPAWN_X < -120.0, "VehicleSpawner spawns off-screen west of -120")
		assert_true(Vehicle.EXIT_X > 680.0, "Vehicle exits off-screen east of 680")
		assert_true(ParkingCar.SPAWN_POS.x < -120.0, "ParkingCar spawns off-screen west of -120")
		assert_true(ParkingCar.EXIT_END_X > 680.0, "ParkingCar exits off-screen east of 680")
		assert_true(GarageCar.SPAWN_POS.x < -120.0, "GarageCar spawns off-screen west of -120")
		assert_true(GarageCar.EXIT_END.x > 680.0, "GarageCar exits off-screen east of 680")
		assert_true(CarWashCar.SPAWN_POS.x < -120.0, "CarWashCar spawns off-screen west of -120")
		assert_true(CarWashCar.EXIT_END.x > 680.0, "CarWashCar exits off-screen east of 680")
		assert_true(EVChargingCar.SPAWN_X < -120.0, "EVChargingCar spawns off-screen west of -120")
		assert_true(EVChargingCar.EXIT_END_X > 680.0, "EVChargingCar exits off-screen east of 680")

		# Broken Car event strictly gated behind Garage unlock
		GameState.reset_all()
		var evt_sys: InteractiveEventSystem = InteractiveEventSystem.new()
		assert_true(not evt_sys.is_broken_car_eligible(), "Broken car event blocked when Garage is locked (Lv0)")
		GameState.set_upgrade_level("tire_garage", 1)
		assert_true(evt_sys.is_broken_car_eligible(), "Broken car event allowed once Garage is unlocked (Lv1)")
		evt_sys.free()

		# Locked Convenience Store blocks pedestrians & Store Land Expansion
		GameState.reset_all()
		GameState.money = 50000.0
		assert_true(Pedestrian.STORE_FORBIDDEN_RECT.has_point(Vector2(268.0, 120.0)), "Store interior falls inside forbidden rect")
		assert_true(not Pedestrian.STORE_FORBIDDEN_RECT.has_point(Vector2(204.0, 172.0)), "Exterior sidewalk is outside store forbidden rect")
		assert_true(not EconomyManager.buy_store_land_expansion(), "Cannot buy store land expansion while store is locked")
		assert_eq(GameState.store_land_level, 0, "Store land stays Lv0 while store is locked")

		# Unlock Store -> Buy Land Expansion Lv.1 & Lv.2 -> Verify bonuses & save round-trip
		GameState.set_upgrade_level("convenience_store", 1)
		var base_basket: float = EconomyManager.get_store_customer_basket_value()
		var base_chance: float = EconomyManager.get_store_shop_chance()
		var base_fame: int = EconomyManager.get_reputation_score()
		assert_true(EconomyManager.buy_store_land_expansion(), "Store Land Lv.1 purchase succeeds")
		assert_eq(GameState.store_land_level, 1, "Store Land is now Lv.1")
		assert_approx(EconomyManager.get_store_land_basket_multiplier(), 1.35, 0.001, "Lv.1 grants +35% store basket multiplier")
		assert_true(EconomyManager.get_store_customer_basket_value() > base_basket * 1.30, "Lv.1 increases basket value")
		assert_true(EconomyManager.get_store_shop_chance() > base_chance + 0.05, "Lv.1 increases pedestrian shop chance")
		assert_eq(EconomyManager.get_reputation_score(), base_fame + 15, "Lv.1 grants +15 Reputation")

		assert_true(EconomyManager.buy_store_land_expansion(), "Store Land Lv.2 purchase succeeds")
		assert_eq(GameState.store_land_level, 2, "Store Land is now Lv.2")
		assert_approx(EconomyManager.get_store_land_basket_multiplier(), 1.75, 0.001, "Lv.2 grants +75% store basket multiplier")
		assert_eq(EconomyManager.get_reputation_score(), base_fame + 35, "Lv.2 grants +35 total Reputation")
		assert_true(not EconomyManager.buy_store_land_expansion(), "Cannot buy beyond max Store Land level (Lv.2)")

		var land_save: Dictionary = GameState.to_save_dict()
		GameState.reset_all()
		assert_eq(GameState.store_land_level, 0, "Reset clears store_land_level to 0")
		GameState.from_save_dict(land_save)
		assert_eq(GameState.store_land_level, 2, "Save/Load round-trip preserves store_land_level=2")

		GameState.from_save_dict(saved)
