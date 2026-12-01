class_name TestGameplayDepth
extends TestBase
## Unit tests for Group 2 Gameplay & Economy Depth Pack:
## 1. 3 Fuel Types (RON 92 / RON 95 / Diesel) pricing, unlock, income boost, persistence
## 2. 3 Expandable Map Land Plots (Billboard / Truck Park / Rest Stop) bonuses & persistence
## 3. New Missions & Achievements stat hooks
## 4. Finance Report revenue breakdown & source bucketing


func run_all() -> void:
	if EconomyManager == null or GameState == null:
		return
	var saved: Dictionary = GameState.to_save_dict()
	GameState.reset_all()

	# 1. 3 Fuel Types (RON 92 / RON 95 / Diesel)
	assert_eq(EconomyManager.get_fuel_type_ids().size(), 3, "Exactly 3 fuel types configured")
	assert_true(GameState.is_fuel_type_unlocked("ron92"), "RON 92 starts unlocked")
	assert_true(not GameState.is_fuel_type_unlocked("ron95"), "RON 95 starts locked")
	assert_true(not GameState.is_fuel_type_unlocked("diesel"), "Diesel starts locked")
	assert_eq(EconomyManager.get_vehicle_effective_fuel_type("taxi"), "ron92", "Locked RON 95 falls back gracefully to RON 92")
	assert_eq(EconomyManager.get_vehicle_effective_fuel_type("small_truck"), "ron92", "Locked Diesel falls back gracefully to RON 92")

	var taxi_ron92_inc: float = EconomyManager.calculate_vehicle_income("taxi")
	var truck_ron92_inc: float = EconomyManager.calculate_vehicle_income("small_truck")
	GameState.money = 50000.0
	assert_true(EconomyManager.unlock_fuel_type("ron95"), "Unlocking RON 95 succeeds")
	assert_true(GameState.is_fuel_type_unlocked("ron95"), "RON 95 is now unlocked")
	assert_eq(EconomyManager.get_vehicle_effective_fuel_type("taxi"), "ron95", "Taxi switches to RON 95 once unlocked")
	assert_true(EconomyManager.calculate_vehicle_income("taxi") > taxi_ron92_inc * 1.25, "RON 95 significantly increases taxi income")

	assert_true(EconomyManager.unlock_fuel_type("diesel"), "Unlocking Diesel succeeds")
	assert_eq(GameState.get_unlocked_fuel_type_count(), 3, "All 3 fuel types unlocked")
	assert_eq(EconomyManager.get_vehicle_effective_fuel_type("small_truck"), "diesel", "Truck switches to Diesel once unlocked")
	assert_true(EconomyManager.calculate_vehicle_income("small_truck") > truck_ron92_inc * 1.12, "Diesel increases truck income")
	assert_true(EconomyManager.get_fuel_type_margin("ron95") > EconomyManager.get_fuel_type_margin("ron92"), "RON 95 yields higher profit margin/L than RON 92")

	# 2. 3 Expandable Map Land Plots
	assert_eq(EconomyManager.get_map_plot_ids().size(), 3, "3 expandable map land plots configured")
	var base_brand: float = EconomyManager.get_player_brand_score()
	var base_fame: int = EconomyManager.get_reputation_score()
	var base_pat: float = EconomyManager.get_patience_multiplier()
	var base_truck_w: float = EconomyManager.get_branch_vehicle_weight("small_truck")

	assert_true(EconomyManager.buy_or_upgrade_map_plot("land_billboard"), "Billboard Lv.1 purchase succeeds")
	assert_true(EconomyManager.get_player_brand_score() > base_brand + 0.20, "Billboard boosts brand attractiveness vs rival")
	assert_true(EconomyManager.get_reputation_score() >= base_fame + 22, "Billboard boosts Reputation")

	assert_true(EconomyManager.buy_or_upgrade_map_plot("land_truck_park"), "Truck Park Lv.1 purchase succeeds")
	assert_true(EconomyManager.get_branch_vehicle_weight("small_truck") > base_truck_w * 1.35, "Truck Park boosts Diesel truck spawn weight")

	assert_true(EconomyManager.buy_or_upgrade_map_plot("land_rest_stop"), "Rest Stop Lv.1 purchase succeeds")
	assert_true(EconomyManager.get_patience_multiplier() > base_pat + 0.15, "Rest Stop boosts customer patience")
	assert_true(EconomyManager.get_map_land_passive_income_per_sec() > 30.0, "Map landmarks generate substantial passive $/s")
	assert_eq(GameState.get_map_plots_owned_count(), 3, "All 3 map plots owned")

	# Upgrade Billboard to Lv.2 & verify max cap
	assert_true(EconomyManager.buy_or_upgrade_map_plot("land_billboard"), "Billboard Lv.2 upgrade succeeds")
	assert_true(not EconomyManager.buy_or_upgrade_map_plot("land_billboard"), "Cannot upgrade Billboard past Lv.2")

	# 3. New Mission Stat Hooks
	GameState.set_upgrade_level("convenience_store", 1)
	EconomyManager.buy_store_land_expansion()
	assert_eq(int(GameState.get_stat_value("store_land_level")), 1, "store_land_level stat matches 1")
	assert_eq(int(GameState.get_stat_value("fuel_types_unlocked")), 3, "fuel_types_unlocked stat matches 3")
	assert_eq(int(GameState.get_stat_value("map_plots_owned")), 3, "map_plots_owned stat matches 3")
	assert_true(GameState.get_stat_value("reputation_score") >= 100.0, "reputation_score stat reflects Fame growth")
	assert_true(GameState.get_stat_value("reputation_stars") >= 4.0, "reputation_stars reaches 4+")

	var msys: MissionSystem = MissionSystem.new()
	msys.load_missions()
	assert_true(msys.missions.size() >= 10, "Missions list includes new feature missions")
	assert_true(msys.achievements.size() >= 9, "Achievements list includes Fame/Rival/Map achievements")
	assert_true(msys.count_claimable() >= 4, "Newly satisfied missions/achievements are claimable")
	msys.free()

	# 4. Finance Report Breakdown & Save/Load Round-Trip
	GameState.add_money(250.0, Vector2.ZERO, "fuel", true)
	GameState.add_money(120.0, Vector2.ZERO, "convenience_store", true)
	GameState.add_money(90.0, Vector2.ZERO, "map_land", true)
	var rows: Array[Dictionary] = EconomyManager.get_revenue_breakdown()
	assert_eq(rows.size(), 8, "Revenue breakdown tracks all 8 business streams")
	var sum_share: float = 0.0
	for r: Dictionary in rows:
		sum_share += float(r["projected_share"])
	assert_approx(sum_share, 1.0, 0.01, "Projected revenue shares sum to 100%")
	assert_true(float(rows[0]["projected_ips"]) >= float(rows[1]["projected_ips"]), "Breakdown sorted descending by $/s")
	assert_approx(float(GameState.revenue_by_source.get("convenience_store", 0.0)), 120.0, 0.01, "Store revenue bucket tracked accurately")

	var depth_save: Dictionary = GameState.to_save_dict()
	GameState.reset_all()
	assert_eq(GameState.get_unlocked_fuel_type_count(), 1, "Reset clears unlocked fuel types to RON 92")
	assert_eq(GameState.get_map_plots_owned_count(), 0, "Reset clears map land levels")
	GameState.from_save_dict(depth_save)
	assert_eq(GameState.get_unlocked_fuel_type_count(), 3, "Save/Load preserves unlocked fuel types")
	assert_eq(GameState.get_map_land_level("land_billboard"), 2, "Save/Load preserves map land levels")
	assert_approx(float(GameState.revenue_by_source.get("convenience_store", 0.0)), 120.0, 0.01, "Save/Load preserves revenue_by_source")

	# 5. Ambient & Contextual Foley SFX assets
	for sfx_path: String in [
		"res://assets/audio/sfx/sfx_rain_ambience.wav",
		"res://assets/audio/sfx/sfx_wash_spray.wav",
		"res://assets/audio/sfx/sfx_wrench.wav",
		"res://assets/audio/sfx/sfx_door_chime.wav"
	]:
		assert_true(ResourceLoader.exists(sfx_path), "Audio asset exists: %s" % sfx_path)
		assert_true(load(sfx_path) is AudioStreamWAV, "Loads cleanly as AudioStreamWAV: %s" % sfx_path)

	# 6. Symmetrical Rival Poaching formula (promo / lower price draws rival cars over)
	assert_approx(EconomyManager.compute_rival_poach_chance(5.5, 5.0, 5.0, 0.0), 0.0, 0.001, "Higher price with no promo gives 0% poach chance")
	var undercut_ch: float = EconomyManager.compute_rival_poach_chance(4.3, 5.0, 5.0, 0.0)
	var promo_ch: float = EconomyManager.compute_rival_poach_chance(4.0, 5.0, 5.0, 0.20)
	assert_true(undercut_ch > 0.20, "Undercutting rival triggers strong poach probability")
	assert_true(promo_ch > undercut_ch and promo_ch <= 0.78, "Running -20% promo amplifies poach chance smoothly within cap")

	# 7. Relocated NW Mini-Mart 24/7, Heavy-Truck-Only Truck Park & Driver Rest Stop Guests
	assert_true(StoreExpansionPlot.PLOT_RECT.position.x < 100.0, "Mini-Mart Annex relocated cleanly to NW corner away from dirt road")
	assert_true(StoreExpansionPlot.INTERIOR_SHOP_SPOTS.size() >= 3, "Mini-Mart Annex has 3 walk-in interior spots")
	var rest_def: Dictionary = EconomyManager.get_map_plot_def("land_rest_stop")
	var rest_rect: Array = rest_def.get("world_rect", []) as Array
	assert_true(rest_rect.size() == 4 and float(rest_rect[0]) >= 440.0 and float(rest_rect[1]) <= 0.0, "Driver Rest Stop positioned cleanly along east walkway")

	var tpt: TruckParkTraffic = TruckParkTraffic.new()
	assert_eq(tpt.get_allowed_vehicle_class(), "heavy_truck_only", "Truck Park strictly restricts parking to heavy trucks only")
	GameState.set_map_land_level("land_truck_park", 0)
	assert_eq(tpt.get_unlocked_bay_count(), 0, "Truck Park opens 0 bays at Lv.0")
	GameState.set_map_land_level("land_truck_park", 1)
	assert_eq(tpt.get_unlocked_bay_count(), 1, "Truck Park opens 1 heavy-truck bay at Lv.1")
	GameState.set_map_land_level("land_truck_park", 2)
	assert_eq(tpt.get_unlocked_bay_count(), 2, "Truck Park opens 2 heavy-truck bays at Lv.2")
	for tv: Dictionary in TruckParkTraffic.HEAVY_TRUCK_VARIANTS:
		assert_true(ResourceLoader.exists(str(tv["up"])), "Heavy truck UP sprite exists: %s" % str(tv["up"]))
		assert_true(ResourceLoader.exists(str(tv["down"])), "Heavy truck DOWN sprite exists: %s" % str(tv["down"]))
	tpt.free()

	var ped_scene: PackedScene = load("res://scenes/entities/Pedestrian.tscn") as PackedScene
	var ped: Pedestrian = ped_scene.instantiate() as Pedestrian
	GameState.set_upgrade_level("convenience_store", 0)
	GameState.store_land_level = 0
	GameState.set_map_land_level("land_rest_stop", 0)
	assert_true(not ped.is_minimart_annex_open(), "Mini-Mart Annex closed when store locked")
	assert_true(not ped.is_rest_stop_open(), "Driver Rest Stop closed at Lv.0")
	GameState.set_upgrade_level("convenience_store", 1)
	GameState.store_land_level = 2
	GameState.set_map_land_level("land_rest_stop", 2)
	assert_true(ped.is_minimart_annex_open(), "Mini-Mart Annex open for shoppers at Lv.2")
	assert_true(ped.has_minimart_sliding_doors(), "Lv.2 Mini-Mart has automatic sliding doors")
	assert_true(ped.is_rest_stop_open(), "Driver Rest Stop open for guests at Lv.2")

	var sep: StoreExpansionPlot = StoreExpansionPlot.new()
	sep._ready()
	assert_approx(sep.get_door_open_amount(), 0.0, 0.01, "Mini-Mart sliding doors start closed")
	sep.trigger_door(0.6)
	for _df: int in range(10):
		sep._process(0.05)
	assert_true(sep.get_door_open_amount() > 0.90, "Mini-Mart sliding doors glide open on trigger")
	for _df2: int in range(30):
		sep._process(0.05)
	assert_approx(sep.get_door_open_amount(), 0.0, 0.02, "Mini-Mart sliding doors glide shut after hold timer")
	sep.free()
	assert_true(EconomyManager.get_map_plot_income_per_sec("land_truck_park") > 0.0, "Per-plot Truck Park income/s works")
	assert_true(EconomyManager.get_map_plot_income_per_sec("land_rest_stop") > 0.0, "Per-plot Rest Stop income/s works")
	var money_before_payouts: float = GameState.money
	var tpt_pay: TruckParkTraffic = TruckParkTraffic.new()
	tpt_pay._award_truck_park_fee(Vector2(-82.0, 184.0))
	assert_true(GameState.money > money_before_payouts, "Truck Park checkout fee awards money cleanly")
	tpt_pay.free()
	var money_before_rest: float = GameState.money
	ped._complete_rest_stop_visit()
	assert_true(GameState.money > money_before_rest, "Driver Rest Stop guest visit awards refreshment tip cleanly")

	# 8. Mini-Mart Seating Upgrades (Lv.1-3) + Seat Reservations + Sitting Animation + Save/Load
	GameState.store_seating_level = 0
	GameState.store_land_level = 0
	GameState.money = 50000.0
	assert_true(not EconomyManager.can_upgrade_store_seating(), "Cannot buy seating before unlocking Mini-Mart expansion")
	GameState.store_land_level = 2
	assert_eq(EconomyManager.get_store_seating_max_level(), 3, "Mini-Mart Seating has 3 upgrade tiers")
	assert_true(EconomyManager.can_upgrade_store_seating(), "Seating upgrade unlocks once Mini-Mart is open")
	var base_basket_no_seat: float = EconomyManager.get_store_customer_basket_value()
	assert_true(EconomyManager.buy_store_seating_upgrade(), "Seating Lv.1 purchase succeeds")
	assert_eq(EconomyManager.get_store_seating_seat_count(), 2, "Seating Lv.1 provides 2 seats")
	assert_true(EconomyManager.buy_store_seating_upgrade(), "Seating Lv.2 purchase succeeds")
	assert_eq(EconomyManager.get_store_seating_seat_count(), 4, "Seating Lv.2 provides 4 seats")
	assert_true(EconomyManager.buy_store_seating_upgrade(), "Seating Lv.3 purchase succeeds")
	assert_eq(EconomyManager.get_store_seating_seat_count(), 6, "Seating Lv.3 provides 6 seats")
	assert_true(not EconomyManager.buy_store_seating_upgrade(), "Cannot upgrade Seating past Lv.3")
	assert_true(EconomyManager.get_store_customer_basket_value() > base_basket_no_seat * 1.5, "Seating Lv.3 boosts store basket value by +60%")

	var seat_plot: StoreExpansionPlot = StoreExpansionPlot.new()
	seat_plot._ready()
	var s1: Dictionary = seat_plot.reserve_seat(1001)
	var s2: Dictionary = seat_plot.reserve_seat(1002)
	assert_true(not s1.is_empty() and not s2.is_empty(), "Guests can reserve distinct Mini-Mart seats")
	assert_true(int(s1["seat_idx"]) != int(s2["seat_idx"]), "Two guests never reserve the same chair")
	assert_eq(seat_plot.get_occupied_seat_count(), 2, "Occupied seat counter tracks active reservations")
	seat_plot.release_seat(int(s1["seat_idx"]), 1001)
	assert_eq(seat_plot.get_occupied_seat_count(), 1, "Releasing seat frees it cleanly")
	seat_plot.free()

	assert_true(ped.is_minimart_seating_open(), "Pedestrian recognizes unlocked Mini-Mart seating")
	var money_before_sit: float = GameState.money
	ped._complete_seating_tip()
	assert_true(GameState.money > money_before_sit, "Seated guest awards seating tip cleanly")

	var seat_save: Dictionary = GameState.to_save_dict()
	GameState.store_seating_level = 0
	GameState.from_save_dict(seat_save)
	assert_eq(GameState.store_seating_level, 3, "Save/Load preserves store_seating_level")
	ped.free()

	# 9. Per-Map Unique World Layouts across all 5 City Branches
	var wb: WorldBackgroundBuilder = WorldBackgroundBuilder.new()
	var t_layer: TileMapLayer = TileMapLayer.new()
	var d_layer: TileMapLayer = TileMapLayer.new()
	wb.initialize(t_layer, d_layer)
	var branch_ids: Array[String] = ["branch_village", "branch_town", "branch_highway", "branch_downtown", "branch_ecoport"]
	var signatures: Dictionary = {}
	for bid: String in branch_ids:
		wb.apply_branch_style(bid)
		assert_eq(wb.get_active_branch_id(), bid, "WorldBackgroundBuilder switches to %s" % bid)
		# Sample Band 2 & Band 6 tiles to prove each branch builds a distinct terrain layout!
		var sig: String = "%s|%s|%s|%s" % [
			str(t_layer.get_cell_atlas_coords(Vector2i(10, -6))),
			str(t_layer.get_cell_atlas_coords(Vector2i(17, -6))),
			str(t_layer.get_cell_atlas_coords(Vector2i(8, 25))),
			str(WorldBackgroundBuilder.get_branch_sky_top_color(bid).to_html(false))
		]
		signatures[sig] = true
	assert_eq(signatures.size(), 5, "All 5 city branches produce unique terrain & sky signatures")
	wb.free()
	t_layer.free()
	d_layer.free()

	# 10. Endgame B2B Bulk Fuel Supply Contracts (unlocks at 5/5 branches, Gold Badges, Ranks & Persistence)
	GameState.reset_all()
	var b2b: B2BContractSystem = B2BContractSystem.new()
	assert_eq(b2b.get_contract_ids().size(), 3, "Exactly 3 B2B endgame clients configured")
	assert_true(not b2b.is_unlocked(), "B2B contracts stay locked with only 1/5 branch")
	GameState.money = 50000000.0
	assert_true(not b2b.sign_contract("b2b_taxi_fleet"), "Cannot sign B2B contract before owning all 5 branches")

	for bid_all: String in EconomyManager.get_branch_ids():
		GameState.set_branch_level(bid_all, 1)
	assert_true(b2b.is_unlocked(), "B2B contracts unlock once player owns all 5/5 branches")

	var t1_snap: Dictionary = b2b.get_contract_snapshot("b2b_taxi_fleet")
	assert_true(bool(t1_snap["can_sign"]), "Can sign City Taxi Fleet Tier 1 with sufficient cash")
	assert_true(b2b.sign_contract("b2b_taxi_fleet"), "Signing Taxi Fleet contract succeeds")
	assert_true(bool(b2b.get_contract_snapshot("b2b_taxi_fleet")["is_active"]), "Taxi Fleet contract is now active")

	# Advance delivery & rush to completion
	b2b._process(5.0)
	assert_true(float(b2b.get_contract_snapshot("b2b_taxi_fleet")["progress"]) > 0.1, "Active B2B contract progresses over time")
	assert_true(b2b.rush_contract("b2b_taxi_fleet"), "Rushing delivery finishes contract immediately")
	assert_eq(b2b.count_claimable(), 1, "Completed B2B contract shows as claimable")

	var badges_before: int = GameState.gold_badges
	var earned_b: int = b2b.claim_contract("b2b_taxi_fleet")
	assert_true(earned_b >= 3, "Claiming Taxi Fleet Tier 1 awards >= 3 Gold Badges")
	assert_eq(GameState.gold_badges, badges_before + earned_b, "Gold Badges credited to GameState")
	assert_eq(GameState.b2b_total_contracts, 1, "B2B total completed contracts incremented")
	assert_true(GameState.b2b_total_liters >= 5000.0, "B2B total liters supplied tracked")
	assert_eq(int(b2b.get_contract_snapshot("b2b_taxi_fleet")["tier"]), 2, "Taxi Fleet escalates to Tier 2")
	assert_true(float(b2b.get_contract_snapshot("b2b_taxi_fleet")["cost"]) > float(t1_snap["cost"]) * 1.8, "Tier 2 cost escalates cleanly")

	# Complete 2 more contracts -> reach Rank 1 ("Đối Tác Chiến Lược", +15% global income)
	var mult_rank0: float = EconomyManager.get_global_income_multiplier()
	b2b.sign_contract("b2b_container_fleet")
	b2b.rush_contract("b2b_container_fleet")
	b2b.claim_contract("b2b_container_fleet")
	b2b.sign_contract("b2b_airline")
	b2b.rush_contract("b2b_airline")
	b2b.claim_contract("b2b_airline")
	assert_eq(GameState.b2b_total_contracts, 3, "3 total B2B contracts completed across all 3 clients")
	assert_approx(EconomyManager.get_b2b_milestone_income_bonus(), 0.15, 0.001, "Rank 1 milestone grants +15% global income")
	assert_true(EconomyManager.get_global_income_multiplier() > mult_rank0, "B2B Rank + Gold Badges boost global multiplier")

	# Save/Load & Prestige preserve Hall-of-Fame B2B records
	var b2b_save: Dictionary = GameState.to_save_dict()
	GameState.reset_for_prestige(2)
	assert_eq(GameState.b2b_total_contracts, 3, "Prestige preserves B2B lifetime contract records")
	assert_true(GameState.b2b_total_liters >= 70000.0, "Prestige preserves B2B total liters supplied")
	GameState.reset_all()
	assert_eq(GameState.b2b_total_contracts, 0, "Full reset clears B2B records")
	GameState.from_save_dict(b2b_save)
	assert_eq(GameState.b2b_total_contracts, 3, "Save/Load restores B2B total contracts")
	assert_eq(int(GameState.b2b_tiers.get("b2b_airline", 0)), 1, "Save/Load restores per-client B2B tiers")

	# 11. B2B Offline Delivery Progression + New Seating/Branch/B2B Missions
	GameState.money = 90000000.0
	for bid_all2: String in EconomyManager.get_branch_ids():
		GameState.set_branch_level(bid_all2, 1)
	assert_true(b2b.sign_contract("b2b_taxi_fleet"), "Sign Taxi contract before going offline")
	var off_sys: OfflineSystem = OfflineSystem.new()
	var off_res: Dictionary = off_sys.evaluate_offline_interval(1000.0, 1200.0) # 200s away
	assert_eq(int(off_res.get("b2b_completed_offline", 0)), 1, "Offline elapsed time finishes active B2B contract automatically")
	assert_true(bool(b2b.get_contract_snapshot("b2b_taxi_fleet")["is_ready"]), "Offline-finished B2B contract is immediately claimable")
	off_sys.free()

	GameState.store_seating_level = 3
	assert_eq(int(GameState.get_stat_value("store_seating_level")), 3, "store_seating_level mission stat returns 3")
	assert_eq(int(GameState.get_stat_value("branches_unlocked")), 5, "branches_unlocked mission stat returns 5")
	assert_eq(int(GameState.get_stat_value("b2b_contracts_completed")), 3, "b2b_contracts_completed achievement stat returns 3")
	var msys2: MissionSystem = MissionSystem.new()
	msys2.load_missions()
	assert_true(msys2.missions.size() >= 12, "Missions include Mini-Mart seating & 5-branch milestones")
	assert_true(msys2.achievements.size() >= 11, "Achievements include 3 & 10 B2B contract milestones")
	assert_true(bool(msys2.get_item_status(msys2.missions[msys2.missions.size() - 1]).get("completed", false)), "5-branch mission is completed")
	assert_true(bool(msys2.get_item_status(msys2.achievements[msys2.achievements.size() - 2]).get("completed", false)), "3 B2B contracts achievement is completed")
	msys2.free()
	b2b.free()

	# 12. 4 Map-Specific Regional Events, Live B2B Convoy Tanker & Gold Badge Skin Shop / Trophy
	var ev_sys: EventSystem = EventSystem.new()
	ev_sys._load_events()
	assert_true("evt_market_morning" in ev_sys.get_eligible_random_event_ids("branch_town"), "Town includes Phiên Chợ Sáng event")
	assert_true(not ("evt_market_morning" in ev_sys.get_eligible_random_event_ids("branch_ecoport")), "EcoPort excludes Town-only event")
	assert_true("evt_highway_convoy" in ev_sys.get_eligible_random_event_ids("branch_highway"), "Highway includes Đoàn Container Xuyên Việt")
	assert_true("evt_office_rush" in ev_sys.get_eligible_random_event_ids("branch_downtown"), "Downtown includes Giờ Cao Điểm Văn Phòng")
	assert_true("evt_ship_docked" in ev_sys.get_eligible_random_event_ids("branch_ecoport"), "EcoPort includes Tàu Cập Cảng Xanh")
	ev_sys.free()

	var convoy: B2BConvoyView = B2BConvoyView.new()
	convoy._ready()
	assert_true(not convoy.is_active(), "B2B Convoy starts idle")
	convoy.dispatch_for_contract("b2b_airline")
	assert_true(convoy.is_active(), "B2B Convoy dispatches Aviation Jet-A1 fueler on contract")
	for _cs: int in range(120):
		convoy._process(0.05)
	assert_eq(int(convoy.phase), int(B2BConvoyView.Phase.LOADING_FUEL), "B2B Convoy arrives at underground tank port to pump fuel")
	convoy.free()

	GameState.gold_badges = 100
	var base_mult_cos: float = EconomyManager.get_global_income_multiplier()
	assert_eq(EconomyManager.get_cosmetic_ids().size(), 8, "8 Gold Badge cosmetic items configured")
	assert_true(EconomyManager.buy_or_equip_cosmetic("roof_golden"), "Buying Golden Tycoon Roof succeeds")
	assert_eq(GameState.equipped_roof_skin, "roof_golden", "Golden Tycoon Roof equipped")
	assert_true(EconomyManager.buy_or_equip_cosmetic("uniform_gold_vip"), "Buying Golden VIP Uniform succeeds")
	assert_eq(GameState.equipped_uniform_skin, "uniform_gold_vip", "Golden VIP Uniform equipped")
	assert_true(EconomyManager.buy_or_equip_cosmetic("trophy_tycoon_gold"), "Buying Golden Tycoon Trophy succeeds")
	assert_true(GameState.trophy_placed, "Golden Tycoon Trophy automatically placed on plaza")
	assert_true(EconomyManager.get_cosmetic_income_bonus() >= 0.34, "Owned Golden Roof + Trophy grant >= +35% income bonus")
	assert_true(EconomyManager.get_cosmetic_tip_bonus() >= 0.12, "Owned VIP Uniform + Trophy grant >= +13% tip bonus")
	GameState.gold_badges = 100 # Compare global multiplier at equal badge count
	assert_true(EconomyManager.get_global_income_multiplier() > base_mult_cos, "Cosmetics boost global income multiplier")

	var cos_save: Dictionary = GameState.to_save_dict()
	GameState.reset_for_prestige(1)
	assert_true(GameState.has_skin("trophy_tycoon_gold") and GameState.trophy_placed, "Prestige preserves purchased skins and placed trophy")
	GameState.reset_all()
	assert_true(not GameState.trophy_placed, "Full reset clears placed trophy")
	GameState.from_save_dict(cos_save)
	assert_eq(GameState.equipped_roof_skin, "roof_golden", "Save/Load restores equipped_roof_skin")
	assert_true(GameState.trophy_placed, "Save/Load restores placed Golden Trophy")

	# 13. Retention Pack: Dynamic Weather, 7-Day Login & Daily Quests, Garage/EV x3 Mini-Games
	GameState.reset_all()
	GameState.set_upgrade_level("convenience_store", 2)
	GameState.store_land_level = 1
	GameState.store_seating_level = 2
	GameState.set_upgrade_level("car_wash", 2)
	GameState.set_upgrade_level("tire_garage", 2)
	GameState.set_upgrade_level("ev_charger", 2)

	var ws: WeatherSystem = WeatherSystem.new()
	ws.set_weather("sunny", 60.0, true)
	var sunny_store: float = EconomyManager.get_store_customer_basket_value()
	var sunny_seat: float = EconomyManager.get_store_seating_sit_tip()
	var sunny_wash: float = EconomyManager.get_car_wash_fee()
	var sunny_garage: float = EconomyManager.get_garage_service_fee()

	ws.set_weather("rain", 40.0, true)
	assert_true(GameState.is_raining_weather(), "Rain weather flag active")
	assert_true(EconomyManager.get_store_customer_basket_value() > sunny_store * 1.75, "Rain boosts Mini-Mart sales by x1.8")
	assert_true(EconomyManager.get_store_seating_sit_tip() > sunny_seat * 1.75, "Rain boosts Mini-Mart seating tips by x1.8")
	assert_true(EconomyManager.get_car_wash_fee() < sunny_wash, "Rain lowers Car Wash demand/fee")

	ws.set_weather("storm", 1.0, true)
	assert_true(EconomyManager.get_garage_service_fee() > sunny_garage * 1.45, "Storm boosts Garage emergency repairs by x1.5")
	ws._process(2.0) # Storm expires -> automatically transitions to after_rain muddy boom!
	assert_eq(GameState.current_weather, "after_rain", "Storm transitions cleanly to after_rain muddy boom")
	assert_true(GameState.is_after_rain_weather(), "After-rain weather flag active")
	assert_true(EconomyManager.get_car_wash_fee() > sunny_wash * 2.15, "After-rain boosts Car Wash muddy fee by x2.2")
	assert_true(EconomyManager.get_weather_car_wash_spawn_mult() < 0.6, "After-rain accelerates Car Wash spawn rate >2x")
	ws.free()

	var ds: DailySystem = DailySystem.new()
	ds._load_data()
	ds.ensure_today_initialized()
	assert_eq(ds.login_rewards.size(), 7, "7-day login rewards loaded")
	assert_eq(GameState.daily_quests.size(), 3, "3 daily quests rolled for today")
	assert_true(ds.can_claim_login_today(), "Day 1 login check-in available")
	assert_eq(ds.count_claimable(), 1, "1 claimable daily reward initially (login)")
	var login_res: Dictionary = ds.claim_login_reward()
	assert_eq(int(login_res.get("day", 0)), 1, "Claimed Day 1 login reward")
	assert_true(not ds.can_claim_login_today(), "Cannot double-claim login on same day")

	var first_q: Dictionary = GameState.daily_quests[0] as Dictionary
	var q_evt: String = str(first_q.get("event", ""))
	var q_tgt: int = int(first_q.get("target", 1))
	var q_id: String = str(first_q.get("id", ""))
	ds.record_event(q_evt, q_tgt)
	assert_true(ds.count_claimable() >= 1, "Completed daily quest becomes claimable")
	assert_true(ds.claim_daily_quest(q_id), "Claiming completed daily quest succeeds")
	assert_true(not ds.claim_daily_quest(q_id), "Cannot double-claim daily quest")

	var daily_save: Dictionary = GameState.to_save_dict()
	GameState.reset_all()
	GameState.from_save_dict(daily_save)
	assert_eq(GameState.daily_login_day, 1, "Save/Load restores daily_login_day")
	assert_eq(GameState.daily_quests.size(), 3, "Save/Load restores today's daily quests")
	# Simulate next calendar day (+86400s) -> Day 2 check-in unlocks and quests reset!
	GameState.time_manager.debug_time_offset_sec += 86400.0
	ds.ensure_today_initialized()
	assert_true(ds.can_claim_login_today(), "Next calendar day unlocks Day 2 check-in")
	assert_eq(ds.get_next_login_day(), 2, "Next login day advances to Day 2")
	GameState.time_manager.debug_time_offset_sec = 0.0
	ds.free()

	# Garage Tire Torque & EV Voltage Balance Mini-Games (x3 Tip)
	var mg: ManualPumpMinigame = ManualPumpMinigame.new()
	mg.set_mode("tire_torque")
	assert_eq(mg.get_active_mode(), "tire_torque", "Mini-game switches to Garage Tire Torque mode")
	var money_before_tire: float = GameState.money
	var wins_before: int = GameState.minigames_won_total
	for _b: int in range(4):
		mg._tire_needle = 0.50 # Dead-center sweet spot
		assert_eq(mg.evaluate_tire_tap(), 2, "Center tap scores perfect lug nut tighten")
	assert_true(GameState.money > money_before_tire + EconomyManager.get_garage_service_fee() * 2.9, "4/4 perfect Tire Torque awards x3 Garage Tip")
	assert_eq(GameState.minigames_won_total, wins_before + 1, "Winning Tire Torque increments minigames_won_total")

	mg.set_mode("ev_balance")
	assert_eq(mg.get_active_mode(), "ev_balance", "Mini-game switches to EV Voltage Balance mode")
	var money_before_ev: float = GameState.money
	mg._ev_voltage = 0.52
	for _s: int in range(25):
		mg._ev_voltage = 0.52
		mg.step_ev_balance(0.15, false)
		if mg._ev_cooldown > 0.0:
			break
	assert_true(GameState.money > money_before_ev + EconomyManager.get_ev_charge_fee() * 2.9, "Completing EV Balance awards x3 EV Tip")
	assert_eq(GameState.minigames_won_total, wins_before + 2, "Winning EV Balance increments minigames_won_total")
	mg.free()

	GameState.from_save_dict(saved)
