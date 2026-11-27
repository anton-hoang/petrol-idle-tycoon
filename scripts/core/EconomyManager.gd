extends Node
## Autoload: EconomyManager
## Loads balancing JSON files and performs all economic, upgrade, income, offline, and prestige math.

var economy_config: Dictionary = {}
var stage_config: Dictionary = {}
var upgrades_by_id: Dictionary = {}
var upgrade_order: Array[String] = []
var vehicles_by_id: Dictionary = {}
var skills_by_id: Dictionary = {}
var skill_branches: Array[Dictionary] = []
var branches_by_id: Dictionary = {}
var branch_order: Array[String] = []


func _ready() -> void:
	reload_all_data("stage_1")


func reload_all_data(stage_id: String = "stage_1") -> void:
	economy_config = DataLoader.load_json("res://data/economy.json")
	stage_config = DataLoader.load_json("res://data/stages/%s.json" % stage_id)

	upgrades_by_id.clear()
	upgrade_order.clear()
	var upg_data: Dictionary = DataLoader.load_json("res://data/upgrades/upgrades.json")
	var upg_arr: Array = upg_data.get("upgrades", []) as Array
	for item: Variant in upg_arr:
		if typeof(item) == TYPE_DICTIONARY:
			var d: Dictionary = item as Dictionary
			var uid: String = str(d.get("id", ""))
			if not uid.is_empty():
				upgrades_by_id[uid] = d
				upgrade_order.append(uid)

	vehicles_by_id.clear()
	var veh_data: Dictionary = DataLoader.load_json("res://data/vehicles/vehicles.json")
	var veh_arr: Array = veh_data.get("vehicles", []) as Array
	for item: Variant in veh_arr:
		if typeof(item) == TYPE_DICTIONARY:
			var d: Dictionary = item as Dictionary
			var vid: String = str(d.get("id", ""))
			if not vid.is_empty():
				vehicles_by_id[vid] = d

	skills_by_id.clear()
	skill_branches.clear()
	var sk_data: Dictionary = DataLoader.load_json("res://data/prestige/skills.json")
	var br_arr: Array = sk_data.get("branches", []) as Array
	for br: Variant in br_arr:
		if typeof(br) == TYPE_DICTIONARY:
			var bd: Dictionary = br as Dictionary
			skill_branches.append(bd)
			var nodes: Array = bd.get("nodes", []) as Array
			for nd: Variant in nodes:
				if typeof(nd) == TYPE_DICTIONARY:
					var nd_dict: Dictionary = nd as Dictionary
					var sid: String = str(nd_dict.get("id", ""))
					if not sid.is_empty():
						skills_by_id[sid] = nd_dict

	var dn: Dictionary = economy_config.get("day_night", {}) as Dictionary
	if GameState != null:
		GameState.time_manager.configure(
			float(dn.get("cycle_duration_sec", 240.0)),
			float(dn.get("night_start", 0.78)),
			float(dn.get("night_end", 0.12))
		)

	branches_by_id.clear()
	branch_order.clear()
	var br_doc: Dictionary = DataLoader.load_json("res://data/city/branches.json")
	var br_list: Array = br_doc.get("branches", []) as Array
	for b_raw: Variant in br_list:
		if typeof(b_raw) == TYPE_DICTIONARY:
			var bd: Dictionary = b_raw as Dictionary
			var bid: String = str(bd.get("id", ""))
			if not bid.is_empty():
				branches_by_id[bid] = bd
				branch_order.append(bid)


func get_stage_upgrade_ids() -> Array[String]:
	var out: Array[String] = []
	var raw: Array = stage_config.get("upgrade_ids", []) as Array
	for v: Variant in raw:
		var uid: String = str(v)
		if upgrades_by_id.has(uid):
			out.append(uid)
	return out


func get_stage_vehicle_ids() -> Array[String]:
	var out: Array[String] = []
	var raw: Array = stage_config.get("vehicle_ids", []) as Array
	for v: Variant in raw:
		var vid: String = str(v)
		if vehicles_by_id.has(vid):
			out.append(vid)
	return out


func get_upgrade_def(upgrade_id: String) -> Dictionary:
	return upgrades_by_id.get(upgrade_id, {}) as Dictionary


func get_vehicle_def(vehicle_id: String) -> Dictionary:
	return vehicles_by_id.get(vehicle_id, {}) as Dictionary


func get_skill_def(skill_id: String) -> Dictionary:
	return skills_by_id.get(skill_id, {}) as Dictionary


func get_branch_def(branch_id: String) -> Dictionary:
	return branches_by_id.get(branch_id, {}) as Dictionary


func get_branch_ids() -> Array[String]:
	return branch_order.duplicate()


static func compute_branch_upgrade_cost(base_cost: float, growth_rate: float, current_level: int, discount_ratio: float = 0.0) -> float:
	var step: int = maxi(0, current_level - 1)
	return compute_level_cost(base_cost, growth_rate, step, discount_ratio)


static func compute_branch_income(base_income: float, income_growth: float, level: int, global_mult: float = 1.0) -> float:
	if level <= 0:
		return 0.0
	return base_income * pow(income_growth, float(level - 1)) * maxf(0.1, global_mult)


func get_branch_empire_bonus(bonus_type: String) -> float:
	if GameState == null or bonus_type.is_empty():
		return 0.0
	var total: float = 0.0
	for bid: String in branch_order:
		if GameState.get_branch_level(bid) >= 1:
			var bd: Dictionary = branches_by_id[bid] as Dictionary
			if str(bd.get("global_bonus_type", "")) == bonus_type:
				total += float(bd.get("global_bonus_value", 0.0))
	return total


func get_branch_unlock_cost(branch_id: String) -> float:
	var bd: Dictionary = get_branch_def(branch_id)
	if bd.is_empty():
		return 0.0
	var raw_c: float = float(bd.get("unlock_cost", 0.0))
	if raw_c <= 0.0:
		return 0.0
	return maxf(1.0, raw_c * (1.0 - get_upgrade_discount_ratio()))


func get_branch_upgrade_cost(branch_id: String) -> float:
	var bd: Dictionary = get_branch_def(branch_id)
	if bd.is_empty() or GameState == null:
		return 0.0
	var lvl: int = GameState.get_branch_level(branch_id)
	return compute_branch_upgrade_cost(
		float(bd.get("upgrade_base_cost", 200.0)),
		float(bd.get("upgrade_growth_rate", 1.35)),
		lvl,
		get_upgrade_discount_ratio()
	)


func get_branch_income_per_sec(branch_id: String) -> float:
	var bd: Dictionary = get_branch_def(branch_id)
	if bd.is_empty() or GameState == null:
		return 0.0
	var lvl: int = GameState.get_branch_level(branch_id)
	if lvl <= 0:
		return 0.0
	return compute_branch_income(
		float(bd.get("base_income_per_sec", 0.0)),
		float(bd.get("income_level_growth", 1.25)),
		lvl,
		get_global_income_multiplier()
	)


func get_total_branch_passive_income_per_sec() -> float:
	var total: float = 0.0
	for bid: String in branch_order:
		total += get_branch_income_per_sec(bid)
	return total


# ---------------------------------------------------------------------------
# Pure Mathematical Formulas (unit-tested directly)
# ---------------------------------------------------------------------------

static func compute_level_cost(base_cost: float, growth_rate: float, level_index: int, discount_ratio: float = 0.0) -> float:
	## cost(n) = base_cost * growth_rate ^ n * (1 - discount)
	var mult: float = maxf(0.1, 1.0 - clampf(discount_ratio, 0.0, 0.85))
	return maxf(1.0, base_cost * pow(growth_rate, float(maxi(0, level_index))) * mult)


static func compute_bulk_cost(base_cost: float, growth_rate: float, current_purchased: int, count: int, discount_ratio: float = 0.0) -> float:
	## O(1) geometric series sum for buying `count` levels starting at `current_purchased`.
	if count <= 0:
		return 0.0
	var first: float = compute_level_cost(base_cost, growth_rate, current_purchased, discount_ratio)
	if is_equal_approx(growth_rate, 1.0):
		return first * float(count)
	return first * (pow(growth_rate, float(count)) - 1.0) / (growth_rate - 1.0)


static func compute_max_affordable_levels(base_cost: float, growth_rate: float, current_purchased: int, available_money: float, max_addable: int, discount_ratio: float = 0.0) -> int:
	if max_addable <= 0 or available_money <= 0.0:
		return 0
	var first: float = compute_level_cost(base_cost, growth_rate, current_purchased, discount_ratio)
	if available_money + 0.0001 < first:
		return 0
	if is_equal_approx(growth_rate, 1.0):
		return mini(max_addable, int(floorf(available_money / first)))
	var inside: float = (available_money * (growth_rate - 1.0) / first) + 1.0
	if inside <= 1.0:
		return 0
	var raw_count: int = int(floorf(log(inside) / log(growth_rate)))
	raw_count = clampi(raw_count, 0, max_addable)
	# Guard against floating-point edge rounding
	while raw_count > 0 and compute_bulk_cost(base_cost, growth_rate, current_purchased, raw_count, discount_ratio) > available_money + 0.001:
		raw_count -= 1
	while raw_count < max_addable and compute_bulk_cost(base_cost, growth_rate, current_purchased, raw_count + 1, discount_ratio) <= available_money + 0.0001:
		raw_count += 1
	return raw_count


static func compute_prestige_badges(run_revenue: float, unlock_threshold: float = 1000000.0, badge_gain_mult: float = 1.0) -> int:
	if run_revenue < unlock_threshold or unlock_threshold <= 0.0:
		return 0
	var base_badges: float = floorf(sqrt(run_revenue / unlock_threshold))
	return int(floorf(base_badges * maxf(1.0, badge_gain_mult)))


static func compute_prestige_multiplier(gold_badges: int, badge_bonus_percent: float = 0.10) -> float:
	return 1.0 + float(maxi(0, gold_badges)) * badge_bonus_percent


static func compute_offline_earnings(avg_income_per_sec: float, away_seconds: float, has_manager: bool, max_hours: float = 8.0, efficiency: float = 0.50) -> float:
	if not has_manager:
		return 0.0
	if away_seconds <= 0.0 or avg_income_per_sec <= 0.0:
		return 0.0
	var capped_sec: float = minf(away_seconds, maxf(0.0, max_hours) * 3600.0)
	return avg_income_per_sec * capped_sec * clampf(efficiency, 0.0, 2.0)


static func compute_parking_fee(hours: int, hourly_rate: float, global_mult: float = 1.0) -> float:
	return float(maxi(1, hours)) * maxf(1.0, hourly_rate) * maxf(0.1, global_mult)


static func compute_parking_slots_for_level(level: int, base_slots: int = 2, max_slots: int = 6) -> int:
	if level <= 0:
		return 0
	var extra: int = 0
	if level >= 12:
		extra = 4
	elif level >= 8:
		extra = 3
	elif level >= 5:
		extra = 2
	elif level >= 3:
		extra = 1
	return clampi(base_slots + extra, 1, max_slots)


static func compute_car_wash_fee(base_fee: float, level: int, fee_bonus_per_level: float = 0.18, global_mult: float = 1.0) -> float:
	if level <= 0:
		return 0.0
	return base_fee * (1.0 + float(level - 1) * fee_bonus_per_level) * maxf(0.1, global_mult)


static func compute_car_wash_duration(base_sec: float, level: int, speed_bonus_per_level: float = 0.10, min_sec: float = 1.4) -> float:
	var spd: float = 1.0 + float(maxi(0, level - 1)) * speed_bonus_per_level
	return maxf(min_sec, base_sec / maxf(0.2, spd))


# ---------------------------------------------------------------------------
# Runtime State-Aware Helpers
# ---------------------------------------------------------------------------

func get_skill_effect_total(effect_type: String) -> float:
	if GameState == null:
		return 0.0
	var total: float = 0.0
	for sid: String in skills_by_id.keys():
		var def: Dictionary = skills_by_id[sid] as Dictionary
		if str(def.get("effect_type", "")) == effect_type:
			var lvl: int = GameState.get_skill_level(sid)
			if lvl > 0:
				total += float(lvl) * float(def.get("effect_per_level", 0.0))
	return total


func get_upgrade_discount_ratio() -> float:
	return clampf(get_skill_effect_total("upgrade_cost_discount"), 0.0, 0.60)


func get_upgrade_bulk_quote(upgrade_id: String, mode_count: int) -> Dictionary:
	## mode_count: 1, 10, 100, or -1 for MAX.
	var def: Dictionary = get_upgrade_def(upgrade_id)
	if def.is_empty() or GameState == null:
		return {"count": 0, "cost": 0.0, "is_maxed": true, "can_afford": false}

	var cur_lvl: int = GameState.get_upgrade_level(upgrade_id)
	var init_lvl: int = int(def.get("initial_level", 0))
	var max_lvl: int = int(def.get("max_level", 100))
	if upgrade_id == "pump_count":
		max_lvl = mini(max_lvl, int(stage_config.get("max_pumps", 4)))

	var remaining: int = maxi(0, max_lvl - cur_lvl)
	if remaining == 0:
		return {"count": 0, "cost": 0.0, "is_maxed": true, "can_afford": false}

	var base_cost: float = float(def.get("base_cost", 10.0))
	var growth_rate: float = float(def.get("growth_rate", economy_config.get("default_growth_rate", 1.15)))
	var purchased_so_far: int = maxi(0, cur_lvl - init_lvl)
	var discount: float = get_upgrade_discount_ratio()

	var target_count: int = 0
	if mode_count < 0:
		target_count = compute_max_affordable_levels(base_cost, growth_rate, purchased_so_far, GameState.money, remaining, discount)
		if target_count == 0:
			var next_cost: float = compute_level_cost(base_cost, growth_rate, purchased_so_far, discount)
			return {"count": 1, "cost": next_cost, "is_maxed": false, "can_afford": false}
	else:
		target_count = mini(mode_count, remaining)

	var total_cost: float = compute_bulk_cost(base_cost, growth_rate, purchased_so_far, target_count, discount)
	var can_afford: bool = GameState.money + 0.0001 >= total_cost
	return {
		"count": target_count,
		"cost": total_cost,
		"is_maxed": false,
		"can_afford": can_afford
	}


func buy_upgrade(upgrade_id: String, mode_count: int = 1) -> bool:
	var quote: Dictionary = get_upgrade_bulk_quote(upgrade_id, mode_count)
	if bool(quote.get("is_maxed", true)) or not bool(quote.get("can_afford", false)):
		return false
	var count: int = int(quote.get("count", 0))
	var cost: float = float(quote.get("cost", 0.0))
	if count <= 0:
		return false
	if not GameState.spend_money(cost):
		return false

	var new_lvl: int = GameState.get_upgrade_level(upgrade_id) + count
	GameState.set_upgrade_level(upgrade_id, new_lvl)
	GameState.upgrades_bought_run += count

	var def: Dictionary = get_upgrade_def(upgrade_id)
	var hook: String = str(def.get("visual_hook", ""))

	# Keep tank ratio friendly when expanding tank capacity
	if upgrade_id == "tank_capacity":
		EventBus.fuel_changed.emit(GameState.fuel_liters, get_tank_capacity())

	EventBus.upgrade_purchased.emit(upgrade_id, new_lvl, count, cost)
	if not hook.is_empty():
		EventBus.visual_upgrade_changed.emit(hook, new_lvl)
	if upgrade_id in ["attendants", "cashier", "manager"]:
		EventBus.staff_updated.emit()

	# Major upgrade feedback
	if upgrade_id in ["pump_count", "canopy", "convenience_store", "manager"] or count >= 10:
		EventBus.screen_shake_requested.emit(2.2, 0.18)

	return true


func get_effective_fuel_price() -> float:
	var base_p: float = float(stage_config.get("base_fuel_price", economy_config.get("base_fuel_price", 5.0)))
	if GameState == null:
		return base_p
	return base_p * GameState.market_multiplier * GameState.event_fuel_price_mult


func get_prestige_multiplier() -> float:
	var pct: float = float((economy_config.get("prestige", {}) as Dictionary).get("badge_bonus_percent", 0.10))
	return compute_prestige_multiplier(GameState.gold_badges if GameState != null else 0, pct)


func get_global_income_multiplier() -> float:
	var mult: float = get_prestige_multiplier()
	mult *= (1.0 + get_skill_effect_total("global_income_mult") + get_branch_empire_bonus("global_income_mult"))
	if GameState != null:
		var cashier_lvl: int = GameState.get_upgrade_level("cashier")
		if cashier_lvl > 0:
			var c_def: Dictionary = get_upgrade_def("cashier")
			mult *= (1.0 + float(cashier_lvl) * float(c_def.get("effect_per_level", 0.12)))
		var mgr_lvl: int = GameState.get_upgrade_level("manager")
		if mgr_lvl > 0:
			var m_def: Dictionary = get_upgrade_def("manager")
			mult *= (1.0 + float(mgr_lvl) * float(m_def.get("effect_per_level", 0.20)))
		if GameState.ad_boost_remaining_sec > 0.0:
			mult *= 2.0
	return mult


func calculate_vehicle_income(vehicle_id: String) -> float:
	var vdef: Dictionary = get_vehicle_def(vehicle_id)
	if vdef.is_empty():
		return 0.0
	var liters: float = float(vdef.get("liters", 2.0))
	var v_mult: float = float(vdef.get("price_multiplier", 1.0))
	var tip_bonus: float = float(vdef.get("tip_bonus", 0.0))
	var tip_skill_mult: float = 1.0 + get_skill_effect_total("tip_mult")
	var base_fuel_income: float = liters * get_effective_fuel_price() * (v_mult + tip_bonus * tip_skill_mult) * get_global_income_multiplier()
	var store_bonus: float = get_convenience_store_income_per_car()
	return base_fuel_income + store_bonus


func get_convenience_store_income_per_car() -> float:
	if GameState == null:
		return 0.0
	var store_lvl: int = GameState.get_upgrade_level("convenience_store")
	if store_lvl <= 0:
		return 0.0
	var s_def: Dictionary = get_upgrade_def("convenience_store")
	var per_lvl: float = float(s_def.get("effect_per_level", 12.0))
	var skill_mult: float = 1.0 + get_skill_effect_total("store_income_mult")
	return float(store_lvl) * per_lvl * skill_mult * get_global_income_multiplier()


func get_store_customer_basket_value() -> float:
	## Value paid when a walk-in customer checks out with the Cashier inside Tạp Hóa.
	var cfg: Dictionary = economy_config.get("store_shopping", {}) as Dictionary
	var base_b: float = float(cfg.get("base_basket_price", 14.0))
	var per_lvl: float = float(cfg.get("basket_per_level", 9.0))
	var store_lvl: int = GameState.get_upgrade_level("convenience_store") if GameState != null else 0
	var skill_mult: float = 1.0 + get_skill_effect_total("store_income_mult")
	return (base_b + float(store_lvl) * per_lvl) * skill_mult * get_global_income_multiplier()


func get_parking_slot_count() -> int:
	var cfg: Dictionary = economy_config.get("parking", {}) as Dictionary
	var lvl: int = GameState.get_upgrade_level("parking_lot") if GameState != null else 1
	return compute_parking_slots_for_level(
		lvl,
		int(cfg.get("base_slots", 2)),
		int(cfg.get("max_slots", 6))
	)


func get_parking_hourly_rate() -> float:
	var cfg: Dictionary = economy_config.get("parking", {}) as Dictionary
	var base_r: float = float(cfg.get("base_hourly_rate", 16.0))
	var per_lvl: float = float(cfg.get("rate_bonus_per_level", 0.20))
	var lvl: int = maxi(1, GameState.get_upgrade_level("parking_lot") if GameState != null else 1)
	return base_r * (1.0 + float(lvl - 1) * per_lvl)


func get_parking_expected_income_per_sec() -> float:
	var cfg: Dictionary = economy_config.get("parking", {}) as Dictionary
	var slots: int = get_parking_slot_count()
	if slots <= 0:
		return 0.0
	var hour_sec: float = maxf(2.0, float(cfg.get("game_hour_real_seconds", 10.0)))
	var rate_per_slot_sec: float = (get_parking_hourly_rate() * get_global_income_multiplier()) / hour_sec
	return float(slots) * rate_per_slot_sec * 0.72 # ~72% average occupancy


func get_store_walkin_expected_income_per_sec() -> float:
	return get_store_customer_basket_value() / 9.5


func get_car_wash_fee() -> float:
	var cfg: Dictionary = economy_config.get("car_wash", {}) as Dictionary
	var lvl: int = GameState.get_upgrade_level("car_wash") if GameState != null else 1
	return compute_car_wash_fee(
		float(cfg.get("base_wash_fee", 45.0)),
		lvl,
		float(cfg.get("fee_bonus_per_level", 0.18)),
		get_global_income_multiplier()
	)


func get_car_wash_duration_sec() -> float:
	var cfg: Dictionary = economy_config.get("car_wash", {}) as Dictionary
	var lvl: int = GameState.get_upgrade_level("car_wash") if GameState != null else 1
	return compute_car_wash_duration(
		float(cfg.get("base_wash_duration_sec", 5.5)),
		lvl,
		float(cfg.get("speed_bonus_per_level", 0.10)),
		float(cfg.get("min_wash_duration_sec", 1.4))
	)


func get_car_wash_expected_income_per_sec() -> float:
	var lvl: int = GameState.get_upgrade_level("car_wash") if GameState != null else 1
	if lvl <= 0:
		return 0.0
	var cfg: Dictionary = economy_config.get("car_wash", {}) as Dictionary
	var cycle_sec: float = get_car_wash_duration_sec() + float(cfg.get("spawn_interval_sec", 7.0)) * 0.55
	return get_car_wash_fee() / maxf(2.0, cycle_sec)


func get_pump_speed_multiplier(has_attendant_at_pump: bool) -> float:
	var spd_lvl: int = GameState.get_upgrade_level("pump_speed") if GameState != null else 0
	var spd_def: Dictionary = get_upgrade_def("pump_speed")
	var mult: float = 1.0 + float(spd_lvl) * float(spd_def.get("effect_per_level", 0.14))
	if has_attendant_at_pump and GameState != null:
		var att_lvl: int = GameState.get_upgrade_level("attendants")
		var att_def: Dictionary = get_upgrade_def("attendants")
		mult *= (1.0 + float(att_lvl) * float(att_def.get("effect_per_level", 0.18)))
	else:
		var self_mult: float = float(economy_config.get("manual_self_service_speed_mult", 0.40))
		mult *= self_mult
	return maxf(0.15, mult)


func get_vehicle_pump_duration(vehicle_id: String, has_attendant_at_pump: bool) -> float:
	var vdef: Dictionary = get_vehicle_def(vehicle_id)
	var base_t: float = float(vdef.get("base_pump_time", 2.0))
	return maxf(0.25, base_t / get_pump_speed_multiplier(has_attendant_at_pump))


func get_tank_capacity() -> float:
	var base_cap: float = float(economy_config.get("base_tank_capacity", 80.0))
	if GameState == null:
		return base_cap
	var lvl: int = GameState.get_upgrade_level("tank_capacity")
	var def: Dictionary = get_upgrade_def("tank_capacity")
	return base_cap + float(lvl) * float(def.get("effect_per_level", 45.0))


func get_fuel_consumption_multiplier() -> float:
	var save_ratio: float = clampf(get_skill_effect_total("fuel_save_ratio"), 0.0, 0.50)
	return 1.0 - save_ratio


func get_tanker_delivery_time() -> float:
	var base_t: float = float(economy_config.get("base_tanker_delivery_time", 4.5))
	var sup_lvl: int = GameState.get_upgrade_level("fuel_supply") if GameState != null else 1
	var sup_def: Dictionary = get_upgrade_def("fuel_supply")
	var speed_mult: float = (1.0 + float(maxi(0, sup_lvl - 1)) * float(sup_def.get("effect_per_level", 0.12))) * (1.0 + get_skill_effect_total("tanker_speed_mult"))
	return maxf(1.2, base_t / speed_mult)


func get_tanker_refill_liters() -> float:
	var base_ratio: float = float(economy_config.get("base_tanker_refill_ratio", 0.75))
	var sup_lvl: int = GameState.get_upgrade_level("fuel_supply") if GameState != null else 1
	var ratio: float = clampf(base_ratio + float(maxi(0, sup_lvl - 1)) * 0.03, 0.5, 1.0)
	return get_tank_capacity() * ratio


func get_restock_cost(liters: float, is_emergency: bool = false) -> float:
	var base_p: float = float(stage_config.get("base_fuel_price", economy_config.get("base_fuel_price", 5.0)))
	var wholesale_ratio: float = float(economy_config.get("fuel_wholesale_cost_ratio", 0.28))
	var discount: float = clampf(get_skill_effect_total("restock_discount"), 0.0, 0.60)
	var event_mult: float = GameState.event_restock_cost_mult if GameState != null else 1.0
	var emerg_mult: float = float(economy_config.get("emergency_refill_cost_multiplier", 2.5)) if is_emergency else 1.0
	return maxf(1.0, liters * base_p * wholesale_ratio * (1.0 - discount) * event_mult * emerg_mult)


func get_spawn_interval_sec() -> float:
	var base_int: float = float(stage_config.get("base_spawn_interval_sec", 3.4))
	var min_int: float = float(stage_config.get("min_spawn_interval_sec", 0.65))
	var sign_lvl: int = GameState.get_upgrade_level("signage_lights") if GameState != null else 0
	var sign_def: Dictionary = get_upgrade_def("signage_lights")
	var rate_mult: float = (1.0 + float(sign_lvl) * float(sign_def.get("effect_per_level", 0.12))) * (1.0 + get_skill_effect_total("spawn_rate_mult") + get_branch_empire_bonus("spawn_rate_mult"))
	return maxf(min_int, base_int / maxf(0.2, rate_mult))


func get_patience_multiplier() -> float:
	var canopy_lvl: int = GameState.get_upgrade_level("canopy") if GameState != null else 0
	var canopy_def: Dictionary = get_upgrade_def("canopy")
	return 1.0 + float(canopy_lvl) * float(canopy_def.get("effect_per_level", 0.15))


func get_max_queue_slots() -> int:
	var base_q: int = int(stage_config.get("base_queue_slots", 4))
	return base_q + int(roundf(get_skill_effect_total("queue_slots_add")))


func get_offline_max_hours() -> float:
	var base_h: float = float((economy_config.get("offline", {}) as Dictionary).get("max_hours", 8.0))
	return base_h + get_skill_effect_total("offline_hours_add")


func get_offline_efficiency() -> float:
	return float((economy_config.get("offline", {}) as Dictionary).get("efficiency", 0.50))


func get_prestige_threshold() -> float:
	return float(stage_config.get("prestige_threshold", (economy_config.get("prestige", {}) as Dictionary).get("unlock_revenue", 1000000.0)))


func get_pending_prestige_badges() -> int:
	if GameState == null:
		return 0
	var badge_mult: float = 1.0 + get_skill_effect_total("badge_gain_mult")
	return compute_prestige_badges(GameState.run_revenue, get_prestige_threshold(), badge_mult)


func get_analytical_income_per_sec() -> float:
	## Deterministic estimate of average income/second based on current station throughput.
	if GameState == null:
		return 0.0
	var vids: Array[String] = get_stage_vehicle_ids()
	if vids.is_empty():
		return 0.0

	var total_weight: float = 0.0
	var weighted_income: float = 0.0
	var weighted_pump_time: float = 0.0
	var has_att: bool = GameState.get_upgrade_level("attendants") > 0

	for vid: String in vids:
		var vdef: Dictionary = get_vehicle_def(vid)
		var w: float = float(vdef.get("spawn_weight", 1.0))
		if bool(vdef.get("is_vip", false)):
			w *= (1.0 + get_skill_effect_total("vip_weight_mult"))
		total_weight += w
		weighted_income += w * calculate_vehicle_income(vid)
		weighted_pump_time += w * get_vehicle_pump_duration(vid, has_att)

	if total_weight <= 0.0:
		return 0.0
	var avg_income: float = weighted_income / total_weight
	var avg_pump_time: float = maxf(0.3, weighted_pump_time / total_weight)

	var arrivals_per_sec: float = 1.0 / get_spawn_interval_sec()
	var pumps: float = float(maxi(1, GameState.get_upgrade_level("pump_count")))
	var capacity_per_sec: float = pumps / (avg_pump_time + 0.8) # +0.8s drive-in/out overhead
	var effective_cars_per_sec: float = minf(arrivals_per_sec, capacity_per_sec)
	return effective_cars_per_sec * avg_income \
		+ get_total_branch_passive_income_per_sec() \
		+ get_parking_expected_income_per_sec() \
		+ get_store_walkin_expected_income_per_sec() \
		+ get_car_wash_expected_income_per_sec()


func get_recommended_upgrade_id() -> String:
	## Highlights the best affordable upgrade (or cheapest next milestone) in UI.
	var best_id: String = ""
	var best_score: float = -1.0
	for uid: String in get_stage_upgrade_ids():
		var q: Dictionary = get_upgrade_bulk_quote(uid, 1)
		if bool(q.get("is_maxed", true)):
			continue
		var cost: float = float(q.get("cost", 1e30))
		var can_buy: bool = bool(q.get("can_afford", false))
		var priority: float = 1.0
		if uid in ["pump_count", "attendants", "cashier", "manager", "convenience_store"]:
			priority = 1.8
		var score: float = (1000.0 if can_buy else 1.0) * priority / maxf(1.0, cost)
		if score > best_score:
			best_score = score
			best_id = uid
	return best_id
