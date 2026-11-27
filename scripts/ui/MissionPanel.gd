class_name MissionPanel
extends PanelContainer
## Mobile-portrait tabbed Missions & Achievements modal with red-ribbon header,
## warm cream item cards, progress counters, and tactile Claim buttons.

signal close_requested()

var mission_system: MissionSystem = null
var _showing_achievements: bool = false

@onready var header_ribbon: PanelContainer = $VBox/HeaderRibbon
@onready var title_label: Label = $VBox/HeaderRibbon/Header/TitleLabel
@onready var btn_close: Button = $VBox/HeaderRibbon/Header/BtnClose
@onready var btn_tab_missions: Button = $VBox/Tabs/BtnTabMissions
@onready var btn_tab_ach: Button = $VBox/Tabs/BtnTabAch
@onready var list_container: VBoxContainer = $VBox/Scroll/ListContainer


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIThemeHelper.style_ribbon_header(header_ribbon)
	UIThemeHelper.style_button_variant(btn_close, "red")

	btn_close.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		close_requested.emit()
	)
	btn_tab_missions.pressed.connect(func() -> void:
		_showing_achievements = false
		AudioManager.play_sfx("click", 0.05)
		refresh_all()
	)
	btn_tab_ach.pressed.connect(func() -> void:
		_showing_achievements = true
		AudioManager.play_sfx("click", 0.05)
		refresh_all()
	)
	EventBus.language_changed.connect(func(_l: String) -> void:
		if visible:
			refresh_all()
	)


func bind_system(ms: MissionSystem) -> void:
	mission_system = ms
	refresh_all()


func refresh_all() -> void:
	if mission_system == null:
		return
	title_label.text = Localization.tr_key("mis_title")
	btn_tab_missions.text = Localization.tr_key("mis_tab_missions")
	btn_tab_ach.text = Localization.tr_key("mis_tab_achievements")

	UIThemeHelper.style_button_variant(btn_tab_missions, "gold" if not _showing_achievements else "dark")
	UIThemeHelper.style_button_variant(btn_tab_ach, "gold" if _showing_achievements else "dark")

	for child: Node in list_container.get_children():
		child.queue_free()

	var items: Array[Dictionary] = mission_system.achievements if _showing_achievements else mission_system.missions
	for item: Dictionary in items:
		var st: Dictionary = mission_system.get_item_status(item)
		var mid: String = str(item.get("id", ""))

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIThemeHelper.style_card_cream(card)
		list_container.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		card.add_child(row)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 1)
		row.add_child(info)

		var name_lbl: Label = Label.new()
		name_lbl.text = Localization.tr_key(str(item.get("name_key", mid)))
		name_lbl.clip_text = true
		name_lbl.add_theme_color_override("font_color", Color("#24171d"))
		name_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		info.add_child(name_lbl)

		var prog_lbl: Label = Label.new()
		var cur_v: float = float(st.get("current", 0.0))
		var tgt_v: float = float(st.get("target", 1.0))
		var rtype: String = str(item.get("reward_type", "money"))
		var ramount: float = float(item.get("reward_amount", 0.0))
		var reward_str: String = ("+%d HH" % int(ramount)) if rtype == "badges" else ("+" + NumberFormatter.format_currency(ramount))
		prog_lbl.text = "%s / %s  (%s)" % [NumberFormatter.format_number(cur_v), NumberFormatter.format_number(tgt_v), reward_str]
		prog_lbl.add_theme_color_override("font_color", Color("#5e402b"))
		prog_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		info.add_child(prog_lbl)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(60, 24)
		btn.focus_mode = Control.FOCUS_NONE
		if bool(st.get("claimed", false)):
			btn.text = Localization.tr_key("btn_claimed")
			btn.disabled = true
		elif bool(st.get("can_claim", false)):
			btn.text = Localization.tr_key("btn_claim")
			UIThemeHelper.style_button_variant(btn, "gold")
			btn.pressed.connect(func() -> void:
				if mission_system.claim_reward(mid):
					refresh_all()
			)
		else:
			btn.text = "%d%%" % int(roundf(clampf(cur_v / maxf(1.0, tgt_v), 0.0, 1.0) * 100.0))
			btn.disabled = true
		row.add_child(btn)
