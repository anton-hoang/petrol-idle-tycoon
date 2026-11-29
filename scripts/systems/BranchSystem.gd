class_name BranchSystem
extends Node
## Manages City Map multi-branch expansion: unlocking new gas station branches,
## upgrading branch levels, switching active district view, and crediting passive chain profits.

var _tick_timer: float = 0.0
const INCOME_TICK_SEC: float = 1.0


func _process(delta: float) -> void:
	_tick_timer += delta
	if _tick_timer >= INCOME_TICK_SEC:
		var elapsed: float = _tick_timer
		_tick_timer = 0.0
		var branch_rate: float = EconomyManager.get_total_branch_passive_income_per_sec()
		if branch_rate > 0.01:
			var earned: float = branch_rate * elapsed
			GameState.add_money(earned, Vector2(240.0, 56.0), "city_branches", true)
			EventBus.branch_income_tick.emit(earned)
		var land_rate: float = EconomyManager.get_map_land_passive_income_per_sec()
		if land_rate > 0.01:
			GameState.add_money(land_rate * elapsed, Vector2(280.0, 48.0), "map_land", true)


func unlock_branch(branch_id: String) -> bool:
	var bd: Dictionary = EconomyManager.get_branch_def(branch_id)
	if bd.is_empty():
		return false
	if GameState.get_branch_level(branch_id) >= 1:
		return false
	var cost: float = EconomyManager.get_branch_unlock_cost(branch_id)
	if not GameState.spend_money(cost):
		return false

	GameState.set_branch_level(branch_id, 1)
	GameState.active_branch_id = branch_id
	EventBus.branch_unlocked.emit(branch_id, cost)
	EventBus.active_branch_changed.emit(branch_id)
	EventBus.screen_shake_requested.emit(2.5, 0.20)
	AudioManager.play_sfx("prestige", 0.04)
	SaveManager.save_game()
	return true


func upgrade_branch(branch_id: String) -> bool:
	var bd: Dictionary = EconomyManager.get_branch_def(branch_id)
	if bd.is_empty():
		return false
	var cur_lvl: int = GameState.get_branch_level(branch_id)
	var max_lvl: int = int(bd.get("max_level", 25))
	if cur_lvl < 1 or cur_lvl >= max_lvl:
		return false
	var cost: float = EconomyManager.get_branch_upgrade_cost(branch_id)
	if not GameState.spend_money(cost):
		return false

	var new_lvl: int = cur_lvl + 1
	GameState.set_branch_level(branch_id, new_lvl)
	EventBus.branch_upgraded.emit(branch_id, new_lvl, cost)
	AudioManager.play_sfx("upgrade", 0.06)
	SaveManager.save_game()
	return true


func visit_branch(branch_id: String) -> bool:
	if GameState.get_branch_level(branch_id) < 1:
		return false
	GameState.active_branch_id = branch_id
	EventBus.active_branch_changed.emit(branch_id)
	AudioManager.play_sfx("click", 0.05)
	return true
