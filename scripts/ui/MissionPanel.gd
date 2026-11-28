class_name MissionPanel
extends PanelContainer
## Unified Art Bible "Nhiệm Vụ & Thành Tựu" slide-up sheet:
## Blue active tabs, dark burgundy cards with live progress bars, >=44px Claim buttons
## (Green for cash, Gold for Gold Badges), swipe-down & tap-scene dismiss.

signal close_requested()

var mission_system: MissionSystem = null
var _showing_achievements: bool = false

@onready var handle_area: Control = $VBox/HandleArea
@onready var title_label: Label = $VBox/HeaderRow/TitleLabel
@onready var btn_close: Button = $VBox/HeaderRow/BtnClose
@onready var btn_tab_missions: Button = $VBox/Tabs/BtnTabMissions
@onready var btn_tab_ach: Button = $VBox/Tabs/BtnTabAch
@onready var list_container: VBoxContainer = $VBox/Scroll/ListContainer


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	for b: Button in [btn_close, btn_tab_missions, btn_tab_ach]:
		UIFeedbackHelper.wire_tactile_button(b, 12)
	UIFeedbackHelper.wire_swipe_to_close(handle_area, self, func() -> void: close_requested.emit())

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

	btn_tab_missions.theme_type_variation = &"BtnChipActive" if not _showing_achievements else &"BtnChipInactive"
	btn_tab_ach.theme_type_variation = &"BtnChipActive" if _showing_achievements else &"BtnChipInactive"

	for child: Node in list_container.get_children():
		child.queue_free()

	var items: Array[Dictionary] = mission_system.achievements if _showing_achievements else mission_system.missions
	for item: Dictionary in items:
		var st: Dictionary = mission_system.get_item_status(item)
		var mid: String = str(item.get("id", ""))
		var can_claim: bool = bool(st.get("can_claim", false))
		var claimed: bool = bool(st.get("claimed", false))
		var cur_v: float = float(st.get("current", 0.0))
		var tgt_v: float = maxf(1.0, float(st.get("target", 1.0)))
		var ratio: float = clampf(cur_v / tgt_v, 0.0, 1.0)
		var rtype: String = str(item.get("reward_type", "money"))
		var ramount: float = float(item.get("reward_amount", 0.0))

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.theme_type_variation = &"CardRecommended" if can_claim else &"CardUpgrade"
		list_container.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(row)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		row.add_child(info)

		var name_lbl: Label = Label.new()
		name_lbl.text = Localization.tr_key(str(item.get("name_key", mid)))
		name_lbl.clip_text = true
		name_lbl.theme_type_variation = &"LabelTitle"
		info.add_child(name_lbl)

		var prog_lbl: Label = Label.new()
		var reward_str: String = ("+%d HH" % int(ramount)) if rtype == "badges" else ("+" + NumberFormatter.format_currency(ramount))
		prog_lbl.text = "%s / %s  (%s)" % [NumberFormatter.format_number(cur_v), NumberFormatter.format_number(tgt_v), reward_str]
		prog_lbl.theme_type_variation = &"LabelGoldValue" if rtype == "badges" else &"LabelGainGreen"
		prog_lbl.clip_text = true
		info.add_child(prog_lbl)

		var pbar: ProgressBar = ProgressBar.new()
		pbar.custom_minimum_size = Vector2(0, 8)
		pbar.max_value = 1.0
		pbar.value = 1.0 if claimed else ratio
		pbar.show_percentage = false
		info.add_child(pbar)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(88, 44)
		btn.focus_mode = Control.FOCUS_NONE
		UIFeedbackHelper.wire_tactile_button(btn, 12)
		if claimed:
			btn.text = Localization.tr_key("btn_claimed")
			btn.theme_type_variation = &"BtnBuyGray"
			btn.disabled = true
		elif can_claim:
			btn.text = Localization.tr_key("btn_claim")
			btn.theme_type_variation = &"BtnGoldAd" if rtype == "badges" else &"BtnBuyGreen"
			btn.pressed.connect(func() -> void:
				if mission_system.claim_reward(mid):
					AudioManager.play_sfx("upgrade", 0.06)
					refresh_all()
			)
		else:
			btn.text = "%d%%" % int(roundf(ratio * 100.0))
			btn.theme_type_variation = &"BtnBuyGray"
			btn.disabled = true
		row.add_child(btn)
