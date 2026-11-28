class_name StaffPanel
extends PanelContainer
## Unified Art Bible "Đội Ngũ Nhân Sự" (Staff Roster & Iced Tea Lounge) slide-up sheet:
## Dark burgundy cards, >=44px touch targets, live Stamina/Fever progress bars,
## Blue navigation tabs, Green buy buttons, swipe-down & tap-scene dismiss.

signal close_requested()

var roster_system: StaffRosterSystem = null
var _showing_teabar: bool = false
var _hero_widgets: Dictionary = {} # hero_id -> Dictionary

@onready var handle_area: Control = $VBox/HandleArea
@onready var title_label: Label = $VBox/HeaderRow/TitleLabel
@onready var btn_close: Button = $VBox/HeaderRow/BtnClose
@onready var tab_team: Button = $VBox/TabsRow/TabTeam
@onready var tab_teabar: Button = $VBox/TabsRow/TabTeaBar
@onready var btn_serve_all: Button = $VBox/BtnServeAll
@onready var scroll_node: ScrollContainer = $VBox/Scroll
@onready var list_container: VBoxContainer = $VBox/Scroll/ListContainer

@onready var teabar_box: VBoxContainer = $VBox/TeaBarBox
@onready var tea_title_label: Label = $VBox/TeaBarBox/TeaBarCard/TeaCardVBox/TeaTitleRow/TeaTitleLabel
@onready var tea_lvl_label: Label = $VBox/TeaBarBox/TeaBarCard/TeaCardVBox/TeaTitleRow/TeaLvlLabel
@onready var tea_desc_label: Label = $VBox/TeaBarBox/TeaBarCard/TeaCardVBox/TeaDescLabel
@onready var tea_auto_label: Label = $VBox/TeaBarBox/TeaBarCard/TeaCardVBox/TeaAutoLabel
@onready var btn_upgrade_teabar: Button = $VBox/TeaBarBox/TeaBarCard/TeaCardVBox/BtnUpgradeTeaBar


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	for b: Button in [btn_close, tab_team, tab_teabar, btn_serve_all, btn_upgrade_teabar]:
		UIFeedbackHelper.wire_tactile_button(b, 12)
	UIFeedbackHelper.wire_swipe_to_close(handle_area, self, func() -> void: close_requested.emit())

	btn_close.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		close_requested.emit()
	)
	tab_team.pressed.connect(func() -> void:
		_showing_teabar = false
		AudioManager.play_sfx("click", 0.05)
		refresh_all()
	)
	tab_teabar.pressed.connect(func() -> void:
		_showing_teabar = true
		AudioManager.play_sfx("click", 0.05)
		refresh_all()
	)
	btn_serve_all.pressed.connect(func() -> void:
		if roster_system != null:
			roster_system.serve_tea_all()
			refresh_all()
	)
	btn_upgrade_teabar.pressed.connect(func() -> void:
		if roster_system != null and roster_system.upgrade_tea_bar():
			refresh_all()
	)

	EventBus.money_changed.connect(func(_n: float, _d: float) -> void:
		if visible:
			refresh_all()
	)
	EventBus.staff_stamina_changed.connect(func(_h: String, _s: float, _t: bool, _f: float) -> void:
		if visible and not _showing_teabar:
			_refresh_stamina_bars()
	)
	EventBus.staff_updated.connect(func() -> void:
		if visible:
			refresh_all()
	)
	EventBus.language_changed.connect(func(_l: String) -> void: refresh_all())


func bind_system(sys: StaffRosterSystem) -> void:
	roster_system = sys
	_build_hero_cards()
	refresh_all()


func _build_hero_cards() -> void:
	for child: Node in list_container.get_children():
		child.queue_free()
	_hero_widgets.clear()

	for hid: String in EconomyManager.get_hero_ids():
		var hd: Dictionary = EconomyManager.get_hero_def(hid)
		var skey: String = str(hd.get("sprite_key", "bac_ba"))

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.theme_type_variation = &"CardUpgrade"
		list_container.add_child(card)

		var root_v: VBoxContainer = VBoxContainer.new()
		root_v.add_theme_constant_override("separation", 6)
		card.add_child(root_v)

		var top_h: HBoxContainer = HBoxContainer.new()
		top_h.add_theme_constant_override("separation", 8)
		top_h.alignment = BoxContainer.ALIGNMENT_CENTER
		root_v.add_child(top_h)

		var portrait: TextureRect = TextureRect.new()
		portrait.custom_minimum_size = Vector2(40, 40)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var p_path: String = "res://assets/sprites/ui/ui_portrait_%s_01.png" % skey
		if ResourceLoader.exists(p_path):
			portrait.texture = load(p_path) as Texture2D
		top_h.add_child(portrait)

		var info_v: VBoxContainer = VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 2)
		top_h.add_child(info_v)

		var name_row: HBoxContainer = HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 6)
		info_v.add_child(name_row)

		var name_lbl: Label = Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.theme_type_variation = &"LabelTitle"
		name_row.add_child(name_lbl)

		var lvl_lbl: Label = Label.new()
		lvl_lbl.theme_type_variation = &"LabelGoldValue"
		name_row.add_child(lvl_lbl)

		var skill_lbl: Label = Label.new()
		skill_lbl.clip_text = true
		skill_lbl.theme_type_variation = &"LabelGainGreen"
		info_v.add_child(skill_lbl)

		var bio_lbl: Label = Label.new()
		bio_lbl.clip_text = true
		bio_lbl.theme_type_variation = &"LabelMuted"
		info_v.add_child(bio_lbl)

		# Live Stamina / Fever status + progress bar
		var stam_row: HBoxContainer = HBoxContainer.new()
		stam_row.add_theme_constant_override("separation", 8)
		stam_row.alignment = BoxContainer.ALIGNMENT_CENTER
		root_v.add_child(stam_row)

		var stam_bar: ProgressBar = ProgressBar.new()
		stam_bar.custom_minimum_size = Vector2(0, 8)
		stam_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stam_bar.max_value = 1.0
		stam_bar.show_percentage = false
		stam_row.add_child(stam_bar)

		var stam_lbl: Label = Label.new()
		stam_lbl.theme_type_variation = &"LabelBody"
		stam_row.add_child(stam_lbl)

		# Action buttons row (>=44px height, 8px separation)
		var btn_row: HBoxContainer = HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 8)
		root_v.add_child(btn_row)

		var btn_hire: Button = Button.new()
		btn_hire.custom_minimum_size = Vector2(0, 44)
		btn_hire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_hire.focus_mode = Control.FOCUS_NONE
		btn_hire.theme_type_variation = &"BtnBuyGreen"
		UIFeedbackHelper.wire_tactile_button(btn_hire, 12)
		btn_hire.pressed.connect(func() -> void:
			if roster_system != null and roster_system.hire_or_upgrade_hero(hid):
				refresh_all()
		)
		btn_row.add_child(btn_hire)

		var btn_tea: Button = Button.new()
		btn_tea.custom_minimum_size = Vector2(104, 44)
		btn_tea.focus_mode = Control.FOCUS_NONE
		btn_tea.theme_type_variation = &"BtnNavBlue"
		UIFeedbackHelper.wire_tactile_button(btn_tea, 12)
		btn_tea.pressed.connect(func() -> void:
			if roster_system != null:
				roster_system.serve_tea(hid, false)
				refresh_all()
		)
		btn_row.add_child(btn_tea)

		_hero_widgets[hid] = {
			"card": card,
			"name_lbl": name_lbl,
			"lvl_lbl": lvl_lbl,
			"skill_lbl": skill_lbl,
			"bio_lbl": bio_lbl,
			"stam_row": stam_row,
			"stam_bar": stam_bar,
			"stam_lbl": stam_lbl,
			"btn_hire": btn_hire,
			"btn_tea": btn_tea
		}


func refresh_all() -> void:
	title_label.text = Localization.tr_key("staff_panel_title")
	tab_team.text = Localization.tr_key("staff_tab_team")
	tab_teabar.text = Localization.tr_key("staff_tab_teabar")
	btn_serve_all.text = Localization.tr_key("staff_btn_serve_all")

	tab_team.theme_type_variation = &"BtnChipActive" if not _showing_teabar else &"BtnChipInactive"
	tab_teabar.theme_type_variation = &"BtnChipActive" if _showing_teabar else &"BtnChipInactive"

	scroll_node.visible = not _showing_teabar
	teabar_box.visible = _showing_teabar

	var any_hired: bool = false
	for hid: String in _hero_widgets.keys():
		if GameState.get_hero_level(hid) >= 1:
			any_hired = true
			break
	btn_serve_all.visible = (not _showing_teabar) and any_hired

	if _showing_teabar:
		_refresh_teabar()
	else:
		_refresh_hero_cards()


func _refresh_hero_cards() -> void:
	for hid: String in _hero_widgets.keys():
		var hd: Dictionary = EconomyManager.get_hero_def(hid)
		var w: Dictionary = _hero_widgets[hid] as Dictionary
		var name_lbl: Label = w["name_lbl"] as Label
		var lvl_lbl: Label = w["lvl_lbl"] as Label
		var skill_lbl: Label = w["skill_lbl"] as Label
		var bio_lbl: Label = w["bio_lbl"] as Label
		var btn_hire: Button = w["btn_hire"] as Button
		var btn_tea: Button = w["btn_tea"] as Button

		var lvl: int = GameState.get_hero_level(hid)
		var max_lvl: int = int(hd.get("max_level", 20))
		name_lbl.text = Localization.tr_key(str(hd.get("name_key", hid)))
		bio_lbl.text = Localization.tr_key(str(hd.get("bio_key", "")))

		var preview_bonus: float = EconomyManager.get_hero_bonus(hid) if lvl >= 1 else float(hd.get("base_bonus", 0.25))
		skill_lbl.text = Localization.tr_key(str(hd.get("skill_key", "")), {"pct": int(roundf(preview_bonus * 100.0))})

		if lvl <= 0:
			lvl_lbl.text = Localization.tr_key("map_branch_locked")
			var h_cost: float = EconomyManager.get_hero_hire_cost(hid)
			var can_hire: bool = GameState.money + 0.0001 >= h_cost
			if can_hire:
				btn_hire.text = Localization.tr_key("staff_btn_hire", {"cost": NumberFormatter.format_currency(h_cost)})
				btn_hire.theme_type_variation = &"BtnBuyGreen"
				btn_hire.disabled = false
			else:
				btn_hire.text = Localization.tr_key("card_missing_btn", {"cost": NumberFormatter.format_currency(h_cost - GameState.money)}).replace("\n", " ")
				btn_hire.theme_type_variation = &"BtnBuyGray"
				btn_hire.disabled = true
			btn_tea.visible = false
		else:
			lvl_lbl.text = "Lv.%d" % lvl
			if lvl >= max_lvl:
				btn_hire.text = Localization.tr_key("btn_maxed")
				btn_hire.theme_type_variation = &"BtnBuyGray"
				btn_hire.disabled = true
			else:
				var u_cost: float = EconomyManager.get_hero_upgrade_cost(hid)
				var can_upg: bool = GameState.money + 0.0001 >= u_cost
				if can_upg:
					btn_hire.text = Localization.tr_key("staff_btn_levelup", {"cost": NumberFormatter.format_currency(u_cost)})
					btn_hire.theme_type_variation = &"BtnBuyGreen"
					btn_hire.disabled = false
				else:
					btn_hire.text = Localization.tr_key("card_missing_btn", {"cost": NumberFormatter.format_currency(u_cost - GameState.money)}).replace("\n", " ")
					btn_hire.theme_type_variation = &"BtnBuyGray"
					btn_hire.disabled = true
			btn_tea.visible = true
			btn_tea.text = Localization.tr_key("staff_btn_serve_tea")
			var in_fever: bool = GameState.is_hero_in_fever(hid)
			btn_tea.disabled = in_fever
			btn_tea.theme_type_variation = &"BtnBuyGray" if in_fever else &"BtnNavBlue"

	_refresh_stamina_bars()


func _refresh_stamina_bars() -> void:
	for hid: String in _hero_widgets.keys():
		var w: Dictionary = _hero_widgets[hid] as Dictionary
		var card: PanelContainer = w["card"] as PanelContainer
		var stam_row: HBoxContainer = w["stam_row"] as HBoxContainer
		var stam_bar: ProgressBar = w["stam_bar"] as ProgressBar
		var stam_lbl: Label = w["stam_lbl"] as Label
		var btn_tea: Button = w["btn_tea"] as Button
		var lvl: int = GameState.get_hero_level(hid)
		if lvl <= 0:
			stam_row.visible = false
			card.theme_type_variation = &"CardUpgrade"
			continue
		stam_row.visible = true
		if GameState.is_hero_in_fever(hid):
			var max_f: float = maxf(1.0, EconomyManager.get_fever_duration_sec())
			stam_bar.value = clampf(GameState.get_hero_fever_sec(hid) / max_f, 0.0, 1.0)
			stam_lbl.text = Localization.tr_key("staff_status_fever", {"sec": int(ceilf(GameState.get_hero_fever_sec(hid)))})
			stam_lbl.theme_type_variation = &"LabelGoldValue"
			card.theme_type_variation = &"CardRecommended"
			btn_tea.disabled = true
			btn_tea.theme_type_variation = &"BtnBuyGray"
		elif GameState.is_hero_thirsty(hid):
			stam_bar.value = clampf(GameState.get_hero_stamina(hid) / 100.0, 0.0, 1.0)
			stam_lbl.text = Localization.tr_key("staff_status_thirsty")
			stam_lbl.theme_type_variation = &"LabelBadgeRed"
			card.theme_type_variation = &"CardRecommended"
			btn_tea.disabled = false
			btn_tea.theme_type_variation = &"BtnNavBlue"
		else:
			stam_bar.value = clampf(GameState.get_hero_stamina(hid) / 100.0, 0.0, 1.0)
			stam_lbl.text = Localization.tr_key("staff_status_stamina", {"pct": int(roundf(GameState.get_hero_stamina(hid)))})
			stam_lbl.theme_type_variation = &"LabelGainGreen"
			card.theme_type_variation = &"CardUpgrade"
			btn_tea.disabled = false
			btn_tea.theme_type_variation = &"BtnNavBlue"


func _refresh_teabar() -> void:
	var lvl: int = GameState.tea_bar_level
	var max_lvl: int = int(EconomyManager.tea_bar_config.get("max_level", 10))
	var auto_lvl: int = int(EconomyManager.tea_bar_config.get("auto_serve_unlock_level", 2))
	tea_title_label.text = Localization.tr_key("teabar_title")
	tea_lvl_label.text = "Lv.%d" % lvl
	tea_desc_label.text = Localization.tr_key("teabar_desc") + "\nFever: %ds" % int(roundf(EconomyManager.get_fever_duration_sec()))
	tea_auto_label.text = Localization.tr_key("teabar_auto_on" if lvl >= auto_lvl else "teabar_auto_off")
	tea_auto_label.theme_type_variation = &"LabelGainGreen" if lvl >= auto_lvl else &"LabelMuted"

	if lvl >= max_lvl:
		btn_upgrade_teabar.text = Localization.tr_key("btn_maxed")
		btn_upgrade_teabar.theme_type_variation = &"BtnBuyGray"
		btn_upgrade_teabar.disabled = true
	else:
		var cost: float = EconomyManager.get_tea_bar_upgrade_cost()
		if GameState.money + 0.0001 >= cost:
			btn_upgrade_teabar.text = Localization.tr_key("staff_btn_levelup", {"cost": NumberFormatter.format_currency(cost)})
			btn_upgrade_teabar.theme_type_variation = &"BtnBuyGreen"
			btn_upgrade_teabar.disabled = false
		else:
			btn_upgrade_teabar.text = Localization.tr_key("card_missing_btn", {"cost": NumberFormatter.format_currency(cost - GameState.money)}).replace("\n", " ")
			btn_upgrade_teabar.theme_type_variation = &"BtnBuyGray"
			btn_upgrade_teabar.disabled = true
