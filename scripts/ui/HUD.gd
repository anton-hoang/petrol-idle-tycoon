class_name HUD
extends Control
## Main game HUD with safe-area padding, portrait/landscape adaptation,
## resource counters, event banner, and bottom navigation bar.

signal upgrades_toggled()
signal city_map_toggled()
signal prestige_toggled()
signal missions_toggled()
signal minigame_toggled()
signal settings_toggled()
signal ad_boost_requested()
signal event_action_pressed(action_type: String)
signal debug_requested()

var _current_event_action: String = ""
var _debug_tap_count: int = 0
var _debug_tap_timer: float = 0.0
var _rate_refresh_timer: float = 0.0

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var money_label: Label = $SafeMargin/RootVBox/TopBar/TopHBox/MoneyBox/MoneyLabel
@onready var rate_label: Label = $SafeMargin/RootVBox/TopBar/TopHBox/MoneyBox/RateLabel
@onready var fuel_label: Label = $SafeMargin/RootVBox/TopBar/TopHBox/FuelBox/FuelLabel
@onready var market_label: Label = $SafeMargin/RootVBox/TopBar/TopHBox/FuelBox/MarketLabel
@onready var badge_label: Label = $SafeMargin/RootVBox/TopBar/TopHBox/BadgeBox/BadgeLabel
@onready var boost_pill: Label = $SafeMargin/RootVBox/TopBar/TopHBox/BoostPill
@onready var btn_settings: Button = $SafeMargin/RootVBox/TopBar/TopHBox/BtnSettings
@onready var secret_debug_btn: Button = $SafeMargin/RootVBox/TopBar/TopHBox/MoneyBox/SecretDebugBtn

@onready var event_banner: PanelContainer = $SafeMargin/RootVBox/EventBanner
@onready var event_icon: TextureRect = $SafeMargin/RootVBox/EventBanner/BannerHBox/EventIcon
@onready var event_label: Label = $SafeMargin/RootVBox/EventBanner/BannerHBox/EventLabel
@onready var event_action_btn: Button = $SafeMargin/RootVBox/EventBanner/BannerHBox/EventActionBtn

@onready var bottom_bar: HBoxContainer = $SafeMargin/RootVBox/BottomBar
@onready var btn_upgrades: Button = $SafeMargin/RootVBox/BottomBar/BtnUpgrades
@onready var btn_city_map: Button = $SafeMargin/RootVBox/BottomBar/BtnCityMap
@onready var btn_prestige: Button = $SafeMargin/RootVBox/BottomBar/BtnPrestige
@onready var btn_missions: Button = $SafeMargin/RootVBox/BottomBar/BtnMissions
@onready var btn_hand_pump: Button = $SafeMargin/RootVBox/BottomBar/BtnHandPump
@onready var btn_boost_ad: Button = $SafeMargin/RootVBox/BottomBar/BtnBoostAd


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	var dark_sb: StyleBoxTexture = UIThemeHelper.make_9slice("res://assets/sprites/ui/ui_panel_dark_0.png", 4, 4, 5, 5)
	($SafeMargin/RootVBox/TopBar as PanelContainer).add_theme_stylebox_override("panel", dark_sb)
	event_banner.add_theme_stylebox_override("panel", dark_sb)
	event_banner.visible = false

	UIThemeHelper.style_button_variant(btn_upgrades, "normal")
	UIThemeHelper.style_button_variant(btn_city_map, "gold")
	UIThemeHelper.style_button_variant(btn_prestige, "gold")
	UIThemeHelper.style_button_variant(btn_missions, "dark")
	UIThemeHelper.style_button_variant(btn_hand_pump, "normal")
	UIThemeHelper.style_button_variant(btn_boost_ad, "gold")
	UIThemeHelper.style_button_variant(btn_settings, "dark")
	UIThemeHelper.style_button_variant(event_action_btn, "red")

	btn_upgrades.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		upgrades_toggled.emit()
	)
	btn_city_map.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		city_map_toggled.emit()
	)
	btn_prestige.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		prestige_toggled.emit()
	)
	btn_missions.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		missions_toggled.emit()
	)
	btn_hand_pump.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		minigame_toggled.emit()
	)
	btn_settings.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		settings_toggled.emit()
	)
	btn_boost_ad.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		ad_boost_requested.emit()
	)
	event_action_btn.pressed.connect(func() -> void:
		if not _current_event_action.is_empty():
			event_action_pressed.emit(_current_event_action)
	)
	secret_debug_btn.pressed.connect(_on_secret_debug_tap)

	EventBus.money_changed.connect(_on_money_changed)
	EventBus.fuel_changed.connect(_on_fuel_changed)
	EventBus.badges_changed.connect(_on_badges_changed)
	EventBus.market_price_changed.connect(_on_market_price_changed)
	EventBus.ad_boost_changed.connect(_on_ad_boost_changed)
	EventBus.language_changed.connect(_on_language_changed)
	EventBus.game_loaded.connect(_on_game_loaded)

	get_viewport().size_changed.connect(_apply_safe_area_and_orientation)
	_apply_safe_area_and_orientation()
	refresh_all()


func _process(delta: float) -> void:
	if _debug_tap_timer > 0.0:
		_debug_tap_timer -= delta
		if _debug_tap_timer <= 0.0:
			_debug_tap_count = 0

	_rate_refresh_timer += delta
	if _rate_refresh_timer >= 0.5:
		_rate_refresh_timer = 0.0
		var rate: float = maxf(GameState.get_recent_income_per_sec(), EconomyManager.get_analytical_income_per_sec())
		rate_label.text = Localization.tr_key("hud_rate", {"val": NumberFormatter.format_currency(rate)})


func refresh_all() -> void:
	_on_money_changed(GameState.money, 0.0)
	_on_fuel_changed(GameState.fuel_liters, EconomyManager.get_tank_capacity())
	_on_badges_changed(GameState.gold_badges, 0)
	_on_market_price_changed(GameState.market_multiplier, EconomyManager.get_effective_fuel_price())
	_on_ad_boost_changed(GameState.ad_boost_remaining_sec)
	btn_upgrades.text = Localization.tr_key("btn_upgrades")
	btn_city_map.text = Localization.tr_key("btn_city_map")
	btn_prestige.text = Localization.tr_key("btn_prestige")
	btn_missions.text = Localization.tr_key("btn_missions")
	btn_hand_pump.text = Localization.tr_key("btn_manual_pump")
	btn_boost_ad.text = Localization.tr_key("btn_boost_ad")


func show_event_banner(icon_name: String, text: String, action_text: String = "", action_type: String = "") -> void:
	event_banner.visible = true
	if not icon_name.is_empty():
		event_icon.texture = load("res://assets/sprites/ui/%s.png" % icon_name) as Texture2D
	event_label.text = text
	_current_event_action = action_type
	event_action_btn.visible = not action_text.is_empty()
	event_action_btn.text = action_text


func hide_event_banner() -> void:
	event_banner.visible = false
	_current_event_action = ""


func _apply_safe_area_and_orientation() -> void:
	var vp_size: Vector2 = get_viewport_rect().size
	var safe_rect: Rect2i = DisplayServer.get_display_safe_area()
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var left_pad: int = 2
	var right_pad: int = 2
	var top_pad: int = 2
	var bot_pad: int = 2
	if screen_size.x > 0 and screen_size.y > 0 and safe_rect.size.x > 0:
		var sx: float = vp_size.x / float(screen_size.x)
		var sy: float = vp_size.y / float(screen_size.y)
		left_pad = maxi(2, int(roundf(float(safe_rect.position.x) * sx)))
		top_pad = maxi(2, int(roundf(float(safe_rect.position.y) * sy)))
		right_pad = maxi(2, int(roundf(float(screen_size.x - safe_rect.end.x) * sx)))
		bot_pad = maxi(2, int(roundf(float(screen_size.y - safe_rect.end.y) * sy)))

	safe_margin.add_theme_constant_override("margin_left", left_pad)
	safe_margin.add_theme_constant_override("margin_right", right_pad)
	safe_margin.add_theme_constant_override("margin_top", top_pad)
	safe_margin.add_theme_constant_override("margin_bottom", bot_pad)

	# Portrait vs Landscape button spacing
	var is_portrait: bool = vp_size.y > vp_size.x
	bottom_bar.add_theme_constant_override("separation", 1 if is_portrait else 3)


func _on_money_changed(new_amount: float, _delta: float) -> void:
	money_label.text = NumberFormatter.format_currency(new_amount)


func _on_fuel_changed(current_l: float, max_l: float) -> void:
	fuel_label.text = "%d/%dL" % [int(roundf(current_l)), int(roundf(max_l))]


func _on_badges_changed(new_badges: int, _delta: int) -> void:
	badge_label.text = str(new_badges)


func _on_market_price_changed(_mult: float, effective_price: float) -> void:
	market_label.text = Localization.tr_key("hud_market", {"val": "$%.1f" % effective_price})


func _on_ad_boost_changed(remaining_sec: float) -> void:
	if remaining_sec > 0.5:
		boost_pill.visible = true
		boost_pill.text = Localization.tr_key("hud_boost_2x", {"time": NumberFormatter.format_duration(remaining_sec)})
	else:
		boost_pill.visible = false


func _on_language_changed(_lang: String) -> void:
	refresh_all()


func _on_game_loaded(_ok: bool) -> void:
	refresh_all()


func _on_secret_debug_tap() -> void:
	_debug_tap_count += 1
	_debug_tap_timer = 2.0
	if _debug_tap_count >= 5:
		_debug_tap_count = 0
		debug_requested.emit()
