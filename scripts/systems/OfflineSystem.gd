class_name OfflineSystem
extends Node
## Calculates and grants offline idle earnings when returning to the game.
## Requires Manager unlocked, respects max hour cap + prestige skill, and blocks clock rollback.

var pending_away_seconds: float = 0.0
var pending_base_earnings: float = 0.0


func evaluate_offline_on_launch() -> Dictionary:
	var last_unix: float = GameState.last_saved_unix_time
	var now_unix: float = GameState.time_manager.get_unix_time()
	return evaluate_offline_interval(last_unix, now_unix)


func advance_offline_b2b_contracts(away_sec: float) -> int:
	## Advances any in-progress B2B bulk supply deliveries while the player was away.
	if GameState == null or away_sec <= 0.0 or GameState.b2b_active.is_empty():
		return 0
	var completed_now: int = 0
	for cid: Variant in GameState.b2b_active.keys():
		var active: Dictionary = GameState.b2b_active[cid] as Dictionary
		var rem: float = float(active.get("remaining", 0.0))
		if rem > 0.0:
			rem = maxf(0.0, rem - away_sec)
			active["remaining"] = rem
			if rem <= 0.01 and not bool(active.get("ready_emitted", false)):
				active["ready_emitted"] = true
				completed_now += 1
				if EventBus != null:
					EventBus.b2b_contract_ready.emit(str(cid), int(active.get("tier", 1)))
	return completed_now


func evaluate_offline_interval(last_unix: float, now_unix: float) -> Dictionary:
	var away_sec: float = TimeManager.compute_safe_elapsed_seconds(last_unix, now_unix)
	var b2b_done: int = advance_offline_b2b_contracts(away_sec)
	var offline_cfg: Dictionary = EconomyManager.economy_config.get("offline", {}) as Dictionary
	var min_away: float = float(offline_cfg.get("min_away_seconds", 60.0))

	if not GameState.has_manager() or away_sec < min_away:
		pending_away_seconds = 0.0
		pending_base_earnings = 0.0
		return {"eligible": false, "away_seconds": away_sec, "earnings": 0.0, "b2b_completed_offline": b2b_done}

	var avg_rate: float = EconomyManager.get_analytical_income_per_sec()
	var max_hours: float = EconomyManager.get_offline_max_hours()
	var efficiency: float = EconomyManager.get_offline_efficiency()
	var earnings: float = EconomyManager.compute_offline_earnings(avg_rate, away_sec, true, max_hours, efficiency)

	if earnings <= 0.5:
		pending_away_seconds = 0.0
		pending_base_earnings = 0.0
		return {"eligible": false, "away_seconds": away_sec, "earnings": 0.0, "b2b_completed_offline": b2b_done}

	pending_away_seconds = minf(away_sec, max_hours * 3600.0)
	pending_base_earnings = earnings
	EventBus.offline_earnings_ready.emit(pending_away_seconds, pending_base_earnings)
	return {
		"eligible": true,
		"away_seconds": pending_away_seconds,
		"earnings": pending_base_earnings,
		"b2b_completed_offline": b2b_done
	}


func claim_offline_earnings(multiplier: float = 1.0) -> float:
	if pending_base_earnings <= 0.0:
		return 0.0
	var payout: float = pending_base_earnings * maxf(1.0, multiplier)
	pending_base_earnings = 0.0
	pending_away_seconds = 0.0
	GameState.add_money(payout, Vector2(160.0, 90.0), "offline", true)
	EventBus.coin_burst_requested.emit(Vector2(160.0, 90.0), 8)
	EventBus.floating_text_requested.emit("+" + NumberFormatter.format_currency(payout), Vector2(160.0, 82.0), Color("#f2d152"))
	AudioManager.play_sfx("upgrade", 0.05)
	SaveManager.save_game()
	return payout
