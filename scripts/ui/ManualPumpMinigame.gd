class_name ManualPumpMinigame
extends PanelContainer
## Unified Portrait Service Mini-Games Sheet (3 modes):
## 1) "pump": Hand Pump Pressure Gauge (classic bonus cash)
## 2) "tire_torque": Garage 4-Lug-Nut Rhythm Mini-Game (x3 Garage Tip!)
## 3) "ev_balance": EV Supercharger kW Voltage Balance Mini-Game (x3 EV Tip!)

signal close_requested()

const COIN_TEX_PATH: String = "res://assets/sprites/ui/ui_icon_coin_0.png"
const TIRE_SWEET_MIN: float = 0.36
const TIRE_SWEET_MAX: float = 0.64
const EV_SWEET_MIN: float = 0.38
const EV_SWEET_MAX: float = 0.68

var _active_mode: String = "pump" # "pump", "tire_torque", "ev_balance"

# Mode 1: Hand Pump
var _is_holding: bool = false
var _fill_value: float = 0.0
var _cooldown_remaining: float = 0.0
var _green_min: float = 0.65
var _green_max: float = 0.85
var _perfect_streak: int = 0
var _haptic_timer: float = 0.0

# Mode 2: Garage Tire Torque (4 lug nuts)
var _tire_bolt_idx: int = 0
var _tire_results: Array[int] = [0, 0, 0, 0]
var _tire_needle: float = 0.0
var _tire_dir: float = 1.0
var _tire_cooldown: float = 0.0

# Mode 3: EV Voltage Balance
var _ev_voltage: float = 0.28
var _ev_charge: float = 0.0
var _ev_holding: bool = false
var _ev_time: float = 0.0
var _ev_cooldown: float = 0.0

var _hud_money_target: Vector2 = Vector2(180.0, 26.0)
var _coin_tex: Texture2D = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _mode_tabs_row: HBoxContainer = null
var _btn_mode_pump: Button = null
var _btn_mode_garage: Button = null
var _btn_mode_ev: Button = null
var _service_canvas: ServiceMinigameCanvas = null

@onready var vbox: VBoxContainer = $VBox
@onready var handle_area: Control = $VBox/HandleArea
@onready var title_label: Label = $VBox/HeaderRow/TitleCol/TitleLabel
@onready var reward_preview_label: Label = $VBox/HeaderRow/TitleCol/RewardPreviewLabel
@onready var btn_close: Button = $VBox/HeaderRow/BtnClose
@onready var dial_card: PanelContainer = $VBox/DialCard
@onready var dial_vbox: VBoxContainer = $VBox/DialCard/DialVBox
@onready var pressure_dial: PressureGaugeDial = $VBox/DialCard/DialVBox/PressureDial
@onready var hint_label: Label = $VBox/DialCard/DialVBox/HintLabel
@onready var hold_btn: Button = $VBox/HoldBtn
@onready var result_label: Label = $VBox/FooterRow/ResultLabel
@onready var streak_label: Label = $VBox/FooterRow/StreakLabel


func _ready() -> void:
	_rng.randomize()
	theme = UIThemeHelper.get_pixel_theme()
	_coin_tex = load(COIN_TEX_PATH) as Texture2D

	_build_mode_selector_and_canvas()

	UIFeedbackHelper.wire_tactile_button(btn_close, 10)
	UIFeedbackHelper.wire_tactile_button(hold_btn, 14)
	UIFeedbackHelper.wire_swipe_to_close(handle_area, self, func() -> void:
		_cancel_active_hold()
		close_requested.emit()
	)

	var cfg: Dictionary = EconomyManager.economy_config.get("manual_minigame", {}) as Dictionary
	_green_min = float(cfg.get("green_zone_min", 0.65))
	_green_max = float(cfg.get("green_zone_max", 0.85))
	pressure_dial.set_zone(_green_min, _green_max)

	btn_close.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		_cancel_active_hold()
		close_requested.emit()
	)
	hold_btn.button_down.connect(_on_hold_down)
	hold_btn.button_up.connect(_on_hold_up)

	EventBus.ui_money_target_updated.connect(func(pos: Vector2) -> void:
		_hud_money_target = pos
	)
	EventBus.language_changed.connect(func(_l: String) -> void: refresh_ui())
	refresh_ui()


func _build_mode_selector_and_canvas() -> void:
	_mode_tabs_row = HBoxContainer.new()
	_mode_tabs_row.name = "ModeTabs"
	_mode_tabs_row.add_theme_constant_override("separation", 6)
	vbox.add_child(_mode_tabs_row)
	vbox.move_child(_mode_tabs_row, 2) # Right beneath HeaderRow

	_btn_mode_pump = _make_mode_btn("pump")
	_btn_mode_garage = _make_mode_btn("tire_torque")
	_btn_mode_ev = _make_mode_btn("ev_balance")
	_mode_tabs_row.add_child(_btn_mode_pump)
	_mode_tabs_row.add_child(_btn_mode_garage)
	_mode_tabs_row.add_child(_btn_mode_ev)

	_service_canvas = ServiceMinigameCanvas.new()
	_service_canvas.name = "ServiceMinigameCanvas"
	_service_canvas.custom_minimum_size = Vector2(0, 146)
	_service_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_service_canvas.visible = false
	dial_vbox.add_child(_service_canvas)
	dial_vbox.move_child(_service_canvas, 1)


func _make_mode_btn(mode_id: String) -> Button:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(0, 36)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	UIFeedbackHelper.wire_tactile_button(b, 10)
	b.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		set_mode(mode_id)
	)
	return b


func set_mode(mode_id: String) -> void:
	if not (mode_id in ["pump", "tire_torque", "ev_balance"]):
		return
	_cancel_active_hold()
	_active_mode = mode_id
	if is_instance_valid(result_label):
		result_label.text = ""
	if is_instance_valid(dial_card):
		dial_card.theme_type_variation = &"CardUpgrade"
	if _active_mode == "tire_torque" and _tire_cooldown <= 0.0:
		_reset_tire_round()
	elif _active_mode == "ev_balance" and _ev_cooldown <= 0.0:
		_reset_ev_round()
	if is_node_ready():
		refresh_ui()


func get_active_mode() -> String:
	return _active_mode


func is_garage_mode_unlocked() -> bool:
	return GameState != null and GameState.get_upgrade_level("tire_garage") >= 1


func is_ev_mode_unlocked() -> bool:
	return EconomyManager != null and EconomyManager.get_ev_bay_count() >= 1


func refresh_ui() -> void:
	if is_instance_valid(_btn_mode_pump):
		_btn_mode_pump.text = Localization.tr_key("mg_tab_pump")
		_btn_mode_pump.theme_type_variation = &"BtnChipActive" if _active_mode == "pump" else &"BtnChipInactive"
	if is_instance_valid(_btn_mode_garage):
		_btn_mode_garage.text = Localization.tr_key("mg_tab_garage")
		_btn_mode_garage.theme_type_variation = &"BtnChipActive" if _active_mode == "tire_torque" else &"BtnChipInactive"
	if is_instance_valid(_btn_mode_ev):
		_btn_mode_ev.text = Localization.tr_key("mg_tab_ev")
		_btn_mode_ev.theme_type_variation = &"BtnChipActive" if _active_mode == "ev_balance" else &"BtnChipInactive"

	pressure_dial.visible = (_active_mode == "pump")
	if is_instance_valid(_service_canvas):
		_service_canvas.visible = (_active_mode != "pump")

	if _active_mode == "pump":
		title_label.text = Localization.tr_key("minigame_title")
		hint_label.text = Localization.tr_key("minigame_hint")
		reward_preview_label.text = Localization.tr_key("minigame_reward_preview", {
			"val": NumberFormatter.format_currency(_compute_perfect_reward())
		})
	elif _active_mode == "tire_torque":
		title_label.text = Localization.tr_key("mg_garage_title")
		hint_label.text = Localization.tr_key("mg_garage_hint") if is_garage_mode_unlocked() else Localization.tr_key("mg_garage_locked")
		reward_preview_label.text = Localization.tr_key("mg_x3_preview", {
			"val": NumberFormatter.format_currency(_compute_garage_x3_reward())
		})
	else:
		title_label.text = Localization.tr_key("mg_ev_title")
		hint_label.text = Localization.tr_key("mg_ev_hint") if is_ev_mode_unlocked() else Localization.tr_key("mg_ev_locked")
		reward_preview_label.text = Localization.tr_key("mg_x3_preview", {
			"val": NumberFormatter.format_currency(_compute_ev_x3_reward())
		})

	_update_streak_ui()
	_update_active_visual()


func _process(delta: float) -> void:
	# Tick independent cooldowns even while on another mode tab
	if _cooldown_remaining > 0.0:
		_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)
		if _cooldown_remaining <= 0.0:
			_fill_value = 0.0
	if _tire_cooldown > 0.0:
		_tire_cooldown = maxf(0.0, _tire_cooldown - delta)
		if _tire_cooldown <= 0.0:
			_reset_tire_round()
	if _ev_cooldown > 0.0:
		_ev_cooldown = maxf(0.0, _ev_cooldown - delta)
		if _ev_cooldown <= 0.0:
			_reset_ev_round()

	if not visible:
		return

	if _active_mode == "pump":
		_process_pump(delta)
	elif _active_mode == "tire_torque":
		_process_tire_torque(delta)
	else:
		step_ev_balance(delta, _ev_holding)


func _process_pump(delta: float) -> void:
	if _cooldown_remaining > 0.0:
		hold_btn.disabled = true
		hold_btn.theme_type_variation = &"BtnBuyGray"
		hold_btn.text = Localization.tr_key("minigame_cooldown", {"sec": int(ceilf(_cooldown_remaining))})
		if _fill_value > 0.001:
			_fill_value = maxf(0.0, _fill_value - delta * 2.2)
		_update_active_visual()
		return

	if _is_holding:
		_fill_value += delta * 0.95
		var beat_interval: float = lerpf(0.22, 0.085, clampf(_fill_value, 0.0, 1.0))
		_haptic_timer += delta
		if _haptic_timer >= beat_interval:
			_haptic_timer = 0.0
			var in_green: bool = _fill_value >= _green_min and _fill_value <= _green_max
			UIFeedbackHelper.trigger_haptic(18 if in_green else 10)
			AudioManager.play_sfx("pump", 0.06 if in_green else 0.14)

		if _fill_value >= 1.0:
			_fill_value = 1.0
			_is_holding = false
			_evaluate_pump_release()
		else:
			_update_active_visual()
	else:
		_update_active_visual()


func _process_tire_torque(delta: float) -> void:
	if not is_garage_mode_unlocked() or _tire_cooldown > 0.0:
		_update_active_visual()
		return
	var spd: float = 1.25 + float(_tire_bolt_idx) * 0.22
	_tire_needle += _tire_dir * spd * delta
	if _tire_needle >= 1.0:
		_tire_needle = 1.0
		_tire_dir = -1.0
	elif _tire_needle <= 0.0:
		_tire_needle = 0.0
		_tire_dir = 1.0
	_update_active_visual()


func step_ev_balance(delta: float, holding: bool) -> void:
	if not is_ev_mode_unlocked() or _ev_cooldown > 0.0:
		_update_active_visual()
		return
	_ev_time += delta
	var ripple: float = sin(_ev_time * 5.2) * 0.10
	var vel: float = (0.86 if holding else -0.66) + ripple
	_ev_voltage = clampf(_ev_voltage + vel * delta, 0.0, 1.0)
	var in_sweet: bool = _ev_voltage >= EV_SWEET_MIN and _ev_voltage <= EV_SWEET_MAX
	if in_sweet:
		_ev_charge = minf(1.0, _ev_charge + delta * 0.32)
		_haptic_timer += delta
		if _haptic_timer >= 0.26:
			_haptic_timer = 0.0
			UIFeedbackHelper.trigger_haptic(12)
			AudioManager.play_sfx("click", 0.12)
	else:
		_ev_charge = maxf(0.0, _ev_charge - delta * 0.09)

	if _ev_charge >= 1.0:
		_complete_ev_balance()
		return
	_update_active_visual()


func _cancel_active_hold() -> void:
	_is_holding = false
	_ev_holding = false
	_haptic_timer = 0.0
	if _cooldown_remaining <= 0.0:
		_fill_value = 0.0


func _on_hold_down() -> void:
	if _active_mode == "pump":
		if _cooldown_remaining > 0.0:
			return
		_is_holding = true
		_fill_value = 0.0
		_haptic_timer = 0.0
		result_label.text = ""
		dial_card.theme_type_variation = &"CardUpgrade"
		UIFeedbackHelper.trigger_haptic(14)
		AudioManager.play_sfx("pump", 0.05)
		_update_active_visual()
	elif _active_mode == "tire_torque":
		evaluate_tire_tap()
	else:
		if not is_ev_mode_unlocked() or _ev_cooldown > 0.0:
			return
		_ev_holding = true
		result_label.text = ""
		UIFeedbackHelper.trigger_haptic(12)
		AudioManager.play_sfx("click", 0.06)
		_update_active_visual()


func _on_hold_up() -> void:
	if _active_mode == "pump":
		if not _is_holding:
			return
		_is_holding = false
		_evaluate_pump_release()
	elif _active_mode == "ev_balance":
		_ev_holding = false
		_update_active_visual()


func _reset_tire_round() -> void:
	_tire_bolt_idx = 0
	_tire_results = [0, 0, 0, 0]
	_tire_needle = 0.1
	_tire_dir = 1.0


func _reset_ev_round() -> void:
	_ev_voltage = 0.28
	_ev_charge = 0.0
	_ev_holding = false
	_ev_time = 0.0


func evaluate_tire_tap() -> int:
	if not is_garage_mode_unlocked() or _tire_cooldown > 0.0 or _tire_bolt_idx >= 4:
		return 0
	var quality: int = -1
	if _tire_needle >= TIRE_SWEET_MIN and _tire_needle <= TIRE_SWEET_MAX:
		quality = 2 # Perfect
		AudioManager.play_sfx("coin", 0.06)
		UIFeedbackHelper.trigger_haptic(18)
		if is_instance_valid(_service_canvas):
			_service_canvas.trigger_spark_burst(Color("#58cf7a"), 10)
	elif _tire_needle >= TIRE_SWEET_MIN - 0.12 and _tire_needle <= TIRE_SWEET_MAX + 0.12:
		quality = 1 # Good
		AudioManager.play_sfx("click", 0.04)
		UIFeedbackHelper.trigger_haptic(12)
		if is_instance_valid(_service_canvas):
			_service_canvas.trigger_spark_burst(Color("#f2ba3d"), 6)
	else:
		quality = -1 # Miss
		AudioManager.play_sfx("angry", 0.08)
		UIFeedbackHelper.trigger_haptic(20)

	_tire_results[_tire_bolt_idx] = quality
	_tire_bolt_idx += 1
	if _tire_bolt_idx >= 4:
		_finish_tire_round()
	else:
		_update_active_visual()
	return quality


func _finish_tire_round() -> void:
	var perfect_cnt: int = 0
	var hit_cnt: int = 0
	for r: int in _tire_results:
		if r == 2:
			perfect_cnt += 1
			hit_cnt += 1
		elif r == 1:
			hit_cnt += 1

	var mult: float = 0.0
	if perfect_cnt >= 3:
		mult = 3.0
	elif hit_cnt >= 2:
		mult = 2.0

	if mult > 0.0:
		_tire_cooldown = 12.0
		_perfect_streak += 1
		var reward: float = _compute_garage_base_reward() * mult
		GameState.minigames_won_total += 1
		GameState.add_money(reward, Vector2(154.0, 140.0), "tire_garage", true)
		EventBus.tire_garage_completed.emit("minigame_torque", reward, Vector2(154.0, 140.0))
		EventBus.minigame_completed.emit("tire_torque", mult, reward)
		EventBus.coin_burst_requested.emit(Vector2(154.0, 140.0), 10)
		EventBus.floating_text_requested.emit(
			"x%d +%s" % [int(mult), NumberFormatter.format_currency(reward)],
			Vector2(154.0, 126.0),
			Color("#ffe066")
		)
		EventBus.screen_shake_requested.emit(2.6, 0.22)
		AudioManager.play_sfx("upgrade", 0.04)
		UIFeedbackHelper.trigger_haptic(28)
		if is_instance_valid(dial_card):
			dial_card.theme_type_variation = &"CardRecommended"
		if is_instance_valid(_service_canvas):
			_service_canvas.trigger_spark_burst(Color("#ffe066"), 18)
		_spawn_hud_coin_shower(14)
		if is_instance_valid(result_label):
			result_label.remove_theme_color_override("font_color")
			result_label.theme_type_variation = &"LabelGainGreen"
			result_label.text = Localization.tr_key("mg_service_win", {
				"mult": int(mult),
				"val": NumberFormatter.format_currency(reward)
			})
			UIFeedbackHelper.pop_label(result_label, Color("#a8ffb2"))
	else:
		_tire_cooldown = 3.0
		_perfect_streak = 0
		if is_instance_valid(dial_card):
			dial_card.theme_type_variation = &"CardUpgrade"
		if is_instance_valid(result_label):
			result_label.theme_type_variation = &"LabelTitle"
			result_label.add_theme_color_override("font_color", Color("#ff8a7a"))
			result_label.text = Localization.tr_key("mg_garage_miss")
			UIFeedbackHelper.pop_label(result_label, Color("#ff8a7a"))

	_update_streak_ui()
	_update_active_visual()


func _complete_ev_balance() -> void:
	_ev_cooldown = 12.0
	_ev_holding = false
	_perfect_streak += 1
	var reward: float = _compute_ev_x3_reward()
	GameState.minigames_won_total += 1
	GameState.add_money(reward, Vector2(508.0, 118.0), "ev_charger", true)
	EventBus.ev_charge_completed.emit(0, reward, Vector2(508.0, 118.0))
	EventBus.minigame_completed.emit("ev_balance", 3.0, reward)
	EventBus.coin_burst_requested.emit(Vector2(508.0, 118.0), 10)
	EventBus.floating_text_requested.emit(
		"EV x3 +%s" % NumberFormatter.format_currency(reward),
		Vector2(508.0, 102.0),
		Color("#6bf5ff")
	)
	EventBus.screen_shake_requested.emit(2.6, 0.22)
	AudioManager.play_sfx("upgrade", 0.04)
	UIFeedbackHelper.trigger_haptic(28)
	if is_instance_valid(dial_card):
		dial_card.theme_type_variation = &"CardRecommended"
	if is_instance_valid(_service_canvas):
		_service_canvas.trigger_spark_burst(Color("#6bf5ff"), 18)
	_spawn_hud_coin_shower(14)
	if is_instance_valid(result_label):
		result_label.remove_theme_color_override("font_color")
		result_label.theme_type_variation = &"LabelGainGreen"
		result_label.text = Localization.tr_key("mg_service_win", {
			"mult": 3,
			"val": NumberFormatter.format_currency(reward)
		})
		UIFeedbackHelper.pop_label(result_label, Color("#6bf5ff"))
	_update_streak_ui()
	_update_active_visual()


func _compute_perfect_reward() -> float:
	var cfg: Dictionary = EconomyManager.economy_config.get("manual_minigame", {}) as Dictionary
	var bonus_secs: float = float(cfg.get("bonus_seconds_of_income", 12.0))
	var min_bonus: float = float(cfg.get("min_bonus_cash", 15.0))
	return maxf(min_bonus, EconomyManager.get_analytical_income_per_sec() * bonus_secs)


func _compute_garage_base_reward() -> float:
	var fee: float = EconomyManager.get_garage_service_fee() if EconomyManager != null else 75.0
	return maxf(25.0, fee)


func _compute_garage_x3_reward() -> float:
	return _compute_garage_base_reward() * 3.0


func _compute_ev_x3_reward() -> float:
	var fee: float = EconomyManager.get_ev_charge_fee() if EconomyManager != null else 140.0
	return maxf(50.0, fee) * 3.0


func _evaluate_pump_release() -> void:
	var cfg: Dictionary = EconomyManager.economy_config.get("manual_minigame", {}) as Dictionary
	if _fill_value >= _green_min and _fill_value <= _green_max:
		_perfect_streak += 1
		var reward: float = _compute_perfect_reward()
		GameState.minigames_won_total += 1
		GameState.add_money(reward, Vector2(286.0, 160.0), "minigame", true)
		EventBus.minigame_completed.emit("manual_pump", 1.0, reward)
		EventBus.coin_burst_requested.emit(Vector2(286.0, 166.0), 8)
		EventBus.floating_text_requested.emit("+" + NumberFormatter.format_currency(reward), Vector2(286.0, 150.0), Color("#63d4a3"))
		EventBus.screen_shake_requested.emit(2.6, 0.22)
		AudioManager.play_sfx("upgrade", 0.04)
		UIFeedbackHelper.trigger_haptic(28)

		dial_card.theme_type_variation = &"CardRecommended"
		pressure_dial.trigger_perfect_burst()
		_spawn_hud_coin_shower(14)

		result_label.remove_theme_color_override("font_color")
		result_label.theme_type_variation = &"LabelGainGreen"
		result_label.text = Localization.tr_key("minigame_perfect", {"val": NumberFormatter.format_currency(reward)})
		UIFeedbackHelper.pop_label(result_label, Color("#a8ffb2"))
		_cooldown_remaining = float(cfg.get("cooldown_sec", 12.0))
	else:
		_perfect_streak = 0
		AudioManager.play_sfx("angry", 0.08)
		UIFeedbackHelper.trigger_haptic(20)
		dial_card.theme_type_variation = &"CardUpgrade"
		pressure_dial.trigger_miss_puff()
		result_label.theme_type_variation = &"LabelTitle"
		result_label.add_theme_color_override("font_color", Color("#ff8a7a"))
		result_label.text = Localization.tr_key("minigame_overpressure") if _fill_value > _green_max else Localization.tr_key("minigame_miss")
		UIFeedbackHelper.pop_label(result_label, Color("#ff8a7a"))

	_update_streak_ui()
	_update_active_visual()


func _update_streak_ui() -> void:
	if not is_instance_valid(streak_label):
		return
	streak_label.visible = _perfect_streak > 0
	if _perfect_streak > 0:
		streak_label.text = Localization.tr_key("minigame_streak", {"n": _perfect_streak})


func _update_active_visual() -> void:
	if not is_instance_valid(hold_btn):
		return
	if _active_mode == "pump":
		_update_pump_visual()
	elif _active_mode == "tire_torque":
		_update_tire_visual()
	else:
		_update_ev_visual()


func _update_pump_visual() -> void:
	var in_green: bool = _fill_value >= _green_min and _fill_value <= _green_max
	var in_red: bool = _fill_value > _green_max

	var status_str: String = Localization.tr_key("minigame_status_ready")
	if _is_holding:
		if in_green:
			status_str = Localization.tr_key("minigame_status_sweet")
		elif in_red:
			status_str = Localization.tr_key("minigame_status_danger")
		else:
			status_str = Localization.tr_key("minigame_status_pumping")
	elif _cooldown_remaining > 0.0:
		status_str = Localization.tr_key("minigame_cooldown", {"sec": int(ceilf(_cooldown_remaining))})

	pressure_dial.set_state(_fill_value, _is_holding, status_str)

	if _cooldown_remaining <= 0.0:
		hold_btn.disabled = false
		if _is_holding and in_green:
			hold_btn.theme_type_variation = &"BtnBuyGreen"
			hold_btn.text = Localization.tr_key("minigame_release_now")
		elif _is_holding and in_red:
			hold_btn.theme_type_variation = &"BtnDangerRed"
			hold_btn.text = Localization.tr_key("minigame_overpressure")
		else:
			hold_btn.theme_type_variation = &"BtnNavBlue"
			hold_btn.text = Localization.tr_key("minigame_hold")


func _update_tire_visual() -> void:
	var unlocked: bool = is_garage_mode_unlocked()
	var status: String = ""
	if not unlocked:
		status = Localization.tr_key("mg_locked_short")
		hold_btn.disabled = true
		hold_btn.theme_type_variation = &"BtnBuyGray"
		hold_btn.text = Localization.tr_key("mg_locked_short")
	elif _tire_cooldown > 0.0:
		status = Localization.tr_key("minigame_cooldown", {"sec": int(ceilf(_tire_cooldown))})
		hold_btn.disabled = true
		hold_btn.theme_type_variation = &"BtnBuyGray"
		hold_btn.text = status
	else:
		status = Localization.tr_key("mg_garage_bolt_progress", {"cur": mini(4, _tire_bolt_idx + 1), "max": 4})
		hold_btn.disabled = false
		var in_sweet: bool = _tire_needle >= TIRE_SWEET_MIN and _tire_needle <= TIRE_SWEET_MAX
		hold_btn.theme_type_variation = &"BtnBuyGreen" if in_sweet else &"BtnGoldAd"
		hold_btn.text = Localization.tr_key("mg_garage_tap_btn", {"cur": mini(4, _tire_bolt_idx + 1)})

	if is_instance_valid(_service_canvas):
		_service_canvas.set_tire_state(_tire_bolt_idx, _tire_results, _tire_needle, TIRE_SWEET_MIN, TIRE_SWEET_MAX, status)


func _update_ev_visual() -> void:
	var unlocked: bool = is_ev_mode_unlocked()
	var status: String = ""
	if not unlocked:
		status = Localization.tr_key("mg_locked_short")
		hold_btn.disabled = true
		hold_btn.theme_type_variation = &"BtnBuyGray"
		hold_btn.text = Localization.tr_key("mg_locked_short")
	elif _ev_cooldown > 0.0:
		status = Localization.tr_key("minigame_cooldown", {"sec": int(ceilf(_ev_cooldown))})
		hold_btn.disabled = true
		hold_btn.theme_type_variation = &"BtnBuyGray"
		hold_btn.text = status
	else:
		var pct: int = int(roundf(_ev_charge * 100.0))
		var in_sweet: bool = _ev_voltage >= EV_SWEET_MIN and _ev_voltage <= EV_SWEET_MAX
		status = Localization.tr_key("mg_ev_status_sweet", {"pct": pct}) if in_sweet else Localization.tr_key("mg_ev_status_charge", {"pct": pct})
		hold_btn.disabled = false
		hold_btn.theme_type_variation = &"BtnBuyGreen" if in_sweet else &"BtnNavBlue"
		hold_btn.text = Localization.tr_key("mg_ev_hold_btn")

	if is_instance_valid(_service_canvas):
		_service_canvas.set_ev_state(_ev_voltage, _ev_charge, EV_SWEET_MIN, EV_SWEET_MAX, _ev_holding, status)


func _spawn_hud_coin_shower(count: int) -> void:
	var host: Node = get_parent()
	if host == null or _coin_tex == null:
		return
	var origin: Vector2 = pressure_dial.get_global_dial_center() if _active_mode == "pump" else (_service_canvas.get_global_center() if is_instance_valid(_service_canvas) else global_position + size * 0.5)
	var target: Vector2 = _hud_money_target
	if target.length_squared() < 4.0:
		target = Vector2(get_viewport_rect().size.x * 0.5, 28.0)

	for i: int in range(count):
		var coin: TextureRect = TextureRect.new()
		coin.texture = _coin_tex
		coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		coin.custom_minimum_size = Vector2(18, 18)
		coin.size = Vector2(18, 18)
		coin.pivot_offset = Vector2(9, 9)
		coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin.z_index = 180
		var start_pos: Vector2 = origin + Vector2(_rng.randf_range(-28.0, 28.0), _rng.randf_range(-16.0, 12.0)) - Vector2(9.0, 9.0)
		var end_pos: Vector2 = target + Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-6.0, 6.0)) - Vector2(9.0, 9.0)
		var arc_mid: Vector2 = start_pos.lerp(end_pos, 0.38) + Vector2(_rng.randf_range(-78.0, 78.0), _rng.randf_range(-42.0, 26.0))
		coin.global_position = start_pos
		coin.scale = Vector2(0.45, 0.45)
		host.add_child(coin)

		var delay: float = float(i) * 0.024
		var dur: float = _rng.randf_range(0.48, 0.68)
		var tw: Tween = coin.create_tween()
		tw.tween_interval(delay)
		tw.set_parallel(true)
		tw.tween_method(func(t: float) -> void:
			if not is_instance_valid(coin):
				return
			var omt: float = 1.0 - t
			coin.global_position = omt * omt * start_pos + 2.0 * omt * t * arc_mid + t * t * end_pos
		, 0.0, 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(coin, "scale", Vector2(1.25, 1.25), dur * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(coin, "rotation", _rng.randf_range(-0.45, 0.45), dur)
		tw.chain().tween_property(coin, "scale", Vector2(0.25, 0.25), 0.09)
		var play_tick: bool = (i == 0 or i == 4 or i == 9)
		tw.tween_callback(func() -> void:
			if play_tick:
				AudioManager.play_sfx("coin", 0.08)
			if is_instance_valid(coin):
				coin.queue_free()
		)
