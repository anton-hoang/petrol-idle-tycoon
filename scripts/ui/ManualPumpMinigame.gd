class_name ManualPumpMinigame
extends PanelContainer
## Optional "Hand Pump" mini-game: hold button to raise pressure bar,
## release inside the green zone for an instant bonus reward.

signal close_requested()

var _is_holding: bool = false
var _fill_value: float = 0.0
var _cooldown_remaining: float = 0.0
var _green_min: float = 0.65
var _green_max: float = 0.85

@onready var title_label: Label = $VBox/Header/TitleLabel
@onready var btn_close: Button = $VBox/Header/BtnClose
@onready var hint_label: Label = $VBox/HintLabel
@onready var gauge_bg: ColorRect = $VBox/GaugeBg
@onready var green_zone: ColorRect = $VBox/GaugeBg/GreenZone
@onready var fill_bar: ColorRect = $VBox/GaugeBg/FillBar
@onready var hold_btn: Button = $VBox/HoldBtn
@onready var result_label: Label = $VBox/ResultLabel


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIThemeHelper.style_button_variant(btn_close, "red")
	UIThemeHelper.style_button_variant(hold_btn, "gold")

	var cfg: Dictionary = EconomyManager.economy_config.get("manual_minigame", {}) as Dictionary
	_green_min = float(cfg.get("green_zone_min", 0.65))
	_green_max = float(cfg.get("green_zone_max", 0.85))

	btn_close.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		close_requested.emit()
	)
	hold_btn.button_down.connect(_on_hold_down)
	hold_btn.button_up.connect(_on_hold_up)
	EventBus.language_changed.connect(func(_l: String) -> void: refresh_ui())
	refresh_ui()


func refresh_ui() -> void:
	title_label.text = Localization.tr_key("minigame_title")
	hint_label.text = Localization.tr_key("minigame_hint")
	_update_gauge_visual()


func _process(delta: float) -> void:
	if _cooldown_remaining > 0.0:
		_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)
		hold_btn.disabled = _cooldown_remaining > 0.0
		if _cooldown_remaining > 0.0:
			hold_btn.text = Localization.tr_key("minigame_cooldown", {"sec": int(ceilf(_cooldown_remaining))})
		else:
			hold_btn.text = Localization.tr_key("minigame_hold")
		return

	if _is_holding:
		_fill_value += delta * 0.95
		if _fill_value >= 1.0:
			_fill_value = 1.0
			_is_holding = false
			_evaluate_release()
		_update_gauge_visual()


func _on_hold_down() -> void:
	if _cooldown_remaining > 0.0:
		return
	_is_holding = true
	_fill_value = 0.0
	result_label.text = ""
	AudioManager.play_sfx("pump", 0.05)


func _on_hold_up() -> void:
	if not _is_holding:
		return
	_is_holding = false
	_evaluate_release()


func _evaluate_release() -> void:
	var cfg: Dictionary = EconomyManager.economy_config.get("manual_minigame", {}) as Dictionary
	if _fill_value >= _green_min and _fill_value <= _green_max:
		var bonus_secs: float = float(cfg.get("bonus_seconds_of_income", 12.0))
		var min_bonus: float = float(cfg.get("min_bonus_cash", 15.0))
		var reward: float = maxf(min_bonus, EconomyManager.get_analytical_income_per_sec() * bonus_secs)
		GameState.add_money(reward, Vector2(160.0, 90.0), "minigame", true)
		EventBus.coin_burst_requested.emit(Vector2(160.0, 96.0), 6)
		EventBus.floating_text_requested.emit("+" + NumberFormatter.format_currency(reward), Vector2(160.0, 86.0), Color("#63d4a3"))
		AudioManager.play_sfx("upgrade", 0.05)
		result_label.add_theme_color_override("font_color", Color("#234729"))
		result_label.text = Localization.tr_key("minigame_perfect", {"val": NumberFormatter.format_currency(reward)})
		_cooldown_remaining = float(cfg.get("cooldown_sec", 12.0))
	else:
		AudioManager.play_sfx("angry", 0.08)
		result_label.add_theme_color_override("font_color", Color("#c93a3a"))
		result_label.text = Localization.tr_key("minigame_miss")
	_update_gauge_visual()


func _update_gauge_visual() -> void:
	var w: float = maxf(10.0, gauge_bg.size.x)
	green_zone.position.x = w * _green_min
	green_zone.size.x = w * (_green_max - _green_min)
	fill_bar.size.x = w * clampf(_fill_value, 0.0, 1.0)
	if _cooldown_remaining <= 0.0:
		hold_btn.text = Localization.tr_key("minigame_hold")
		hold_btn.disabled = false
