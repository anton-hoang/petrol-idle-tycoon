class_name PrestigeSystem
extends Node
## Manages "Brand Expansion" prestige resets and the 3-branch Brand Skill Tree.


func can_prestige() -> bool:
	return EconomyManager.get_pending_prestige_badges() > 0


func get_prestige_preview() -> Dictionary:
	var threshold: float = EconomyManager.get_prestige_threshold()
	var pending: int = EconomyManager.get_pending_prestige_badges()
	var pct_per_badge: float = float((EconomyManager.economy_config.get("prestige", {}) as Dictionary).get("badge_bonus_percent", 0.10))
	var current_pct: int = int(roundf(float(GameState.gold_badges) * pct_per_badge * 100.0))
	var after_pct: int = int(roundf(float(GameState.gold_badges + pending) * pct_per_badge * 100.0))
	return {
		"unlocked": pending > 0,
		"threshold": threshold,
		"run_revenue": GameState.run_revenue,
		"badges_to_earn": pending,
		"current_bonus_pct": current_pct,
		"after_bonus_pct": after_pct
	}


func execute_prestige() -> int:
	var earned: int = EconomyManager.get_pending_prestige_badges()
	if earned <= 0:
		return 0
	GameState.reset_for_prestige(earned)
	AudioManager.play_sfx("prestige", 0.02)
	EventBus.screen_shake_requested.emit(3.0, 0.25)
	SaveManager.save_game()
	return earned


func can_buy_skill(skill_id: String) -> Dictionary:
	var def: Dictionary = EconomyManager.get_skill_def(skill_id)
	if def.is_empty():
		return {"ok": false, "reason": "unknown"}
	var cur_lvl: int = GameState.get_skill_level(skill_id)
	var max_lvl: int = int(def.get("max_level", 1))
	if cur_lvl >= max_lvl:
		return {"ok": false, "reason": "maxed"}
	var prereq: String = str(def.get("prereq", ""))
	if not prereq.is_empty() and GameState.get_skill_level(prereq) <= 0:
		return {"ok": false, "reason": "prereq"}
	var cost: int = get_skill_cost(skill_id)
	if GameState.gold_badges < cost:
		return {"ok": false, "reason": "badges", "cost": cost}
	return {"ok": true, "cost": cost}


func get_skill_cost(skill_id: String) -> int:
	var def: Dictionary = EconomyManager.get_skill_def(skill_id)
	var base_c: int = int(def.get("cost", 1))
	var cur_lvl: int = GameState.get_skill_level(skill_id)
	return base_c + cur_lvl


func buy_skill(skill_id: String) -> bool:
	var check: Dictionary = can_buy_skill(skill_id)
	if not bool(check.get("ok", false)):
		return false
	var cost: int = int(check.get("cost", 1))
	if not GameState.spend_badges(cost):
		return false
	var new_lvl: int = GameState.get_skill_level(skill_id) + 1
	GameState.skill_levels[skill_id] = new_lvl
	EventBus.prestige_skill_purchased.emit(skill_id, new_lvl)
	AudioManager.play_sfx("upgrade", 0.06)
	SaveManager.save_game()
	return true
