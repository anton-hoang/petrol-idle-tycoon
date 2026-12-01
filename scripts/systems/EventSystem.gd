class_name EventSystem
extends Node
## Data-driven random event & market price fluctuation manager.
## Handles Oil Crisis, Rainstorm, VIP Visit, Inspector (tap-to-resolve/fine + Ad recover), and Out of Fuel.

var events_by_id: Dictionary = {}
var _min_interval: float = 75.0
var _max_interval: float = 150.0
var _next_event_timer: float = 45.0
var _market_timer: float = 20.0

var active_event_id: String = ""
var active_event_remaining: float = 0.0
var inspector_taps_left: int = 0
var last_inspector_fine: float = 0.0
var can_recover_fine_via_ad: bool = false

var spawner: VehicleSpawner = null
var pump_system: PumpSystem = null
var hud: HUD = null


func initialize(veh_spawner: VehicleSpawner, p_sys: PumpSystem, hud_node: HUD) -> void:
	spawner = veh_spawner
	pump_system = p_sys
	hud = hud_node
	_load_events()
	EventBus.fuel_empty.connect(_on_fuel_empty)
	EventBus.fuel_restocked.connect(_on_fuel_restocked)
	EventBus.prestige_completed.connect(_on_prestige_completed)
	_schedule_next_event()


func _load_events() -> void:
	var doc: Dictionary = DataLoader.load_json("res://data/events/events.json")
	_min_interval = float(doc.get("random_event_min_interval_sec", 75.0))
	_max_interval = float(doc.get("random_event_max_interval_sec", 150.0))
	events_by_id.clear()
	var arr: Array = doc.get("events", []) as Array
	for item: Variant in arr:
		if typeof(item) == TYPE_DICTIONARY:
			var d: Dictionary = item as Dictionary
			var eid: String = str(d.get("id", ""))
			if not eid.is_empty():
				events_by_id[eid] = d


func _process(delta: float) -> void:
	# Periodic market fuel price fluctuation (+/-20%)
	_market_timer -= delta
	if _market_timer <= 0.0:
		_market_timer = float(EconomyManager.economy_config.get("market_update_interval_sec", 45.0))
		var lo: float = float(EconomyManager.economy_config.get("market_fluctuation_min", 0.80))
		var hi: float = float(EconomyManager.economy_config.get("market_fluctuation_max", 1.20))
		var ron92_m: float = snappedf(randf_range(lo, hi), 0.05)
		GameState.market_multiplier = ron92_m
		GameState.fuel_market_multipliers["ron92"] = ron92_m
		GameState.fuel_market_multipliers["ron95"] = snappedf(randf_range(lo, hi), 0.05)
		GameState.fuel_market_multipliers["diesel"] = snappedf(randf_range(lo, hi), 0.05)
		EventBus.market_price_changed.emit(GameState.market_multiplier, EconomyManager.get_effective_fuel_price())

	# Ad 2x boost countdown
	if GameState.ad_boost_remaining_sec > 0.0:
		GameState.ad_boost_remaining_sec = maxf(0.0, GameState.ad_boost_remaining_sec - delta)
		EventBus.ad_boost_changed.emit(GameState.ad_boost_remaining_sec)

	# Active timed event
	if not active_event_id.is_empty():
		var def: Dictionary = events_by_id.get(active_event_id, {}) as Dictionary
		var dur: float = float(def.get("duration_sec", 0.0))
		if dur > 0.0:
			active_event_remaining -= delta
			_update_hud_banner()
			EventBus.event_progress_updated.emit(active_event_id, maxf(0.0, active_event_remaining), {"taps_left": inspector_taps_left})
			if active_event_remaining <= 0.0:
				_on_active_event_expired()
		return

	# Schedule random events when idle
	if GameState.fuel_liters > 0.01:
		_next_event_timer -= delta
		if _next_event_timer <= 0.0:
			trigger_random_event()
			_schedule_next_event()


func get_eligible_random_event_ids(branch_id: String = "") -> Array[String]:
	var active_bid: String = branch_id if not branch_id.is_empty() else (GameState.active_branch_id if GameState != null else "branch_village")
	var stage_evts: Array = EconomyManager.stage_config.get("event_ids", []) as Array
	var out: Array[String] = []
	for raw_id: Variant in stage_evts:
		var eid: String = str(raw_id)
		var def: Dictionary = events_by_id.get(eid, {}) as Dictionary
		if bool(def.get("random_eligible", false)):
			var req_b: String = str(def.get("branch_id", ""))
			if req_b.is_empty() or req_b == active_bid:
				out.append(eid)
	# Also include branch-exclusive regional signature events matching the active map!
	for eid_k: Variant in events_by_id.keys():
		var eid_s: String = str(eid_k)
		if eid_s in out:
			continue
		var def2: Dictionary = events_by_id[eid_s] as Dictionary
		var req_b2: String = str(def2.get("branch_id", ""))
		if bool(def2.get("random_eligible", false)) and not req_b2.is_empty() and req_b2 == active_bid:
			out.append(eid_s)
	return out


func trigger_random_event() -> void:
	var pool_ids: Array[String] = get_eligible_random_event_ids()
	var weights: Array[float] = []
	var total: float = 0.0
	for eid: String in pool_ids:
		var def: Dictionary = events_by_id.get(eid, {}) as Dictionary
		var w: float = float(def.get("weight", 1.0))
		weights.append(w)
		total += w
	if pool_ids.is_empty() or total <= 0.0:
		return
	var roll: float = randf() * total
	var acc: float = 0.0
	for i: int in range(pool_ids.size()):
		acc += weights[i]
		if roll <= acc:
			trigger_event(pool_ids[i])
			return


func trigger_event(event_id: String) -> void:
	if not events_by_id.has(event_id):
		return
	if not active_event_id.is_empty():
		end_current_event()

	var def: Dictionary = events_by_id[event_id] as Dictionary
	var effects: Dictionary = def.get("effects", {}) as Dictionary
	active_event_id = event_id
	GameState.active_event_id = event_id
	active_event_remaining = float(def.get("duration_sec", 0.0))
	can_recover_fine_via_ad = false

	# Apply effects
	GameState.event_fuel_price_mult = float(effects.get("fuel_price_mult", 1.0))
	GameState.event_restock_cost_mult = float(effects.get("restock_cost_mult", 1.0))
	if spawner != null:
		spawner.weight_overrides = (effects.get("vehicle_weight_mult", {}) as Dictionary).duplicate(true)

	if bool(effects.get("spawn_vip_immediately", false)) and spawner != null:
		spawner.spawn_vehicle("vip_car")

	var spawn_list: Array = effects.get("spawn_vehicles", []) as Array
	if spawner != null and not spawn_list.is_empty():
		for raw_vid: Variant in spawn_list:
			spawner.spawn_vehicle(str(raw_vid))

	if event_id == "inspector":
		inspector_taps_left = int(effects.get("taps_required", 5))
		# Manager automatically assists slightly
		if GameState.has_manager():
			inspector_taps_left = maxi(2, inspector_taps_left - 2)

	EventBus.market_price_changed.emit(GameState.market_multiplier, EconomyManager.get_effective_fuel_price())
	EventBus.event_started.emit(event_id, active_event_remaining)
	AudioManager.play_sfx("event", 0.05)
	_update_hud_banner()


func end_current_event() -> void:
	if active_event_id.is_empty():
		return
	var finished_id: String = active_event_id
	active_event_id = ""
	GameState.active_event_id = ""
	active_event_remaining = 0.0
	GameState.event_fuel_price_mult = 1.0
	GameState.event_restock_cost_mult = 1.0
	if spawner != null:
		spawner.weight_overrides.clear()
	EventBus.market_price_changed.emit(GameState.market_multiplier, EconomyManager.get_effective_fuel_price())
	EventBus.event_ended.emit(finished_id)
	if hud != null and not can_recover_fine_via_ad:
		hud.hide_event_banner()


func handle_hud_action(action_type: String) -> void:
	match action_type:
		"inspector_tap":
			if active_event_id == "inspector" and inspector_taps_left > 0:
				inspector_taps_left -= 1
				AudioManager.play_sfx("click", 0.1)
				if inspector_taps_left <= 0:
					var def: Dictionary = events_by_id["inspector"] as Dictionary
					var eff: Dictionary = def.get("effects", {}) as Dictionary
					var bonus: float = maxf(40.0, EconomyManager.get_analytical_income_per_sec() * float(eff.get("pass_reward_seconds", 15.0)))
					GameState.add_money(bonus, Vector2(160.0, 90.0), "inspector_bonus", true)
					EventBus.floating_text_requested.emit(
						Localization.tr_key("evt_inspector_passed", {"val": NumberFormatter.format_currency(bonus)}),
						Vector2(160.0, 76.0),
						Color("#63d4a3")
					)
					AudioManager.play_sfx("upgrade", 0.05)
					EventBus.inspector_resolved.emit(true, bonus)
					end_current_event()
				else:
					_update_hud_banner()
		"emergency_refill":
			if pump_system != null:
				pump_system.trigger_emergency_refill(false)
				if active_event_id == "out_of_fuel":
					end_current_event()
		"recover_fine_ad":
			if can_recover_fine_via_ad and last_inspector_fine > 0.0:
				EventBus.mock_ad_requested.emit("event_recovery", func(ok: bool) -> void:
					if ok:
						var refund: float = last_inspector_fine * 1.5
						last_inspector_fine = 0.0
						can_recover_fine_via_ad = false
						GameState.add_money(refund, Vector2(160.0, 90.0), "ad_recovery", false)
						EventBus.floating_text_requested.emit("+" + NumberFormatter.format_currency(refund), Vector2(160.0, 80.0), Color("#63d4a3"))
						AudioManager.play_sfx("upgrade", 0.05)
						if hud != null:
							hud.hide_event_banner()
				)


func _on_active_event_expired() -> void:
	if active_event_id == "inspector" and inspector_taps_left > 0:
		var def: Dictionary = events_by_id["inspector"] as Dictionary
		var eff: Dictionary = def.get("effects", {}) as Dictionary
		var ratio: float = float(eff.get("fine_money_ratio", 0.12))
		var min_fine: float = float(eff.get("min_fine", 30.0))
		var fine: float = GameState.force_deduct_money(maxf(min_fine, GameState.money * ratio))
		last_inspector_fine = fine
		can_recover_fine_via_ad = fine > 0.0
		EventBus.floating_text_requested.emit(
			Localization.tr_key("evt_inspector_fined", {"val": NumberFormatter.format_currency(fine)}),
			Vector2(160.0, 76.0),
			Color("#e86a73")
		)
		AudioManager.play_sfx("angry", 0.05)
		EventBus.inspector_resolved.emit(false, -fine)
		end_current_event()
		if can_recover_fine_via_ad and hud != null:
			hud.show_event_banner(
				"ui_icon_event_inspector_0",
				Localization.tr_key("evt_inspector_fined", {"val": NumberFormatter.format_currency(fine)}),
				Localization.tr_key("evt_recover_ad"),
				"recover_fine_ad"
			)
		return
	end_current_event()


func _update_hud_banner() -> void:
	if hud == null or active_event_id.is_empty():
		return
	var def: Dictionary = events_by_id.get(active_event_id, {}) as Dictionary
	var icon_name: String = str(def.get("icon", "ui_icon_event_oil_0"))
	var title: String = Localization.tr_key(str(def.get("name_key", active_event_id)))
	var text: String = title
	if active_event_remaining > 0.0:
		text += " (%s)" % NumberFormatter.format_duration(active_event_remaining)

	var action_text: String = ""
	var action_type: String = ""
	if active_event_id == "inspector":
		action_text = Localization.tr_key("btn_handle_inspector", {"left": inspector_taps_left})
		action_type = "inspector_tap"
	elif active_event_id == "out_of_fuel":
		var max_cap: float = EconomyManager.get_tank_capacity()
		var refill_l: float = maxf(20.0, max_cap * float(EconomyManager.economy_config.get("emergency_refill_ratio", 0.35)))
		var cost: float = EconomyManager.get_restock_cost(refill_l, true)
		action_text = Localization.tr_key("btn_emergency_refill", {"cost": NumberFormatter.format_currency(cost)})
		action_type = "emergency_refill"

	hud.show_event_banner(icon_name, text, action_text, action_type)


func _on_fuel_empty() -> void:
	if active_event_id != "out_of_fuel":
		trigger_event("out_of_fuel")


func _on_fuel_restocked(_added: float, _cost: float) -> void:
	if active_event_id == "out_of_fuel" and GameState.fuel_liters > 1.0:
		end_current_event()


func _on_prestige_completed(_e: int, _t: int) -> void:
	can_recover_fine_via_ad = false
	end_current_event()
	_schedule_next_event()


func _schedule_next_event() -> void:
	_next_event_timer = randf_range(_min_interval, _max_interval)
