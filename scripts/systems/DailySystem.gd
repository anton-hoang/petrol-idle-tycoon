class_name DailySystem
extends Node
## Manages 7-Day Login Streak rewards and 3 rotating Daily Quests (reset every 24h calendar day).
## Uses GameState.time_manager.get_unix_time() so day rollovers are deterministic and testable.

const DAILY_DATA_PATH: String = "res://data/daily/daily_rewards.json"
const DAILY_QUEST_COUNT: int = 3

var login_rewards: Array[Dictionary] = []
var quest_pool: Array[Dictionary] = []
var _day_check_timer: float = 0.0


func _ready() -> void:
	_load_data()
	if EventBus != null:
		EventBus.vehicle_served.connect(func(_v: String, _l: float, _e: float, _vip: bool, _p: Vector2) -> void:
			record_event("vehicle_served", 1)
		)
		EventBus.cash_collected.connect(func(_a: float, _p: Vector2) -> void:
			record_event("cash_collected", 1)
		)
		EventBus.upgrade_purchased.connect(func(_u: String, _l: int, _a: int, _c: float) -> void:
			record_event("upgrade_purchased", 1)
		)
		EventBus.minigame_completed.connect(func(_id: String, _m: float, _r: float) -> void:
			record_event("minigame_completed", 1)
		)
		EventBus.store_sale_completed.connect(func(_a: float, _p: Vector2) -> void:
			record_event("store_sale_completed", 1)
		)
		EventBus.car_wash_completed.connect(func(_a: float, _p: Vector2) -> void:
			record_event("car_wash_completed", 1)
		)
		EventBus.tire_garage_completed.connect(func(_s: String, _a: float, _p: Vector2) -> void:
			record_event("garage_or_ev", 1)
		)
		EventBus.ev_charge_completed.connect(func(_b: int, _a: float, _p: Vector2) -> void:
			record_event("garage_or_ev", 1)
		)
		EventBus.game_loaded.connect(func(_ok: bool) -> void:
			ensure_today_initialized()
		)
	ensure_today_initialized()


func _process(delta: float) -> void:
	_day_check_timer += delta
	if _day_check_timer >= 15.0:
		_day_check_timer = 0.0
		ensure_today_initialized()


func _load_data() -> void:
	login_rewards.clear()
	quest_pool.clear()
	var doc: Dictionary = DataLoader.load_json(DAILY_DATA_PATH)
	for raw_l: Variant in (doc.get("login_rewards", []) as Array):
		if typeof(raw_l) == TYPE_DICTIONARY:
			login_rewards.append(raw_l as Dictionary)
	for raw_q: Variant in (doc.get("quest_pool", []) as Array):
		if typeof(raw_q) == TYPE_DICTIONARY:
			quest_pool.append(raw_q as Dictionary)


func get_today_day_key() -> String:
	var unix_t: int = int(GameState.time_manager.get_unix_time()) if (GameState != null and GameState.time_manager != null) else int(Time.get_unix_time_from_system())
	return Time.get_date_string_from_unix_time(unix_t)


func get_seconds_until_reset() -> int:
	var unix_t: int = int(GameState.time_manager.get_unix_time()) if (GameState != null and GameState.time_manager != null) else int(Time.get_unix_time_from_system())
	var sec_in_day: int = unix_t % 86400
	if sec_in_day < 0:
		sec_in_day += 86400
	return maxi(1, 86400 - sec_in_day)


func ensure_today_initialized() -> void:
	if GameState == null:
		return
	var today: String = get_today_day_key()
	if GameState.daily_quest_day_key != today or GameState.daily_quests.is_empty():
		_roll_daily_quests_for_day(today)
		if EventBus != null:
			EventBus.daily_updated.emit()


func _roll_daily_quests_for_day(day_key: String) -> void:
	var eligible: Array[Dictionary] = []
	for tpl: Dictionary in quest_pool:
		var req: String = str(tpl.get("requires", ""))
		if _is_requirement_met(req):
			eligible.append(tpl)
	if eligible.size() < DAILY_QUEST_COUNT:
		eligible = quest_pool.duplicate()

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(hash(day_key + "_gas_empire_dq"))

	var pool_copy: Array[Dictionary] = eligible.duplicate()
	var picked: Array = []
	var want: int = mini(DAILY_QUEST_COUNT, pool_copy.size())
	for _i: int in range(want):
		var idx: int = rng.randi_range(0, pool_copy.size() - 1)
		var tpl: Dictionary = pool_copy[idx]
		pool_copy.remove_at(idx)
		picked.append({
			"id": str(tpl.get("id", "")),
			"name_key": str(tpl.get("name_key", "")),
			"event": str(tpl.get("event", "")),
			"target": int(tpl.get("target", 5)),
			"progress": 0,
			"reward_type": str(tpl.get("reward_type", "badges")),
			"reward_amount": float(tpl.get("reward_amount", 2.0)),
			"min_cash": float(tpl.get("min_cash", 250.0)),
			"claimed": false
		})
	GameState.daily_quest_day_key = day_key
	GameState.daily_quests = picked


func _is_requirement_met(req: String) -> bool:
	if req.is_empty() or GameState == null:
		return true
	if req == "garage_or_ev":
		return GameState.get_upgrade_level("tire_garage") >= 1 or EconomyManager.get_ev_bay_count() >= 1
	return GameState.get_upgrade_level(req) >= 1


func can_claim_login_today() -> bool:
	if GameState == null or login_rewards.is_empty():
		return false
	return GameState.daily_last_claim_day_key != get_today_day_key()


func get_next_login_day() -> int:
	if GameState == null:
		return 1
	return (GameState.daily_login_day % 7) + 1


func get_completed_days_in_cycle() -> int:
	if GameState == null:
		return 0
	if can_claim_login_today():
		return GameState.daily_login_day % 7
	if GameState.daily_login_day <= 0:
		return 0
	var rem: int = GameState.daily_login_day % 7
	return 7 if rem == 0 else rem


func compute_scaled_cash(minutes: float, min_cash: float) -> float:
	var ips: float = EconomyManager.get_analytical_income_per_sec() if EconomyManager != null else 1.0
	return maxf(min_cash, ips * minutes * 60.0)


func format_reward_text(entry: Dictionary) -> String:
	var rtype: String = str(entry.get("reward_type", "badges"))
	if rtype == "badges":
		return "+%d HH" % int(roundf(float(entry.get("amount", entry.get("reward_amount", 2.0)))))
	if rtype == "boost_minutes":
		return "x2 %dm" % int(roundf(float(entry.get("amount", entry.get("reward_amount", 10.0)))))
	if rtype == "cash_minutes":
		var cash: float = compute_scaled_cash(float(entry.get("amount", entry.get("reward_amount", 8.0))), float(entry.get("min_cash", 250.0)))
		return "+" + NumberFormatter.format_currency(cash)
	if rtype == "jackpot":
		var b: int = int(entry.get("badges", 15))
		var cash_j: float = compute_scaled_cash(float(entry.get("cash_minutes", 30.0)), float(entry.get("min_cash", 2500.0)))
		return "+%d HH & %s" % [b, NumberFormatter.format_currency(cash_j)]
	return ""


func claim_login_reward() -> Dictionary:
	if not can_claim_login_today():
		return {}
	var day_num: int = get_next_login_day()
	var entry: Dictionary = {}
	for item: Dictionary in login_rewards:
		if int(item.get("day", 0)) == day_num:
			entry = item
			break
	if entry.is_empty():
		return {}

	var reward_summary: String = _grant_reward_entry(entry)
	GameState.daily_login_day += 1
	GameState.daily_last_claim_day_key = get_today_day_key()
	if EventBus != null:
		EventBus.daily_updated.emit()
		EventBus.floating_text_requested.emit(reward_summary, Vector2(288.0, 128.0), Color("#ffe066"))
		EventBus.coin_burst_requested.emit(Vector2(288.0, 150.0), 10)
	if SaveManager != null:
		SaveManager.save_game()
	return {"day": day_num, "summary": reward_summary}


func record_event(event_name: String, amount: int = 1) -> void:
	if GameState == null or amount <= 0:
		return
	ensure_today_initialized()
	var changed: bool = false
	for q_raw: Variant in GameState.daily_quests:
		if typeof(q_raw) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = q_raw as Dictionary
		if bool(q.get("claimed", false)):
			continue
		if str(q.get("event", "")) == event_name:
			var tgt: int = maxi(1, int(q.get("target", 1)))
			var cur: int = int(q.get("progress", 0))
			if cur < tgt:
				q["progress"] = mini(tgt, cur + amount)
				changed = true
	if changed and EventBus != null:
		EventBus.daily_updated.emit()


func claim_daily_quest(quest_id: String) -> bool:
	if GameState == null:
		return false
	ensure_today_initialized()
	for q_raw: Variant in GameState.daily_quests:
		if typeof(q_raw) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = q_raw as Dictionary
		if str(q.get("id", "")) != quest_id:
			continue
		if bool(q.get("claimed", false)):
			return false
		var cur: int = int(q.get("progress", 0))
		var tgt: int = maxi(1, int(q.get("target", 1)))
		if cur < tgt:
			return false
		q["claimed"] = true
		var summary: String = _grant_reward_entry(q)
		if EventBus != null:
			EventBus.daily_updated.emit()
			EventBus.floating_text_requested.emit(summary, Vector2(288.0, 134.0), Color("#63d4a3"))
		if SaveManager != null:
			SaveManager.save_game()
		return true
	return false


func _grant_reward_entry(entry: Dictionary) -> String:
	var rtype: String = str(entry.get("reward_type", "badges"))
	if rtype == "badges":
		var b: int = maxi(1, int(roundf(float(entry.get("amount", entry.get("reward_amount", 2.0))))))
		GameState.add_badges(b)
		return "+%d HH" % b
	if rtype == "boost_minutes":
		var mins: float = maxf(1.0, float(entry.get("amount", entry.get("reward_amount", 10.0))))
		GameState.ad_boost_remaining_sec += mins * 60.0
		if EventBus != null:
			EventBus.ad_boost_changed.emit(GameState.ad_boost_remaining_sec)
		return "x2 %dm!" % int(roundf(mins))
	if rtype == "cash_minutes":
		var cash: float = compute_scaled_cash(float(entry.get("amount", entry.get("reward_amount", 8.0))), float(entry.get("min_cash", 250.0)))
		GameState.add_money(cash, Vector2(288.0, 150.0), "daily", true)
		return "+" + NumberFormatter.format_currency(cash)
	if rtype == "jackpot":
		var jb: int = maxi(1, int(entry.get("badges", 15)))
		var jcash: float = compute_scaled_cash(float(entry.get("cash_minutes", 30.0)), float(entry.get("min_cash", 2500.0)))
		GameState.add_badges(jb)
		GameState.add_money(jcash, Vector2(288.0, 150.0), "daily", true)
		return "+%d HH & %s" % [jb, NumberFormatter.format_currency(jcash)]
	return ""


func count_claimable() -> int:
	if GameState == null:
		return 0
	var count: int = 1 if can_claim_login_today() else 0
	for q_raw: Variant in GameState.daily_quests:
		if typeof(q_raw) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = q_raw as Dictionary
		if not bool(q.get("claimed", false)) and int(q.get("progress", 0)) >= maxi(1, int(q.get("target", 1))):
			count += 1
	return count
