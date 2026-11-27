class_name StaffPanel
extends Control
## Cozy "Đội Ngũ Nhân Sự" (Staff Roster & Iced Tea Lounge) modal matching the reference style:
## Blue striped scalloped awning, red title badge, 2 folder tabs (Đội ngũ / Quầy trà đá),
## 5 Named Vietnamese Chibi Staff cards with portraits, bios, live stamina/Fever bars,
## and 1-tap Iced Tea Fever 200% buttons!

signal close_requested()

var roster_system: StaffRosterSystem = null
var _showing_teabar: bool = false
var _hero_widgets: Dictionary = {} # hero_id -> Dictionary

@onready var dim_backdrop: Button = $DimBackdrop
@onready var body_panel: PanelContainer = $ModalWrapper/BodyPanel
@onready var title_badge: PanelContainer = $ModalWrapper/TitleBadge
@onready var title_label: Label = $ModalWrapper/TitleBadge/TitleLabel
@onready var tap_to_close_label: Label = $TapToCloseLabel

@onready var tab_team: Button = $ModalWrapper/TabsRow/TabTeam
@onready var tab_teabar: Button = $ModalWrapper/TabsRow/TabTeaBar
@onready var btn_serve_all: Button = $ModalWrapper/BodyPanel/BodyVBox/BtnServeAll
@onready var scroll_node: ScrollContainer = $ModalWrapper/BodyPanel/BodyVBox/Scroll
@onready var list_container: VBoxContainer = $ModalWrapper/BodyPanel/BodyVBox/Scroll/ListContainer

@onready var teabar_box: VBoxContainer = $ModalWrapper/BodyPanel/BodyVBox/TeaBarBox
@onready var teabar_card: PanelContainer = $ModalWrapper/BodyPanel/BodyVBox/TeaBarBox/TeaBarCard
@onready var tea_icon: TextureRect = $ModalWrapper/BodyPanel/BodyVBox/TeaBarBox/TeaBarCard/TeaCardVBox/TeaTitleRow/TeaIcon
@onready var tea_title_label: Label = $ModalWrapper/BodyPanel/BodyVBox/TeaBarBox/TeaBarCard/TeaCardVBox/TeaTitleRow/TeaTitleLabel
@onready var tea_lvl_label: Label = $ModalWrapper/BodyPanel/BodyVBox/TeaBarBox/TeaBarCard/TeaCardVBox/TeaTitleRow/TeaLvlLabel
@onready var tea_desc_label: Label = $ModalWrapper/BodyPanel/BodyVBox/TeaBarBox/TeaBarCard/TeaCardVBox/TeaDescLabel
@onready var tea_auto_label: Label = $ModalWrapper/BodyPanel/BodyVBox/TeaBarBox/TeaBarCard/TeaCardVBox/TeaAutoLabel
@onready var btn_upgrade_teabar: Button = $ModalWrapper/BodyPanel/BodyVBox/TeaBarBox/TeaBarCard/TeaCardVBox/BtnUpgradeTeaBar


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIThemeHelper.style_parchment_modal(body_panel)
	UIThemeHelper.style_title_badge_red(title_badge)
	UIThemeHelper.style_card_cream(teabar_card)
	UIThemeHelper.style_button_variant(btn_serve_all, "gold")
	UIThemeHelper.style_button_variant(btn_upgrade_teabar, "green")

	tea_icon.texture = load("res://assets/sprites/ui/ui_icon_tea_0.png") as Texture2D

	dim_backdrop.pressed.connect(func() -> void:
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
		UIThemeHelper.style_card_cream(card)
		list_container.add_child(card)

		var root_v: VBoxContainer = VBoxContainer.new()
		root_v.add_theme_constant_override("separation", 3)
		card.add_child(root_v)

		var top_h: HBoxContainer = HBoxContainer.new()
		top_h.add_theme_constant_override("separation", 5)
		root_v.add_child(top_h)

		var portrait: TextureRect = TextureRect.new()
		portrait.custom_minimum_size = Vector2(30, 30)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture = load("res://assets/sprites/ui/ui_portrait_%s_01.png" % skey) as Texture2D
		top_h.add_child(portrait)

		var info_v: VBoxContainer = VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 0)
		top_h.add_child(info_v)

		var name_row: HBoxContainer = HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 4)
		info_v.add_child(name_row)

		var name_lbl: Label = Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.add_theme_color_override("font_color", Color("#2a1812"))
		name_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		name_row.add_child(name_lbl)

		var lvl_lbl: Label = Label.new()
		lvl_lbl.add_theme_color_override("font_color", Color("#b8601c"))
		lvl_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		name_row.add_child(lvl_lbl)

		var skill_lbl: Label = Label.new()
		skill_lbl.clip_text = true
		skill_lbl.add_theme_color_override("font_color", Color("#1d6b38"))
		skill_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		info_v.add_child(skill_lbl)

		var bio_lbl: Label = Label.new()
		bio_lbl.clip_text = true
		bio_lbl.add_theme_color_override("font_color", Color("#734f32"))
		bio_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		info_v.add_child(bio_lbl)

		# Stamina / Fever status row
		var stam_lbl: Label = Label.new()
		stam_lbl.add_theme_color_override("font_color", Color("#2e6196"))
		stam_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		root_v.add_child(stam_lbl)

		# Action buttons row (Hire/Upgrade + Serve Iced Tea)
		var btn_row: HBoxContainer = HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 4)
		root_v.add_child(btn_row)

		var btn_hire: Button = Button.new()
		btn_hire.custom_minimum_size = Vector2(0, 22)
		btn_hire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_hire.focus_mode = Control.FOCUS_NONE
		UIThemeHelper.style_button_variant(btn_hire, "green")
		btn_hire.pressed.connect(func() -> void:
			if roster_system != null and roster_system.hire_or_upgrade_hero(hid):
				refresh_all()
		)
		btn_row.add_child(btn_hire)

		var btn_tea: Button = Button.new()
		btn_tea.custom_minimum_size = Vector2(78, 22)
		btn_tea.focus_mode = Control.FOCUS_NONE
		UIThemeHelper.style_button_variant(btn_tea, "gold")
		btn_tea.pressed.connect(func() -> void:
			if roster_system != null:
				roster_system.serve_tea(hid, false)
				refresh_all()
		)
		btn_row.add_child(btn_tea)

		_hero_widgets[hid] = {
			"name_lbl": name_lbl,
			"lvl_lbl": lvl_lbl,
			"skill_lbl": skill_lbl,
			"bio_lbl": bio_lbl,
			"stam_lbl": stam_lbl,
			"btn_hire": btn_hire,
			"btn_tea": btn_tea
		}


func refresh_all() -> void:
	title_label.text = Localization.tr_key("staff_panel_title")
	tap_to_close_label.text = Localization.tr_key("tap_to_close")
	tab_team.text = Localization.tr_key("staff_tab_team")
	tab_teabar.text = Localization.tr_key("staff_tab_teabar")
	btn_serve_all.text = Localization.tr_key("staff_btn_serve_all")

	UIThemeHelper.style_folder_tab(tab_team, not _showing_teabar)
	UIThemeHelper.style_folder_tab(tab_teabar, _showing_teabar)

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
			btn_hire.text = Localization.tr_key("staff_btn_hire", {"cost": NumberFormatter.format_currency(h_cost)})
			btn_hire.disabled = GameState.money + 0.0001 < h_cost
			UIThemeHelper.style_button_variant(btn_hire, "gold")
			btn_tea.visible = false
		else:
			lvl_lbl.text = Localization.tr_key("lvl_short", {"lvl": lvl})
			if lvl >= max_lvl:
				btn_hire.text = Localization.tr_key("btn_maxed")
				btn_hire.disabled = true
			else:
				var u_cost: float = EconomyManager.get_hero_upgrade_cost(hid)
				btn_hire.text = Localization.tr_key("staff_btn_levelup", {"cost": NumberFormatter.format_currency(u_cost)})
				btn_hire.disabled = GameState.money + 0.0001 < u_cost
				UIThemeHelper.style_button_variant(btn_hire, "green")
			btn_tea.visible = true
			btn_tea.text = Localization.tr_key("staff_btn_serve_tea")
			btn_tea.disabled = GameState.is_hero_in_fever(hid)

	_refresh_stamina_bars()


func _refresh_stamina_bars() -> void:
	for hid: String in _hero_widgets.keys():
		var w: Dictionary = _hero_widgets[hid] as Dictionary
		var stam_lbl: Label = w["stam_lbl"] as Label
		var btn_tea: Button = w["btn_tea"] as Button
		var lvl: int = GameState.get_hero_level(hid)
		if lvl <= 0:
			stam_lbl.visible = false
			continue
		stam_lbl.visible = true
		if GameState.is_hero_in_fever(hid):
			stam_lbl.text = Localization.tr_key("staff_status_fever", {"sec": int(ceilf(GameState.get_hero_fever_sec(hid)))})
			stam_lbl.add_theme_color_override("font_color", Color("#c2640c"))
			btn_tea.disabled = true
		elif GameState.is_hero_thirsty(hid):
			stam_lbl.text = Localization.tr_key("staff_status_thirsty") + " (" + Localization.tr_key("staff_status_stamina", {"pct": int(roundf(GameState.get_hero_stamina(hid)))}) + ")"
			stam_lbl.add_theme_color_override("font_color", Color("#c9322c"))
			btn_tea.disabled = false
		else:
			stam_lbl.text = Localization.tr_key("staff_status_stamina", {"pct": int(roundf(GameState.get_hero_stamina(hid)))})
			stam_lbl.add_theme_color_override("font_color", Color("#2a5d8f"))
			btn_tea.disabled = false


func _refresh_teabar() -> void:
	var lvl: int = GameState.tea_bar_level
	var max_lvl: int = int(EconomyManager.tea_bar_config.get("max_level", 10))
	var auto_lvl: int = int(EconomyManager.tea_bar_config.get("auto_serve_unlock_level", 2))
	tea_title_label.text = Localization.tr_key("teabar_title")
	tea_lvl_label.text = Localization.tr_key("lvl_short", {"lvl": lvl})
	tea_desc_label.text = Localization.tr_key("teabar_desc") + "\nFever: %ds" % int(roundf(EconomyManager.get_fever_duration_sec()))
	tea_auto_label.text = Localization.tr_key("teabar_auto_on" if lvl >= auto_lvl else "teabar_auto_off")
	tea_auto_label.add_theme_color_override("font_color", Color("#1b6b36") if lvl >= auto_lvl else Color("#8a5424"))

	if lvl >= max_lvl:
		btn_upgrade_teabar.text = Localization.tr_key("btn_maxed")
		btn_upgrade_teabar.disabled = true
	else:
		var cost: float = EconomyManager.get_tea_bar_upgrade_cost()
		btn_upgrade_teabar.text = Localization.tr_key("staff_btn_levelup", {"cost": NumberFormatter.format_currency(cost)})
		btn_upgrade_teabar.disabled = GameState.money + 0.0001 < cost
