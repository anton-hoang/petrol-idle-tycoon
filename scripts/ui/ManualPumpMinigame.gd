class_name ManualPumpMinigame
extends PanelContainer
## Upgraded Art Bible Portrait "Hand Pump" Minigame:
## - Analog rotating pressure dial with pulsing green sweet-spot arc
## - Live petrol spray droplets jetting from the nozzle while holding
## - Rhythmic haptic pulse + pitch-rising pump ticks scaling with pressure
## - Explosive screen-space coin shower flying directly into the HUD Money display!

signal close_requested()

const COIN_TEX_PATH: String = "res://assets/sprites/ui/ui_icon_coin_0.png"

var _is_holding: bool = false
var _fill_value: float = 0.0
var _cooldown_remaining: float = 0.0
var _green_min: float = 0.65
var _green_max: float = 0.85
var _perfect_streak: int = 0
var _haptic_timer: float = 0.0
var _hud_money_target: Vector2 = Vector2(180.0, 26.0)
var _coin_tex: Texture2D = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var handle_area: Control = $VBox/HandleArea
@onready var title_label: Label = $VBox/HeaderRow/TitleCol/TitleLabel
@onready var reward_preview_label: Label = $VBox/HeaderRow/TitleCol/RewardPreviewLabel
@onready var btn_close: Button = $VBox/HeaderRow/BtnClose
@onready var dial_card: PanelContainer = $VBox/DialCard
@onready var pressure_dial: PressureGaugeDial = $VBox/DialCard/DialVBox/PressureDial
@onready var hint_label: Label = $VBox/DialCard/DialVBox/HintLabel
@onready var hold_btn: Button = $VBox/HoldBtn
@onready var result_label: Label = $VBox/FooterRow/ResultLabel
@onready var streak_label: Label = $VBox/FooterRow/StreakLabel


func _ready() -> void:
	_rng.randomize()
	theme = UIThemeHelper.get_pixel_theme()
	_coin_tex = load(COIN_TEX_PATH) as Texture2D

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


func refresh_ui() -> void:
	title_label.text = Localization.tr_key("minigame_title")
	hint_label.text = Localization.tr_key("minigame_hint")
	reward_preview_label.text = Localization.tr_key("minigame_reward_preview", {
		"val": NumberFormatter.format_currency(_compute_perfect_reward())
	})
	_update_streak_ui()
	_update_gauge_visual()


func _process(delta: float) -> void:
	if _cooldown_remaining > 0.0:
		_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)
		hold_btn.disabled = _cooldown_remaining > 0.0
		if _cooldown_remaining > 0.0:
			hold_btn.theme_type_variation = &"BtnBuyGray"
			hold_btn.text = Localization.tr_key("minigame_cooldown", {"sec": int(ceilf(_cooldown_remaining))})
			# Smoothly let needle settle back to 0 during cooldown
			if _fill_value > 0.001:
				_fill_value = maxf(0.0, _fill_value - delta * 2.2)
				_update_gauge_visual()
		else:
			_fill_value = 0.0
			_update_gauge_visual()
		return

	if _is_holding:
		_fill_value += delta * 0.95
		# Rhythmic haptic thump + pump click scaling faster as pressure rises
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
			_evaluate_release()
		else:
			_update_gauge_visual()


func _cancel_active_hold() -> void:
	_is_holding = false
	_haptic_timer = 0.0
	if _cooldown_remaining <= 0.0:
		_fill_value = 0.0
		_update_gauge_visual()


func _on_hold_down() -> void:
	if _cooldown_remaining > 0.0:
		return
	_is_holding = true
	_fill_value = 0.0
	_haptic_timer = 0.0
	result_label.text = ""
	dial_card.theme_type_variation = &"CardUpgrade"
	UIFeedbackHelper.trigger_haptic(14)
	AudioManager.play_sfx("pump", 0.05)
	_update_gauge_visual()


func _on_hold_up() -> void:
	if not _is_holding:
		return
	_is_holding = false
	_evaluate_release()


func _compute_perfect_reward() -> float:
	var cfg: Dictionary = EconomyManager.economy_config.get("manual_minigame", {}) as Dictionary
	var bonus_secs: float = float(cfg.get("bonus_seconds_of_income", 12.0))
	var min_bonus: float = float(cfg.get("min_bonus_cash", 15.0))
	return maxf(min_bonus, EconomyManager.get_analytical_income_per_sec() * bonus_secs)


func _evaluate_release() -> void:
	var cfg: Dictionary = EconomyManager.economy_config.get("manual_minigame", {}) as Dictionary
	if _fill_value >= _green_min and _fill_value <= _green_max:
		_perfect_streak += 1
		var reward: float = _compute_perfect_reward()
		GameState.add_money(reward, Vector2(286.0, 160.0), "minigame", true)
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
	_update_gauge_visual()


func _update_streak_ui() -> void:
	streak_label.visible = _perfect_streak > 0
	if _perfect_streak > 0:
		streak_label.text = Localization.tr_key("minigame_streak", {"n": _perfect_streak})


func _update_gauge_visual() -> void:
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


func _spawn_hud_coin_shower(count: int) -> void:
	## Launches crisp pixel-art coins in curved arcs from the pressure dial straight
	## up into the top HUD Money display! Attached to parent UILayer so coins finish
	## their flight even if the sheet is closed immediately.
	var host: Node = get_parent()
	if host == null or _coin_tex == null:
		return
	var origin: Vector2 = pressure_dial.get_global_dial_center()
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
