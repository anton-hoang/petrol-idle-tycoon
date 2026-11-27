class_name StaffRosterSystem
extends Node
## Manages the 5 Named Vietnamese Chibi Staff heroes (Bác Ba, Chị Lan, Anh Tùng,
## Bé Na, Chú Tư): hiring, leveling, real-time Stamina drain, Iced Tea Fever 200%,
## auto-serving Tea Bar (Lv.2+), and Chú Tư's Security Patrol bonus!

var _thirsty_notified: Dictionary = {} # hero_id -> bool
var _guard_patrol_timer: float = 18.0
var _emit_accum: float = 0.0


func _ready() -> void:
	EventBus.prestige_completed.connect(func(_e: int, _t: int) -> void:
		_thirsty_notified.clear()
		_guard_patrol_timer = 18.0
	)


func _process(delta: float) -> void:
	if GameState == null or EconomyManager == null:
		return
	var drain_rate: float = EconomyManager.get_stamina_drain_per_sec()
	var thirsty_thresh: float = float(EconomyManager.tea_bar_config.get("thirsty_threshold", 30.0))
	var auto_lvl: int = int(EconomyManager.tea_bar_config.get("auto_serve_unlock_level", 2))
	var has_auto_tea: bool = GameState.tea_bar_level >= auto_lvl

	_emit_accum += delta
	var should_emit: bool = _emit_accum >= 0.4
	if should_emit:
		_emit_accum = 0.0

	for hid: String in EconomyManager.get_hero_ids():
		var lvl: int = GameState.get_hero_level(hid)
		if lvl <= 0:
			continue

		var fever_rem: float = GameState.get_hero_fever_sec(hid)
		if fever_rem > 0.0:
			fever_rem = maxf(0.0, fever_rem - delta)
			GameState.staff_fever_remaining[hid] = fever_rem
			GameState.staff_stamina[hid] = 100.0
			_thirsty_notified[hid] = false
		else:
			var stam: float = maxf(5.0, GameState.get_hero_stamina(hid) - drain_rate * delta)
			GameState.staff_stamina[hid] = stam
			if stam <= thirsty_thresh:
				if has_auto_tea:
					serve_tea(hid, true)
				elif not bool(_thirsty_notified.get(hid, false)):
					_thirsty_notified[hid] = true
					_emit_hero_bark(hid, "staff_thirsty", Color("#ffb84d"))

		if should_emit:
			EventBus.staff_stamina_changed.emit(
				hid,
				GameState.get_hero_stamina(hid),
				GameState.is_hero_thirsty(hid),
				GameState.get_hero_fever_sec(hid)
			)

	# Chú Tư Security Patrol: catches troublemakers & awards security bonus!
	if GameState.get_hero_level("staff_chu_tu") >= 1:
		_guard_patrol_timer -= delta
		if _guard_patrol_timer <= 0.0:
			var interval: float = float(EconomyManager.guard_patrol_config.get("troublemaker_interval_sec", 28.0))
			_guard_patrol_timer = interval * randf_range(0.85, 1.2)
			_trigger_guard_bust()


func hire_or_upgrade_hero(hero_id: String) -> bool:
	var hd: Dictionary = EconomyManager.get_hero_def(hero_id)
	if hd.is_empty():
		return false
	var lvl: int = GameState.get_hero_level(hero_id)
	var max_lvl: int = int(hd.get("max_level", 20))
	if lvl >= max_lvl:
		return false

	var cost: float = EconomyManager.get_hero_hire_cost(hero_id) if lvl <= 0 else EconomyManager.get_hero_upgrade_cost(hero_id)
	if not GameState.spend_money(cost):
		return false

	var new_lvl: int = lvl + 1
	GameState.set_hero_level(hero_id, new_lvl)
	GameState.staff_stamina[hero_id] = 100.0
	AudioManager.play_sfx("upgrade", 0.06)

	if lvl <= 0:
		EventBus.staff_hero_hired.emit(hero_id, cost)
		EventBus.screen_shake_requested.emit(2.0, 0.16)
		var skey: String = str(hd.get("sprite_key", "bac_ba"))
		_emit_hero_bark(hero_id, "staff_fever_" + skey, Color("#ffe068"))
	else:
		EventBus.staff_hero_upgraded.emit(hero_id, new_lvl, cost)

	EventBus.staff_updated.emit()
	SaveManager.save_game()
	return true


func serve_tea(hero_id: String, silent_auto: bool = false) -> bool:
	if GameState.get_hero_level(hero_id) <= 0:
		return false
	var dur: float = EconomyManager.get_fever_duration_sec()
	GameState.staff_stamina[hero_id] = 100.0
	GameState.staff_fever_remaining[hero_id] = dur
	_thirsty_notified[hero_id] = false

	var hd: Dictionary = EconomyManager.get_hero_def(hero_id)
	var skey: String = str(hd.get("sprite_key", "bac_ba"))
	var pos: Vector2 = _get_hero_world_pos(hero_id)
	EventBus.staff_tea_served.emit(hero_id, dur)
	EventBus.staff_stamina_changed.emit(hero_id, 100.0, false, dur)
	EventBus.floating_text_requested.emit("FEVER 200%!", pos + Vector2(0.0, -30.0), Color("#ffe068"))
	if not silent_auto:
		AudioManager.play_sfx("coin", 0.1)
		_emit_hero_bark(hero_id, "staff_fever_" + skey, Color("#ffe068"))
	return true


func serve_tea_all() -> int:
	var count: int = 0
	for hid: String in EconomyManager.get_hero_ids():
		if GameState.get_hero_level(hid) >= 1:
			if serve_tea(hid, count > 0):
				count += 1
	return count


func upgrade_tea_bar() -> bool:
	var max_lvl: int = int(EconomyManager.tea_bar_config.get("max_level", 10))
	if GameState.tea_bar_level >= max_lvl:
		return false
	var cost: float = EconomyManager.get_tea_bar_upgrade_cost()
	if not GameState.spend_money(cost):
		return false
	GameState.tea_bar_level += 1
	AudioManager.play_sfx("upgrade", 0.06)
	EventBus.tea_bar_upgraded.emit(GameState.tea_bar_level, cost)
	SaveManager.save_game()
	return true


func _trigger_guard_bust() -> void:
	var base_b: float = float(EconomyManager.guard_patrol_config.get("bust_bonus_base", 55.0))
	var lvl: int = GameState.get_hero_level("staff_chu_tu")
	var bonus: float = base_b * (1.0 + float(lvl - 1) * 0.25) * EconomyManager.get_global_income_multiplier()
	var pos: Vector2 = _get_hero_world_pos("staff_chu_tu")
	GameState.add_money(bonus, pos, "security_patrol", true)
	EventBus.coin_burst_requested.emit(pos + Vector2(0.0, -20.0), 4)
	EventBus.floating_text_requested.emit("+" + NumberFormatter.format_currency(bonus), pos + Vector2(0.0, -28.0), Color("#7ae4ff"))
	_emit_hero_bark("staff_chu_tu", "guard_bust", Color("#7ae4ff"))


func _get_hero_world_pos(hero_id: String) -> Vector2:
	var hd: Dictionary = EconomyManager.get_hero_def(hero_id)
	var arr: Array = hd.get("station_pos", [300, 190]) as Array
	if arr.size() >= 2:
		return Vector2(float(arr[0]), float(arr[1]))
	return Vector2(300.0, 190.0)


func _emit_hero_bark(hero_id: String, bark_cat: String, col: Color) -> void:
	var txt: String = EconomyManager.get_random_bark(bark_cat)
	if not txt.is_empty():
		EventBus.speech_bubble_requested.emit(txt, _get_hero_world_pos(hero_id) + Vector2(0.0, -34.0), col)
