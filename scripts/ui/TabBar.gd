class_name BottomTabBar
extends Control
## Unified 5-tab Portrait Navigation Bar (~8% height, Safe-Area aware):
## Nâng cấp | Nhân sự | BƠM (elevated center hero) | Đế chế | Nhiệm vụ.
## Uses shared Theme TypeVariations exclusively (Blue active, Red badges).

const BASE_BAR_HEIGHT: float = 58.0

var active_tab: String = "upgrades"
var _tab_buttons: Dictionary = {}
var _tab_indicators: Dictionary = {}
var _prev_badges: Dictionary = {"upgrades": 0, "staff": 0, "empire": 0, "missions": 0}

@onready var safe_margin: MarginContainer = $BarPanel/SafeMargin
@onready var btn_upgrades: Button = $BarPanel/SafeMargin/TabHBox/BtnUpgrades
@onready var btn_staff: Button = $BarPanel/SafeMargin/TabHBox/BtnStaff
@onready var btn_pump: Button = $BarPanel/SafeMargin/TabHBox/PumpHeroSlot/BtnPump
@onready var btn_empire: Button = $BarPanel/SafeMargin/TabHBox/BtnEmpire
@onready var btn_missions: Button = $BarPanel/SafeMargin/TabHBox/BtnMissions

@onready var badge_upgrades: Label = $BarPanel/SafeMargin/TabHBox/BtnUpgrades/BadgeUpgrades
@onready var badge_staff: Label = $BarPanel/SafeMargin/TabHBox/BtnStaff/BadgeStaff
@onready var badge_empire: Label = $BarPanel/SafeMargin/TabHBox/BtnEmpire/BadgeEmpire
@onready var badge_missions: Label = $BarPanel/SafeMargin/TabHBox/BtnMissions/BadgeMissions


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()

	_tab_buttons = {
		"upgrades": btn_upgrades,
		"staff": btn_staff,
		"empire": btn_empire,
		"missions": btn_missions
	}

	for b: Button in [btn_upgrades, btn_staff, btn_pump, btn_empire, btn_missions]:
		UIFeedbackHelper.wire_tactile_button(b, 12)
	_build_active_indicators()

	btn_upgrades.pressed.connect(func() -> void: _on_tab_pressed("upgrades"))
	btn_staff.pressed.connect(func() -> void: _on_tab_pressed("staff"))
	btn_pump.pressed.connect(func() -> void: _on_tab_pressed("pump"))
	btn_empire.pressed.connect(func() -> void: _on_tab_pressed("empire"))
	btn_missions.pressed.connect(func() -> void: _on_tab_pressed("missions"))

	EventBus.language_changed.connect(func(_l: String) -> void: refresh_labels())
	EventBus.ui_bottom_sheet_height_changed.connect(func(h: float, _exp: bool) -> void:
		if h <= 1.0 and active_tab == "upgrades":
			set_active_tab("")
	)
	get_viewport().size_changed.connect(_apply_safe_area)

	_apply_safe_area()
	refresh_labels()
	set_active_tab("")


func get_bar_height() -> float:
	return absf(offset_top)


func set_active_tab(tab_id: String) -> void:
	active_tab = tab_id
	for k: Variant in _tab_buttons.keys():
		var ks: String = str(k)
		var btn: Button = _tab_buttons[k] as Button
		var is_act: bool = (ks == tab_id)
		btn.theme_type_variation = &"BtnTabActive" if is_act else &"BtnTabIdle"
		if _tab_indicators.has(ks):
			var ind: ColorRect = _tab_indicators[ks] as ColorRect
			if is_instance_valid(ind):
				ind.visible = is_act
	if _tab_indicators.has("pump"):
		var p_ind: ColorRect = _tab_indicators["pump"] as ColorRect
		if is_instance_valid(p_ind):
			p_ind.visible = (tab_id == "pump")


func set_badge_counts(upgrades_cnt: int, staff_cnt: int, empire_cnt: int, missions_cnt: int) -> void:
	_set_badge(badge_upgrades, upgrades_cnt, "upgrades")
	_set_badge(badge_staff, staff_cnt, "staff")
	_set_badge(badge_empire, empire_cnt, "empire")
	_set_badge(badge_missions, missions_cnt, "missions")


func _build_active_indicators() -> void:
	var all_tabs: Dictionary = {
		"upgrades": btn_upgrades,
		"staff": btn_staff,
		"pump": btn_pump,
		"empire": btn_empire,
		"missions": btn_missions
	}
	for k: Variant in all_tabs.keys():
		var ks: String = str(k)
		var b: Button = all_tabs[k] as Button
		if not is_instance_valid(b):
			continue
		var bar: ColorRect = ColorRect.new()
		bar.name = "ActiveIndicator"
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_left = 0.14
		bar.anchor_right = 0.86
		bar.anchor_top = 0.0
		bar.anchor_bottom = 0.0
		bar.offset_top = 1.0
		bar.offset_bottom = 4.0
		bar.color = Color("#ffe066") if ks == "pump" else Color("#7ce8ff")
		bar.visible = false
		b.add_child(bar)
		_tab_indicators[ks] = bar


func refresh_labels() -> void:
	btn_upgrades.text = Localization.tr_key("tab_upgrades")
	btn_staff.text = Localization.tr_key("tab_staff")
	btn_pump.text = Localization.tr_key("tab_pump")
	btn_empire.text = Localization.tr_key("tab_empire")
	btn_missions.text = Localization.tr_key("tab_missions")


func _set_badge(lbl: Label, count: int, key: String) -> void:
	var prev: int = int(_prev_badges.get(key, 0))
	_prev_badges[key] = count
	lbl.visible = count > 0
	if count > 0:
		lbl.text = "9+" if count > 9 else str(count)
		if count > prev and is_inside_tree():
			UIFeedbackHelper.pop_label(lbl, Color("#fff3a1"))


func _on_tab_pressed(tab_id: String) -> void:
	AudioManager.play_sfx("click", 0.06)
	EventBus.ui_tab_selected.emit(tab_id)


func _apply_safe_area() -> void:
	var insets: Dictionary = UIThemeHelper.get_safe_area_insets(get_viewport())
	var left_pad: int = maxi(4, int(insets.get("left", 0)) + 4)
	var right_pad: int = maxi(4, int(insets.get("right", 0)) + 4)
	var bot_pad: int = maxi(2, int(insets.get("bottom", 0)) + 2)
	safe_margin.add_theme_constant_override("margin_left", left_pad)
	safe_margin.add_theme_constant_override("margin_right", right_pad)
	safe_margin.add_theme_constant_override("margin_bottom", bot_pad)
	offset_top = -(BASE_BAR_HEIGHT + float(maxi(0, bot_pad - 2)))
