extends Node
## Autoload: EconomyManager
## Loads balancing JSON files and performs all economic, upgrade, income, offline, and prestige math.

const REPUTATION_TIERS: Array[Dictionary] = [
	{"min_score": 0, "stars": 1, "name_key": "fame_tier_0", "spawn_mult": 0.42, "pedestrians": 2, "vip_mult": 0.30, "tip_bonus": 0.00},
	{"min_score": 20, "stars": 2, "name_key": "fame_tier_1", "spawn_mult": 0.68, "pedestrians": 4, "vip_mult": 0.65, "tip_bonus": 0.05},
	{"min_score": 50, "stars": 3, "name_key": "fame_tier_2", "spawn_mult": 1.00, "pedestrians": 6, "vip_mult": 1.00, "tip_bonus": 0.12},
	{"min_score": 100, "stars": 4, "name_key": "fame_tier_3", "spawn_mult": 1.28, "pedestrians": 9, "vip_mult": 1.35, "tip_bonus": 0.20},
	{"min_score": 180, "stars": 5, "name_key": "fame_tier_4", "spawn_mult": 1.55, "pedestrians": 11, "vip_mult": 1.70, "tip_bonus": 0.30},
	{"min_score": 300, "stars": 5, "name_key": "fame_tier_5", "spawn_mult": 1.85, "pedestrians": 12, "vip_mult": 2.10, "tip_bonus": 0.45}
]

var economy_config: Dictionary = {}
var _last_reputation_tier: int = 0
var _last_reputation_score: int = -1
var stage_config: Dictionary = {}
var upgrades_by_id: Dictionary = {}
var upgrade_order: Array[String] = []
var vehicles_by_id: Dictionary = {}
var skills_by_id: Dictionary = {}
var skill_branches: Array[Dictionary] = []
var branches_by_id: Dictionary = {}
var branch_order: Array[String] = []
var staff_roster_by_id: Dictionary = {}
var staff_roster_order: Array[String] = []
var tea_bar_config: Dictionary = {}
var guard_patrol_config: Dictionary = {}
var dialogue_barks: Dictionary = {}
var shelves_by_id: Dictionary = {}
var shelf_order: Array[String] = []
var store_land_expansions: Array[Dictionary] = []
var store_seating_upgrades: Array[Dictionary] = []
var fuel_types_by_id: Dictionary = {}
var fuel_type_order: Array[String] = []
var map_plots_by_id: Dictionary = {}
var map_plot_order: Array[String] = []
var b2b_config: Dictionary = {}
var b2b_contracts_by_id: Dictionary = {}
var b2b_contract_order: Array[String] = []
var cosmetics_by_id: Dictionary = {}
var cosmetic_order: Array[String] = []
var featured_shelf_bonus_mult: float = 1.25
var rush_hour_config: Dictionary = {}
var interactive_events_config: Dictionary = {}
var rivals_config: Dictionary = {}
var rivals_by_branch: Dictionary = {} # branch_id -> rival def
var rival_personalities: Dictionary = {} # personality_id -> def
var rival_promotions: Array[Dictionary] = []


func _ready() -> void:
	reload_all_data("stage_1")
	if EventBus != null:
		EventBus.upgrade_purchased.connect(func(_id: String, _l: int, _a: int, _c: float) -> void: notify_reputation_update(true))
		EventBus.staff_hero_hired.connect(func(_h: String, _c: float) -> void: notify_reputation_update(true))
		EventBus.store_shelf_updated.connect(func(_s: String, _l: int) -> void: notify_reputation_update(true))
		EventBus.store_land_expanded.connect(func(_l: int, _c: float) -> void: notify_reputation_update(true))
		EventBus.store_seating_upgraded.connect(func(_l: int, _c: float) -> void: notify_reputation_update(true))
		EventBus.map_land_upgraded.connect(func(_p: String, _l: int, _c: float) -> void: notify_reputation_update(true))
		EventBus.fuel_type_unlocked.connect(func(_f: String, _c: float) -> void: notify_reputation_update(true))
		EventBus.branch_unlocked.connect(func(_b: String, _c: float) -> void: notify_reputation_update(true))
		EventBus.vehicle_served.connect(func(_v: String, _l: float, _e: float, _vip: bool, _p: Vector2) -> void: notify_reputation_update(true))
		EventBus.prestige_completed.connect(func(_e: int, _t: int) -> void:
			_last_reputation_tier = 0
			_last_reputation_score = -1
			notify_reputation_update(false)
		)
		EventBus.game_loaded.connect(func(_ok: bool) -> void:
			_last_reputation_tier = int(get_reputation_info().get("tier_index", 0))
			_last_reputation_score = -1
			notify_reputation_update(false)
		)


func reload_all_data(stage_id: String = "stage_1") -> void:
	economy_config = DataLoader.load_json("res://data/economy.json")
	stage_config = DataLoader.load_json("res://data/stages/%s.json" % stage_id)

	fuel_types_by_id.clear()
	fuel_type_order.clear()
	var ft_arr: Array = economy_config.get("fuel_types", []) as Array
	for ft_raw: Variant in ft_arr:
		if typeof(ft_raw) == TYPE_DICTIONARY:
			var ftd: Dictionary = ft_raw as Dictionary
			var fid: String = str(ftd.get("id", ""))
			if not fid.is_empty():
				fuel_types_by_id[fid] = ftd
				fuel_type_order.append(fid)

	map_plots_by_id.clear()
	map_plot_order.clear()
	var mp_doc: Dictionary = DataLoader.load_json("res://data/land/map_plots.json")
	var mp_arr: Array = mp_doc.get("plots", []) as Array
	for mp_raw: Variant in mp_arr:
		if typeof(mp_raw) == TYPE_DICTIONARY:
			var mpd: Dictionary = mp_raw as Dictionary
			var pid: String = str(mpd.get("id", ""))
			if not pid.is_empty():
				map_plots_by_id[pid] = mpd
				map_plot_order.append(pid)

	b2b_contracts_by_id.clear()
	b2b_contract_order.clear()
	b2b_config = DataLoader.load_json("res://data/contracts/b2b_contracts.json")
	for bc_raw: Variant in (b2b_config.get("contracts", []) as Array):
		if typeof(bc_raw) == TYPE_DICTIONARY:
			var bcd: Dictionary = bc_raw as Dictionary
			var cid: String = str(bcd.get("id", ""))
			if not cid.is_empty():
				b2b_contracts_by_id[cid] = bcd
				b2b_contract_order.append(cid)

	cosmetics_by_id.clear()
	cosmetic_order.clear()
	var cos_doc: Dictionary = DataLoader.load_json("res://data/cosmetics/skins.json")
	for co_raw: Variant in (cos_doc.get("items", []) as Array):
		if typeof(co_raw) == TYPE_DICTIONARY:
			var cod: Dictionary = co_raw as Dictionary
			var co_id: String = str(cod.get("id", ""))
			if not co_id.is_empty():
				cosmetics_by_id[co_id] = cod
				cosmetic_order.append(co_id)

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

	staff_roster_by_id.clear()
	staff_roster_order.clear()
	var roster_doc: Dictionary = DataLoader.load_json("res://data/staff/roster.json")
	tea_bar_config = roster_doc.get("tea_bar", {}) as Dictionary
	guard_patrol_config = roster_doc.get("guard_patrol", {}) as Dictionary
	var m_list: Array = roster_doc.get("members", []) as Array
	for m_raw: Variant in m_list:
		if typeof(m_raw) == TYPE_DICTIONARY:
			var md: Dictionary = m_raw as Dictionary
			var mid: String = str(md.get("id", ""))
			if not mid.is_empty():
				staff_roster_by_id[mid] = md
				staff_roster_order.append(mid)

	dialogue_barks = DataLoader.load_json("res://data/dialogue/barks.json")

	shelves_by_id.clear()
	shelf_order.clear()
	store_land_expansions.clear()
	store_seating_upgrades.clear()
	var shelf_doc: Dictionary = DataLoader.load_json("res://data/store/shelves.json")
	featured_shelf_bonus_mult = float(shelf_doc.get("featured_bonus_mult", 1.25))
	var land_list: Array = shelf_doc.get("land_expansions", []) as Array
	for ld_raw: Variant in land_list:
		if typeof(ld_raw) == TYPE_DICTIONARY:
			store_land_expansions.append(ld_raw as Dictionary)
	var seat_list: Array = shelf_doc.get("seating_upgrades", []) as Array
	for st_raw: Variant in seat_list:
		if typeof(st_raw) == TYPE_DICTIONARY:
			store_seating_upgrades.append(st_raw as Dictionary)
	rush_hour_config = shelf_doc.get("rush_hour", {}) as Dictionary
	interactive_events_config = shelf_doc.get("interactive_events", {}) as Dictionary
	var sh_list: Array = shelf_doc.get("shelves", []) as Array
	for s_raw: Variant in sh_list:
		if typeof(s_raw) == TYPE_DICTIONARY:
			var sd: Dictionary = s_raw as Dictionary
			var sid: String = str(sd.get("id", ""))
			if not sid.is_empty():
				shelves_by_id[sid] = sd
				shelf_order.append(sid)

	rivals_by_branch.clear()
	rival_personalities.clear()
	rival_promotions.clear()
	rivals_config = DataLoader.load_json("res://data/rivals/rivals.json")
	var pers_doc: Dictionary = rivals_config.get("personalities", {}) as Dictionary
	for pk: Variant in pers_doc.keys():
		if typeof(pers_doc[pk]) == TYPE_DICTIONARY:
			rival_personalities[str(pk)] = pers_doc[pk] as Dictionary
	var promo_arr: Array = rivals_config.get("promotions", []) as Array
	for pr: Variant in promo_arr:
		if typeof(pr) == TYPE_DICTIONARY:
			rival_promotions.append(pr as Dictionary)
	var riv_arr: Array = rivals_config.get("rivals", []) as Array
	for r_raw: Variant in riv_arr:
		if typeof(r_raw) == TYPE_DICTIONARY:
			var rd: Dictionary = r_raw as Dictionary
			var bid_r: String = str(rd.get("branch_id", ""))
			if not bid_r.is_empty():
				rivals_by_branch[bid_r] = rd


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


func get_hero_def(hero_id: String) -> Dictionary:
	return staff_roster_by_id.get(hero_id, {}) as Dictionary


func get_hero_ids() -> Array[String]:
	return staff_roster_order.duplicate()


func get_hero_hire_cost(hero_id: String) -> float:
	var hd: Dictionary = get_hero_def(hero_id)
	if hd.is_empty():
		return 0.0
	return maxf(1.0, float(hd.get("hire_cost", 150.0)) * (1.0 - get_upgrade_discount_ratio()))


func get_hero_upgrade_cost(hero_id: String) -> float:
	var hd: Dictionary = get_hero_def(hero_id)
	if hd.is_empty() or GameState == null:
		return 0.0
	var lvl: int = GameState.get_hero_level(hero_id)
	return compute_hero_upgrade_cost(
		float(hd.get("upgrade_base_cost", 150.0)),
		float(hd.get("upgrade_growth", 1.34)),
		lvl,
		get_upgrade_discount_ratio()
	)


func get_hero_bonus(hero_id: String) -> float:
	var hd: Dictionary = get_hero_def(hero_id)
	if hd.is_empty() or GameState == null:
		return 0.0
	var lvl: int = GameState.get_hero_level(hero_id)
	if lvl <= 0:
		return 0.0
	var fever_mult: float = float(tea_bar_config.get("fever_bonus_mult", 1.5))
	return compute_hero_bonus(
		float(hd.get("base_bonus", 0.25)),
		float(hd.get("bonus_per_level", 0.12)),
		lvl,
		GameState.is_hero_in_fever(hero_id),
		fever_mult
	)


func get_hero_speed_mult(hero_id: String) -> float:
	if GameState == null or GameState.get_hero_level(hero_id) <= 0:
		return 1.0
	if GameState.is_hero_in_fever(hero_id):
		return float(tea_bar_config.get("fever_speed_mult", 2.0))
	if GameState.is_hero_thirsty(hero_id):
		return 0.85
	return 1.0


func get_tea_bar_upgrade_cost() -> float:
	var lvl: int = GameState.tea_bar_level if GameState != null else 0
	return compute_tea_bar_cost(
		float(tea_bar_config.get("base_cost", 300.0)),
		float(tea_bar_config.get("growth_rate", 1.65)),
		lvl,
		get_upgrade_discount_ratio()
	)


func get_fever_duration_sec() -> float:
	var lvl: int = GameState.tea_bar_level if GameState != null else 0
	return compute_fever_duration(
		float(tea_bar_config.get("base_fever_duration_sec", 20.0)),
		float(tea_bar_config.get("fever_duration_per_level", 3.0)),
		lvl
	)


func get_stamina_drain_per_sec() -> float:
	var lvl: int = GameState.tea_bar_level if GameState != null else 0
	return compute_stamina_drain_rate(
		float(tea_bar_config.get("base_stamina_drain_per_sec", 2.1)),
		float(tea_bar_config.get("drain_reduction_per_level", 0.10)),
		lvl
	)


func get_random_bark(category: String) -> String:
	var lang: String = Localization.current_language if Localization != null else "vi"
	var bucket: Dictionary = dialogue_barks.get(lang, dialogue_barks.get("vi", {})) as Dictionary
	var lines: Array = bucket.get(category, []) as Array
	if lines.is_empty():
		return ""
	return str(lines[randi() % lines.size()])


func get_shelf_ids() -> Array[String]:
	return shelf_order.duplicate()


func get_shelf_def(shelf_id: String) -> Dictionary:
	return shelves_by_id.get(shelf_id, {}) as Dictionary


func get_shelf_value(shelf_id: String) -> float:
	var sd: Dictionary = get_shelf_def(shelf_id)
	if sd.is_empty() or GameState == null:
		return 0.0
	var lvl: int = GameState.get_shelf_level(shelf_id)
	if lvl <= 0:
		return 0.0
	var is_feat: bool = (GameState.featured_shelf_id == shelf_id)
	return compute_shelf_value(
		float(sd.get("base_value", 8.0)),
		float(sd.get("value_per_level", 4.0)),
		lvl,
		is_feat,
		featured_shelf_bonus_mult
	)


func get_total_store_shelves_value() -> float:
	var total: float = 0.0
	for sid: String in shelf_order:
		total += get_shelf_value(sid)
	return total


func get_store_shop_chance() -> float:
	if GameState != null and GameState.get_upgrade_level("convenience_store") <= 0:
		return 0.0
	var cfg: Dictionary = economy_config.get("store_shopping", {}) as Dictionary
	var base_ch: float = float(cfg.get("shop_chance", 0.50))
	if GameState != null:
		for sid: String in shelf_order:
			if GameState.get_shelf_level(sid) >= 1:
				var sd: Dictionary = get_shelf_def(sid)
				base_ch += float(sd.get("shop_chance_bonus", 0.0))
		base_ch += get_store_land_shop_chance_bonus()
	return clampf(base_ch, 0.25, 0.94)


func get_store_land_max_level() -> int:
	return store_land_expansions.size()


func get_store_land_def(level: int) -> Dictionary:
	for ld: Dictionary in store_land_expansions:
		if int(ld.get("level", 0)) == level:
			return ld
	return {}


func get_store_land_next_def() -> Dictionary:
	if GameState == null:
		return {}
	return get_store_land_def(GameState.store_land_level + 1)


func get_store_land_next_cost() -> float:
	var nxt: Dictionary = get_store_land_next_def()
	if nxt.is_empty():
		return 0.0
	var raw_c: float = float(nxt.get("cost", 650.0))
	return maxf(1.0, raw_c * (1.0 - get_upgrade_discount_ratio()))


func get_store_land_basket_multiplier() -> float:
	if GameState == null or GameState.store_land_level <= 0:
		return 1.0
	var cur: Dictionary = get_store_land_def(mini(GameState.store_land_level, get_store_land_max_level()))
	return 1.0 + float(cur.get("basket_mult_bonus", 0.0))


func get_store_land_shop_chance_bonus() -> float:
	if GameState == null or GameState.store_land_level <= 0:
		return 0.0
	var cur: Dictionary = get_store_land_def(mini(GameState.store_land_level, get_store_land_max_level()))
	return float(cur.get("shop_chance_bonus", 0.0))


func get_store_land_fame_bonus() -> int:
	if GameState == null or GameState.store_land_level <= 0:
		return 0
	var cur: Dictionary = get_store_land_def(mini(GameState.store_land_level, get_store_land_max_level()))
	return int(cur.get("fame_bonus", 0))


func can_expand_store_land() -> bool:
	if GameState == null or GameState.get_upgrade_level("convenience_store") <= 0:
		return false
	if GameState.store_land_level >= get_store_land_max_level():
		return false
	return GameState.money + 0.0001 >= get_store_land_next_cost()


func buy_store_land_expansion() -> bool:
	if GameState == null or GameState.get_upgrade_level("convenience_store") <= 0:
		return false
	if GameState.store_land_level >= get_store_land_max_level():
		return false
	var cost: float = get_store_land_next_cost()
	if cost <= 0.0 or not GameState.spend_money(cost):
		return false
	GameState.store_land_level += 1
	GameState.upgrades_bought_run += 1
	if EventBus != null:
		EventBus.store_land_expanded.emit(GameState.store_land_level, cost)
	return true


func get_store_seating_max_level() -> int:
	return store_seating_upgrades.size()


func get_store_seating_def(level: int) -> Dictionary:
	for sd: Dictionary in store_seating_upgrades:
		if int(sd.get("level", 0)) == level:
			return sd
	return {}


func get_store_seating_next_def() -> Dictionary:
	if GameState == null:
		return {}
	return get_store_seating_def(GameState.store_seating_level + 1)


func get_store_seating_next_cost() -> float:
	var nxt: Dictionary = get_store_seating_next_def()
	if nxt.is_empty():
		return 0.0
	var raw_c: float = float(nxt.get("cost", 450.0))
	return maxf(1.0, raw_c * (1.0 - get_upgrade_discount_ratio()))


func get_store_seating_seat_count() -> int:
	if GameState == null or GameState.store_seating_level <= 0:
		return 0
	if GameState.get_upgrade_level("convenience_store") <= 0 or GameState.store_land_level <= 0:
		return 0
	var cur: Dictionary = get_store_seating_def(mini(GameState.store_seating_level, get_store_seating_max_level()))
	return int(cur.get("seats", 0))


func get_store_seating_basket_multiplier() -> float:
	if GameState == null or GameState.store_seating_level <= 0 or GameState.store_land_level <= 0:
		return 1.0
	var cur: Dictionary = get_store_seating_def(mini(GameState.store_seating_level, get_store_seating_max_level()))
	return 1.0 + float(cur.get("basket_mult_bonus", 0.0))


func get_store_seating_fame_bonus() -> int:
	if GameState == null or GameState.store_seating_level <= 0 or GameState.store_land_level <= 0:
		return 0
	var cur: Dictionary = get_store_seating_def(mini(GameState.store_seating_level, get_store_seating_max_level()))
	return int(cur.get("fame_bonus", 0))


func get_store_seating_sit_tip() -> float:
	if GameState == null or GameState.store_seating_level <= 0 or GameState.store_land_level <= 0:
		return 0.0
	var cur: Dictionary = get_store_seating_def(mini(GameState.store_seating_level, get_store_seating_max_level()))
	var base_tip: float = float(cur.get("sit_tip_base", 18.0))
	return base_tip * (1.0 + get_hero_bonus("staff_chi_lan")) * get_global_income_multiplier() * get_weather_store_multiplier()


func get_weather_store_multiplier(weather_id: String = "") -> float:
	var w: String = weather_id if not weather_id.is_empty() else (GameState.current_weather if GameState != null else "sunny")
	match w:
		"rain":
			return 1.8
		"storm":
			return 2.2
		"after_rain":
			return 1.15
		_:
			return 1.0


func get_weather_car_wash_multiplier(weather_id: String = "") -> float:
	var w: String = weather_id if not weather_id.is_empty() else (GameState.current_weather if GameState != null else "sunny")
	match w:
		"after_rain":
			return 2.2
		"rain":
			return 0.7
		"storm":
			return 0.5
		_:
			return 1.0


func get_weather_car_wash_spawn_mult(weather_id: String = "") -> float:
	var w: String = weather_id if not weather_id.is_empty() else (GameState.current_weather if GameState != null else "sunny")
	match w:
		"after_rain":
			return 0.48
		"rain":
			return 1.45
		"storm":
			return 1.75
		_:
			return 1.0


func get_weather_garage_multiplier(weather_id: String = "") -> float:
	var w: String = weather_id if not weather_id.is_empty() else (GameState.current_weather if GameState != null else "sunny")
	match w:
		"storm":
			return 1.5
		"rain":
			return 1.2
		_:
			return 1.0


func get_weather_info(weather_id: String = "") -> Dictionary:
	var w: String = weather_id if not weather_id.is_empty() else (GameState.current_weather if GameState != null else "sunny")
	match w:
		"rain":
			return {
				"id": "rain",
				"name_key": "weather_rain",
				"effect_key": "weather_rain_effect",
				"color": Color("#4fa3e0"),
				"store_mult": 1.8,
				"wash_mult": 0.7,
				"garage_mult": 1.2
			}
		"storm":
			return {
				"id": "storm",
				"name_key": "weather_storm",
				"effect_key": "weather_storm_effect",
				"color": Color("#6d5bd0"),
				"store_mult": 2.2,
				"wash_mult": 0.5,
				"garage_mult": 1.5
			}
		"after_rain":
			return {
				"id": "after_rain",
				"name_key": "weather_after_rain",
				"effect_key": "weather_after_rain_effect",
				"color": Color("#4cc99b"),
				"store_mult": 1.15,
				"wash_mult": 2.2,
				"garage_mult": 1.0
			}
		_:
			return {
				"id": "sunny",
				"name_key": "weather_sunny",
				"effect_key": "weather_sunny_effect",
				"color": Color("#e0a63a"),
				"store_mult": 1.0,
				"wash_mult": 1.0,
				"garage_mult": 1.0
			}


func can_upgrade_store_seating() -> bool:
	if GameState == null or GameState.get_upgrade_level("convenience_store") <= 0 or GameState.store_land_level <= 0:
		return false
	if GameState.store_seating_level >= get_store_seating_max_level():
		return false
	return GameState.money + 0.0001 >= get_store_seating_next_cost()


func buy_store_seating_upgrade() -> bool:
	if not can_upgrade_store_seating():
		return false
	var cost: float = get_store_seating_next_cost()
	if cost <= 0.0 or not GameState.spend_money(cost):
		return false
	GameState.store_seating_level += 1
	GameState.upgrades_bought_run += 1
	if EventBus != null:
		EventBus.store_seating_upgraded.emit(GameState.store_seating_level, cost)
	return true


func get_shelf_next_cost(shelf_id: String) -> float:
	var sd: Dictionary = get_shelf_def(shelf_id)
	if sd.is_empty() or GameState == null:
		return 0.0
	var lvl: int = GameState.get_shelf_level(shelf_id)
	if lvl <= 0:
		return maxf(1.0, float(sd.get("unlock_cost", 80.0)) * (1.0 - get_upgrade_discount_ratio()))
	return compute_shelf_upgrade_cost(
		float(sd.get("upgrade_base_cost", 70.0)),
		float(sd.get("upgrade_growth", 1.30)),
		lvl,
		get_upgrade_discount_ratio()
	)


func buy_or_upgrade_shelf(shelf_id: String) -> bool:
	var sd: Dictionary = get_shelf_def(shelf_id)
	if sd.is_empty() or GameState == null or GameState.get_upgrade_level("convenience_store") <= 0:
		return false
	var lvl: int = GameState.get_shelf_level(shelf_id)
	var max_lvl: int = int(sd.get("max_level", 25))
	if lvl >= max_lvl:
		return false
	var cost: float = get_shelf_next_cost(shelf_id)
	if not GameState.spend_money(cost):
		return false
	var new_lvl: int = lvl + 1
	GameState.set_shelf_level(shelf_id, new_lvl)
	EventBus.store_shelf_updated.emit(shelf_id, new_lvl)
	return true


func set_featured_shelf(shelf_id: String) -> bool:
	if GameState == null or GameState.get_shelf_level(shelf_id) <= 0:
		return false
	GameState.featured_shelf_id = shelf_id
	EventBus.featured_shelf_changed.emit(shelf_id)
	return true


func pick_store_purchase_bark() -> String:
	if GameState != null and not GameState.featured_shelf_id.is_empty() and GameState.get_shelf_level(GameState.featured_shelf_id) >= 1:
		if randf() < 0.72:
			var fdef: Dictionary = get_shelf_def(GameState.featured_shelf_id)
			var bkey: String = str(fdef.get("bark_key", "store_shop"))
			var txt: String = get_random_bark(bkey)
			if not txt.is_empty():
				return txt
	var unlocked_keys: Array[String] = []
	if GameState != null:
		for sid: String in shelf_order:
			if GameState.get_shelf_level(sid) >= 1:
				unlocked_keys.append(str(get_shelf_def(sid).get("bark_key", "store_shop")))
	if not unlocked_keys.is_empty():
		var chosen: String = unlocked_keys[randi() % unlocked_keys.size()]
		var t2: String = get_random_bark(chosen)
		if not t2.is_empty():
			return t2
	return get_random_bark("store_shop")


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


static func compute_garage_service_fee(base_fee: float, level: int, fee_bonus_per_level: float = 0.20, global_mult: float = 1.0) -> float:
	if level <= 0:
		return 0.0
	return base_fee * (1.0 + float(level - 1) * fee_bonus_per_level) * maxf(0.1, global_mult)


static func compute_garage_service_duration(base_sec: float, level: int, speed_bonus_per_level: float = 0.09, min_sec: float = 2.0) -> float:
	var spd: float = 1.0 + float(maxi(0, level - 1)) * speed_bonus_per_level
	return maxf(min_sec, base_sec / maxf(0.2, spd))


static func compute_ev_charge_fee(base_fee: float, level: int, fee_bonus_per_level: float = 0.24, global_mult: float = 1.0, branch_ev_mult: float = 1.0) -> float:
	var eff_lvl: int = maxi(1, level)
	return base_fee * (1.0 + float(eff_lvl - 1) * fee_bonus_per_level) * maxf(0.1, global_mult) * maxf(0.5, branch_ev_mult)


static func compute_ev_charge_duration(base_sec: float, level: int, speed_bonus_per_level: float = 0.08, min_sec: float = 4.5, branch_ev_mult: float = 1.0) -> float:
	var eff_lvl: int = maxi(1, level)
	var spd: float = (1.0 + float(eff_lvl - 1) * speed_bonus_per_level) * maxf(0.5, branch_ev_mult)
	return maxf(min_sec, base_sec / maxf(0.2, spd))


static func compute_ev_bay_count(level: int, second_bay_level: int = 4, has_free_branch_bay: bool = false) -> int:
	if level <= 0:
		return 1 if has_free_branch_bay else 0
	return 2 if (level >= second_bay_level or has_free_branch_bay) else 1


static func compute_hero_bonus(base_bonus: float, bonus_per_level: float, level: int, is_fever: bool = false, fever_bonus_mult: float = 1.5) -> float:
	if level <= 0:
		return 0.0
	var raw: float = base_bonus + float(level - 1) * bonus_per_level
	return raw * (fever_bonus_mult if is_fever else 1.0)


static func compute_hero_upgrade_cost(base_cost: float, growth: float, current_level: int, discount_ratio: float = 0.0) -> float:
	var step: int = maxi(0, current_level - 1)
	return compute_level_cost(base_cost, growth, step, discount_ratio)


static func compute_tea_bar_cost(base_cost: float, growth: float, current_level: int, discount_ratio: float = 0.0) -> float:
	return compute_level_cost(base_cost, growth, maxi(0, current_level), discount_ratio)


static func compute_stamina_drain_rate(base_drain: float, drain_reduction_per_level: float, tea_bar_level: int) -> float:
	var mult: float = maxf(0.25, 1.0 - float(maxi(0, tea_bar_level)) * drain_reduction_per_level)
	return maxf(0.3, base_drain * mult)


static func compute_fever_duration(base_sec: float, per_level_sec: float, tea_bar_level: int) -> float:
	return maxf(5.0, base_sec + float(maxi(0, tea_bar_level)) * per_level_sec)


static func compute_shelf_value(base_value: float, value_per_level: float, level: int, is_featured: bool = false, featured_mult: float = 1.25) -> float:
	if level <= 0:
		return 0.0
	var raw: float = base_value + float(level - 1) * value_per_level
	return raw * (featured_mult if is_featured else 1.0)


static func compute_shelf_upgrade_cost(base_cost: float, growth: float, current_level: int, discount_ratio: float = 0.0) -> float:
	return compute_level_cost(base_cost, growth, maxi(0, current_level - 1), discount_ratio)


static func compute_convoy_chest_reward(income_per_sec: float, chest_seconds: float = 25.0, min_cash: float = 450.0) -> float:
	return maxf(min_cash, maxf(0.0, income_per_sec) * maxf(1.0, chest_seconds))


static func compute_reputation_tier(score: int) -> Dictionary:
	## Pure reputation tier lookup: converts fame points into customer spawn speed,
	## pedestrian crowd size, VIP chance, and tip bonus.
	var safe_score: int = maxi(0, score)
	var tier_idx: int = 0
	for i: int in range(REPUTATION_TIERS.size()):
		if safe_score >= int(REPUTATION_TIERS[i]["min_score"]):
			tier_idx = i
	var cur: Dictionary = REPUTATION_TIERS[tier_idx]
	var cur_min: int = int(cur["min_score"])
	var is_max: bool = (tier_idx >= REPUTATION_TIERS.size() - 1)
	var next_min: int = cur_min if is_max else int(REPUTATION_TIERS[tier_idx + 1]["min_score"])
	var prog: float = 1.0 if is_max else clampf(float(safe_score - cur_min) / float(maxi(1, next_min - cur_min)), 0.0, 1.0)
	return {
		"score": safe_score,
		"tier_index": tier_idx,
		"stars": int(cur["stars"]),
		"name_key": str(cur["name_key"]),
		"spawn_mult": float(cur["spawn_mult"]),
		"pedestrians": int(cur["pedestrians"]),
		"vip_mult": float(cur["vip_mult"]),
		"tip_bonus": float(cur["tip_bonus"]),
		"current_min": cur_min,
		"next_min": next_min,
		"progress_ratio": prog,
		"is_max_tier": is_max
	}


func get_reputation_score() -> int:
	if GameState == null:
		return 0
	var score: int = 0
	score += maxi(0, GameState.get_upgrade_level("pump_count") - 1) * 15
	score += GameState.get_upgrade_level("pump_speed") * 2
	score += GameState.get_upgrade_level("canopy") * 4
	score += GameState.get_upgrade_level("signage_lights") * 6
	score += GameState.get_upgrade_level("tank_capacity") * 2
	score += maxi(0, GameState.get_upgrade_level("fuel_supply") - 1) * 2
	score += (GameState.get_upgrade_level("attendants") + GameState.get_upgrade_level("cashier") + GameState.get_upgrade_level("manager")) * 5

	var store_l: int = GameState.get_upgrade_level("convenience_store")
	if store_l >= 1:
		score += 18 + (store_l - 1) * 3
		score += get_store_land_fame_bonus()
		score += get_store_seating_fame_bonus()
	var park_l: int = GameState.get_upgrade_level("parking_lot")
	if park_l >= 1:
		score += 15 + (park_l - 1) * 2
	var wash_l: int = GameState.get_upgrade_level("car_wash")
	if wash_l >= 1:
		score += 18 + (wash_l - 1) * 2
	var gar_l: int = GameState.get_upgrade_level("tire_garage")
	if gar_l >= 1:
		score += 20 + (gar_l - 1) * 3
	var ev_l: int = GameState.get_upgrade_level("ev_charger")
	if ev_l >= 1:
		score += 25 + (ev_l - 1) * 3

	for hid: String in staff_roster_order:
		var hl: int = GameState.get_hero_level(hid)
		if hl >= 1:
			score += 12 + (hl - 1) * 2
	for sid: String in shelf_order:
		if GameState.get_shelf_level(sid) >= 1:
			score += 6
	score += maxi(0, GameState.get_unlocked_branch_count() - 1) * 20
	score += maxi(0, GameState.get_unlocked_fuel_type_count() - 1) * 12
	score += get_map_land_fame_bonus()
	score += mini(30, int(GameState.vehicles_served_run / 15))
	return score


func get_reputation_info() -> Dictionary:
	return compute_reputation_tier(get_reputation_score())


func get_fame_spawn_multiplier() -> float:
	return float(get_reputation_info().get("spawn_mult", 0.42))


func get_fame_vip_multiplier() -> float:
	return float(get_reputation_info().get("vip_mult", 0.30))


func get_fame_tip_bonus() -> float:
	return float(get_reputation_info().get("tip_bonus", 0.0))


func get_fame_pedestrian_target() -> int:
	return int(get_reputation_info().get("pedestrians", 2))


func notify_reputation_update(allow_toast: bool = true) -> void:
	var info: Dictionary = get_reputation_info()
	var score: int = int(info.get("score", 0))
	var tier_idx: int = int(info.get("tier_index", 0))
	var leveled_up: bool = allow_toast and (_last_reputation_score >= 0) and (tier_idx > _last_reputation_tier)
	if score == _last_reputation_score and tier_idx == _last_reputation_tier:
		return
	_last_reputation_score = score
	_last_reputation_tier = tier_idx
	if EventBus != null:
		EventBus.reputation_changed.emit(score, tier_idx, leveled_up)
		if leveled_up:
			var tname: String = Localization.tr_key(str(info.get("name_key", "fame_tier_1")))
			EventBus.floating_text_requested.emit(
				Localization.tr_key("fame_levelup_fx", {"tier": tname}),
				Vector2(310.0, 120.0),
				Color("#ffe066")
			)
			AudioManager.play_sfx("prestige", 0.06)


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


func grant_free_upgrade_level(upgrade_id: String, count: int = 1) -> bool:
	## Grants upgrade level(s) without spending cash (used by Rewarded Mock Ad buy).
	var def: Dictionary = get_upgrade_def(upgrade_id)
	if def.is_empty() or GameState == null or count <= 0:
		return false
	var cur_lvl: int = GameState.get_upgrade_level(upgrade_id)
	var max_lvl: int = int(def.get("max_level", 100))
	if upgrade_id == "pump_count":
		max_lvl = mini(max_lvl, int(stage_config.get("max_pumps", 4)))
	var add_n: int = mini(count, maxi(0, max_lvl - cur_lvl))
	if add_n <= 0:
		return false
	var new_lvl: int = cur_lvl + add_n
	GameState.set_upgrade_level(upgrade_id, new_lvl)
	GameState.upgrades_bought_run += add_n
	var hook: String = str(def.get("visual_hook", ""))
	if upgrade_id == "tank_capacity":
		EventBus.fuel_changed.emit(GameState.fuel_liters, get_tank_capacity())
	EventBus.upgrade_purchased.emit(upgrade_id, new_lvl, add_n, 0.0)
	if not hook.is_empty():
		EventBus.visual_upgrade_changed.emit(hook, new_lvl)
	if upgrade_id in ["attendants", "cashier", "manager"]:
		EventBus.staff_updated.emit()
	return true


func get_market_reference_fuel_price() -> float:
	## Standard market fuel price before player ±15% pricing and temporary promotions.
	var base_p: float = float(stage_config.get("base_fuel_price", economy_config.get("base_fuel_price", 5.0)))
	if GameState == null:
		return base_p
	return base_p * GameState.market_multiplier * GameState.event_fuel_price_mult


func get_effective_fuel_price() -> float:
	var market_p: float = get_market_reference_fuel_price()
	if GameState == null:
		return market_p
	var adj: float = 1.0 + clampf(GameState.player_price_offset, -0.15, 0.15)
	var promo_mult: float = 1.0 - clampf(GameState.active_promo_discount, 0.0, 0.30) if GameState.active_promo_remaining_sec > 0.0 else 1.0
	return maxf(0.5, market_p * adj * promo_mult)


func get_prestige_multiplier() -> float:
	var pct: float = float((economy_config.get("prestige", {}) as Dictionary).get("badge_bonus_percent", 0.10))
	return compute_prestige_multiplier(GameState.gold_badges if GameState != null else 0, pct)


func get_global_income_multiplier() -> float:
	var mult: float = get_prestige_multiplier()
	mult *= (1.0 + get_skill_effect_total("global_income_mult") + get_branch_empire_bonus("global_income_mult") + get_b2b_milestone_income_bonus() + get_cosmetic_income_bonus())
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
		if GameState.is_rush_hour_active():
			mult *= float(rush_hour_config.get("income_mult", 3.0))
		var bought_rivals: int = get_bought_out_rival_count()
		if bought_rivals > 0:
			var bonus_each: float = float((rivals_config.get("defaults", {}) as Dictionary).get("buyout_income_bonus_pct", 0.15))
			mult *= (1.0 + float(bought_rivals) * bonus_each)
	return mult


func calculate_vehicle_income(vehicle_id: String) -> float:
	var vdef: Dictionary = get_vehicle_def(vehicle_id)
	if vdef.is_empty():
		return 0.0
	var liters: float = float(vdef.get("liters", 2.0))
	var v_mult: float = float(vdef.get("price_multiplier", 1.0))
	var tip_bonus: float = float(vdef.get("tip_bonus", 0.0)) + get_fame_tip_bonus() + get_map_land_tip_bonus() + get_cosmetic_tip_bonus()
	var tip_skill_mult: float = 1.0 + get_skill_effect_total("tip_mult")
	var fuel_type: String = get_vehicle_effective_fuel_type(vehicle_id)
	var fuel_price: float = get_fuel_type_effective_price(fuel_type)
	var base_fuel_income: float = liters * fuel_price * (v_mult + tip_bonus * tip_skill_mult) * get_global_income_multiplier()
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
	var skill_mult: float = 1.0 + get_skill_effect_total("store_income_mult") + get_hero_bonus("staff_chi_lan")
	return float(store_lvl) * per_lvl * skill_mult * get_store_land_basket_multiplier() * get_store_seating_basket_multiplier() * get_global_income_multiplier() * get_weather_store_multiplier()


func get_store_customer_basket_value() -> float:
	## Value paid when a walk-in customer checks out with the Cashier inside Tạp Hóa.
	var cfg: Dictionary = economy_config.get("store_shopping", {}) as Dictionary
	var base_b: float = float(cfg.get("base_basket_price", 14.0))
	var per_lvl: float = float(cfg.get("basket_per_level", 9.0))
	var store_lvl: int = GameState.get_upgrade_level("convenience_store") if GameState != null else 0
	var shelves_val: float = get_total_store_shelves_value()
	var skill_mult: float = 1.0 + get_skill_effect_total("store_income_mult") + get_hero_bonus("staff_chi_lan")
	return (base_b + float(store_lvl) * per_lvl + shelves_val) * skill_mult * get_store_land_basket_multiplier() * get_store_seating_basket_multiplier() * get_global_income_multiplier() * get_weather_store_multiplier()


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
	return base_r * (1.0 + float(lvl - 1) * per_lvl) * (1.0 + get_hero_bonus("staff_chu_tu"))


func get_parking_expected_income_per_sec() -> float:
	var cfg: Dictionary = economy_config.get("parking", {}) as Dictionary
	var slots: int = get_parking_slot_count()
	if slots <= 0:
		return 0.0
	var hour_sec: float = maxf(2.0, float(cfg.get("game_hour_real_seconds", 10.0)))
	var rate_per_slot_sec: float = (get_parking_hourly_rate() * get_global_income_multiplier()) / hour_sec
	return float(slots) * rate_per_slot_sec * 0.72 # ~72% average occupancy


func get_store_walkin_expected_income_per_sec() -> float:
	if GameState == null or GameState.get_upgrade_level("convenience_store") <= 0:
		return 0.0
	var base_ips: float = get_store_customer_basket_value() / 9.5
	var seat_cnt: int = get_store_seating_seat_count()
	if seat_cnt > 0:
		base_ips += (float(seat_cnt) * get_store_seating_sit_tip() * 0.55) / 10.0
	return base_ips


func get_car_wash_fee() -> float:
	var cfg: Dictionary = economy_config.get("car_wash", {}) as Dictionary
	var lvl: int = GameState.get_upgrade_level("car_wash") if GameState != null else 1
	var hero_mult: float = 1.0 + get_hero_bonus("staff_be_na")
	return compute_car_wash_fee(
		float(cfg.get("base_wash_fee", 45.0)),
		lvl,
		float(cfg.get("fee_bonus_per_level", 0.18)),
		get_global_income_multiplier() * hero_mult * get_weather_car_wash_multiplier()
	)


func get_car_wash_duration_sec() -> float:
	var cfg: Dictionary = economy_config.get("car_wash", {}) as Dictionary
	var lvl: int = GameState.get_upgrade_level("car_wash") if GameState != null else 1
	var base_dur: float = compute_car_wash_duration(
		float(cfg.get("base_wash_duration_sec", 5.5)),
		lvl,
		float(cfg.get("speed_bonus_per_level", 0.10)),
		float(cfg.get("min_wash_duration_sec", 1.4))
	)
	var hero_spd: float = (1.0 + get_hero_bonus("staff_be_na") * 0.35) * get_hero_speed_mult("staff_be_na")
	return maxf(1.0, base_dur / maxf(0.5, hero_spd))


func get_car_wash_expected_income_per_sec() -> float:
	var lvl: int = GameState.get_upgrade_level("car_wash") if GameState != null else 1
	if lvl <= 0:
		return 0.0
	var cfg: Dictionary = economy_config.get("car_wash", {}) as Dictionary
	var cycle_sec: float = get_car_wash_duration_sec() + float(cfg.get("spawn_interval_sec", 7.0)) * 0.55
	return get_car_wash_fee() / maxf(2.0, cycle_sec)


func get_active_branch_def() -> Dictionary:
	var bid: String = GameState.active_branch_id if GameState != null else "branch_village"
	return get_branch_def(bid)


func get_branch_vehicle_weight(vehicle_id: String) -> float:
	var vdef: Dictionary = get_vehicle_def(vehicle_id)
	var base_w: float = float(vdef.get("spawn_weight", 1.0))
	var bdef: Dictionary = get_active_branch_def()
	if not bdef.is_empty():
		var wmap: Dictionary = bdef.get("vehicle_weights", {}) as Dictionary
		if wmap.has(vehicle_id):
			base_w = float(wmap[vehicle_id])
	if str(vdef.get("fuel_type", "")) == "diesel":
		base_w *= get_map_land_truck_weight_mult()
	return maxf(0.0, base_w)


func get_garage_service_fee() -> float:
	var cfg: Dictionary = economy_config.get("tire_garage", {}) as Dictionary
	var lvl: int = GameState.get_upgrade_level("tire_garage") if GameState != null else 0
	var hero_mult: float = 1.0 + get_hero_bonus("staff_anh_tung") * 0.6
	return compute_garage_service_fee(
		float(cfg.get("base_service_fee", 75.0)),
		lvl,
		float(cfg.get("fee_bonus_per_level", 0.20)),
		get_global_income_multiplier() * hero_mult * get_weather_garage_multiplier()
	)


func get_garage_service_duration_sec() -> float:
	var cfg: Dictionary = economy_config.get("tire_garage", {}) as Dictionary
	var lvl: int = GameState.get_upgrade_level("tire_garage") if GameState != null else 0
	var base_dur: float = compute_garage_service_duration(
		float(cfg.get("base_service_duration_sec", 7.5)),
		lvl,
		float(cfg.get("speed_bonus_per_level", 0.09)),
		float(cfg.get("min_service_duration_sec", 2.0))
	)
	var hero_spd: float = (1.0 + get_hero_bonus("staff_anh_tung")) * get_hero_speed_mult("staff_anh_tung")
	return maxf(1.2, base_dur / maxf(0.5, hero_spd))


func get_garage_expected_income_per_sec() -> float:
	var lvl: int = GameState.get_upgrade_level("tire_garage") if GameState != null else 0
	if lvl <= 0:
		return 0.0
	var cfg: Dictionary = economy_config.get("tire_garage", {}) as Dictionary
	var cycle_sec: float = get_garage_service_duration_sec() + float(cfg.get("spawn_interval_sec", 8.0)) * 0.55
	return get_garage_service_fee() / maxf(2.5, cycle_sec)


func get_ev_bay_count() -> int:
	var cfg: Dictionary = economy_config.get("ev_charger", {}) as Dictionary
	var lvl: int = GameState.get_upgrade_level("ev_charger") if GameState != null else 0
	var bdef: Dictionary = get_active_branch_def()
	var free_bay: bool = bool(bdef.get("has_free_ev_bay", false))
	return compute_ev_bay_count(lvl, int(cfg.get("second_bay_unlock_level", 4)), free_bay)


func get_ev_charge_fee() -> float:
	var bays: int = get_ev_bay_count()
	if bays <= 0:
		return 0.0
	var cfg: Dictionary = economy_config.get("ev_charger", {}) as Dictionary
	var lvl: int = GameState.get_upgrade_level("ev_charger") if GameState != null else 0
	var bdef: Dictionary = get_active_branch_def()
	var ev_mult: float = float(bdef.get("ev_bonus_mult", 1.0))
	return compute_ev_charge_fee(
		float(cfg.get("base_charge_fee", 140.0)),
		lvl,
		float(cfg.get("fee_bonus_per_level", 0.24)),
		get_global_income_multiplier(),
		ev_mult
	)


func get_ev_charge_duration_sec() -> float:
	var cfg: Dictionary = economy_config.get("ev_charger", {}) as Dictionary
	var lvl: int = GameState.get_upgrade_level("ev_charger") if GameState != null else 0
	var bdef: Dictionary = get_active_branch_def()
	var ev_mult: float = float(bdef.get("ev_bonus_mult", 1.0))
	return compute_ev_charge_duration(
		float(cfg.get("base_charge_duration_sec", 14.0)),
		lvl,
		float(cfg.get("speed_bonus_per_level", 0.08)),
		float(cfg.get("min_charge_duration_sec", 4.5)),
		ev_mult
	)


func get_ev_expected_income_per_sec() -> float:
	var bays: int = get_ev_bay_count()
	if bays <= 0:
		return 0.0
	var cfg: Dictionary = economy_config.get("ev_charger", {}) as Dictionary
	var cycle_sec: float = get_ev_charge_duration_sec() + float(cfg.get("spawn_interval_sec", 6.5)) * 0.5
	return float(bays) * (get_ev_charge_fee() / maxf(4.0, cycle_sec))


func get_pump_speed_multiplier(has_attendant_at_pump: bool) -> float:
	var spd_lvl: int = GameState.get_upgrade_level("pump_speed") if GameState != null else 0
	var spd_def: Dictionary = get_upgrade_def("pump_speed")
	var mult: float = 1.0 + float(spd_lvl) * float(spd_def.get("effect_per_level", 0.14))
	if has_attendant_at_pump and GameState != null:
		var att_lvl: int = GameState.get_upgrade_level("attendants")
		var att_def: Dictionary = get_upgrade_def("attendants")
		mult *= (1.0 + float(att_lvl) * float(att_def.get("effect_per_level", 0.18)))
	elif GameState != null and GameState.get_hero_level("staff_bac_ba") >= 1:
		mult *= 0.85 # Bác Ba helps speed up pumps even before hiring generic attendants!
	else:
		var self_mult: float = float(economy_config.get("manual_self_service_speed_mult", 0.40))
		mult *= self_mult
	mult *= (1.0 + get_hero_bonus("staff_bac_ba")) * get_hero_speed_mult("staff_bac_ba")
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
	var fame_mult: float = get_fame_spawn_multiplier()
	var rival_mult: float = get_rival_traffic_multiplier()
	var rate_mult: float = (1.0 + float(sign_lvl) * float(sign_def.get("effect_per_level", 0.12))) * (1.0 + get_skill_effect_total("spawn_rate_mult") + get_branch_empire_bonus("spawn_rate_mult")) * fame_mult * rival_mult
	var interval: float = clampf(base_int / maxf(0.15, rate_mult), min_int, 10.5)
	if GameState != null and GameState.is_rush_hour_active():
		interval = maxf(0.35, interval * float(rush_hour_config.get("spawn_interval_mult", 0.45)))
	return interval


func get_patience_multiplier() -> float:
	var canopy_lvl: int = GameState.get_upgrade_level("canopy") if GameState != null else 0
	var canopy_def: Dictionary = get_upgrade_def("canopy")
	return 1.0 + float(canopy_lvl) * float(canopy_def.get("effect_per_level", 0.15)) + get_hero_bonus("staff_chu_tu") + get_map_land_patience_bonus()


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
		var w: float = get_branch_vehicle_weight(vid)
		if bool(vdef.get("is_vip", false)):
			w *= (1.0 + get_skill_effect_total("vip_weight_mult"))
		if w <= 0.0:
			continue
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
		+ get_map_land_passive_income_per_sec() \
		+ get_parking_expected_income_per_sec() \
		+ get_store_walkin_expected_income_per_sec() \
		+ get_car_wash_expected_income_per_sec() \
		+ get_garage_expected_income_per_sec() \
		+ get_ev_expected_income_per_sec()


static func pick_best_upgrade_by_roi(candidates: Array[Dictionary], available_money: float) -> String:
	## Pure deterministic selector for "NÊN MUA TIẾP" (Best Next Buy).
	## Each candidate dict: { "id": String, "cost": float, "delta_ips": float, "is_maxed": bool }.
	## Prefers affordable upgrades with highest benefit/cost (ROI); on equal ROI prefers lower cost.
	## If none are affordable, chooses the unaffordable upgrade with best ROI (tie-break: lowest cost).
	var best_aff_id: String = ""
	var best_aff_roi: float = -1.0
	var best_aff_cost: float = 1e30

	var best_unaff_id: String = ""
	var best_unaff_roi: float = -1.0
	var best_unaff_cost: float = 1e30

	for item: Dictionary in candidates:
		if bool(item.get("is_maxed", false)):
			continue
		var uid: String = str(item.get("id", ""))
		if uid.is_empty():
			continue
		var cost: float = maxf(1.0, float(item.get("cost", 1e30)))
		var delta_ips: float = maxf(0.0001, float(item.get("delta_ips", 0.0)))
		var roi: float = delta_ips / cost
		var can_afford: bool = available_money + 0.0001 >= cost

		if can_afford:
			var is_better: bool = roi > best_aff_roi + 1e-9 or (absf(roi - best_aff_roi) <= 1e-9 and cost < best_aff_cost)
			if is_better:
				best_aff_roi = roi
				best_aff_cost = cost
				best_aff_id = uid
		else:
			var is_better_u: bool = roi > best_unaff_roi + 1e-9 or (absf(roi - best_unaff_roi) <= 1e-9 and cost < best_unaff_cost)
			if is_better_u:
				best_unaff_roi = roi
				best_unaff_cost = cost
				best_unaff_id = uid

	return best_aff_id if not best_aff_id.is_empty() else best_unaff_id


func estimate_upgrade_income_gain(upgrade_id: String) -> Dictionary:
	## Simulates +1 level of `upgrade_id` without side effects to measure real income/sec gain.
	if GameState == null or not upgrades_by_id.has(upgrade_id):
		return {"delta_ips": 0.0, "income_gain_pct": 0.0}
	var base_ips: float = maxf(0.1, get_analytical_income_per_sec())
	var prev_lvl: int = GameState.get_upgrade_level(upgrade_id)
	GameState.upgrade_levels[upgrade_id] = prev_lvl + 1
	var next_ips: float = get_analytical_income_per_sec()
	GameState.upgrade_levels[upgrade_id] = prev_lvl

	var delta: float = maxf(0.0, next_ips - base_ips)
	# Utility upgrades (tank, fuel supply, canopy) prevent downtime / angry cars rather than raising raw IPS directly.
	if delta < 0.01:
		match upgrade_id:
			"tank_capacity":
				delta = base_ips * 0.045
			"fuel_supply":
				delta = base_ips * 0.05
			"canopy":
				delta = base_ips * 0.04
			"attendants":
				delta = base_ips * 0.14
			_:
				delta = base_ips * 0.03
	var pct: float = (delta / base_ips) * 100.0
	return {
		"delta_ips": delta,
		"income_gain_pct": pct
	}


func get_recommended_upgrade_info(candidate_ids: Array[String] = []) -> Dictionary:
	## Returns full recommendation payload for the "NÊN MUA TIẾP" UI card.
	var ids: Array[String] = candidate_ids if not candidate_ids.is_empty() else get_stage_upgrade_ids()
	var pool: Array[Dictionary] = []
	var info_by_id: Dictionary = {}

	for uid: String in ids:
		var q: Dictionary = get_upgrade_bulk_quote(uid, 1)
		if bool(q.get("is_maxed", true)):
			continue
		var cost: float = maxf(1.0, float(q.get("cost", 1e30)))
		var gain: Dictionary = estimate_upgrade_income_gain(uid)
		var delta_ips: float = float(gain.get("delta_ips", 0.0))
		var entry: Dictionary = {
			"id": uid,
			"cost": cost,
			"delta_ips": delta_ips,
			"income_gain_pct": float(gain.get("income_gain_pct", 0.0)),
			"is_maxed": false
		}
		pool.append(entry)
		info_by_id[uid] = entry

	var money_now: float = GameState.money if GameState != null else 0.0
	var best_id: String = pick_best_upgrade_by_roi(pool, money_now)
	if best_id.is_empty():
		return {}

	var best: Dictionary = info_by_id[best_id] as Dictionary
	var best_cost: float = float(best["cost"])
	return {
		"upgrade_id": best_id,
		"cost": best_cost,
		"delta_ips": float(best["delta_ips"]),
		"income_gain_pct": float(best["income_gain_pct"]),
		"progress_ratio": clampf(money_now / maxf(1.0, best_cost), 0.0, 1.0),
		"can_afford": money_now + 0.0001 >= best_cost,
		"missing_money": maxf(0.0, best_cost - money_now)
	}


func get_recommended_upgrade_id() -> String:
	## Highlights the best affordable upgrade (or best ROI next milestone) in UI.
	var info: Dictionary = get_recommended_upgrade_info()
	return str(info.get("upgrade_id", ""))


static func get_visual_tier(level: int) -> int:
	## 3-stage Visual Progression milestones:
	##   Tier 1 (Lv.0-5):  Khởi nghiệp (startup)
	##   Tier 2 (Lv.6-15): Khá giả (mid-tier)
	##   Tier 3 (Lv.16+):  Đại gia (tycoon)
	if level >= 16:
		return 3
	if level >= 6:
		return 2
	return 1


func get_station_ground_tier() -> int:
	if GameState == null:
		return 1
	var best_lvl: int = maxi(
		GameState.get_upgrade_level("canopy"),
		GameState.get_upgrade_level("pump_speed")
	)
	return get_visual_tier(best_lvl)


# =============================================================================
# RIVAL COMPETITION & MARKET SHARE MATH
# =============================================================================

static func compute_attractiveness(
	base_price: float,
	selling_price: float,
	service_score: float,
	brand_score: float,
	queue_len: float,
	weights: Dictionary = {}
) -> float:
	## Exact market-share attractiveness formula:
	##   Hấp_dẫn = w_giá * (giá_chuẩn / giá_bán)
	##           + w_dv  * điểm_dịch_vụ
	##           + w_hiệu * điểm_thương_hiệu
	##           + w_chờ * (1 / (1 + độ_dài_hàng_chờ))
	var w_price: float = float(weights.get("price", 0.35))
	var w_svc: float = float(weights.get("service", 0.25))
	var w_brand: float = float(weights.get("brand", 0.20))
	var w_wait: float = float(weights.get("wait", 0.20))
	var price_term: float = maxf(0.1, base_price) / maxf(0.1, selling_price)
	var wait_term: float = 1.0 / (1.0 + maxf(0.0, queue_len))
	return maxf(0.05,
		w_price * price_term
		+ w_svc * maxf(0.0, service_score)
		+ w_brand * maxf(0.0, brand_score)
		+ w_wait * wait_term
	)


static func compute_market_share(
	player_attr: float,
	rival_attr: float,
	floor_share: float = 0.25,
	max_cap: float = 0.95
) -> float:
	## Thị_phần_của_bạn = Hấp_dẫn_bạn / (Hấp_dẫn_bạn + Hấp_dẫn_đối_thủ),
	## protected by a 25% minimum floor to prevent death spirals.
	var p: float = maxf(0.0, player_attr)
	var r: float = maxf(0.0, rival_attr)
	var denom: float = p + r
	if denom <= 0.0001:
		return clampf(0.5, floor_share, max_cap)
	return clampf(p / denom, floor_share, max_cap)


func get_rival_def(branch_id: String = "") -> Dictionary:
	var bid: String = branch_id if not branch_id.is_empty() else (GameState.active_branch_id if GameState != null else "branch_village")
	return rivals_by_branch.get(bid, rivals_by_branch.get("branch_village", {})) as Dictionary


func get_rival_personality_def(personality_id: String) -> Dictionary:
	return rival_personalities.get(personality_id, rival_personalities.get("gentle", {})) as Dictionary


func get_rival_promotions() -> Array[Dictionary]:
	return rival_promotions


func get_promotion_def(promo_id: String) -> Dictionary:
	for pr: Dictionary in rival_promotions:
		if str(pr.get("id", "")) == promo_id:
			return pr
	return {}


func ensure_rival_state(branch_id: String = "") -> Dictionary:
	var bid: String = branch_id if not branch_id.is_empty() else (GameState.active_branch_id if GameState != null else "branch_village")
	var rdef: Dictionary = get_rival_def(bid)
	if GameState == null:
		return {}
	if not GameState.rival_states.has(bid):
		var pers: Dictionary = get_rival_personality_def(str(rdef.get("personality", "gentle")))
		var init_timer: float = lerpf(
			float(pers.get("interval_min_sec", 360.0)),
			float(pers.get("interval_max_sec", 540.0)),
			0.45
		)
		GameState.rival_states[bid] = {
			"bought_out": false,
			"service_score": float(rdef.get("base_service_score", 1.05)),
			"brand_score": float(rdef.get("base_brand_score", 1.00)),
			"price_ratio": float(rdef.get("base_price_ratio", 1.00)),
			"temp_price_cut": 0.0,
			"temp_price_timer": 0.0,
			"temp_brand_boost": 0.0,
			"temp_brand_timer": 0.0,
			"next_action_timer": init_timer,
			"pending_action": "",
			"telegraph_remaining": 0.0
		}
	return GameState.rival_states[bid] as Dictionary


func is_rival_stage_unlocked(branch_id: String = "") -> bool:
	## Rivals enter starting in Stage 2:
	## - Active/target branch index >= 2 (Branch 2+), OR
	## - Player has unlocked >= 2 branches, OR
	## - Station Reputation reached >= 50 ("Đông Đúc" / Stage 2).
	if GameState == null:
		return false
	var bid: String = branch_id if not branch_id.is_empty() else GameState.active_branch_id
	var bdef: Dictionary = get_branch_def(bid)
	var b_index: int = int(bdef.get("index", 1))
	var defs: Dictionary = rivals_config.get("defaults", {}) as Dictionary
	var min_rep: int = int(defs.get("unlock_min_reputation", 50))
	var min_br: int = int(defs.get("unlock_min_branches", 2))
	if b_index >= 2:
		return true
	if GameState.get_unlocked_branch_count() >= min_br:
		return true
	return get_reputation_score() >= min_rep


func is_rival_bought_out(branch_id: String = "") -> bool:
	if GameState == null:
		return false
	var bid: String = branch_id if not branch_id.is_empty() else GameState.active_branch_id
	if not GameState.rival_states.has(bid):
		return false
	return bool((GameState.rival_states[bid] as Dictionary).get("bought_out", false))


func is_rival_active_in_branch(branch_id: String = "") -> bool:
	return is_rival_stage_unlocked(branch_id) and not is_rival_bought_out(branch_id)


func can_buyout_rival_stage() -> bool:
	## Buyout unlocks at Stage 4+: >=4 branches unlocked, visiting branch 4+, or prestiged.
	if GameState == null:
		return false
	var min_stage: int = int((rivals_config.get("defaults", {}) as Dictionary).get("buyout_min_stage_index", 4))
	var active_idx: int = int(get_active_branch_def().get("index", 1))
	return GameState.get_unlocked_branch_count() >= min_stage or active_idx >= min_stage or GameState.prestige_count >= 1


func get_bought_out_rival_count() -> int:
	if GameState == null:
		return 0
	var count: int = 0
	for k: Variant in GameState.rival_states.keys():
		var st: Dictionary = GameState.rival_states[k] as Dictionary
		if bool(st.get("bought_out", false)):
			count += 1
	return count


func get_player_service_score() -> float:
	## Service score from amenities: Mini-Mart + Coffee/Shelves + Car Wash + Garage + EV + Parking + Canopy.
	if GameState == null:
		return 0.85
	var score: float = 0.65
	score += minf(0.55, float(GameState.get_upgrade_level("convenience_store")) * 0.08)
	score += minf(0.45, float(GameState.get_upgrade_level("car_wash")) * 0.08)
	score += minf(0.45, float(GameState.get_upgrade_level("tire_garage")) * 0.08)
	score += minf(0.45, float(GameState.get_upgrade_level("ev_charger")) * 0.10)
	score += minf(0.30, float(GameState.get_upgrade_level("parking_lot")) * 0.05)
	score += minf(0.35, float(GameState.get_upgrade_level("canopy")) * 0.025)
	for sid: String in shelf_order:
		if GameState.get_shelf_level(sid) >= 1:
			score += 0.12 + minf(0.12, float(GameState.get_shelf_level(sid) - 1) * 0.015)
	return snappedf(score, 0.01)


func get_player_brand_score() -> float:
	## Brand score from Reputation/Ratings, Gold Badges, Signage & Staff Heroes.
	if GameState == null:
		return 0.85
	var rep_pts: int = get_reputation_score()
	var score: float = 0.60 + minf(1.40, float(rep_pts) / 140.0)
	score += minf(0.70, float(GameState.gold_badges) * 0.05)
	score += minf(0.45, float(GameState.get_upgrade_level("signage_lights")) * 0.03)
	score += get_map_land_brand_bonus()
	return snappedf(score, 0.01)


func get_competition_snapshot(branch_id: String = "") -> Dictionary:
	var bid: String = branch_id if not branch_id.is_empty() else (GameState.active_branch_id if GameState != null else "branch_village")
	var rdef: Dictionary = get_rival_def(bid)
	var defs: Dictionary = rivals_config.get("defaults", {}) as Dictionary
	var weights: Dictionary = (rdef.get("weights", defs.get("weights", {})) as Dictionary)
	var floor_share: float = float(defs.get("min_share_floor", 0.25))
	var max_cap: float = float(defs.get("max_share_cap", 0.95))

	var is_unlocked: bool = is_rival_stage_unlocked(bid)
	var st: Dictionary = ensure_rival_state(bid)
	var bought_out: bool = bool(st.get("bought_out", false))
	var is_active: bool = is_unlocked and not bought_out

	var market_price: float = get_market_reference_fuel_price()
	var player_price: float = get_effective_fuel_price()
	var rival_price_ratio: float = maxf(0.65, float(st.get("price_ratio", 1.0)) - float(st.get("temp_price_cut", 0.0)))
	var rival_price: float = maxf(0.5, market_price * rival_price_ratio)

	var p_service: float = get_player_service_score()
	var r_service: float = float(st.get("service_score", float(rdef.get("base_service_score", 1.05))))
	var p_brand: float = get_player_brand_score()
	var r_brand: float = float(st.get("brand_score", float(rdef.get("base_brand_score", 1.00)))) + float(st.get("temp_brand_boost", 0.0))
	var p_queue: float = float(GameState.current_queue_length if GameState != null else 0)
	var r_queue: float = float(rdef.get("base_queue_len", 1.2))

	var p_attr: float = compute_attractiveness(market_price, player_price, p_service, p_brand, p_queue, weights)
	var r_attr: float = compute_attractiveness(market_price, rival_price, r_service, r_brand, r_queue, weights)

	var player_share: float = 1.0
	if is_active:
		player_share = compute_market_share(p_attr, r_attr, floor_share, max_cap)

	return {
		"branch_id": bid,
		"is_unlocked": is_unlocked,
		"is_active": is_active,
		"is_bought_out": bought_out,
		"rival_def": rdef,
		"rival_state": st,
		"weights": weights,
		"market_price": market_price,
		"player_price": player_price,
		"rival_price": rival_price,
		"player_service": p_service,
		"rival_service": r_service,
		"player_brand": p_brand,
		"rival_brand": r_brand,
		"player_queue": p_queue,
		"rival_queue": r_queue,
		"player_attr": p_attr,
		"rival_attr": r_attr,
		"player_share": player_share,
		"rival_share": 0.0 if not is_active else (1.0 - player_share),
		"buyout_cost": float(rdef.get("buyout_cost", 45000.0)),
		"can_buyout_stage": can_buyout_rival_stage()
	}


func get_rival_traffic_multiplier(branch_id: String = "") -> float:
	var snap: Dictionary = get_competition_snapshot(branch_id)
	if bool(snap.get("is_bought_out", false)):
		return 1.12
	if not bool(snap.get("is_active", false)):
		return 1.0
	var share: float = float(snap.get("player_share", 0.5))
	# Maps [0.25 .. 0.95] -> [0.55x .. 1.38x] customer traffic smoothly
	var t: float = clampf((share - 0.25) / 0.70, 0.0, 1.0)
	return lerpf(0.55, 1.38, t)


static func compute_price_defection_chance(
	player_price: float,
	rival_price: float,
	market_price: float,
	w_price: float = 0.35
) -> float:
	## Returns probability [0.0..0.65] that an arriving customer defects across the street
	## to the rival station because our fuel price is higher than the rival's.
	var gap: float = (player_price - rival_price) / maxf(0.1, market_price)
	if gap <= 0.04:
		return 0.0
	var sensitivity: float = clampf(w_price / 0.35, 0.4, 1.8)
	return clampf((gap - 0.04) * 2.2 * sensitivity, 0.0, 0.65)


static func compute_rival_poach_chance(
	player_price: float,
	rival_price: float,
	market_price: float,
	promo_discount: float = 0.0
) -> float:
	## Symmetrical counterpart to defection: probability [0.0..0.78] that a rival
	## customer U-turns across the boulevard into our station when we undercut the rival
	## or run an active discount promotion (-10%/-20%).
	var advantage: float = (rival_price - player_price) / maxf(0.1, market_price)
	var chance: float = 0.0
	if advantage > 0.03:
		chance += (advantage - 0.03) * 2.4
	if promo_discount > 0.01:
		chance += promo_discount * 1.8
	return clampf(chance, 0.0, 0.78)


# =============================================================================
# MULTI-FUEL TYPES (RON 92 / RON 95 / DIESEL)
# =============================================================================

func get_fuel_type_ids() -> Array[String]:
	if fuel_type_order.is_empty():
		return ["ron92", "ron95", "diesel"]
	return fuel_type_order.duplicate()


func get_fuel_type_def(fuel_type: String) -> Dictionary:
	return fuel_types_by_id.get(fuel_type, fuel_types_by_id.get("ron92", {})) as Dictionary


func get_vehicle_preferred_fuel_type(vehicle_id: String) -> String:
	var vdef: Dictionary = get_vehicle_def(vehicle_id)
	return str(vdef.get("fuel_type", "ron92"))


func get_vehicle_effective_fuel_type(vehicle_id: String) -> String:
	var pref: String = get_vehicle_preferred_fuel_type(vehicle_id)
	if GameState != null and GameState.is_fuel_type_unlocked(pref):
		return pref
	return "ron92"


func get_fuel_type_market_mult(fuel_type: String) -> float:
	if GameState == null:
		return 1.0
	if fuel_type == "ron92":
		return GameState.market_multiplier
	return float(GameState.fuel_market_multipliers.get(fuel_type, GameState.market_multiplier))


func get_fuel_type_effective_price(fuel_type: String) -> float:
	if fuel_type == "ron92":
		return get_effective_fuel_price()
	var fdef: Dictionary = get_fuel_type_def(fuel_type)
	var base_p: float = float(fdef.get("base_price", 5.0))
	var market_m: float = get_fuel_type_market_mult(fuel_type)
	var event_m: float = GameState.event_fuel_price_mult if GameState != null else 1.0
	var offset_m: float = (1.0 + clampf(GameState.player_price_offset, -0.15, 0.15)) if GameState != null else 1.0
	var promo_m: float = (1.0 - clampf(GameState.active_promo_discount, 0.0, 0.30)) if (GameState != null and GameState.active_promo_remaining_sec > 0.05) else 1.0
	return maxf(0.5, base_p * market_m * event_m * offset_m * promo_m)


func get_fuel_type_wholesale_price(fuel_type: String) -> float:
	var fdef: Dictionary = get_fuel_type_def(fuel_type)
	var base_p: float = float(fdef.get("base_price", 5.0))
	var ratio: float = float(fdef.get("wholesale_ratio", 0.28))
	var discount: float = clampf(get_skill_effect_total("restock_discount"), 0.0, 0.60)
	var event_m: float = GameState.event_restock_cost_mult if GameState != null else 1.0
	return maxf(0.2, base_p * ratio * (1.0 - discount) * event_m)


func get_fuel_type_margin(fuel_type: String) -> float:
	return maxf(0.0, get_fuel_type_effective_price(fuel_type) - get_fuel_type_wholesale_price(fuel_type))


func get_fuel_type_unlock_cost(fuel_type: String) -> float:
	var fdef: Dictionary = get_fuel_type_def(fuel_type)
	var raw_c: float = float(fdef.get("unlock_cost", 0.0))
	if raw_c <= 0.0:
		return 0.0
	return maxf(1.0, raw_c * (1.0 - get_upgrade_discount_ratio()))


func unlock_fuel_type(fuel_type: String) -> bool:
	if GameState == null or not fuel_types_by_id.has(fuel_type):
		return false
	if GameState.is_fuel_type_unlocked(fuel_type):
		return false
	var cost: float = get_fuel_type_unlock_cost(fuel_type)
	if not GameState.spend_money(cost):
		return false
	GameState.unlocked_fuel_types[fuel_type] = true
	GameState.upgrades_bought_run += 1
	# Bonus welcome batch when opening a new fuel grade
	GameState.add_fuel(get_tank_capacity() * 0.20, 0.0)
	if EventBus != null:
		EventBus.fuel_type_unlocked.emit(fuel_type, cost)
	return true


# =============================================================================
# EXPANDABLE MAP LAND PLOTS (BILLBOARD / TRUCK PARK / DRIVER REST STOP)
# =============================================================================

func get_map_plot_ids() -> Array[String]:
	return map_plot_order.duplicate()


func get_map_plot_def(plot_id: String) -> Dictionary:
	return map_plots_by_id.get(plot_id, {}) as Dictionary


func get_map_plot_max_level(plot_id: String) -> int:
	var pdef: Dictionary = get_map_plot_def(plot_id)
	return (pdef.get("levels", []) as Array).size()


func get_map_plot_level_def(plot_id: String, level: int) -> Dictionary:
	var pdef: Dictionary = get_map_plot_def(plot_id)
	for raw: Variant in (pdef.get("levels", []) as Array):
		if typeof(raw) == TYPE_DICTIONARY and int((raw as Dictionary).get("level", 0)) == level:
			return raw as Dictionary
	return {}


func get_map_plot_next_cost(plot_id: String) -> float:
	if GameState == null:
		return 0.0
	var cur: int = GameState.get_map_land_level(plot_id)
	var nxt: Dictionary = get_map_plot_level_def(plot_id, cur + 1)
	if nxt.is_empty():
		return 0.0
	return maxf(1.0, float(nxt.get("cost", 500.0)) * (1.0 - get_upgrade_discount_ratio()))


func can_upgrade_map_plot(plot_id: String) -> bool:
	if GameState == null:
		return false
	var cur: int = GameState.get_map_land_level(plot_id)
	if cur >= get_map_plot_max_level(plot_id):
		return false
	return GameState.money + 0.0001 >= get_map_plot_next_cost(plot_id)


func buy_or_upgrade_map_plot(plot_id: String) -> bool:
	if GameState == null or not map_plots_by_id.has(plot_id):
		return false
	var cur: int = GameState.get_map_land_level(plot_id)
	if cur >= get_map_plot_max_level(plot_id):
		return false
	var cost: float = get_map_plot_next_cost(plot_id)
	if cost <= 0.0 or not GameState.spend_money(cost):
		return false
	var new_lvl: int = cur + 1
	GameState.set_map_land_level(plot_id, new_lvl)
	GameState.upgrades_bought_run += 1
	if EventBus != null:
		EventBus.map_land_upgraded.emit(plot_id, new_lvl, cost)
	return true


func get_map_land_fame_bonus() -> int:
	if GameState == null:
		return 0
	var total: int = 0
	for pid: String in map_plot_order:
		var lvl: int = GameState.get_map_land_level(pid)
		if lvl >= 1:
			total += int(get_map_plot_level_def(pid, lvl).get("fame_bonus", 0))
	return total


func get_map_land_brand_bonus() -> float:
	if GameState == null:
		return 0.0
	var total: float = 0.0
	for pid: String in map_plot_order:
		var lvl: int = GameState.get_map_land_level(pid)
		if lvl >= 1:
			total += float(get_map_plot_level_def(pid, lvl).get("brand_bonus", 0.0))
	return total


func get_map_land_patience_bonus() -> float:
	if GameState == null:
		return 0.0
	var total: float = 0.0
	for pid: String in map_plot_order:
		var lvl: int = GameState.get_map_land_level(pid)
		if lvl >= 1:
			total += float(get_map_plot_level_def(pid, lvl).get("patience_bonus", 0.0))
	return total


func get_map_land_tip_bonus() -> float:
	if GameState == null:
		return 0.0
	var total: float = 0.0
	for pid: String in map_plot_order:
		var lvl: int = GameState.get_map_land_level(pid)
		if lvl >= 1:
			total += float(get_map_plot_level_def(pid, lvl).get("tip_bonus", 0.0))
	return total


func get_map_land_truck_weight_mult() -> float:
	if GameState == null:
		return 1.0
	var mult: float = 1.0
	for pid: String in map_plot_order:
		var lvl: int = GameState.get_map_land_level(pid)
		if lvl >= 1:
			mult *= maxf(1.0, float(get_map_plot_level_def(pid, lvl).get("truck_weight_mult", 1.0)))
	return mult


func get_map_plot_income_per_sec(plot_id: String) -> float:
	if GameState == null:
		return 0.0
	var lvl: int = GameState.get_map_land_level(plot_id)
	if lvl < 1:
		return 0.0
	var base_ips: float = float(get_map_plot_level_def(plot_id, lvl).get("passive_income_per_sec", 0.0))
	if base_ips <= 0.0:
		return 0.0
	return base_ips * get_global_income_multiplier()


func get_map_land_passive_income_per_sec() -> float:
	if GameState == null:
		return 0.0
	var total: float = 0.0
	for pid: String in map_plot_order:
		total += get_map_plot_income_per_sec(pid)
	return total


# =============================================================================
# B2B ENDGAME BULK FUEL CONTRACTS
# =============================================================================

func get_b2b_unlock_branches_required() -> int:
	return int(b2b_config.get("unlock_branches_required", 5))


func get_b2b_rush_cost_ratio() -> float:
	return float(b2b_config.get("rush_cost_ratio", 0.35))


func get_b2b_contract_ids() -> Array[String]:
	return b2b_contract_order.duplicate()


func get_b2b_contract_def(contract_id: String) -> Dictionary:
	return b2b_contracts_by_id.get(contract_id, {}) as Dictionary


func get_b2b_milestone_info() -> Dictionary:
	var completed: int = GameState.b2b_total_contracts if GameState != null else 0
	var miles: Array = b2b_config.get("milestones", []) as Array
	var cur: Dictionary = {"min_contracts": 0, "name_key": "b2b_rank_0", "income_bonus": 0.0}
	var nxt: Dictionary = {}
	for m_raw: Variant in miles:
		if typeof(m_raw) != TYPE_DICTIONARY:
			continue
		var md: Dictionary = m_raw as Dictionary
		if completed >= int(md.get("min_contracts", 0)):
			cur = md
		elif nxt.is_empty():
			nxt = md
	return {
		"completed": completed,
		"name_key": str(cur.get("name_key", "b2b_rank_0")),
		"income_bonus": float(cur.get("income_bonus", 0.0)),
		"next_contracts": int(nxt.get("min_contracts", -1)) if not nxt.is_empty() else -1,
		"next_name_key": str(nxt.get("name_key", "")) if not nxt.is_empty() else ""
	}


func get_b2b_milestone_income_bonus() -> float:
	return float(get_b2b_milestone_info().get("income_bonus", 0.0))


# =============================================================================
# GOLD BADGE SKIN SHOP & GOLDEN TYCOON MONUMENT
# =============================================================================

func get_cosmetic_ids(category: String = "") -> Array[String]:
	if category.is_empty():
		return cosmetic_order.duplicate()
	var out: Array[String] = []
	for sid: String in cosmetic_order:
		if str((cosmetics_by_id[sid] as Dictionary).get("category", "")) == category:
			out.append(sid)
	return out


func get_cosmetic_def(skin_id: String) -> Dictionary:
	return cosmetics_by_id.get(skin_id, {}) as Dictionary


func is_cosmetic_owned(skin_id: String) -> bool:
	var def: Dictionary = get_cosmetic_def(skin_id)
	if def.is_empty():
		return false
	if int(def.get("badge_cost", 0)) <= 0:
		return true
	return GameState != null and GameState.has_skin(skin_id)


func is_cosmetic_equipped(skin_id: String) -> bool:
	if GameState == null or not is_cosmetic_owned(skin_id):
		return false
	var cat: String = str(get_cosmetic_def(skin_id).get("category", ""))
	match cat:
		"roof":
			return GameState.equipped_roof_skin == skin_id
		"uniform":
			return GameState.equipped_uniform_skin == skin_id
		"monument":
			return GameState.trophy_placed
		_:
			return false


func buy_or_equip_cosmetic(skin_id: String) -> bool:
	if GameState == null or not cosmetics_by_id.has(skin_id):
		return false
	var def: Dictionary = cosmetics_by_id[skin_id] as Dictionary
	var cat: String = str(def.get("category", ""))
	if not is_cosmetic_owned(skin_id):
		var cost: int = int(def.get("badge_cost", 0))
		if cost > 0 and not GameState.spend_badges(cost):
			return false
		if not (skin_id in GameState.unlocked_skins):
			GameState.unlocked_skins.append(skin_id)
	match cat:
		"roof":
			GameState.equipped_roof_skin = skin_id
		"uniform":
			GameState.equipped_uniform_skin = skin_id
		"monument":
			GameState.trophy_placed = not GameState.trophy_placed if is_cosmetic_equipped(skin_id) else true
	if EventBus != null:
		EventBus.cosmetic_updated.emit(cat, skin_id)
	if AudioManager != null:
		AudioManager.play_sfx("upgrade", 0.05)
	if SaveManager != null:
		SaveManager.save_game()
	return true


func get_cosmetic_income_bonus() -> float:
	if GameState == null:
		return 0.0
	var total: float = 0.0
	for sid: String in cosmetic_order:
		if is_cosmetic_owned(sid):
			total += float((cosmetics_by_id[sid] as Dictionary).get("income_bonus", 0.0))
	return total


func get_cosmetic_tip_bonus() -> float:
	if GameState == null:
		return 0.0
	var total: float = 0.0
	for sid: String in cosmetic_order:
		if is_cosmetic_owned(sid):
			total += float((cosmetics_by_id[sid] as Dictionary).get("tip_bonus", 0.0))
	return total


# =============================================================================
# REVENUE ANALYTICS BREAKDOWN (FINANCE REPORT)
# =============================================================================

func get_fuel_only_expected_income_per_sec() -> float:
	if GameState == null:
		return 0.0
	var vids: Array[String] = get_stage_vehicle_ids()
	if vids.is_empty():
		return 0.0
	var total_w: float = 0.0
	var weighted_inc: float = 0.0
	var weighted_t: float = 0.0
	var has_att: bool = GameState.get_upgrade_level("attendants") > 0
	for vid: String in vids:
		var vdef: Dictionary = get_vehicle_def(vid)
		var w: float = get_branch_vehicle_weight(vid)
		if bool(vdef.get("is_vip", false)):
			w *= (1.0 + get_skill_effect_total("vip_weight_mult"))
		if w <= 0.0:
			continue
		total_w += w
		weighted_inc += w * maxf(0.0, calculate_vehicle_income(vid) - get_convenience_store_income_per_car())
		weighted_t += w * get_vehicle_pump_duration(vid, has_att)
	if total_w <= 0.0:
		return 0.0
	var avg_inc: float = weighted_inc / total_w
	var avg_t: float = maxf(0.3, weighted_t / total_w)
	var arrivals: float = 1.0 / get_spawn_interval_sec()
	var cap: float = float(maxi(1, GameState.get_upgrade_level("pump_count"))) / (avg_t + 0.8)
	return minf(arrivals, cap) * avg_inc


func get_store_total_expected_income_per_sec() -> float:
	if GameState == null or GameState.get_upgrade_level("convenience_store") <= 0:
		return 0.0
	var car_store_ips: float = 0.0
	var arrivals: float = 1.0 / get_spawn_interval_sec()
	car_store_ips = arrivals * 0.65 * get_convenience_store_income_per_car()
	return get_store_walkin_expected_income_per_sec() + car_store_ips


func get_revenue_breakdown() -> Array[Dictionary]:
	## Returns revenue share across all 8 business streams for the Finance Report chart.
	var rows: Array[Dictionary] = [
		{"id": "fuel", "name_key": "fin_src_fuel", "color": "#f2ba3d", "projected_ips": get_fuel_only_expected_income_per_sec()},
		{"id": "convenience_store", "name_key": "fin_src_store", "color": "#e86a73", "projected_ips": get_store_total_expected_income_per_sec()},
		{"id": "parking", "name_key": "fin_src_parking", "color": "#58cf7a", "projected_ips": get_parking_expected_income_per_sec()},
		{"id": "car_wash", "name_key": "fin_src_car_wash", "color": "#54b8f2", "projected_ips": get_car_wash_expected_income_per_sec()},
		{"id": "tire_garage", "name_key": "fin_src_garage", "color": "#f08c3a", "projected_ips": get_garage_expected_income_per_sec()},
		{"id": "ev_charger", "name_key": "fin_src_ev", "color": "#4ce8d6", "projected_ips": get_ev_expected_income_per_sec()},
		{"id": "branch_passive", "name_key": "fin_src_branches", "color": "#b478f0", "projected_ips": get_total_branch_passive_income_per_sec()},
		{"id": "map_land", "name_key": "fin_src_map_land", "color": "#a8d854", "projected_ips": get_map_land_passive_income_per_sec()}
	]
	var total_proj: float = 0.0
	var total_actual: float = 0.0
	for r: Dictionary in rows:
		total_proj += float(r["projected_ips"])
		var act: float = float(GameState.revenue_by_source.get(str(r["id"]), 0.0)) if GameState != null else 0.0
		r["actual_total"] = act
		total_actual += act

	for r: Dictionary in rows:
		r["projected_share"] = (float(r["projected_ips"]) / total_proj) if total_proj > 0.001 else 0.0
		r["actual_share"] = (float(r["actual_total"]) / total_actual) if total_actual > 0.001 else 0.0

	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["projected_ips"]) > float(b["projected_ips"])
	)
	return rows
