extends Node
## Autoload: GameState
## Canonical runtime state for Gas Empire: Idle Tycoon.
## Communicates changes through EventBus.

var time_manager: TimeManager = TimeManager.new()

# Current stage & city branches
var current_stage_id: String = "stage_1"
var active_branch_id: String = "branch_village"

# Run-scoped resources (reset on Prestige)
var money: float = 25.0
var run_revenue: float = 0.0
var fuel_liters: float = 80.0
var upgrade_levels: Dictionary = {} # upgrade_id -> int
var branch_levels: Dictionary = {"branch_village": 1} # branch_id -> int (0 = locked, >=1 = unlocked)
var staff_roster_levels: Dictionary = {} # hero_id -> int (0 = unhired, >=1 = hired level)
var tea_bar_level: int = 0
var store_shelf_levels: Dictionary = {} # shelf_id -> int (0 = locked, >=1 = unlocked level)
var store_land_level: int = 0 # 0 = base store, 1 = cafe patio annex, 2 = full mini-mart wing
var store_seating_level: int = 0 # 0 = none, 1..3 = upgraded outdoor Mini-Mart tables & chairs (2/4/6 seats)
var map_land_levels: Dictionary = {} # plot_id -> int (0 = vacant, 1..2 = upgraded landmark)
var unlocked_fuel_types: Dictionary = {"ron92": true, "ron95": false, "diesel": false}
var fuel_market_multipliers: Dictionary = {"ron92": 1.0, "ron95": 1.0, "diesel": 1.0}
var revenue_by_source: Dictionary = {} # normalized bucket -> cumulative run revenue
var featured_shelf_id: String = ""
var staff_stamina: Dictionary = {} # runtime hero_id -> float (0..100)
var staff_fever_remaining: Dictionary = {} # runtime hero_id -> float seconds
var rush_combo: int = 0
var rush_hour_remaining_sec: float = 0.0
var vehicles_served_run: int = 0
var upgrades_bought_run: int = 0

# Rival competition & player pricing strategy (run-scoped, persisted)
var player_price_offset: float = 0.0 # -0.15..+0.15 relative to market price
var active_promo_id: String = ""
var active_promo_discount: float = 0.0 # 0.0, 0.10, or 0.20
var active_promo_remaining_sec: float = 0.0
var promo_cooldowns: Dictionary = {} # promo_id -> remaining cooldown seconds
var rival_states: Dictionary = {} # branch_id -> runtime/persisted rival state dict
var current_queue_length: int = 0 # runtime queue length updated by VehicleSpawner

# Persistent meta resources (kept on Prestige)
var gold_badges: int = 0
var total_badges_earned: int = 0
var skill_levels: Dictionary = {} # skill_id -> int
var prestige_count: int = 0
var lifetime_revenue: float = 0.0
var vehicles_served_total: int = 0
var vips_served_total: int = 0
var max_branches_unlocked_total: int = 1
var b2b_total_contracts: int = 0
var b2b_total_liters: float = 0.0
var b2b_total_badges: int = 0
var b2b_tiers: Dictionary = {} # contract_id -> int completed count
var b2b_active: Dictionary = {} # contract_id -> active contract runtime dict
var claimed_missions: Dictionary = {} # mission_id -> true
var unlocked_skins: Array[String] = ["default", "roof_default", "uniform_default"]
var equipped_roof_skin: String = "roof_default"
var equipped_uniform_skin: String = "uniform_default"
var trophy_placed: bool = false
var minigames_won_total: int = 0
var daily_login_day: int = 0
var daily_last_claim_day_key: String = ""
var daily_quest_day_key: String = ""
var daily_quests: Array = [] # Array of daily quest dicts
var tutorial_step: int = 0
var tutorial_completed: bool = false

# Active runtime modifiers & events
var current_weather: String = "sunny" # sunny, rain, storm, after_rain
var weather_remaining_sec: float = 75.0
var market_multiplier: float = 1.0
var event_fuel_price_mult: float = 1.0
var event_restock_cost_mult: float = 1.0
var active_event_id: String = ""
var ad_boost_remaining_sec: float = 0.0
var last_saved_unix_time: float = 0.0

# Settings (kept on Prestige)
var sfx_volume: float = 0.85
var music_volume: float = 0.65
var sfx_muted: bool = false
var music_muted: bool = false
var language_override: String = "" # "" = auto OS
var preferred_bulk_mode: int = 1 # 1, 10, 100, -1 (MAX)

# Rolling recent income samples for HUD rate & offline backup
var _income_window: Array[Dictionary] = []
const INCOME_WINDOW_SEC: float = 30.0


func _ready() -> void:
	init_default_upgrades()


func init_default_upgrades() -> void:
	upgrade_levels.clear()
	if EconomyManager != null:
		for upg_id: String in EconomyManager.get_stage_upgrade_ids():
			var def: Dictionary = EconomyManager.get_upgrade_def(upg_id)
			upgrade_levels[upg_id] = int(def.get("initial_level", 0))
		var econ: Dictionary = EconomyManager.economy_config
		money = float(econ.get("starting_money", 25.0))
		fuel_liters = EconomyManager.get_tank_capacity() * float(econ.get("starting_fuel_ratio", 1.0))
	else:
		upgrade_levels["pump_count"] = 1
		upgrade_levels["fuel_supply"] = 1


func get_upgrade_level(upgrade_id: String) -> int:
	return int(upgrade_levels.get(upgrade_id, 0))


func set_upgrade_level(upgrade_id: String, lvl: int) -> void:
	upgrade_levels[upgrade_id] = maxi(0, lvl)


func get_skill_level(skill_id: String) -> int:
	return int(skill_levels.get(skill_id, 0))


func get_branch_level(branch_id: String) -> int:
	return int(branch_levels.get(branch_id, 0))


func set_branch_level(branch_id: String, lvl: int) -> void:
	branch_levels[branch_id] = maxi(0, lvl)
	max_branches_unlocked_total = maxi(max_branches_unlocked_total, get_unlocked_branch_count())


func get_unlocked_branch_count() -> int:
	var c: int = 0
	for k: Variant in branch_levels.keys():
		if int(branch_levels[k]) >= 1:
			c += 1
	return maxi(1, c)


func has_manager() -> bool:
	return get_upgrade_level("manager") >= 1


func has_cashier() -> bool:
	return get_upgrade_level("cashier") >= 1 or get_hero_level("staff_chi_lan") >= 1


func get_hero_level(hero_id: String) -> int:
	return int(staff_roster_levels.get(hero_id, 0))


func set_hero_level(hero_id: String, lvl: int) -> void:
	staff_roster_levels[hero_id] = maxi(0, lvl)
	if lvl >= 1 and not staff_stamina.has(hero_id):
		staff_stamina[hero_id] = 100.0
		staff_fever_remaining[hero_id] = 0.0


func get_hero_stamina(hero_id: String) -> float:
	return float(staff_stamina.get(hero_id, 100.0))


func get_hero_fever_sec(hero_id: String) -> float:
	return maxf(0.0, float(staff_fever_remaining.get(hero_id, 0.0)))


func is_hero_in_fever(hero_id: String) -> bool:
	return get_hero_level(hero_id) >= 1 and get_hero_fever_sec(hero_id) > 0.05


func is_hero_thirsty(hero_id: String) -> bool:
	if get_hero_level(hero_id) <= 0 or is_hero_in_fever(hero_id):
		return false
	return get_hero_stamina(hero_id) <= 30.0


func count_thirsty_heroes() -> int:
	var c: int = 0
	for k: Variant in staff_roster_levels.keys():
		if is_hero_thirsty(str(k)):
			c += 1
	return c


func get_shelf_level(shelf_id: String) -> int:
	return int(store_shelf_levels.get(shelf_id, 0))


func set_shelf_level(shelf_id: String, lvl: int) -> void:
	store_shelf_levels[shelf_id] = maxi(0, lvl)
	if lvl >= 1 and featured_shelf_id.is_empty():
		featured_shelf_id = shelf_id


func is_rush_hour_active() -> bool:
	return rush_hour_remaining_sec > 0.05


func is_fuel_type_unlocked(fuel_type: String) -> bool:
	if fuel_type == "ron92":
		return true
	return bool(unlocked_fuel_types.get(fuel_type, false))


func get_unlocked_fuel_type_count() -> int:
	var c: int = 0
	for k: String in ["ron92", "ron95", "diesel"]:
		if is_fuel_type_unlocked(k):
			c += 1
	return maxi(1, c)


func get_map_land_level(plot_id: String) -> int:
	return int(map_land_levels.get(plot_id, 0))


func set_map_land_level(plot_id: String, lvl: int) -> void:
	map_land_levels[plot_id] = maxi(0, lvl)


func get_map_plots_owned_count() -> int:
	var c: int = 0
	for k: Variant in map_land_levels.keys():
		if int(map_land_levels[k]) >= 1:
			c += 1
	return c


static func normalize_revenue_source(source: String) -> String:
	match source:
		"fuel", "pump", "manual_pump", "minigame", "vip_tap", "convoy_chest":
			return "fuel"
		"convenience_store", "store":
			return "convenience_store"
		"car_wash":
			return "car_wash"
		"tire_garage", "broken_car":
			return "tire_garage"
		"parking":
			return "parking"
		"ev_charger":
			return "ev_charger"
		"branch_passive", "branch", "city_branches":
			return "branch_passive"
		"map_land":
			return "map_land"
		_:
			return "other"


func add_money(amount: float, world_pos: Vector2 = Vector2.ZERO, source: String = "fuel", counts_as_revenue: bool = true) -> void:
	if amount <= 0.0:
		return
	money += amount
	if counts_as_revenue:
		run_revenue += amount
		lifetime_revenue += amount
		var bucket: String = normalize_revenue_source(source)
		revenue_by_source[bucket] = float(revenue_by_source.get(bucket, 0.0)) + amount
		_record_income_sample(amount)
	if EventBus != null:
		EventBus.money_changed.emit(money, amount)
		if counts_as_revenue:
			EventBus.revenue_earned.emit(amount, world_pos, source)


func spend_money(amount: float) -> bool:
	if amount <= 0.0:
		return true
	if money + 0.0001 < amount:
		return false
	money = maxf(0.0, money - amount)
	if EventBus != null:
		EventBus.money_changed.emit(money, -amount)
	return true


func force_deduct_money(amount: float) -> float:
	var deducted: float = minf(money, maxf(0.0, amount))
	money = maxf(0.0, money - deducted)
	if EventBus != null and deducted > 0.0:
		EventBus.money_changed.emit(money, -deducted)
	return deducted


func consume_fuel(liters: float) -> bool:
	var effective_liters: float = liters
	if EconomyManager != null:
		effective_liters *= EconomyManager.get_fuel_consumption_multiplier()
	if fuel_liters <= 0.001:
		return false
	fuel_liters = maxf(0.0, fuel_liters - effective_liters)
	var max_cap: float = EconomyManager.get_tank_capacity() if EconomyManager != null else 80.0
	if EventBus != null:
		EventBus.fuel_changed.emit(fuel_liters, max_cap)
		if fuel_liters <= 0.001:
			EventBus.fuel_empty.emit()
	return true


func add_fuel(liters: float, cost: float = 0.0) -> float:
	var max_cap: float = EconomyManager.get_tank_capacity() if EconomyManager != null else 80.0
	var before: float = fuel_liters
	fuel_liters = minf(max_cap, fuel_liters + maxf(0.0, liters))
	var added: float = fuel_liters - before
	if EventBus != null:
		EventBus.fuel_changed.emit(fuel_liters, max_cap)
		EventBus.fuel_restocked.emit(added, cost)
	return added


func has_skin(skin_id: String) -> bool:
	return skin_id in unlocked_skins


func add_badges(amount: int) -> void:
	if amount == 0:
		return
	gold_badges = maxi(0, gold_badges + amount)
	if amount > 0:
		total_badges_earned += amount
	if EventBus != null:
		EventBus.badges_changed.emit(gold_badges, amount)


func spend_badges(amount: int) -> bool:
	if amount <= 0:
		return true
	if gold_badges < amount:
		return false
	gold_badges -= amount
	if EventBus != null:
		EventBus.badges_changed.emit(gold_badges, -amount)
	return true


func get_stat_value(stat_key: String) -> float:
	if stat_key.begins_with("upgrade_"):
		var upg_id: String = stat_key.substr(8)
		return float(get_upgrade_level(upg_id))
	match stat_key:
		"vehicles_served_run":
			return float(vehicles_served_run)
		"upgrades_bought_run":
			return float(upgrades_bought_run)
		"vehicles_served_total":
			return float(vehicles_served_total)
		"vips_served_total":
			return float(vips_served_total)
		"lifetime_revenue":
			return lifetime_revenue
		"run_revenue":
			return run_revenue
		"prestige_count":
			return float(prestige_count)
		"store_land_level":
			return float(store_land_level)
		"store_seating_level":
			return float(store_seating_level)
		"branches_unlocked":
			return float(get_unlocked_branch_count())
		"b2b_contracts_completed":
			return float(b2b_total_contracts)
		"map_plots_owned":
			return float(get_map_plots_owned_count())
		"fuel_types_unlocked":
			return float(get_unlocked_fuel_type_count())
		"reputation_score":
			return float(EconomyManager.get_reputation_score()) if EconomyManager != null else 0.0
		"reputation_stars":
			return float(int(EconomyManager.get_reputation_info().get("stars", 1))) if EconomyManager != null else 1.0
		"market_share_pct":
			if EconomyManager != null and EconomyManager.is_rival_active_in_branch():
				return float(EconomyManager.get_competition_snapshot().get("player_share", 0.5)) * 100.0
			return 0.0
		"rivals_bought_out":
			return float(EconomyManager.get_bought_out_rival_count()) if EconomyManager != null else 0.0
		"minigames_won":
			return float(minigames_won_total)
		_:
			return 0.0


func is_raining_weather() -> bool:
	return current_weather == "rain" or current_weather == "storm"


func is_after_rain_weather() -> bool:
	return current_weather == "after_rain"


func _record_income_sample(amount: float) -> void:
	var now_sec: float = float(Time.get_ticks_msec()) / 1000.0
	_income_window.append({"t": now_sec, "v": amount})
	_prune_income_window(now_sec)


func _prune_income_window(now_sec: float) -> void:
	while _income_window.size() > 0:
		var first: Dictionary = _income_window[0]
		if now_sec - float(first.get("t", 0.0)) > INCOME_WINDOW_SEC:
			_income_window.pop_front()
		else:
			break


func get_recent_income_per_sec() -> float:
	var now_sec: float = float(Time.get_ticks_msec()) / 1000.0
	_prune_income_window(now_sec)
	if _income_window.is_empty():
		return 0.0
	var total: float = 0.0
	for sample: Dictionary in _income_window:
		total += float(sample.get("v", 0.0))
	var first_t: float = float(_income_window[0].get("t", now_sec))
	var span: float = clampf(now_sec - first_t, 5.0, INCOME_WINDOW_SEC)
	return total / span


func reset_for_prestige(badges_earned: int) -> void:
	add_badges(badges_earned)
	prestige_count += 1
	run_revenue = 0.0
	vehicles_served_run = 0
	upgrades_bought_run = 0
	active_branch_id = "branch_village"
	branch_levels = {"branch_village": 1}
	staff_roster_levels.clear()
	tea_bar_level = 0
	store_shelf_levels.clear()
	store_land_level = 0
	store_seating_level = 0
	map_land_levels.clear()
	unlocked_fuel_types = {"ron92": true, "ron95": false, "diesel": false}
	fuel_market_multipliers = {"ron92": 1.0, "ron95": 1.0, "diesel": 1.0}
	revenue_by_source.clear()
	featured_shelf_id = ""
	staff_stamina.clear()
	staff_fever_remaining.clear()
	rush_combo = 0
	rush_hour_remaining_sec = 0.0
	player_price_offset = 0.0
	active_promo_id = ""
	active_promo_discount = 0.0
	active_promo_remaining_sec = 0.0
	promo_cooldowns.clear()
	rival_states.clear()
	current_queue_length = 0
	_income_window.clear()
	init_default_upgrades()
	if EventBus != null:
		EventBus.money_changed.emit(money, 0.0)
		EventBus.fuel_changed.emit(fuel_liters, EconomyManager.get_tank_capacity() if EconomyManager != null else 80.0)
		EventBus.active_branch_changed.emit(active_branch_id)
		EventBus.prestige_completed.emit(badges_earned, gold_badges)


func reset_all() -> void:
	current_stage_id = "stage_1"
	active_branch_id = "branch_village"
	branch_levels = {"branch_village": 1}
	staff_roster_levels.clear()
	tea_bar_level = 0
	store_shelf_levels.clear()
	store_land_level = 0
	store_seating_level = 0
	map_land_levels.clear()
	unlocked_fuel_types = {"ron92": true, "ron95": false, "diesel": false}
	fuel_market_multipliers = {"ron92": 1.0, "ron95": 1.0, "diesel": 1.0}
	revenue_by_source.clear()
	featured_shelf_id = ""
	staff_stamina.clear()
	staff_fever_remaining.clear()
	rush_combo = 0
	rush_hour_remaining_sec = 0.0
	player_price_offset = 0.0
	active_promo_id = ""
	active_promo_discount = 0.0
	active_promo_remaining_sec = 0.0
	promo_cooldowns.clear()
	rival_states.clear()
	current_queue_length = 0
	max_branches_unlocked_total = 1
	b2b_total_contracts = 0
	b2b_total_liters = 0.0
	b2b_total_badges = 0
	b2b_tiers.clear()
	b2b_active.clear()
	gold_badges = 0
	total_badges_earned = 0
	skill_levels.clear()
	prestige_count = 0
	lifetime_revenue = 0.0
	run_revenue = 0.0
	vehicles_served_run = 0
	upgrades_bought_run = 0
	vehicles_served_total = 0
	vips_served_total = 0
	claimed_missions.clear()
	unlocked_skins = ["default", "roof_default", "uniform_default"]
	equipped_roof_skin = "roof_default"
	equipped_uniform_skin = "uniform_default"
	trophy_placed = false
	minigames_won_total = 0
	daily_login_day = 0
	daily_last_claim_day_key = ""
	daily_quest_day_key = ""
	daily_quests.clear()
	tutorial_step = 0
	tutorial_completed = false
	ad_boost_remaining_sec = 0.0
	current_weather = "sunny"
	weather_remaining_sec = 75.0
	market_multiplier = 1.0
	event_fuel_price_mult = 1.0
	event_restock_cost_mult = 1.0
	active_event_id = ""
	_income_window.clear()
	init_default_upgrades()
	if EventBus != null:
		EventBus.money_changed.emit(money, 0.0)
		EventBus.badges_changed.emit(0, 0)
		EventBus.fuel_changed.emit(fuel_liters, EconomyManager.get_tank_capacity() if EconomyManager != null else 80.0)


func to_save_dict() -> Dictionary:
	return {
		"current_stage_id": current_stage_id,
		"active_branch_id": active_branch_id,
		"money": money,
		"run_revenue": run_revenue,
		"fuel_liters": fuel_liters,
		"upgrade_levels": upgrade_levels.duplicate(true),
		"branch_levels": branch_levels.duplicate(true),
		"staff_roster_levels": staff_roster_levels.duplicate(true),
		"tea_bar_level": tea_bar_level,
		"store_shelf_levels": store_shelf_levels.duplicate(true),
		"store_land_level": store_land_level,
		"store_seating_level": store_seating_level,
		"map_land_levels": map_land_levels.duplicate(true),
		"unlocked_fuel_types": unlocked_fuel_types.duplicate(true),
		"revenue_by_source": revenue_by_source.duplicate(true),
		"featured_shelf_id": featured_shelf_id,
		"vehicles_served_run": vehicles_served_run,
		"upgrades_bought_run": upgrades_bought_run,
		"player_price_offset": player_price_offset,
		"active_promo_id": active_promo_id,
		"active_promo_discount": active_promo_discount,
		"active_promo_remaining_sec": active_promo_remaining_sec,
		"promo_cooldowns": promo_cooldowns.duplicate(true),
		"rival_states": rival_states.duplicate(true),
		"gold_badges": gold_badges,
		"total_badges_earned": total_badges_earned,
		"skill_levels": skill_levels.duplicate(true),
		"prestige_count": prestige_count,
		"lifetime_revenue": lifetime_revenue,
		"vehicles_served_total": vehicles_served_total,
		"vips_served_total": vips_served_total,
		"max_branches_unlocked_total": max_branches_unlocked_total,
		"b2b_total_contracts": b2b_total_contracts,
		"b2b_total_liters": b2b_total_liters,
		"b2b_total_badges": b2b_total_badges,
		"b2b_tiers": b2b_tiers.duplicate(true),
		"b2b_active": b2b_active.duplicate(true),
		"claimed_missions": claimed_missions.duplicate(true),
		"unlocked_skins": unlocked_skins.duplicate(),
		"equipped_roof_skin": equipped_roof_skin,
		"equipped_uniform_skin": equipped_uniform_skin,
		"trophy_placed": trophy_placed,
		"minigames_won_total": minigames_won_total,
		"daily_login_day": daily_login_day,
		"daily_last_claim_day_key": daily_last_claim_day_key,
		"daily_quest_day_key": daily_quest_day_key,
		"daily_quests": daily_quests.duplicate(true),
		"current_weather": current_weather,
		"weather_remaining_sec": weather_remaining_sec,
		"tutorial_step": tutorial_step,
		"tutorial_completed": tutorial_completed,
		"ad_boost_remaining_sec": ad_boost_remaining_sec,
		"last_saved_unix_time": time_manager.get_unix_time(),
		"time_of_day": time_manager.time_of_day,
		"settings": {
			"sfx_volume": sfx_volume,
			"music_volume": music_volume,
			"sfx_muted": sfx_muted,
			"music_muted": music_muted,
			"language_override": language_override,
			"preferred_bulk_mode": preferred_bulk_mode
		}
	}


func from_save_dict(data: Dictionary) -> void:
	init_default_upgrades()
	current_stage_id = str(data.get("current_stage_id", "stage_1"))
	active_branch_id = str(data.get("active_branch_id", "branch_village"))
	money = maxf(0.0, float(data.get("money", money)))
	run_revenue = maxf(0.0, float(data.get("run_revenue", 0.0)))
	var saved_upgrades: Dictionary = data.get("upgrade_levels", {}) as Dictionary
	for k: Variant in saved_upgrades.keys():
		upgrade_levels[str(k)] = maxi(0, int(saved_upgrades[k]))
	branch_levels = {"branch_village": 1}
	var saved_branches: Dictionary = data.get("branch_levels", {}) as Dictionary
	for k: Variant in saved_branches.keys():
		branch_levels[str(k)] = maxi(0, int(saved_branches[k]))
	if int(branch_levels.get("branch_village", 0)) < 1:
		branch_levels["branch_village"] = 1
	staff_roster_levels.clear()
	staff_stamina.clear()
	staff_fever_remaining.clear()
	var saved_roster: Dictionary = data.get("staff_roster_levels", {}) as Dictionary
	for k: Variant in saved_roster.keys():
		var h_id: String = str(k)
		var h_lvl: int = maxi(0, int(saved_roster[k]))
		staff_roster_levels[h_id] = h_lvl
		if h_lvl >= 1:
			staff_stamina[h_id] = 100.0
			staff_fever_remaining[h_id] = 0.0
	tea_bar_level = maxi(0, int(data.get("tea_bar_level", 0)))
	store_shelf_levels.clear()
	var saved_shelves: Dictionary = data.get("store_shelf_levels", {}) as Dictionary
	for k: Variant in saved_shelves.keys():
		store_shelf_levels[str(k)] = maxi(0, int(saved_shelves[k]))
	store_land_level = maxi(0, int(data.get("store_land_level", 0)))
	store_seating_level = maxi(0, int(data.get("store_seating_level", 0)))
	map_land_levels.clear()
	var saved_land: Dictionary = data.get("map_land_levels", {}) as Dictionary
	for k: Variant in saved_land.keys():
		map_land_levels[str(k)] = maxi(0, int(saved_land[k]))
	unlocked_fuel_types = {"ron92": true, "ron95": false, "diesel": false}
	var saved_fuels: Dictionary = data.get("unlocked_fuel_types", {}) as Dictionary
	for k: Variant in saved_fuels.keys():
		unlocked_fuel_types[str(k)] = bool(saved_fuels[k])
	unlocked_fuel_types["ron92"] = true
	fuel_market_multipliers = {"ron92": 1.0, "ron95": 1.0, "diesel": 1.0}
	revenue_by_source.clear()
	var saved_rev: Dictionary = data.get("revenue_by_source", {}) as Dictionary
	for k: Variant in saved_rev.keys():
		revenue_by_source[str(k)] = maxf(0.0, float(saved_rev[k]))
	featured_shelf_id = str(data.get("featured_shelf_id", ""))
	rush_combo = 0
	rush_hour_remaining_sec = 0.0
	max_branches_unlocked_total = maxi(get_unlocked_branch_count(), int(data.get("max_branches_unlocked_total", 1)))
	b2b_total_contracts = maxi(0, int(data.get("b2b_total_contracts", 0)))
	b2b_total_liters = maxf(0.0, float(data.get("b2b_total_liters", 0.0)))
	b2b_total_badges = maxi(0, int(data.get("b2b_total_badges", 0)))
	b2b_tiers.clear()
	var saved_b2b_tiers: Dictionary = data.get("b2b_tiers", {}) as Dictionary
	for k: Variant in saved_b2b_tiers.keys():
		b2b_tiers[str(k)] = maxi(0, int(saved_b2b_tiers[k]))
	b2b_active.clear()
	var saved_b2b_active: Dictionary = data.get("b2b_active", {}) as Dictionary
	for k: Variant in saved_b2b_active.keys():
		if typeof(saved_b2b_active[k]) == TYPE_DICTIONARY:
			b2b_active[str(k)] = (saved_b2b_active[k] as Dictionary).duplicate(true)
	var max_cap: float = EconomyManager.get_tank_capacity() if EconomyManager != null else 80.0
	fuel_liters = clampf(float(data.get("fuel_liters", max_cap)), 0.0, max_cap)
	vehicles_served_run = maxi(0, int(data.get("vehicles_served_run", 0)))
	upgrades_bought_run = maxi(0, int(data.get("upgrades_bought_run", 0)))
	player_price_offset = clampf(float(data.get("player_price_offset", 0.0)), -0.15, 0.15)
	active_promo_id = str(data.get("active_promo_id", ""))
	active_promo_discount = clampf(float(data.get("active_promo_discount", 0.0)), 0.0, 0.30)
	active_promo_remaining_sec = maxf(0.0, float(data.get("active_promo_remaining_sec", 0.0)))
	promo_cooldowns.clear()
	var saved_cds: Dictionary = data.get("promo_cooldowns", {}) as Dictionary
	for k: Variant in saved_cds.keys():
		promo_cooldowns[str(k)] = maxf(0.0, float(saved_cds[k]))
	rival_states.clear()
	var saved_rivals: Dictionary = data.get("rival_states", {}) as Dictionary
	for k: Variant in saved_rivals.keys():
		if typeof(saved_rivals[k]) == TYPE_DICTIONARY:
			rival_states[str(k)] = (saved_rivals[k] as Dictionary).duplicate(true)
	current_queue_length = 0
	gold_badges = maxi(0, int(data.get("gold_badges", 0)))
	total_badges_earned = maxi(gold_badges, int(data.get("total_badges_earned", gold_badges)))
	skill_levels.clear()
	var saved_skills: Dictionary = data.get("skill_levels", {}) as Dictionary
	for k: Variant in saved_skills.keys():
		skill_levels[str(k)] = maxi(0, int(saved_skills[k]))
	prestige_count = maxi(0, int(data.get("prestige_count", 0)))
	lifetime_revenue = maxf(run_revenue, float(data.get("lifetime_revenue", run_revenue)))
	vehicles_served_total = maxi(0, int(data.get("vehicles_served_total", 0)))
	vips_served_total = maxi(0, int(data.get("vips_served_total", 0)))
	claimed_missions.clear()
	var saved_missions: Dictionary = data.get("claimed_missions", {}) as Dictionary
	for k: Variant in saved_missions.keys():
		claimed_missions[str(k)] = bool(saved_missions[k])
	unlocked_skins.clear()
	var raw_skins: Array = data.get("unlocked_skins", ["default"]) as Array
	for s: Variant in raw_skins:
		unlocked_skins.append(str(s))
	if unlocked_skins.is_empty():
		unlocked_skins.append("default")
	for def_sk: String in ["roof_default", "uniform_default"]:
		if not (def_sk in unlocked_skins):
			unlocked_skins.append(def_sk)
	equipped_roof_skin = str(data.get("equipped_roof_skin", "roof_default"))
	equipped_uniform_skin = str(data.get("equipped_uniform_skin", "uniform_default"))
	trophy_placed = bool(data.get("trophy_placed", false))
	minigames_won_total = maxi(0, int(data.get("minigames_won_total", 0)))
	daily_login_day = clampi(int(data.get("daily_login_day", 0)), 0, 7)
	daily_last_claim_day_key = str(data.get("daily_last_claim_day_key", ""))
	daily_quest_day_key = str(data.get("daily_quest_day_key", ""))
	daily_quests.clear()
	var saved_dq: Array = data.get("daily_quests", []) as Array
	for dq_raw: Variant in saved_dq:
		if typeof(dq_raw) == TYPE_DICTIONARY:
			daily_quests.append((dq_raw as Dictionary).duplicate(true))
	var saved_w: String = str(data.get("current_weather", "sunny"))
	current_weather = saved_w if saved_w in ["sunny", "rain", "storm", "after_rain"] else "sunny"
	weather_remaining_sec = clampf(float(data.get("weather_remaining_sec", 75.0)), 5.0, 180.0)
	tutorial_step = maxi(0, int(data.get("tutorial_step", 0)))
	tutorial_completed = bool(data.get("tutorial_completed", false))
	ad_boost_remaining_sec = maxf(0.0, float(data.get("ad_boost_remaining_sec", 0.0)))
	last_saved_unix_time = float(data.get("last_saved_unix_time", 0.0))
	time_manager.time_of_day = clampf(float(data.get("time_of_day", 0.30)), 0.0, 1.0)

	var settings: Dictionary = data.get("settings", {}) as Dictionary
	sfx_volume = clampf(float(settings.get("sfx_volume", 0.85)), 0.0, 1.0)
	music_volume = clampf(float(settings.get("music_volume", 0.65)), 0.0, 1.0)
	sfx_muted = bool(settings.get("sfx_muted", false))
	music_muted = bool(settings.get("music_muted", false))
	language_override = str(settings.get("language_override", ""))
	var saved_bulk: int = int(settings.get("preferred_bulk_mode", 1))
	preferred_bulk_mode = saved_bulk if saved_bulk in [1, 10, 100, -1] else 1
	if not language_override.is_empty() and Localization != null:
		Localization.set_language(language_override)
	if AudioManager != null:
		AudioManager.apply_settings_from_state()
	if EventBus != null:
		EventBus.money_changed.emit(money, 0.0)
		EventBus.fuel_changed.emit(fuel_liters, max_cap)
		EventBus.badges_changed.emit(gold_badges, 0)
		EventBus.settings_changed.emit()
