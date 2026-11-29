class_name B2BContractSystem
extends Node
## Endgame B2B Bulk Fuel Supply Contracts ("Hợp Đồng Cấp Nhiên Liệu Quy Mô Lớn"):
## Unlocks once the player owns all 5 city branches. Lets late-game tycoons invest
## surplus cash into massive bulk supply contracts (City Taxi Fleet, National Container Fleet,
## International Airline) to earn Gold Badges and climb persistent Hall-of-Fame Empire Ranks!


func is_unlocked() -> bool:
	if GameState == null or EconomyManager == null:
		return false
	var req: int = EconomyManager.get_b2b_unlock_branches_required()
	return GameState.get_unlocked_branch_count() >= req


func get_contract_ids() -> Array[String]:
	if EconomyManager == null:
		return []
	return EconomyManager.get_b2b_contract_ids()


func get_contract_snapshot(contract_id: String) -> Dictionary:
	if EconomyManager == null or GameState == null:
		return {}
	var cdef: Dictionary = EconomyManager.get_b2b_contract_def(contract_id)
	if cdef.is_empty():
		return {}

	var completed_tiers: int = int(GameState.b2b_tiers.get(contract_id, 0))
	var next_tier: int = completed_tiers + 1
	var active: Dictionary = GameState.b2b_active.get(contract_id, {}) as Dictionary
	var is_active: bool = not active.is_empty()

	var tier_idx: int = maxi(0, (int(active.get("tier", next_tier)) if is_active else next_tier) - 1)
	var liters: float = float(cdef.get("base_liters", 5000.0)) * pow(float(cdef.get("liters_growth", 1.65)), float(tier_idx))
	var cost: float = float(cdef.get("base_cost", 85000.0)) * pow(float(cdef.get("cost_growth", 2.2)), float(tier_idx))
	cost = maxf(1000.0, cost * (1.0 - EconomyManager.get_upgrade_discount_ratio()))
	var duration: float = minf(
		float(cdef.get("max_duration_sec", 120.0)),
		float(cdef.get("base_duration_sec", 25.0)) + float(tier_idx) * float(cdef.get("duration_per_tier_sec", 4.0))
	)
	var badges: int = int(cdef.get("base_badges", 3)) + tier_idx * int(cdef.get("badges_per_tier", 1))
	var badge_mult: float = 1.0 + EconomyManager.get_skill_effect_total("badge_gain_mult")
	badges = maxi(1, int(roundf(float(badges) * badge_mult)))

	var remaining: float = 0.0
	var is_ready: bool = false
	var progress: float = 0.0
	var delivered_liters: float = 0.0
	var rush_cost: float = maxf(1000.0, cost * EconomyManager.get_b2b_rush_cost_ratio())
	if is_active:
		liters = float(active.get("liters", liters))
		duration = maxf(1.0, float(active.get("duration", duration)))
		remaining = maxf(0.0, float(active.get("remaining", 0.0)))
		badges = int(active.get("badges", badges))
		cost = float(active.get("cost", cost))
		rush_cost = maxf(1000.0, cost * EconomyManager.get_b2b_rush_cost_ratio() * clampf(remaining / duration, 0.25, 1.0))
		progress = clampf(1.0 - (remaining / duration), 0.0, 1.0)
		delivered_liters = liters * progress
		is_ready = remaining <= 0.01

	return {
		"id": contract_id,
		"def": cdef,
		"completed_tiers": completed_tiers,
		"tier": int(active.get("tier", next_tier)) if is_active else next_tier,
		"liters": liters,
		"delivered_liters": delivered_liters,
		"cost": cost,
		"rush_cost": rush_cost,
		"duration": duration,
		"remaining": remaining,
		"progress": progress,
		"badges": badges,
		"is_active": is_active,
		"is_ready": is_ready,
		"can_sign": is_unlocked() and not is_active and (GameState.money + 0.0001 >= cost),
		"can_rush": is_active and not is_ready and (GameState.money + 0.0001 >= rush_cost)
	}


func sign_contract(contract_id: String) -> bool:
	var snap: Dictionary = get_contract_snapshot(contract_id)
	if snap.is_empty() or not bool(snap.get("can_sign", false)):
		return false
	var cost: float = float(snap["cost"])
	if not GameState.spend_money(cost):
		return false
	var tier: int = int(snap["tier"])
	GameState.b2b_active[contract_id] = {
		"tier": tier,
		"liters": float(snap["liters"]),
		"duration": float(snap["duration"]),
		"remaining": float(snap["duration"]),
		"badges": int(snap["badges"]),
		"cost": cost,
		"ready_emitted": false
	}
	if EventBus != null:
		EventBus.b2b_contract_signed.emit(contract_id, tier, cost)
	if AudioManager != null:
		AudioManager.play_sfx("upgrade", 0.06)
	if SaveManager != null:
		SaveManager.save_game()
	return true


func rush_contract(contract_id: String) -> bool:
	var snap: Dictionary = get_contract_snapshot(contract_id)
	if snap.is_empty() or not bool(snap.get("can_rush", false)):
		return false
	var rcost: float = float(snap["rush_cost"])
	if not GameState.spend_money(rcost):
		return false
	var active: Dictionary = GameState.b2b_active[contract_id] as Dictionary
	active["remaining"] = 0.0
	active["ready_emitted"] = true
	if EventBus != null:
		EventBus.b2b_contract_ready.emit(contract_id, int(active.get("tier", 1)))
	if AudioManager != null:
		AudioManager.play_sfx("upgrade", 0.08)
	if SaveManager != null:
		SaveManager.save_game()
	return true


func claim_contract(contract_id: String) -> int:
	var snap: Dictionary = get_contract_snapshot(contract_id)
	if snap.is_empty() or not bool(snap.get("is_ready", false)):
		return 0
	var tier: int = int(snap["tier"])
	var badges: int = int(snap["badges"])
	var liters: float = float(snap["liters"])

	GameState.b2b_active.erase(contract_id)
	GameState.b2b_tiers[contract_id] = maxi(int(GameState.b2b_tiers.get(contract_id, 0)), tier)
	GameState.b2b_total_contracts += 1
	GameState.b2b_total_liters += liters
	GameState.b2b_total_badges += badges
	GameState.add_badges(badges)

	if EventBus != null:
		EventBus.b2b_contract_claimed.emit(contract_id, tier, badges, liters)
		EventBus.floating_text_requested.emit(
			"+%d HH" % badges,
			Vector2(336.0, 148.0),
			Color("#ffe066")
		)
		EventBus.screen_shake_requested.emit(2.2, 0.18)
	if AudioManager != null:
		AudioManager.play_sfx("prestige", 0.04)
	if SaveManager != null:
		SaveManager.save_game()
	return badges


func count_claimable() -> int:
	if GameState == null:
		return 0
	var n: int = 0
	for cid: Variant in GameState.b2b_active.keys():
		var a: Dictionary = GameState.b2b_active[cid] as Dictionary
		if float(a.get("remaining", 0.0)) <= 0.01:
			n += 1
	return n


func count_actionable() -> int:
	var claim_n: int = count_claimable()
	if claim_n > 0:
		return claim_n
	if not is_unlocked():
		return 0
	var sign_n: int = 0
	for cid: String in get_contract_ids():
		if bool(get_contract_snapshot(cid).get("can_sign", false)):
			sign_n += 1
	return sign_n


func _process(delta: float) -> void:
	if GameState == null or GameState.b2b_active.is_empty():
		return
	for cid: Variant in GameState.b2b_active.keys():
		var active: Dictionary = GameState.b2b_active[cid] as Dictionary
		var rem: float = float(active.get("remaining", 0.0))
		if rem > 0.0:
			rem = maxf(0.0, rem - delta)
			active["remaining"] = rem
			if rem <= 0.01 and not bool(active.get("ready_emitted", false)):
				active["ready_emitted"] = true
				if EventBus != null:
					EventBus.b2b_contract_ready.emit(str(cid), int(active.get("tier", 1)))
