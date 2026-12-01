class_name HUD
extends Control
## Portrait Mobile Top HUD (~12% viewport height, Safe-Area aware):
## - Left: Settings button (44x44)
## - Center: Largest Money Hero display + live income/sec directly underneath
## - Right: Gold Badges pill (gold-orange exclusively for badges/ads)
## - Bottom strip: Slim fuel bar showing L once, color-coded Green/Yellow/Red
##   (blinks under 15%), tapping opens the compact Fuel Supply popup.

# Legacy compatibility signals (bridged to EventBus during U1-U5 transition)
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

const FUEL_COLOR_HIGH: Color = Color("#6da147")
const FUEL_COLOR_MID: Color = Color("#f2ba3d")
const FUEL_COLOR_LOW: Color = Color("#e04842")

var _debug_tap_count: int = 0
var _debug_tap_timer: float = 0.0
var _rate_refresh_timer: float = 0.0
var _fuel_ratio: float = 1.0
var _fuel_blink_time: float = 0.0
var _last_money: float = -1.0
var _displayed_money: float = -1.0
var _weather_id_visual: String = "sunny"

@onready var top_bar_panel: PanelContainer = $TopBarPanel
@onready var safe_margin: MarginContainer = $TopBarPanel/SafeMargin
@onready var btn_settings: Button = $TopBarPanel/SafeMargin/HudVBox/TopRow/BtnSettings
@onready var money_label: Label = $TopBarPanel/SafeMargin/HudVBox/TopRow/MoneyCol/MoneyRow/MoneyLabel
@onready var rate_button: Button = $TopBarPanel/SafeMargin/HudVBox/TopRow/MoneyCol/RateButton
@onready var rate_label: Label = $TopBarPanel/SafeMargin/HudVBox/TopRow/MoneyCol/RateButton/RateLabel
@onready var badge_pill: PanelContainer = $TopBarPanel/SafeMargin/HudVBox/TopRow/BadgePill
@onready var badge_label: Label = $TopBarPanel/SafeMargin/HudVBox/TopRow/BadgePill/BadgeHBox/BadgeLabel
@onready var btn_badges: Button = $TopBarPanel/SafeMargin/HudVBox/TopRow/BadgePill/BtnBadges
@onready var fill_host: Control = $TopBarPanel/SafeMargin/HudVBox/StatusRow/FuelBarWrap/FuelTrack/FillHost
@onready var fuel_fill: ColorRect = $TopBarPanel/SafeMargin/HudVBox/StatusRow/FuelBarWrap/FuelTrack/FillHost/FuelFill
@onready var fuel_label: Label = $TopBarPanel/SafeMargin/HudVBox/StatusRow/FuelBarWrap/FuelTrack/FuelOverlay/FuelLabel
@onready var btn_fuel_tap: Button = $TopBarPanel/SafeMargin/HudVBox/StatusRow/FuelBarWrap/BtnFuelTap
@onready var fame_fill: ColorRect = $TopBarPanel/SafeMargin/HudVBox/StatusRow/FamePillWrap/FameTrack/FameFillHost/FameFill
@onready var fame_label: Label = $TopBarPanel/SafeMargin/HudVBox/StatusRow/FamePillWrap/FameTrack/FameLabel
@onready var btn_fame_tap: Button = $TopBarPanel/SafeMargin/HudVBox/StatusRow/FamePillWrap/BtnFameTap
@onready var status_row: HBoxContainer = $TopBarPanel/SafeMargin/HudVBox/StatusRow
@onready var fame_pill_wrap: Control = $TopBarPanel/SafeMargin/HudVBox/StatusRow/FamePillWrap

var _weather_btn: Button = null
var _weather_fill: ColorRect = null
var _weather_icon: Control = null
var _weather_label: Label = null


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()

	UIFeedbackHelper.wire_tactile_button(btn_settings, 12)
	UIFeedbackHelper.wire_tactile_button(btn_badges, 12)

	btn_settings.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		settings_toggled.emit()
		EventBus.ui_settings_requested.emit()
	)
	btn_badges.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		prestige_toggled.emit()
		EventBus.ui_prestige_requested.emit()
	)
	btn_fuel_tap.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		UIFeedbackHelper.trigger_haptic(10)
		EventBus.ui_fuel_popup_requested.emit()
	)
	btn_fame_tap.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		UIFeedbackHelper.trigger_haptic(10)
		EventBus.ui_fame_popup_requested.emit()
	)
	rate_button.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		UIFeedbackHelper.trigger_haptic(10)
		EventBus.ui_finance_report_requested.emit("finance")
	)

	EventBus.money_changed.connect(_on_money_changed)
	EventBus.fuel_changed.connect(_on_fuel_changed)
	EventBus.badges_changed.connect(_on_badges_changed)
	EventBus.reputation_changed.connect(_on_reputation_changed)
	EventBus.weather_changed.connect(_on_weather_changed)
	EventBus.language_changed.connect(_on_language_changed)
	EventBus.game_loaded.connect(_on_game_loaded)

	_build_weather_pill()
	fill_host.resized.connect(_update_fuel_bar_width)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	refresh_all()
	call_deferred("_emit_money_screen_target")


func _process(delta: float) -> void:
	if _debug_tap_timer > 0.0:
		_debug_tap_timer -= delta
		if _debug_tap_timer <= 0.0:
			_debug_tap_count = 0

	_rate_refresh_timer += delta
	if _rate_refresh_timer >= 0.45:
		_rate_refresh_timer = 0.0
		_refresh_income_rate()

	# Smooth rolling money counter interpolation
	if _displayed_money >= 0.0 and GameState != null:
		var diff: float = GameState.money - _displayed_money
		if absf(diff) > 0.01:
			var snap_eps: float = maxf(0.5, absf(GameState.money) * 0.002)
			if absf(diff) <= snap_eps:
				_displayed_money = GameState.money
			else:
				_displayed_money = lerpf(_displayed_money, GameState.money, minf(1.0, delta * 14.0))
			money_label.text = NumberFormatter.format_currency(_displayed_money)

	# Blink red fuel bar urgently when below 15%
	if _fuel_ratio < 0.15:
		_fuel_blink_time += delta * 8.5
		var pulse: float = 0.55 + 0.45 * sin(_fuel_blink_time)
		fuel_fill.color = FUEL_COLOR_LOW.lerp(Color("#ff9a85"), pulse * 0.55)
		fuel_label.modulate = Color.WHITE.lerp(Color("#ff8e7a"), pulse * 0.65)
	else:
		fuel_label.modulate = Color.WHITE


func get_hud_bottom_y() -> float:
	return top_bar_panel.global_position.y + top_bar_panel.size.y


func get_money_screen_center() -> Vector2:
	return money_label.global_position + money_label.size * 0.5


func refresh_all() -> void:
	_last_money = GameState.money
	_displayed_money = GameState.money
	money_label.text = NumberFormatter.format_currency(GameState.money)
	_refresh_income_rate()
	_on_fuel_changed(GameState.fuel_liters, EconomyManager.get_tank_capacity())
	_on_badges_changed(GameState.gold_badges, 0)
	_refresh_reputation_pill(false)
	_refresh_weather_pill(false)


func set_zoom_state(_is_overview: bool) -> void:
	pass


func set_claimable_missions(_count: int) -> void:
	pass


func set_thirsty_staff_count(_count: int) -> void:
	pass


func show_event_banner(icon_name: String, text: String, action_text: String = "", action_type: String = "") -> void:
	var is_urgent: bool = action_type in ["emergency_refill", "inspector_tap", "recover_fine_ad", "tow_broken_car"] or icon_name.contains("empty") or icon_name.contains("inspector")
	EventBus.ui_event_banner_requested.emit(icon_name, text, action_text, action_type, is_urgent)


func hide_event_banner() -> void:
	EventBus.ui_event_banner_hidden.emit()


func _refresh_income_rate() -> void:
	var rate: float = maxf(GameState.get_recent_income_per_sec(), EconomyManager.get_analytical_income_per_sec())
	rate_label.text = "+" + Localization.tr_key("hud_rate", {"val": NumberFormatter.format_currency(rate)})


func _apply_safe_area() -> void:
	var insets: Dictionary = UIThemeHelper.get_safe_area_insets(get_viewport())
	var left_pad: int = maxi(4, int(insets.get("left", 0)) + 4)
	var right_pad: int = maxi(4, int(insets.get("right", 0)) + 4)
	var top_pad: int = maxi(4, int(insets.get("top", 4)))
	safe_margin.add_theme_constant_override("margin_left", left_pad)
	safe_margin.add_theme_constant_override("margin_right", right_pad)
	safe_margin.add_theme_constant_override("margin_top", top_pad)
	safe_margin.add_theme_constant_override("margin_bottom", 4)
	call_deferred("_emit_money_screen_target")


func _emit_money_screen_target() -> void:
	if is_inside_tree():
		EventBus.ui_money_target_updated.emit(get_money_screen_center())


func _on_money_changed(new_amount: float, delta: float) -> void:
	if _displayed_money < 0.0:
		_displayed_money = new_amount
		money_label.text = NumberFormatter.format_currency(new_amount)
	if _last_money >= 0.0 and absf(delta) > 0.01:
		if delta < 0.0:
			_displayed_money = new_amount
			money_label.text = NumberFormatter.format_currency(new_amount)
			UIFeedbackHelper.pop_label(money_label, Color("#ffcf70"))
		elif delta >= maxf(15.0, _last_money * 0.05):
			UIFeedbackHelper.pop_label(money_label, Color("#8cf5a8"))
	_last_money = new_amount


func _on_fuel_changed(current_l: float, max_l: float) -> void:
	_fuel_ratio = clampf(current_l / maxf(1.0, max_l), 0.0, 1.0)
	fuel_label.text = "%d/%dL" % [int(roundf(current_l)), int(roundf(max_l))]
	if _fuel_ratio < 0.15:
		fuel_fill.color = FUEL_COLOR_LOW
	elif _fuel_ratio < 0.40:
		fuel_fill.color = FUEL_COLOR_MID
	else:
		fuel_fill.color = FUEL_COLOR_HIGH
	_update_fuel_bar_width()


func _update_fuel_bar_width() -> void:
	fuel_fill.anchor_right = _fuel_ratio
	fuel_fill.offset_right = 0.0


func _on_badges_changed(new_badges: int, delta: int) -> void:
	badge_label.text = str(new_badges)
	if delta != 0:
		UIFeedbackHelper.pop_label(badge_label, Color("#ffe066"))


func _on_reputation_changed(_score: int, _tier_idx: int, leveled_up: bool) -> void:
	_refresh_reputation_pill(leveled_up)


func _build_weather_pill() -> void:
	if is_instance_valid(_weather_btn) or not is_instance_valid(status_row):
		return
	if is_instance_valid(fame_pill_wrap):
		fame_pill_wrap.custom_minimum_size = Vector2(106.0, 22.0)

	var wrap: Control = Control.new()
	wrap.name = "WeatherPillWrap"
	wrap.custom_minimum_size = Vector2(88.0, 22.0)
	status_row.add_child(wrap)

	var track: PanelContainer = PanelContainer.new()
	track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.theme_type_variation = &"FuelTrack"
	wrap.add_child(track)

	_weather_fill = ColorRect.new()
	_weather_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_weather_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weather_fill.color = Color("#e0a63a")
	track.add_child(_weather_fill)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 4)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(hb)

	_weather_icon = Control.new()
	_weather_icon.custom_minimum_size = Vector2(14.0, 14.0)
	_weather_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_weather_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weather_icon.draw.connect(_on_draw_weather_icon)
	hb.add_child(_weather_icon)

	_weather_label = Label.new()
	_weather_label.theme_type_variation = &"LabelBody"
	_weather_label.add_theme_color_override("font_color", Color("#fffdf5"))
	_weather_label.add_theme_color_override("font_shadow_color", Color(0.06, 0.04, 0.10, 0.95))
	_weather_label.add_theme_constant_override("shadow_offset_x", 1)
	_weather_label.add_theme_constant_override("shadow_offset_y", 1)
	_weather_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_weather_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_weather_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(_weather_label)

	_weather_btn = Button.new()
	_weather_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_weather_btn.offset_top = -6.0
	_weather_btn.offset_bottom = 14.0
	_weather_btn.focus_mode = Control.FOCUS_NONE
	_weather_btn.flat = true
	_weather_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		UIFeedbackHelper.trigger_haptic(10)
		var info: Dictionary = EconomyManager.get_weather_info()
		var t: String = Localization.tr_key(str(info.get("name_key", "weather_sunny")))
		var eff: String = Localization.tr_key(str(info.get("effect_key", "weather_sunny_effect")))
		var col: Color = info.get("color", Color("#ffe066")) as Color
		EventBus.ui_toast_requested.emit(t, eff, col)
	)
	wrap.add_child(_weather_btn)
	_refresh_weather_pill(false)


func _on_draw_weather_icon() -> void:
	if not is_instance_valid(_weather_icon):
		return
	var c: Vector2 = _weather_icon.size * 0.5
	match _weather_id_visual:
		"rain":
			# Crisp pixel cloud + 3 bright cyan drops
			_weather_icon.draw_rect(Rect2(c.x - 5.0, c.y - 4.0, 10.0, 4.0), Color("#eef6ff"))
			_weather_icon.draw_rect(Rect2(c.x - 3.0, c.y - 6.0, 6.0, 2.0), Color("#eef6ff"))
			_weather_icon.draw_rect(Rect2(c.x - 4.0, c.y + 2.0, 1.5, 3.0), Color("#7ee8ff"))
			_weather_icon.draw_rect(Rect2(c.x - 0.5, c.y + 3.0, 1.5, 3.0), Color("#7ee8ff"))
			_weather_icon.draw_rect(Rect2(c.x + 3.0, c.y + 2.0, 1.5, 3.0), Color("#7ee8ff"))
		"storm":
			# Dark storm cloud + bright gold lightning bolt
			_weather_icon.draw_rect(Rect2(c.x - 5.0, c.y - 5.0, 10.0, 4.5), Color("#cfd4e8"))
			_weather_icon.draw_rect(Rect2(c.x - 3.0, c.y - 6.5, 6.0, 2.0), Color("#cfd4e8"))
			var bolt: PackedVector2Array = PackedVector2Array([
				Vector2(c.x + 1.0, c.y - 1.0),
				Vector2(c.x - 2.0, c.y + 2.5),
				Vector2(c.x + 0.5, c.y + 2.5),
				Vector2(c.x - 1.5, c.y + 6.5),
				Vector2(c.x + 3.0, c.y + 1.5),
				Vector2(c.x + 0.5, c.y + 1.5),
			])
			_weather_icon.draw_colored_polygon(bolt, Color("#ffe066"))
		"after_rain":
			# Mini 3-band pixel rainbow arc
			var rc: Vector2 = Vector2(c.x, c.y + 4.5)
			_weather_icon.draw_arc(rc, 6.2, PI, TAU, 12, Color("#ff6b6b"), 1.6)
			_weather_icon.draw_arc(rc, 4.6, PI, TAU, 12, Color("#ffe066"), 1.6)
			_weather_icon.draw_arc(rc, 3.0, PI, TAU, 12, Color("#63e6be"), 1.6)
		_:
			# Sunny warm gold disc + 4 cardinal pixel rays
			_weather_icon.draw_circle(c, 3.5, Color("#fff3a1"))
			_weather_icon.draw_rect(Rect2(c.x - 0.8, c.y - 6.5, 1.6, 2.0), Color("#fff3a1"))
			_weather_icon.draw_rect(Rect2(c.x - 0.8, c.y + 4.5, 1.6, 2.0), Color("#fff3a1"))
			_weather_icon.draw_rect(Rect2(c.x - 6.5, c.y - 0.8, 2.0, 1.6), Color("#fff3a1"))
			_weather_icon.draw_rect(Rect2(c.x + 4.5, c.y - 0.8, 2.0, 1.6), Color("#fff3a1"))


func _on_weather_changed(_weather_id: String, _dur: float) -> void:
	_refresh_weather_pill(true)


func _refresh_weather_pill(pop_anim: bool) -> void:
	if not is_instance_valid(_weather_label) or not is_instance_valid(_weather_fill):
		return
	var info: Dictionary = EconomyManager.get_weather_info()
	_weather_id_visual = str(info.get("id", "sunny"))
	var col: Color = info.get("color", Color("#e0a63a")) as Color
	_weather_fill.color = Color(col.r, col.g, col.b, 0.85)
	_weather_label.text = Localization.tr_key(str(info.get("name_key", "weather_sunny")))
	if is_instance_valid(_weather_icon):
		_weather_icon.queue_redraw()
	if pop_anim:
		UIFeedbackHelper.pop_label(_weather_label, Color("#ffffff"))


func _refresh_reputation_pill(pop_anim: bool) -> void:
	var info: Dictionary = EconomyManager.get_reputation_info()
	var score: int = int(info.get("score", 0))
	var tname: String = Localization.tr_key(str(info.get("name_key", "fame_tier_0")))
	fame_label.text = Localization.tr_key("fame_hud_pill", {"score": score, "tier": tname})
	fame_fill.anchor_right = float(info.get("progress_ratio", 0.0))
	fame_fill.offset_right = 0.0
	if pop_anim:
		UIFeedbackHelper.pop_label(fame_label, Color("#ffe066"))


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
		EventBus.ui_debug_requested.emit()
