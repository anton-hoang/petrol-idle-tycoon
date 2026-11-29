class_name RivalSystem
extends Node
## Manages fictional Rival gas stations ("Tân Phát Oil", etc.):
## - Data-driven AI personalities (gentle / competitive / ruthless) acting every 5-10 min
## - 15-second advance warning telegraph via EventBanner before every rival action
## - Player counter-actions: ±15% price tuning, -10%/-20% timed promotions, Stage 4+ buyout

var vehicle_spawner: VehicleSpawner = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _banner_tick_accum: float = 0.0
var _post_action_banner_timer: float = 0.0
var _share_broadcast_accum: float = 0.0
var _showing_rival_banner: bool = false


func _ready() -> void:
	_rng.randomize()


func initialize(spawner_ref: VehicleSpawner) -> void:
	vehicle_spawner = spawner_ref
	if EventBus != null:
		EventBus.active_branch_changed.connect(func(_bid: String) -> void:
			_emit_share_changed()
		)
		EventBus.reputation_changed.connect(func(_s: int, _t: int, _up: bool) -> void:
			_emit_share_changed()
		)
		EventBus.upgrade_purchased.connect(func(_u: String, _l: int, _a: int, _c: float) -> void:
			_emit_share_changed()
		)


func _process(delta: float) -> void:
	if GameState == null or EconomyManager == null:
		return

	if is_instance_valid(vehicle_spawner):
		GameState.current_queue_length = vehicle_spawner.queue.size()

	tick_timers(delta)


func tick_timers(delta: float) -> void:
	## Deterministic simulation step (also callable directly from unit tests).
	if GameState == null or EconomyManager == null:
		return

	var price_dirty: bool = false
	var state_dirty: bool = false

	# 1. Tick player temporary promotion
	if GameState.active_promo_remaining_sec > 0.0:
		GameState.active_promo_remaining_sec = maxf(0.0, GameState.active_promo_remaining_sec - delta)
		if GameState.active_promo_remaining_sec <= 0.0:
			GameState.active_promo_id = ""
			GameState.active_promo_discount = 0.0
			price_dirty = true
			state_dirty = true

	# 2. Tick promo cooldowns
	var cd_keys: Array = GameState.promo_cooldowns.keys()
	for k: Variant in cd_keys:
		var ks: String = str(k)
		var rem: float = maxf(0.0, float(GameState.promo_cooldowns[ks]) - delta)
		if rem <= 0.0:
			GameState.promo_cooldowns.erase(ks)
		else:
			GameState.promo_cooldowns[ks] = rem

	# 3. Tick active branch rival AI & temporary buffs
	var bid: String = GameState.active_branch_id
	if EconomyManager.is_rival_active_in_branch(bid):
		var st: Dictionary = EconomyManager.ensure_rival_state(bid)
		var rdef: Dictionary = EconomyManager.get_rival_def(bid)
		var rname: String = str(rdef.get("name", "Tân Phát Oil"))

		if float(st.get("temp_price_timer", 0.0)) > 0.0:
			st["temp_price_timer"] = maxf(0.0, float(st["temp_price_timer"]) - delta)
			if float(st["temp_price_timer"]) <= 0.0:
				st["temp_price_cut"] = 0.0
				state_dirty = true

		if float(st.get("temp_brand_timer", 0.0)) > 0.0:
			st["temp_brand_timer"] = maxf(0.0, float(st["temp_brand_timer"]) - delta)
			if float(st["temp_brand_timer"]) <= 0.0:
				st["temp_brand_boost"] = 0.0
				state_dirty = true

		var pending: String = str(st.get("pending_action", ""))
		if not pending.is_empty():
			var rem_t: float = maxf(0.0, float(st.get("telegraph_remaining", 0.0)) - delta)
			st["telegraph_remaining"] = rem_t
			_banner_tick_accum += delta
			if _banner_tick_accum >= 0.85:
				_banner_tick_accum = 0.0
				_push_telegraph_banner(rname, pending, rem_t)
			if rem_t <= 0.0:
				_execute_rival_action(bid, pending)
				state_dirty = true
		else:
			var next_t: float = float(st.get("next_action_timer", 420.0)) - delta
			st["next_action_timer"] = next_t
			if next_t <= 0.0:
				trigger_telegraph_now(bid)
				state_dirty = true

	# 4. Auto-hide post-execution notice banner if no other event owns it
	if _post_action_banner_timer > 0.0:
		_post_action_banner_timer = maxf(0.0, _post_action_banner_timer - delta)
		if _post_action_banner_timer <= 0.0 and _showing_rival_banner and GameState.active_event_id.is_empty() and not GameState.is_rush_hour_active():
			_showing_rival_banner = false
			if EventBus != null:
				EventBus.ui_event_banner_hidden.emit()

	if price_dirty and EventBus != null:
		EventBus.market_price_changed.emit(GameState.market_multiplier, EconomyManager.get_effective_fuel_price())

	_share_broadcast_accum += delta
	if state_dirty or _share_broadcast_accum >= 1.25:
		_share_broadcast_accum = 0.0
		_emit_share_changed()


func set_player_price_offset(offset: float) -> float:
	if GameState == null or EconomyManager == null:
		return 0.0
	var defs: Dictionary = EconomyManager.rivals_config.get("defaults", {}) as Dictionary
	var min_o: float = float(defs.get("price_adjust_min", -0.15))
	var max_o: float = float(defs.get("price_adjust_max", 0.15))
	GameState.player_price_offset = snappedf(clampf(offset, min_o, max_o), 0.01)
	if EventBus != null:
		EventBus.market_price_changed.emit(GameState.market_multiplier, EconomyManager.get_effective_fuel_price())
	_emit_share_changed()
	# If player undercuts rival price noticeably, trigger an immediate visible U-turn poach!
	if EconomyManager.is_rival_active_in_branch():
		var snap: Dictionary = EconomyManager.get_competition_snapshot()
		if float(snap.get("player_price", 5.0)) < float(snap.get("rival_price", 5.0)) - 0.15:
			if EventBus != null:
				EventBus.rival_promo_poach_requested.emit("lower_price")
	return GameState.player_price_offset


func activate_promotion(promo_id: String) -> bool:
	if GameState == null or EconomyManager == null:
		return false
	var pdef: Dictionary = EconomyManager.get_promotion_def(promo_id)
	if pdef.is_empty():
		return false
	if GameState.active_promo_remaining_sec > 0.0:
		return false
	if float(GameState.promo_cooldowns.get(promo_id, 0.0)) > 0.0:
		return false

	GameState.active_promo_id = promo_id
	GameState.active_promo_discount = float(pdef.get("discount", 0.10))
	GameState.active_promo_remaining_sec = float(pdef.get("duration_sec", 120.0))
	GameState.promo_cooldowns[promo_id] = float(pdef.get("cooldown_sec", 240.0))

	if AudioManager != null:
		AudioManager.play_sfx("upgrade", 0.05)
	if EventBus != null:
		EventBus.market_price_changed.emit(GameState.market_multiplier, EconomyManager.get_effective_fuel_price())
	_emit_share_changed()
	# Instant emotional feedback: rival customer sees the sale and U-turns over to us!
	if EconomyManager.is_rival_active_in_branch() and EventBus != null:
		EventBus.rival_promo_poach_requested.emit("promo")
	if SaveManager != null:
		SaveManager.save_game()
	return true


func buyout_rival(branch_id: String = "") -> bool:
	if GameState == null or EconomyManager == null:
		return false
	var bid: String = branch_id if not branch_id.is_empty() else GameState.active_branch_id
	if not EconomyManager.is_rival_active_in_branch(bid):
		return false
	if not EconomyManager.can_buyout_rival_stage():
		return false
	var rdef: Dictionary = EconomyManager.get_rival_def(bid)
	var cost: float = float(rdef.get("buyout_cost", 45000.0))
	if not GameState.spend_money(cost):
		return false

	var st: Dictionary = EconomyManager.ensure_rival_state(bid)
	st["bought_out"] = true
	st["pending_action"] = ""
	st["telegraph_remaining"] = 0.0
	st["temp_price_cut"] = 0.0
	st["temp_price_timer"] = 0.0
	st["temp_brand_boost"] = 0.0
	st["temp_brand_timer"] = 0.0

	# Bonus station reward: +1 level on this branch (plus permanent +15% empire income in EconomyManager)
	var cur_lvl: int = maxi(1, GameState.get_branch_level(bid))
	GameState.set_branch_level(bid, cur_lvl + 1)

	var rname: String = str(rdef.get("name", "Tân Phát Oil"))
	if AudioManager != null:
		AudioManager.play_sfx("prestige", 0.04)
	if _showing_rival_banner and EventBus != null:
		_showing_rival_banner = false
		EventBus.ui_event_banner_hidden.emit()
	if EventBus != null:
		EventBus.branch_upgraded.emit(bid, cur_lvl + 1, 0.0)
		EventBus.rival_bought_out.emit(bid, rname)
		EventBus.screen_shake_requested.emit(3.0, 0.28)
	_emit_share_changed()
	if SaveManager != null:
		SaveManager.save_game()
	return true


func trigger_telegraph_now(branch_id: String = "", forced_action: String = "") -> String:
	## Starts the mandatory 15-second advance warning before a rival AI action takes effect.
	if GameState == null or EconomyManager == null:
		return ""
	var bid: String = branch_id if not branch_id.is_empty() else GameState.active_branch_id
	if not EconomyManager.is_rival_active_in_branch(bid):
		return ""
	var rdef: Dictionary = EconomyManager.get_rival_def(bid)
	var pers: Dictionary = EconomyManager.get_rival_personality_def(str(rdef.get("personality", "gentle")))
	var st: Dictionary = EconomyManager.ensure_rival_state(bid)

	var action_id: String = forced_action if not forced_action.is_empty() else _pick_weighted_action(pers)
	var tele_sec: float = float((EconomyManager.rivals_config.get("defaults", {}) as Dictionary).get("telegraph_sec", 15.0))
	st["pending_action"] = action_id
	st["telegraph_remaining"] = tele_sec
	_banner_tick_accum = 0.0

	var rname: String = str(rdef.get("name", "Tân Phát Oil"))
	if AudioManager != null:
		AudioManager.play_sfx("event", 0.05)
	if EventBus != null:
		EventBus.rival_action_telegraphed.emit(bid, rname, action_id, tele_sec)
	_push_telegraph_banner(rname, action_id, tele_sec)
	_emit_share_changed()
	return action_id


func _execute_rival_action(branch_id: String, action_id: String) -> void:
	var rdef: Dictionary = EconomyManager.get_rival_def(branch_id)
	var pers: Dictionary = EconomyManager.get_rival_personality_def(str(rdef.get("personality", "gentle")))
	var st: Dictionary = EconomyManager.ensure_rival_state(branch_id)
	var rname: String = str(rdef.get("name", "Tân Phát Oil"))

	match action_id:
		"price_cut":
			st["temp_price_cut"] = float(pers.get("price_cut_amount", 0.12))
			st["temp_price_timer"] = float(pers.get("price_cut_duration_sec", 100.0))
		"upgrade":
			var cur_s: float = float(st.get("service_score", 1.05))
			st["service_score"] = snappedf(minf(4.0, cur_s + float(pers.get("upgrade_step", 0.16))), 0.01)
		"ad_campaign":
			st["temp_brand_boost"] = float(pers.get("ad_boost_amount", 0.30))
			st["temp_brand_timer"] = float(pers.get("ad_duration_sec", 120.0))

	st["pending_action"] = ""
	st["telegraph_remaining"] = 0.0
	var lo: float = float(pers.get("interval_min_sec", 300.0))
	var hi: float = float(pers.get("interval_max_sec", 600.0))
	st["next_action_timer"] = _rng.randf_range(lo, hi)

	if EventBus != null:
		EventBus.rival_action_executed.emit(branch_id, rname, action_id)
		if GameState.active_event_id.is_empty() and not GameState.is_rush_hour_active():
			var msg_key: String = "rival_executed_%s" % action_id
			var txt: String = Localization.tr_key(msg_key, {"name": rname}) if Localization != null else ("%s acted!" % rname)
			var btn_txt: String = Localization.tr_key("rival_btn_counter") if Localization != null else "Đối phó"
			_showing_rival_banner = true
			_post_action_banner_timer = 7.0
			EventBus.ui_event_banner_requested.emit("ui_icon_event_oil_0", txt, btn_txt, "open_rival_panel", true)


func _push_telegraph_banner(rival_name: String, action_id: String, rem_sec: float) -> void:
	if EventBus == null:
		return
	if GameState != null and (not GameState.active_event_id.is_empty() or GameState.is_rush_hour_active()):
		return
	var msg_key: String = "rival_telegraph_%s" % action_id
	var sec_i: int = maxi(1, int(ceilf(rem_sec)))
	var txt: String = Localization.tr_key(msg_key, {"name": rival_name, "sec": sec_i}) if Localization != null else ("%s (%ds)" % [rival_name, sec_i])
	var btn_txt: String = Localization.tr_key("rival_btn_counter") if Localization != null else "Đối phó"
	_showing_rival_banner = true
	EventBus.ui_event_banner_requested.emit("ui_icon_event_inspector_0", txt, btn_txt, "open_rival_panel", true)


func _pick_weighted_action(pers: Dictionary) -> String:
	var weights: Dictionary = pers.get("action_weights", {"price_cut": 0.34, "upgrade": 0.33, "ad_campaign": 0.33}) as Dictionary
	var total: float = 0.0
	for k: Variant in weights.keys():
		total += maxf(0.0, float(weights[k]))
	if total <= 0.0:
		return "price_cut"
	var roll: float = _rng.randf() * total
	var acc: float = 0.0
	for k: Variant in weights.keys():
		acc += maxf(0.0, float(weights[k]))
		if roll <= acc:
			return str(k)
	return "price_cut"


func _emit_share_changed() -> void:
	if EventBus == null or EconomyManager == null or GameState == null:
		return
	var snap: Dictionary = EconomyManager.get_competition_snapshot(GameState.active_branch_id)
	EventBus.rival_state_changed.emit(GameState.active_branch_id, float(snap.get("player_share", 1.0)))
