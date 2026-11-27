class_name HUD
extends Control
## Cozy Mobile Portrait HUD matching the reference layout:
## Top-right cream currency pills with coral "+" buttons, compact fuel/rate strip,
## clean open playfield, quick zone bar, and 5-icon dark bottom dock with elevated
## royal-blue center "Xây" (Build) hero button!

signal upgrades_toggled()
signal staff_roster_toggled()
signal store_menu_toggled()
signal city_map_toggled()
signal prestige_toggled()
signal missions_toggled()
signal minigame_toggled()
signal settings_toggled()
signal ad_boost_requested()
signal event_action_pressed(action_type: String)
signal debug_requested()
signal camera_zone_requested(zone_id: String)
signal camera_zoom_toggled()

var _current_event_action: String = ""
var _debug_tap_count: int = 0
var _debug_tap_timer: float = 0.0
var _rate_refresh_timer: float = 0.0
var _active_zone: String = "station"
var _is_overview_zoom: bool = false

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var btn_settings: Button = $SafeMargin/RootVBox/TopPad/TopHudVBox/TopRow1/BtnSettings
@onready var badge_pill: PanelContainer = $SafeMargin/RootVBox/TopPad/TopHudVBox/TopRow1/BadgePill
@onready var badge_label: Label = $SafeMargin/RootVBox/TopPad/TopHudVBox/TopRow1/BadgePill/BadgeBox/BadgeLabel
@onready var btn_plus_badges: Button = $SafeMargin/RootVBox/TopPad/TopHudVBox/TopRow1/BadgePill/BadgeBox/BtnPlusBadges
@onready var money_pill: PanelContainer = $SafeMargin/RootVBox/TopPad/TopHudVBox/TopRow1/MoneyPill
@onready var money_label: Label = $SafeMargin/RootVBox/TopPad/TopHudVBox/TopRow1/MoneyPill/MoneyBox/MoneyLabel
@onready var btn_plus_cash: Button = $SafeMargin/RootVBox/TopPad/TopHudVBox/TopRow1/MoneyPill/MoneyBox/BtnPlusCash

@onready var fuel_pill: PanelContainer = $SafeMargin/RootVBox/TopPad/TopHudVBox/TopRow2/FuelPill
@onready var fuel_label: Label = $SafeMargin/RootVBox/TopPad/TopHudVBox/TopRow2/FuelPill/FuelBox/FuelLabel
@onready var rate_label: Label = $SafeMargin/RootVBox/TopPad/TopHudVBox/TopRow2/FuelPill/FuelBox/RateLabel
@onready var market_label: Label = $SafeMargin/RootVBox/TopPad/TopHudVBox/TopRow2/FuelPill/FuelBox/MarketLabel
@onready var secret_debug_btn: Button = $SafeMargin/RootVBox/TopPad/TopHudVBox/TopRow2/FuelPill/FuelBox/SecretDebugBtn
@onready var boost_pill_panel: PanelContainer = $SafeMargin/RootVBox/TopPad/TopHudVBox/TopRow2/BoostPillPanel
@onready var boost_pill: Label = $SafeMargin/RootVBox/TopPad/TopHudVBox/TopRow2/BoostPillPanel/BoostPill
@onready var rush_bar_pill: PanelContainer = $SafeMargin/RootVBox/TopPad/TopHudVBox/RushBarPill
@onready var rush_track: ColorRect = $SafeMargin/RootVBox/TopPad/TopHudVBox/RushBarPill/RushHBox/RushTrack
@onready var rush_fill: ColorRect = $SafeMargin/RootVBox/TopPad/TopHudVBox/RushBarPill/RushHBox/RushTrack/RushFill
@onready var rush_label: Label = $SafeMargin/RootVBox/TopPad/TopHudVBox/RushBarPill/RushHBox/RushLabel

@onready var event_banner: PanelContainer = $SafeMargin/RootVBox/EventBanner
@onready var event_icon: TextureRect = $SafeMargin/RootVBox/EventBanner/BannerHBox/EventIcon
@onready var event_label: Label = $SafeMargin/RootVBox/EventBanner/BannerHBox/EventLabel
@onready var event_action_btn: Button = $SafeMargin/RootVBox/EventBanner/BannerHBox/EventActionBtn

@onready var btn_store_menu: Button = $SafeMargin/RootVBox/MiddleArea/LeftFabVBox/BtnStoreMenu
@onready var btn_staff_roster: Button = $SafeMargin/RootVBox/MiddleArea/RightFabVBox/BtnStaffRoster
@onready var staff_alert_badge: Label = $SafeMargin/RootVBox/MiddleArea/RightFabVBox/BtnStaffRoster/StaffAlertBadge
@onready var btn_boost_ad: Button = $SafeMargin/RootVBox/MiddleArea/RightFabVBox/BtnBoostAd
@onready var btn_zoom: Button = $SafeMargin/RootVBox/MiddleArea/RightFabVBox/BtnZoom

@onready var btn_zone_parking: Button = $SafeMargin/RootVBox/ZonePad/ZoneBar/BtnZoneParking
@onready var btn_zone_station: Button = $SafeMargin/RootVBox/ZonePad/ZoneBar/BtnZoneStation
@onready var btn_zone_wash: Button = $SafeMargin/RootVBox/ZonePad/ZoneBar/BtnZoneWash

@onready var bottom_dock: PanelContainer = $SafeMargin/RootVBox/BottomDock
@onready var bottom_bar: HBoxContainer = $SafeMargin/RootVBox/BottomDock/BottomBar
@onready var btn_city_map: Button = $SafeMargin/RootVBox/BottomDock/BottomBar/BtnCityMap
@onready var btn_hand_pump: Button = $SafeMargin/RootVBox/BottomDock/BottomBar/BtnHandPump
@onready var btn_upgrades: Button = $SafeMargin/RootVBox/BottomDock/BottomBar/BtnUpgrades
@onready var btn_prestige: Button = $SafeMargin/RootVBox/BottomDock/BottomBar/BtnPrestige
@onready var btn_missions: Button = $SafeMargin/RootVBox/BottomDock/BottomBar/BtnMissions
@onready var mission_badge: Label = $SafeMargin/RootVBox/BottomDock/BottomBar/BtnMissions/MissionBadge


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()

	# Reference-matched top-right cream currency pills + coral "+" buttons
	UIThemeHelper.style_currency_pill(badge_pill)
	UIThemeHelper.style_currency_pill(money_pill)
	UIThemeHelper.style_coral_plus(btn_plus_badges)
	UIThemeHelper.style_coral_plus(btn_plus_cash)

	UIThemeHelper.style_hud_pill(fuel_pill)
	UIThemeHelper.style_hud_pill(boost_pill_panel)
	UIThemeHelper.style_hud_pill(rush_bar_pill)
	UIThemeHelper.style_hud_pill(event_banner)
	UIThemeHelper.style_dock_bar(bottom_dock)
	event_banner.visible = false

	# Red notification badge on Missions dock button
	var badge_sb: StyleBoxFlat = StyleBoxFlat.new()
	badge_sb.bg_color = Color("#e04842")
	badge_sb.border_color = Color("#2a1c18")
	badge_sb.set_border_width_all(1)
	badge_sb.set_corner_radius_all(3)
	mission_badge.add_theme_stylebox_override("normal", badge_sb)
	staff_alert_badge.add_theme_stylebox_override("normal", badge_sb)

	UIThemeHelper.style_button_variant(btn_settings, "dark")
	UIThemeHelper.style_button_variant(event_action_btn, "red")
	UIThemeHelper.style_button_variant(btn_store_menu, "green")
	UIThemeHelper.style_button_variant(btn_staff_roster, "blue")
	UIThemeHelper.style_button_variant(btn_boost_ad, "gold")
	UIThemeHelper.style_button_variant(btn_zoom, "dark")

	# Reference 5-slot dark dock + elevated royal-blue center "Xây" hero button
	UIThemeHelper.style_dock_item_flat(btn_city_map)
	UIThemeHelper.style_dock_item_flat(btn_hand_pump)
	UIThemeHelper.style_dock_center_hero(btn_upgrades)
	UIThemeHelper.style_dock_item_flat(btn_prestige)
	UIThemeHelper.style_dock_item_flat(btn_missions)

	_refresh_zone_styles()

	btn_upgrades.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		upgrades_toggled.emit()
	)
	btn_staff_roster.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		staff_roster_toggled.emit()
	)
	btn_store_menu.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		store_menu_toggled.emit()
	)
	btn_city_map.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		city_map_toggled.emit()
	)
	btn_prestige.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		prestige_toggled.emit()
	)
	btn_plus_badges.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		prestige_toggled.emit()
	)
	btn_plus_cash.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		ad_boost_requested.emit()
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
	btn_zoom.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		camera_zoom_toggled.emit()
	)
	btn_zone_parking.pressed.connect(func() -> void: _select_zone("parking"))
	btn_zone_station.pressed.connect(func() -> void: _select_zone("station"))
	btn_zone_wash.pressed.connect(func() -> void: _select_zone("car_wash"))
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
	EventBus.rush_combo_changed.connect(_on_rush_combo_changed)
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
		rate_label.text = "+" + Localization.tr_key("hud_rate", {"val": NumberFormatter.format_currency(rate)})


func refresh_all() -> void:
	_on_money_changed(GameState.money, 0.0)
	_on_fuel_changed(GameState.fuel_liters, EconomyManager.get_tank_capacity())
	_on_badges_changed(GameState.gold_badges, 0)
	_on_market_price_changed(GameState.market_multiplier, EconomyManager.get_effective_fuel_price())
	_on_ad_boost_changed(GameState.ad_boost_remaining_sec)

	btn_upgrades.text = Localization.tr_key("dock_build")
	btn_staff_roster.text = Localization.tr_key("btn_staff_roster")
	btn_store_menu.text = Localization.tr_key("btn_store_menu")
	btn_city_map.text = Localization.tr_key("btn_city_map")
	btn_prestige.text = Localization.tr_key("dock_prestige")
	btn_missions.text = Localization.tr_key("btn_missions")
	btn_hand_pump.text = Localization.tr_key("btn_manual_pump")
	btn_boost_ad.text = Localization.tr_key("btn_boost_short")
	btn_zone_parking.text = Localization.tr_key("cam_zone_parking")
	btn_zone_station.text = Localization.tr_key("cam_zone_station")
	btn_zone_wash.text = Localization.tr_key("cam_zone_wash")
	set_zoom_state(_is_overview_zoom)


func set_zoom_state(is_overview: bool) -> void:
	_is_overview_zoom = is_overview
	btn_zoom.text = Localization.tr_key("btn_zoom_1x" if is_overview else "btn_zoom_fit")
	UIThemeHelper.style_button_variant(btn_zoom, "gold" if is_overview else "dark")


func set_claimable_missions(count: int) -> void:
	mission_badge.visible = count > 0
	mission_badge.text = str(mini(99, count))


func set_thirsty_staff_count(count: int) -> void:
	staff_alert_badge.visible = count > 0
	staff_alert_badge.text = str(mini(9, count))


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


func _select_zone(zone_id: String) -> void:
	_active_zone = zone_id
	_is_overview_zoom = false
	set_zoom_state(false)
	_refresh_zone_styles()
	AudioManager.play_sfx("click", 0.05)
	camera_zone_requested.emit(zone_id)


func _refresh_zone_styles() -> void:
	UIThemeHelper.style_button_variant(btn_zone_parking, "gold" if _active_zone == "parking" else "dark")
	UIThemeHelper.style_button_variant(btn_zone_station, "gold" if _active_zone == "station" else "dark")
	UIThemeHelper.style_button_variant(btn_zone_wash, "gold" if _active_zone == "car_wash" else "dark")


func _apply_safe_area_and_orientation() -> void:
	var vp_size: Vector2 = get_viewport_rect().size
	var safe_rect: Rect2i = DisplayServer.get_display_safe_area()
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var left_pad: int = 0
	var right_pad: int = 0
	var top_pad: int = 4
	var bot_pad: int = 0
	if screen_size.x > 0 and screen_size.y > 0 and safe_rect.size.x > 0:
		var sx: float = vp_size.x / float(screen_size.x)
		var sy: float = vp_size.y / float(screen_size.y)
		left_pad = maxi(0, int(roundf(float(safe_rect.position.x) * sx)))
		top_pad = maxi(4, int(roundf(float(safe_rect.position.y) * sy)))
		right_pad = maxi(0, int(roundf(float(screen_size.x - safe_rect.end.x) * sx)))
		bot_pad = maxi(0, int(roundf(float(screen_size.y - safe_rect.end.y) * sy)))

	safe_margin.add_theme_constant_override("margin_left", left_pad)
	safe_margin.add_theme_constant_override("margin_right", right_pad)
	safe_margin.add_theme_constant_override("margin_top", top_pad)
	safe_margin.add_theme_constant_override("margin_bottom", bot_pad)


func _on_money_changed(new_amount: float, _delta: float) -> void:
	money_label.text = NumberFormatter.format_currency(new_amount)


func _on_fuel_changed(current_l: float, max_l: float) -> void:
	fuel_label.text = "%d/%dL" % [int(roundf(current_l)), int(roundf(max_l))]


func _on_badges_changed(new_badges: int, _delta: int) -> void:
	badge_label.text = str(new_badges)


func _on_market_price_changed(_mult: float, effective_price: float) -> void:
	market_label.text = "$%.1f/L" % effective_price


func _on_ad_boost_changed(remaining_sec: float) -> void:
	if remaining_sec > 0.5:
		boost_pill_panel.visible = true
		boost_pill.text = Localization.tr_key("hud_boost_2x", {"time": NumberFormatter.format_duration(remaining_sec)})
	else:
		boost_pill_panel.visible = false


func _on_rush_combo_changed(combo: int, target: int, rush_rem: float, rush_dur: float) -> void:
	var track_w: float = maxf(40.0, rush_track.size.x)
	if rush_rem > 0.05:
		var r: float = clampf(rush_rem / maxf(1.0, rush_dur), 0.0, 1.0)
		rush_fill.size.x = track_w * r
		rush_fill.color = Color("#ff5ce6")
		rush_label.text = Localization.tr_key("rush_active_label", {"sec": maxi(1, int(ceilf(rush_rem)))})
		rush_label.add_theme_color_override("font_color", Color("#ff88f2"))
	else:
		var r: float = clampf(float(combo) / float(maxi(1, target)), 0.0, 1.0)
		rush_fill.size.x = track_w * r
		rush_fill.color = Color("#f6c438")
		rush_label.text = Localization.tr_key("rush_combo_label", {"cur": combo, "max": target})
		rush_label.add_theme_color_override("font_color", Color("#ffe672"))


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
