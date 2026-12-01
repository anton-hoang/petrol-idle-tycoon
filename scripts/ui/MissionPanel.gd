class_name MissionPanel
extends PanelContainer
## Unified Art Bible "Hàng Ngày, Nhiệm Vụ & Thành Tựu" slide-up sheet:
## - Tab 1 ("daily"): 7-Day Login Streak calendar + 3 rotating 24h Daily Quests
## - Tab 2 ("missions"): Progression Missions
## - Tab 3 ("achievements"): Lifetime Achievements

signal close_requested()

var mission_system: MissionSystem = null
var daily_system: DailySystem = null
var _active_tab: String = "daily" # "daily", "missions", "achievements"

@onready var handle_area: Control = $VBox/HandleArea
@onready var title_label: Label = $VBox/HeaderRow/TitleLabel
@onready var btn_close: Button = $VBox/HeaderRow/BtnClose
@onready var btn_tab_daily: Button = $VBox/Tabs/BtnTabDaily
@onready var btn_tab_missions: Button = $VBox/Tabs/BtnTabMissions
@onready var btn_tab_ach: Button = $VBox/Tabs/BtnTabAch
@onready var list_container: VBoxContainer = $VBox/Scroll/ListContainer


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	for b: Button in [btn_close, btn_tab_daily, btn_tab_missions, btn_tab_ach]:
		UIFeedbackHelper.wire_tactile_button(b, 12)
	UIFeedbackHelper.wire_swipe_to_close(handle_area, self, func() -> void: close_requested.emit())

	btn_close.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		close_requested.emit()
	)
	btn_tab_daily.pressed.connect(func() -> void:
		_active_tab = "daily"
		AudioManager.play_sfx("click", 0.05)
		refresh_all()
	)
	btn_tab_missions.pressed.connect(func() -> void:
		_active_tab = "missions"
		AudioManager.play_sfx("click", 0.05)
		refresh_all()
	)
	btn_tab_ach.pressed.connect(func() -> void:
		_active_tab = "achievements"
		AudioManager.play_sfx("click", 0.05)
		refresh_all()
	)
	EventBus.language_changed.connect(func(_l: String) -> void:
		if visible:
			refresh_all()
	)
	EventBus.daily_updated.connect(func() -> void:
		if visible and _active_tab == "daily":
			refresh_all()
	)


func bind_system(ms: MissionSystem, ds: DailySystem = null) -> void:
	mission_system = ms
	daily_system = ds
	refresh_all()


func set_tab(tab_id: String) -> void:
	if tab_id in ["daily", "missions", "achievements"]:
		_active_tab = tab_id
	refresh_all()


func refresh_all() -> void:
	if mission_system == null:
		return
	title_label.text = Localization.tr_key("mis_title")
	var daily_cnt: int = daily_system.count_claimable() if daily_system != null else 0
	var daily_lbl: String = Localization.tr_key("mis_tab_daily")
	if daily_cnt > 0:
		daily_lbl += " (%d!)" % daily_cnt
	btn_tab_daily.text = daily_lbl
	btn_tab_missions.text = Localization.tr_key("mis_tab_missions")
	btn_tab_ach.text = Localization.tr_key("mis_tab_achievements")

	btn_tab_daily.theme_type_variation = &"BtnChipActive" if _active_tab == "daily" else &"BtnChipInactive"
	btn_tab_missions.theme_type_variation = &"BtnChipActive" if _active_tab == "missions" else &"BtnChipInactive"
	btn_tab_ach.theme_type_variation = &"BtnChipActive" if _active_tab == "achievements" else &"BtnChipInactive"

	for child: Node in list_container.get_children():
		child.queue_free()

	if _active_tab == "daily" and daily_system != null:
		_rebuild_daily_tab()
		return

	var items: Array[Dictionary] = mission_system.achievements if _active_tab == "achievements" else mission_system.missions
	var claimable_ids: Array[String] = []
	for item_chk: Dictionary in items:
		var st_chk: Dictionary = mission_system.get_item_status(item_chk)
		if bool(st_chk.get("can_claim", false)):
			claimable_ids.append(str(item_chk.get("id", "")))
	if claimable_ids.size() >= 2:
		var btn_all: Button = Button.new()
		btn_all.custom_minimum_size = Vector2(0, 44)
		btn_all.focus_mode = Control.FOCUS_NONE
		btn_all.theme_type_variation = &"BtnGoldAd" if _active_tab == "achievements" else &"BtnBuyGreen"
		btn_all.text = Localization.tr_key("mis_claim_all_btn", {"n": claimable_ids.size()})
		UIFeedbackHelper.wire_tactile_button(btn_all, 14)
		btn_all.pressed.connect(func() -> void:
			var claimed_cnt: int = 0
			for cid: String in claimable_ids:
				if mission_system.claim_reward(cid):
					claimed_cnt += 1
			if claimed_cnt > 0:
				AudioManager.play_sfx("upgrade", 0.05)
				UIFeedbackHelper.trigger_haptic(26)
				EventBus.coin_burst_requested.emit(Vector2(288.0, 150.0), 12)
				EventBus.ui_toast_requested.emit(
					Localization.tr_key("mis_claim_all_toast", {"n": claimed_cnt}),
					"",
					Color("#63d4a3")
				)
				refresh_all()
		)
		list_container.add_child(btn_all)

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


func _rebuild_daily_tab() -> void:
	daily_system.ensure_today_initialized()
	var can_login: bool = daily_system.can_claim_login_today()
	var next_day: int = daily_system.get_next_login_day()
	var completed_cycle: int = daily_system.get_completed_days_in_cycle()
	var total_daily_ready: int = daily_system.count_claimable()
	if total_daily_ready >= 2:
		var btn_daily_all: Button = Button.new()
		btn_daily_all.custom_minimum_size = Vector2(0, 44)
		btn_daily_all.focus_mode = Control.FOCUS_NONE
		btn_daily_all.theme_type_variation = &"BtnGoldAd"
		btn_daily_all.text = Localization.tr_key("mis_claim_all_btn", {"n": total_daily_ready})
		UIFeedbackHelper.wire_tactile_button(btn_daily_all, 14)
		btn_daily_all.pressed.connect(func() -> void:
			var claimed_cnt: int = 0
			if daily_system.can_claim_login_today() and not daily_system.claim_login_reward().is_empty():
				claimed_cnt += 1
			for qr: Variant in GameState.daily_quests:
				if typeof(qr) == TYPE_DICTIONARY:
					if daily_system.claim_daily_quest(str((qr as Dictionary).get("id", ""))):
						claimed_cnt += 1
			if claimed_cnt > 0:
				AudioManager.play_sfx("upgrade", 0.05)
				UIFeedbackHelper.trigger_haptic(26)
				EventBus.ui_toast_requested.emit(
					Localization.tr_key("mis_claim_all_toast", {"n": claimed_cnt}),
					"",
					Color("#ffe066")
				)
				refresh_all()
		)
		list_container.add_child(btn_daily_all)

	# Section 1: 7-Day Login Streak Card
	var login_card: PanelContainer = PanelContainer.new()
	login_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	login_card.theme_type_variation = &"CardRecommended" if can_login else &"CardUpgrade"
	list_container.add_child(login_card)

	var lbox: VBoxContainer = VBoxContainer.new()
	lbox.add_theme_constant_override("separation", 6)
	login_card.add_child(lbox)

	var lhdr: HBoxContainer = HBoxContainer.new()
	lhdr.add_theme_constant_override("separation", 6)
	lbox.add_child(lhdr)

	var ltitle: Label = Label.new()
	ltitle.text = Localization.tr_key("daily_login_title")
	ltitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ltitle.theme_type_variation = &"LabelTitle"
	ltitle.clip_text = true
	lhdr.add_child(ltitle)

	var lstreak: Label = Label.new()
	lstreak.text = Localization.tr_key("daily_login_progress", {"cur": completed_cycle, "max": 7})
	lstreak.theme_type_variation = &"LabelGoldValue"
	lhdr.add_child(lstreak)

	# Row 1: Days 1..4
	var row1: HBoxContainer = HBoxContainer.new()
	row1.add_theme_constant_override("separation", 4)
	lbox.add_child(row1)
	for idx: int in range(mini(4, daily_system.login_rewards.size())):
		row1.add_child(_make_day_tile(daily_system.login_rewards[idx], completed_cycle, next_day, can_login, 1.0))

	# Row 2: Days 5, 6, and wide Day 7 Jackpot
	var row2: HBoxContainer = HBoxContainer.new()
	row2.add_theme_constant_override("separation", 4)
	lbox.add_child(row2)
	for idx2: int in range(4, mini(7, daily_system.login_rewards.size())):
		var stretch: float = 2.0 if idx2 == 6 else 1.0
		row2.add_child(_make_day_tile(daily_system.login_rewards[idx2], completed_cycle, next_day, can_login, stretch))

	var btn_login: Button = Button.new()
	btn_login.custom_minimum_size = Vector2(0, 44)
	btn_login.focus_mode = Control.FOCUS_NONE
	UIFeedbackHelper.wire_tactile_button(btn_login, 14)
	if can_login:
		btn_login.text = Localization.tr_key("daily_login_claim_btn", {"day": next_day})
		btn_login.theme_type_variation = &"BtnGoldAd"
		btn_login.pressed.connect(func() -> void:
			var res: Dictionary = daily_system.claim_login_reward()
			if not res.is_empty():
				AudioManager.play_sfx("upgrade", 0.05)
				UIFeedbackHelper.trigger_haptic(24)
				refresh_all()
		)
	else:
		btn_login.text = Localization.tr_key("daily_login_claimed_today")
		btn_login.theme_type_variation = &"BtnBuyGray"
		btn_login.disabled = true
	lbox.add_child(btn_login)

	# Section 2: 3 Daily Quests Header + Reset Countdown
	var qhdr: HBoxContainer = HBoxContainer.new()
	qhdr.add_theme_constant_override("separation", 6)
	list_container.add_child(qhdr)

	var qtitle: Label = Label.new()
	qtitle.text = Localization.tr_key("daily_quests_title")
	qtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qtitle.theme_type_variation = &"LabelTitle"
	qhdr.add_child(qtitle)

	var sec_left: int = daily_system.get_seconds_until_reset()
	var hrs: int = sec_left / 3600
	var mins: int = (sec_left % 3600) / 60
	var qreset: Label = Label.new()
	qreset.text = Localization.tr_key("daily_reset_in", {"h": hrs, "m": mins})
	qreset.theme_type_variation = &"LabelMuted"
	qhdr.add_child(qreset)

	# 3 Daily Quest Cards
	for q_raw: Variant in GameState.daily_quests:
		if typeof(q_raw) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = q_raw as Dictionary
		var qid: String = str(q.get("id", ""))
		var cur_v: int = int(q.get("progress", 0))
		var tgt_v: int = maxi(1, int(q.get("target", 1)))
		var claimed: bool = bool(q.get("claimed", false))
		var can_claim: bool = (not claimed) and cur_v >= tgt_v
		var ratio: float = clampf(float(cur_v) / float(tgt_v), 0.0, 1.0)
		var rtype: String = str(q.get("reward_type", "badges"))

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
		name_lbl.text = Localization.tr_key(str(q.get("name_key", qid)))
		name_lbl.clip_text = true
		name_lbl.theme_type_variation = &"LabelTitle"
		info.add_child(name_lbl)

		var prog_lbl: Label = Label.new()
		var rew_str: String = daily_system.format_reward_text(q)
		prog_lbl.text = "%d / %d  (%s)" % [cur_v, tgt_v, rew_str]
		prog_lbl.theme_type_variation = &"LabelGoldValue" if rtype != "cash_minutes" else &"LabelGainGreen"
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
			btn.theme_type_variation = &"BtnGoldAd" if rtype != "cash_minutes" else &"BtnBuyGreen"
			btn.pressed.connect(func() -> void:
				if daily_system.claim_daily_quest(qid):
					AudioManager.play_sfx("upgrade", 0.06)
					UIFeedbackHelper.trigger_haptic(20)
					refresh_all()
			)
		else:
			btn.text = "%d%%" % int(roundf(ratio * 100.0))
			btn.theme_type_variation = &"BtnBuyGray"
			btn.disabled = true
		row.add_child(btn)


func _make_day_tile(entry: Dictionary, completed_cycle: int, next_day: int, can_login: bool, stretch_ratio: float) -> PanelContainer:
	var day_num: int = int(entry.get("day", 1))
	var is_claimed: bool = day_num <= completed_cycle
	var is_today: bool = can_login and day_num == next_day

	var tile: PanelContainer = PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.size_flags_stretch_ratio = stretch_ratio
	tile.custom_minimum_size = Vector2(0, 50)
	tile.theme_type_variation = &"CardRecommended" if is_today else &"CardUpgrade"
	if is_claimed:
		tile.modulate = Color(0.75, 0.85, 0.78, 0.82)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 1)
	tile.add_child(vb)

	var dlbl: Label = Label.new()
	dlbl.text = Localization.tr_key("daily_day_short", {"n": day_num}) + (" [OK]" if is_claimed else "")
	dlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dlbl.theme_type_variation = &"LabelGoldValue" if (is_today or day_num == 7) else &"LabelMuted"
	dlbl.clip_text = true
	vb.add_child(dlbl)

	var rlbl: Label = Label.new()
	rlbl.text = daily_system.format_reward_text(entry)
	rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rlbl.theme_type_variation = &"LabelGainGreen" if not is_claimed else &"LabelBody"
	rlbl.clip_text = true
	vb.add_child(rlbl)

	return tile
