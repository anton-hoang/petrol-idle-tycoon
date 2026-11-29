class_name TestRivalSystem
extends TestBase
## Unit tests for Fictional Rival Competitor System:
## - Exact Attractiveness & Market Share formula + 25% minimum floor
## - District-specific weight sensitivity (Market = Price 50%, Luxury = Service 40%)
## - Player ±15% pricing clamp, -10%/-20% timed promos + cooldowns
## - Data-driven 3 personalities + 15-second advance telegraphing before AI execution
## - Stage 4+ Buyout removes rival, locks 100% share, and awards bonus station + revenue

func run_all() -> void:
	# 1. Exact pure Attractiveness & Market Share math
	var w_default: Dictionary = {"price": 0.35, "service": 0.25, "brand": 0.20, "wait": 0.20}
	var a_equal: float = EconomyManager.compute_attractiveness(5.0, 5.0, 1.0, 1.0, 0.0, w_default)
	# 0.35*(5/5) + 0.25*1 + 0.20*1 + 0.20*(1/(1+0)) = 1.00
	assert_approx(a_equal, 1.0, 0.001, "Default equal station attractiveness equals 1.00")

	var a_queued: float = EconomyManager.compute_attractiveness(5.0, 5.0, 1.0, 1.0, 3.0, w_default)
	# 0.35 + 0.25 + 0.20 + 0.20*(1/4) = 0.85
	assert_approx(a_queued, 0.85, 0.001, "Queue of 3 reduces wait term to 1/(1+3)=0.25")

	var share_50: float = EconomyManager.compute_market_share(1.0, 1.0, 0.25, 0.95)
	assert_approx(share_50, 0.50, 0.001, "Equal attractiveness yields 50% share")

	# 25% floor prevents death spiral even against overwhelmingly stronger rival
	var share_floor: float = EconomyManager.compute_market_share(0.2, 5.0, 0.25, 0.95)
	assert_approx(share_floor, 0.25, 0.001, "Market share never drops below 25% protection floor")

	# District weights: market zone is much more price-sensitive than luxury zone
	var w_market: Dictionary = {"price": 0.50, "service": 0.20, "brand": 0.15, "wait": 0.15}
	var w_luxury: Dictionary = {"price": 0.15, "service": 0.40, "brand": 0.30, "wait": 0.15}
	var gain_market_discount: float = EconomyManager.compute_attractiveness(5.0, 4.0, 1.0, 1.0, 0.0, w_market) - EconomyManager.compute_attractiveness(5.0, 5.0, 1.0, 1.0, 0.0, w_market)
	var gain_luxury_discount: float = EconomyManager.compute_attractiveness(5.0, 4.0, 1.0, 1.0, 0.0, w_luxury) - EconomyManager.compute_attractiveness(5.0, 5.0, 1.0, 1.0, 0.0, w_luxury)
	assert_true(gain_market_discount > gain_luxury_discount * 2.5, "Market district reacts much stronger to price cuts than luxury district")

	var gain_luxury_service: float = EconomyManager.compute_attractiveness(5.0, 5.0, 2.5, 1.0, 0.0, w_luxury) - EconomyManager.compute_attractiveness(5.0, 5.0, 1.0, 1.0, 0.0, w_luxury)
	var gain_market_service: float = EconomyManager.compute_attractiveness(5.0, 5.0, 2.5, 1.0, 0.0, w_market) - EconomyManager.compute_attractiveness(5.0, 5.0, 1.0, 1.0, 0.0, w_market)
	assert_true(gain_luxury_service > gain_market_service * 1.8, "Luxury district rewards service upgrades much more than market district")

	if GameState == null or EconomyManager == null:
		return

	var saved: Dictionary = GameState.to_save_dict()
	GameState.reset_all()

	# 2. Fresh Start (Stage 1) -> Rival not active yet
	assert_true(not EconomyManager.is_rival_stage_unlocked("branch_village"), "Rival stays inactive at Fresh Start Stage 1")
	var snap_s1: Dictionary = EconomyManager.get_competition_snapshot("branch_village")
	assert_approx(float(snap_s1["player_share"]), 1.0, 0.001, "Fresh Start has 100% share with no rival")

	# 3. Stage 2 Unlock (unlock Branch 2 Town) -> Tân Phát Oil activates with price-sensitive weights
	GameState.set_branch_level("branch_town", 1)
	GameState.active_branch_id = "branch_town"
	assert_true(EconomyManager.is_rival_stage_unlocked("branch_town"), "Rival activates in Stage 2 (Branch 2)")
	var snap_town: Dictionary = EconomyManager.get_competition_snapshot("branch_town")
	assert_eq(str((snap_town["rival_def"] as Dictionary).get("name", "")), "Tân Phát Oil", "Branch 2 rival is Tân Phát Oil")
	assert_approx(float((snap_town["weights"] as Dictionary).get("price", 0.0)), 0.50, 0.001, "Branch 2 market zone has 50% price weight")

	# 4. Player Actions: ±15% price adjust & -10%/-20% timed promo with cooldown
	var rsys: RivalSystem = RivalSystem.new()
	var clamped_hi: float = rsys.set_player_price_offset(0.45)
	assert_approx(clamped_hi, 0.15, 0.001, "Player price adjustment clamps at +15%")
	var clamped_lo: float = rsys.set_player_price_offset(-0.30)
	assert_approx(clamped_lo, -0.15, 0.001, "Player price adjustment clamps at -15%")
	var share_low_price: float = float(EconomyManager.get_competition_snapshot("branch_town")["player_share"])
	rsys.set_player_price_offset(0.15)
	var share_high_price: float = float(EconomyManager.get_competition_snapshot("branch_town")["player_share"])
	assert_true(share_low_price > share_high_price, "Lower fuel price increases player market share")
	rsys.set_player_price_offset(0.0)

	assert_true(rsys.activate_promotion("promo_10"), "Can activate -10% promo (2m)")
	assert_approx(GameState.active_promo_discount, 0.10, 0.001, "Active promo applies 10% discount")
	assert_true(not rsys.activate_promotion("promo_20"), "Cannot stack second promo while one is active")
	# Expire promo duration (120s) while cooldown (240s) remains
	rsys.tick_timers(125.0)
	assert_approx(GameState.active_promo_discount, 0.0, 0.001, "Promo expires cleanly after 2 minutes")
	assert_true(float(GameState.promo_cooldowns.get("promo_10", 0.0)) > 100.0, "Promo cooldown remains active after expiry")
	assert_true(not rsys.activate_promotion("promo_10"), "Cannot reuse promo_10 during cooldown")

	# 5. Rival AI 15-second advance telegraphing before applying price_cut
	var st_town: Dictionary = EconomyManager.ensure_rival_state("branch_town")
	var pre_cut: float = float(st_town.get("temp_price_cut", 0.0))
	rsys.trigger_telegraph_now("branch_town", "price_cut")
	assert_eq(str(st_town.get("pending_action", "")), "price_cut", "Telegraph sets pending price_cut action")
	assert_approx(float(st_town.get("telegraph_remaining", 0.0)), 15.0, 0.01, "Telegraph gives 15s advance warning")
	assert_approx(float(st_town.get("temp_price_cut", 0.0)), pre_cut, 0.001, "Price cut does NOT apply silently before 15s warning ends")
	# Tick 16 seconds -> action executes!
	rsys.tick_timers(16.0)
	assert_eq(str(st_town.get("pending_action", "")), "", "Pending action clears after execution")
	assert_true(float(st_town.get("temp_price_cut", 0.0)) > 0.05, "Rival price cut applies after 15s telegraph completes")
	assert_true(float(st_town.get("next_action_timer", 0.0)) >= 300.0, "Next AI action scheduled 5-10 min later")

	# 6. Stage 4+ Buyout removes rival, locks 100% share, and awards bonus branch level
	GameState.money = 1000000.0
	assert_true(not rsys.buyout_rival("branch_town"), "Buyout blocked before Stage 4")
	GameState.set_branch_level("branch_highway", 1)
	GameState.set_branch_level("branch_downtown", 1)
	assert_true(EconomyManager.can_buyout_rival_stage(), "Stage 4 unlocks rival buyout")
	var lvl_before: int = GameState.get_branch_level("branch_town")
	assert_true(rsys.buyout_rival("branch_town"), "Stage 4 buyout succeeds with sufficient money")
	assert_true(EconomyManager.is_rival_bought_out("branch_town"), "Rival marked bought out")
	assert_eq(GameState.get_branch_level("branch_town"), lvl_before + 1, "Buyout awards +1 bonus station level")
	assert_approx(float(EconomyManager.get_competition_snapshot("branch_town")["player_share"]), 1.0, 0.001, "Bought-out zone locks 100% player market share")

	# 7. Price-shock defection probability scales with price gap & district sensitivity
	assert_approx(EconomyManager.compute_price_defection_chance(5.0, 5.0, 5.0, 0.50), 0.0, 0.001, "No price defection when price matches rival")
	assert_approx(EconomyManager.compute_price_defection_chance(4.5, 5.0, 5.0, 0.50), 0.0, 0.001, "No price defection when player is cheaper")
	var def_market: float = EconomyManager.compute_price_defection_chance(5.75, 4.80, 5.0, 0.50)
	var def_luxury: float = EconomyManager.compute_price_defection_chance(5.75, 4.80, 5.0, 0.15)
	assert_true(def_market > 0.25, "High price vs rival triggers strong defection in price-sensitive market zone")
	assert_true(def_market > def_luxury * 2.0, "Market zone defects much more for high price than luxury zone")

	rsys.free()
	GameState.from_save_dict(saved)
	if SaveManager != null:
		SaveManager.save_game()
