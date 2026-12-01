class_name PrestigePanel
extends PanelContainer
## Unified Art Bible "Đế Chế / Mở Rộng Thương Hiệu" slide-up sheet with 2 tabs:
##   1. "Thương Hiệu": Prestige reset + 3-branch Gold Badge Skill Tree
##   2. "Hợp Đồng B2B": Endgame Bulk Fuel Supply Contracts (unlocks at 5/5 branches)
##      for City Taxi Fleet, National Container Fleet & International Airline -> Gold Badges & Hall-of-Fame Ranks!

signal close_requested()

var prestige_system: PrestigeSystem = null
var b2b_system: B2BContractSystem = null
var _confirming: bool = false
var _active_tab: String = "brand" # "brand" | "b2b" | "skins"
var _b2b_tick_accum: float = 0.0

var _tab_row: HBoxContainer = null
var _btn_tab_brand: Button = null
var _btn_tab_b2b: Button = null
var _btn_tab_skins: Button = null
var _b2b_container: VBoxContainer = null
var _skins_container: VBoxContainer = null

@onready var main_vbox: VBoxContainer = $VBox
@onready var handle_area: Control = $VBox/HandleArea
@onready var title_label: Label = $VBox/HeaderRow/TitleLabel
@onready var btn_close: Button = $VBox/HeaderRow/BtnClose
@onready var content_vbox: VBoxContainer = $VBox/Scroll/ContentVBox
@onready var summary_card: PanelContainer = $VBox/Scroll/ContentVBox/SummaryCard
@onready var summary_label: Label = $VBox/Scroll/ContentVBox/SummaryCard/SummaryVBox/SummaryLabel
@onready var warn_label: Label = $VBox/Scroll/ContentVBox/SummaryCard/SummaryVBox/WarnLabel
@onready var btn_prestige: Button = $VBox/Scroll/ContentVBox/SummaryCard/SummaryVBox/PrestigeBtnRow/BtnPrestige
@onready var btn_cancel_confirm: Button = $VBox/Scroll/ContentVBox/SummaryCard/SummaryVBox/PrestigeBtnRow/BtnCancelConfirm
@onready var skills_header: Label = $VBox/Scroll/ContentVBox/SkillsHeader
@onready var branches_container: VBoxContainer = $VBox/Scroll/ContentVBox/BranchesContainer


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	for b: Button in [btn_close, btn_prestige, btn_cancel_confirm]:
		UIFeedbackHelper.wire_tactile_button(b, 12)
	UIFeedbackHelper.wire_swipe_to_close(handle_area, self, func() -> void:
		_confirming = false
		close_requested.emit()
	)

	btn_close.pressed.connect(func() -> void:
		_confirming = false
		AudioManager.play_sfx("click", 0.05)
		close_requested.emit()
	)
	btn_prestige.pressed.connect(_on_prestige_pressed)
	btn_cancel_confirm.pressed.connect(func() -> void:
		_confirming = false
		AudioManager.play_sfx("click", 0.05)
		refresh_all()
	)

	_build_tab_bar_and_b2b_container()

	EventBus.badges_changed.connect(func(_b: int, _d: int) -> void:
		if visible:
			refresh_all()
	)
	EventBus.money_changed.connect(func(_n: float, _d: float) -> void:
		if visible and _active_tab == "b2b":
			_rebuild_b2b_tab()
	)
	EventBus.prestige_completed.connect(func(_e: int, _t: int) -> void:
		_confirming = false
		refresh_all()
	)
	EventBus.prestige_skill_purchased.connect(func(_sid: String, _lvl: int) -> void:
		if visible:
			refresh_all()
	)
	EventBus.branch_unlocked.connect(func(_bid: String, _c: float) -> void:
		if visible:
			refresh_all()
	)
	EventBus.b2b_contract_signed.connect(func(_cid: String, _t: int, _c: float) -> void:
		if visible:
			refresh_all()
	)
	EventBus.b2b_contract_ready.connect(func(_cid: String, _t: int) -> void:
		if visible:
			refresh_all()
	)
	EventBus.b2b_contract_claimed.connect(func(_cid: String, _t: int, _b: int, _l: float) -> void:
		if visible:
			refresh_all()
	)
	EventBus.cosmetic_updated.connect(func(_cat: String, _sid: String) -> void:
		if visible:
			refresh_all()
	)
	EventBus.language_changed.connect(func(_l: String) -> void:
		if visible:
			refresh_all()
	)


func _build_tab_bar_and_b2b_container() -> void:
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", 8)
	main_vbox.add_child(_tab_row)
	main_vbox.move_child(_tab_row, 2) # Directly below HeaderRow, above Scroll

	_btn_tab_brand = Button.new()
	_btn_tab_brand.custom_minimum_size = Vector2(0, 40)
	_btn_tab_brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_tab_brand.focus_mode = Control.FOCUS_NONE
	UIFeedbackHelper.wire_tactile_button(_btn_tab_brand, 10)
	_btn_tab_brand.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		set_tab("brand")
	)
	_tab_row.add_child(_btn_tab_brand)

	_btn_tab_b2b = Button.new()
	_btn_tab_b2b.custom_minimum_size = Vector2(0, 40)
	_btn_tab_b2b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_tab_b2b.focus_mode = Control.FOCUS_NONE
	UIFeedbackHelper.wire_tactile_button(_btn_tab_b2b, 10)
	_btn_tab_b2b.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		set_tab("b2b")
	)
	_tab_row.add_child(_btn_tab_b2b)

	_btn_tab_skins = Button.new()
	_btn_tab_skins.custom_minimum_size = Vector2(0, 40)
	_btn_tab_skins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_tab_skins.focus_mode = Control.FOCUS_NONE
	UIFeedbackHelper.wire_tactile_button(_btn_tab_skins, 10)
	_btn_tab_skins.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		set_tab("skins")
	)
	_tab_row.add_child(_btn_tab_skins)

	_b2b_container = VBoxContainer.new()
	_b2b_container.add_theme_constant_override("separation", 8)
	_b2b_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_b2b_container.visible = false
	content_vbox.add_child(_b2b_container)

	_skins_container = VBoxContainer.new()
	_skins_container.add_theme_constant_override("separation", 8)
	_skins_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skins_container.visible = false
	content_vbox.add_child(_skins_container)


func bind_system(ps: PrestigeSystem, b2b: B2BContractSystem = null) -> void:
	prestige_system = ps
	b2b_system = b2b
	refresh_all()


func set_tab(tab_id: String) -> void:
	if tab_id == "b2b":
		_active_tab = "b2b"
	elif tab_id == "skins":
		_active_tab = "skins"
	else:
		_active_tab = "brand"
	_confirming = false
	refresh_all()


func _process(delta: float) -> void:
	if not visible or _active_tab != "b2b" or b2b_system == null:
		return
	if GameState != null and not GameState.b2b_active.is_empty():
		_b2b_tick_accum += delta
		if _b2b_tick_accum >= 0.25:
			_b2b_tick_accum = 0.0
			_rebuild_b2b_tab()


func refresh_all() -> void:
	if prestige_system == null:
		return
	title_label.text = "%s (%d HH)" % [Localization.tr_key("prestige_title"), GameState.gold_badges]

	# Update 3-tab toggle labels & highlight styles
	if is_instance_valid(_btn_tab_brand) and is_instance_valid(_btn_tab_b2b) and is_instance_valid(_btn_tab_skins):
		_btn_tab_brand.text = Localization.tr_key("empire_tab_brand")
		var ready_n: int = b2b_system.count_claimable() if b2b_system != null else 0
		var b2b_lbl: String = Localization.tr_key("empire_tab_b2b")
		if ready_n > 0:
			b2b_lbl += " (%d!)" % ready_n
		_btn_tab_b2b.text = b2b_lbl
		_btn_tab_skins.text = Localization.tr_key("empire_tab_skins")
		_btn_tab_brand.theme_type_variation = &"BtnGoldAd" if _active_tab == "brand" else &"BtnNavBlue"
		_btn_tab_b2b.theme_type_variation = &"BtnGoldAd" if _active_tab == "b2b" else &"BtnNavBlue"
		_btn_tab_skins.theme_type_variation = &"BtnGoldAd" if _active_tab == "skins" else &"BtnNavBlue"

	var show_brand: bool = (_active_tab == "brand")
	var show_b2b: bool = (_active_tab == "b2b")
	var show_skins: bool = (_active_tab == "skins")
	summary_card.visible = show_brand
	skills_header.visible = show_brand
	branches_container.visible = show_brand
	if is_instance_valid(_b2b_container):
		_b2b_container.visible = show_b2b
	if is_instance_valid(_skins_container):
		_skins_container.visible = show_skins

	if show_brand:
		_refresh_brand_tab()
	elif show_b2b:
		_rebuild_b2b_tab()
	else:
		_rebuild_skins_tab()


func _refresh_brand_tab() -> void:
	warn_label.text = Localization.tr_key("prestige_warn")
	skills_header.text = Localization.tr_key("prestige_skills_title")

	var preview: Dictionary = prestige_system.get_prestige_preview()
	var unlocked: bool = bool(preview.get("unlocked", false))
	var badges_earn: int = int(preview.get("badges_to_earn", 0))
	var cur_pct: int = int(preview.get("current_bonus_pct", 0))
	var after_pct: int = int(preview.get("after_bonus_pct", 0))

	if not unlocked:
		summary_label.text = Localization.tr_key("prestige_locked", {
			"req": NumberFormatter.format_currency(float(preview.get("threshold", 1000000.0))),
			"cur": NumberFormatter.format_currency(float(preview.get("run_revenue", 0.0)))
		}) + "\n" + Localization.tr_key("prestige_bonus_now", {"now": cur_pct})
		btn_prestige.disabled = true
		btn_prestige.theme_type_variation = &"BtnBuyGray"
		btn_prestige.text = Localization.tr_key("prestige_btn")
		btn_cancel_confirm.visible = false
	else:
		summary_label.text = "%s\n%s → %s" % [
			Localization.tr_key("prestige_will_earn", {"badges": badges_earn}),
			Localization.tr_key("prestige_bonus_now", {"now": cur_pct}),
			Localization.tr_key("prestige_bonus_after", {"after": after_pct})
		]
		btn_prestige.disabled = false
		if _confirming:
			btn_prestige.text = Localization.tr_key("btn_confirm")
			btn_prestige.theme_type_variation = &"BtnDangerRed"
			btn_cancel_confirm.text = Localization.tr_key("btn_cancel")
			btn_cancel_confirm.visible = true
		else:
			btn_prestige.text = Localization.tr_key("prestige_btn")
			btn_prestige.theme_type_variation = &"BtnGoldAd"
			btn_cancel_confirm.visible = false

	_rebuild_skill_tree()


func _rebuild_b2b_tab() -> void:
	if not is_instance_valid(_b2b_container) or b2b_system == null:
		return
	for ch: Node in _b2b_container.get_children():
		ch.queue_free()

	var unlocked: bool = b2b_system.is_unlocked()
	var req_branches: int = EconomyManager.get_b2b_unlock_branches_required()
	var cur_branches: int = GameState.get_unlocked_branch_count()

	# 1. Persistent Hall-of-Fame Records & Empire Rank Card
	var mile: Dictionary = EconomyManager.get_b2b_milestone_info()
	var rank_name: String = Localization.tr_key(str(mile.get("name_key", "b2b_rank_0")))
	var rank_bonus_pct: int = int(roundf(float(mile.get("income_bonus", 0.0)) * 100.0))
	var next_c: int = int(mile.get("next_contracts", -1))

	var rec_card: PanelContainer = PanelContainer.new()
	rec_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_card.theme_type_variation = &"CardRecommended" if unlocked else &"CardUpgrade"
	_b2b_container.add_child(rec_card)

	var rec_v: VBoxContainer = VBoxContainer.new()
	rec_v.add_theme_constant_override("separation", 4)
	rec_card.add_child(rec_v)

	var rank_lbl: Label = Label.new()
	rank_lbl.theme_type_variation = &"LabelGoldValue"
	rank_lbl.text = Localization.tr_key("b2b_rank_header", {
		"rank": rank_name,
		"pct": rank_bonus_pct
	})
	rank_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rec_v.add_child(rank_lbl)

	var stats_lbl: Label = Label.new()
	stats_lbl.theme_type_variation = &"LabelBody"
	stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_lbl.text = Localization.tr_key("b2b_records_summary", {
		"cnt": GameState.b2b_total_contracts,
		"liters": NumberFormatter.format_number(GameState.b2b_total_liters),
		"badges": GameState.b2b_total_badges
	})
	rec_v.add_child(stats_lbl)

	if not unlocked:
		var lock_lbl: Label = Label.new()
		lock_lbl.theme_type_variation = &"LabelMuted"
		lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lock_lbl.text = Localization.tr_key("b2b_locked_notice", {
			"cur": cur_branches,
			"req": req_branches
		})
		rec_v.add_child(lock_lbl)
	elif next_c > 0:
		var nxt_lbl: Label = Label.new()
		nxt_lbl.theme_type_variation = &"LabelGainGreen"
		nxt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nxt_lbl.text = Localization.tr_key("b2b_next_rank_hint", {
			"cur": GameState.b2b_total_contracts,
			"req": next_c,
			"name": Localization.tr_key(str(mile.get("next_name_key", "")))
		})
		rec_v.add_child(nxt_lbl)

	# 2. Three Iconic B2B Contract Cards (Taxi Fleet / Container Fleet / International Airline)
	for cid: String in b2b_system.get_contract_ids():
		var snap: Dictionary = b2b_system.get_contract_snapshot(cid)
		if snap.is_empty():
			continue
		var cdef: Dictionary = snap["def"] as Dictionary
		var is_active: bool = bool(snap["is_active"])
		var is_ready: bool = bool(snap["is_ready"])
		var can_sign: bool = bool(snap["can_sign"])
		var can_rush: bool = bool(snap["can_rush"])
		var tier: int = int(snap["tier"])
		var liters: float = float(snap["liters"])
		var badges: int = int(snap["badges"])
		var cost: float = float(snap["cost"])
		var rush_cost: float = float(snap["rush_cost"])

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.theme_type_variation = &"CardRecommended" if (is_ready or can_sign) else &"CardUpgrade"
		_b2b_container.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		# Header row: Icon + Name + Tier / Record tag
		var top_h: HBoxContainer = HBoxContainer.new()
		top_h.add_theme_constant_override("separation", 8)
		top_h.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_child(top_h)

		var ic: TextureRect = TextureRect.new()
		ic.custom_minimum_size = Vector2(30, 30)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var ic_path: String = "res://assets/sprites/ui/%s.png" % str(cdef.get("icon", "ui_icon_badge_0"))
		if ResourceLoader.exists(ic_path):
			ic.texture = load(ic_path) as Texture2D
		top_h.add_child(ic)

		var info_v: VBoxContainer = VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 2)
		top_h.add_child(info_v)

		var name_row: HBoxContainer = HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 6)
		info_v.add_child(name_row)

		var n_lbl: Label = Label.new()
		n_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n_lbl.clip_text = true
		n_lbl.theme_type_variation = &"LabelTitle"
		n_lbl.text = Localization.tr_key(str(cdef.get("name_key", cid)))
		name_row.add_child(n_lbl)

		var t_lbl: Label = Label.new()
		t_lbl.theme_type_variation = &"LabelGoldValue"
		t_lbl.text = Localization.tr_key("b2b_tier_tag", {"tier": tier})
		name_row.add_child(t_lbl)

		var d_lbl: Label = Label.new()
		d_lbl.theme_type_variation = &"LabelMuted"
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.text = Localization.tr_key(str(cdef.get("desc_key", "")), {
			"fuel": Localization.tr_key(str(cdef.get("fuel_key", "fuel_type_ron95"))),
			"liters": NumberFormatter.format_number(liters),
			"badges": badges
		})
		info_v.add_child(d_lbl)

		# Live Delivery Progress Bar when contract is active
		if is_active:
			var prog_lbl: Label = Label.new()
			prog_lbl.theme_type_variation = &"LabelGainGreen" if is_ready else &"LabelBody"
			if is_ready:
				prog_lbl.text = Localization.tr_key("b2b_status_ready", {
					"liters": NumberFormatter.format_number(liters),
					"badges": badges
				})
			else:
				prog_lbl.text = Localization.tr_key("b2b_status_delivering", {
					"cur": NumberFormatter.format_number(float(snap["delivered_liters"])),
					"max": NumberFormatter.format_number(liters),
					"sec": int(ceilf(float(snap["remaining"])))
				})
			cv.add_child(prog_lbl)

			var pb: ProgressBar = ProgressBar.new()
			pb.custom_minimum_size = Vector2(0, 12)
			pb.min_value = 0.0
			pb.max_value = 100.0
			pb.value = float(snap["progress"]) * 100.0
			pb.show_percentage = false
			cv.add_child(pb)

		# Action Row: Sign / Rush / Claim Gold Badges
		var btn_row: HBoxContainer = HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 8)
		cv.add_child(btn_row)

		var main_btn: Button = Button.new()
		main_btn.custom_minimum_size = Vector2(0, 44)
		main_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		main_btn.focus_mode = Control.FOCUS_NONE
		UIFeedbackHelper.wire_tactile_button(main_btn, 12)

		if not unlocked:
			main_btn.text = Localization.tr_key("b2b_btn_locked", {"cur": cur_branches, "req": req_branches})
			main_btn.theme_type_variation = &"BtnBuyGray"
			main_btn.disabled = true
		elif is_ready:
			main_btn.text = Localization.tr_key("b2b_btn_claim", {"badges": badges})
			main_btn.theme_type_variation = &"BtnGoldAd"
			main_btn.disabled = false
			main_btn.pressed.connect(func() -> void:
				b2b_system.claim_contract(cid)
				refresh_all()
			)
		elif is_active:
			main_btn.text = Localization.tr_key("b2b_btn_rush", {"cost": NumberFormatter.format_currency(rush_cost)})
			main_btn.theme_type_variation = &"BtnNavBlue" if can_rush else &"BtnBuyGray"
			main_btn.disabled = not can_rush
			main_btn.pressed.connect(func() -> void:
				b2b_system.rush_contract(cid)
				refresh_all()
			)
		else:
			if can_sign:
				main_btn.text = Localization.tr_key("b2b_btn_sign", {
					"cost": NumberFormatter.format_currency(cost),
					"badges": badges
				})
				main_btn.theme_type_variation = &"BtnBuyGreen"
				main_btn.disabled = false
				main_btn.pressed.connect(func() -> void:
					b2b_system.sign_contract(cid)
					refresh_all()
				)
			else:
				main_btn.text = Localization.tr_key("card_missing_btn", {
					"cost": NumberFormatter.format_currency(maxf(1.0, cost - GameState.money))
				}).replace("\n", " ")
				main_btn.theme_type_variation = &"BtnBuyGray"
				main_btn.disabled = true
		btn_row.add_child(main_btn)


func _rebuild_skins_tab() -> void:
	if not is_instance_valid(_skins_container) or EconomyManager == null:
		return
	for ch: Node in _skins_container.get_children():
		ch.queue_free()

	var sum_card: PanelContainer = PanelContainer.new()
	sum_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum_card.theme_type_variation = &"CardRecommended"
	_skins_container.add_child(sum_card)

	var sum_lbl: Label = Label.new()
	sum_lbl.theme_type_variation = &"LabelGoldValue"
	sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum_lbl.text = Localization.tr_key("skin_shop_summary", {
		"badges": GameState.gold_badges,
		"inc": int(roundf(EconomyManager.get_cosmetic_income_bonus() * 100.0)),
		"tip": int(roundf(EconomyManager.get_cosmetic_tip_bonus() * 100.0))
	})
	sum_card.add_child(sum_lbl)

	var sections: Array[Dictionary] = [
		{"cat": "monument", "title_key": "skin_cat_monument"},
		{"cat": "roof", "title_key": "skin_cat_roof"},
		{"cat": "uniform", "title_key": "skin_cat_uniform"}
	]
	for sec: Dictionary in sections:
		var cat: String = str(sec["cat"])
		var s_hdr: Label = Label.new()
		s_hdr.theme_type_variation = &"LabelGoldValue"
		s_hdr.text = "• " + Localization.tr_key(str(sec["title_key"]))
		_skins_container.add_child(s_hdr)

		for sid: String in EconomyManager.get_cosmetic_ids(cat):
			var def: Dictionary = EconomyManager.get_cosmetic_def(sid)
			var owned: bool = EconomyManager.is_cosmetic_owned(sid)
			var equipped: bool = EconomyManager.is_cosmetic_equipped(sid)
			var cost: int = int(def.get("badge_cost", 0))
			var can_buy: bool = (not owned) and (GameState.gold_badges >= cost)

			var card: PanelContainer = PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.theme_type_variation = &"CardRecommended" if (equipped or can_buy) else &"CardUpgrade"
			_skins_container.add_child(card)

			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			card.add_child(row)

			var swatch: ColorRect = ColorRect.new()
			swatch.custom_minimum_size = Vector2(26, 26)
			swatch.color = Color(str(def.get("accent", "#ffba38")))
			row.add_child(swatch)

			var info: VBoxContainer = VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_theme_constant_override("separation", 2)
			row.add_child(info)

			var n_lbl: Label = Label.new()
			n_lbl.theme_type_variation = &"LabelTitle"
			n_lbl.clip_text = true
			n_lbl.text = Localization.tr_key(str(def.get("name_key", sid)))
			info.add_child(n_lbl)

			var d_lbl: Label = Label.new()
			d_lbl.theme_type_variation = &"LabelMuted"
			d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d_lbl.text = Localization.tr_key(str(def.get("desc_key", "")))
			info.add_child(d_lbl)

			var btn: Button = Button.new()
			btn.custom_minimum_size = Vector2(96, 44)
			btn.focus_mode = Control.FOCUS_NONE
			UIFeedbackHelper.wire_tactile_button(btn, 12)
			if owned:
				if equipped:
					btn.text = Localization.tr_key("skin_btn_hide" if cat == "monument" else "skin_btn_equipped")
					btn.theme_type_variation = &"BtnNavDark" if cat == "monument" else &"BtnBuyGray"
					btn.disabled = (cat != "monument")
				else:
					btn.text = Localization.tr_key("skin_btn_place" if cat == "monument" else "skin_btn_equip")
					btn.theme_type_variation = &"BtnBuyGreen"
					btn.disabled = false
			else:
				btn.text = "%d HH" % cost
				btn.theme_type_variation = &"BtnGoldAd" if can_buy else &"BtnBuyGray"
				btn.disabled = not can_buy
			btn.pressed.connect(func() -> void:
				if EconomyManager.buy_or_equip_cosmetic(sid):
					refresh_all()
			)
			row.add_child(btn)


func _rebuild_skill_tree() -> void:
	for child: Node in branches_container.get_children():
		child.queue_free()

	for br: Dictionary in EconomyManager.skill_branches:
		var br_box: VBoxContainer = VBoxContainer.new()
		br_box.add_theme_constant_override("separation", 6)
		branches_container.add_child(br_box)

		var br_title: Label = Label.new()
		br_title.text = "• %s" % Localization.tr_key(str(br.get("name_key", br.get("id", ""))))
		br_title.theme_type_variation = &"LabelGoldValue"
		br_box.add_child(br_title)

		var nodes: Array = br.get("nodes", []) as Array
		for nd_raw: Variant in nodes:
			if typeof(nd_raw) != TYPE_DICTIONARY:
				continue
			var nd: Dictionary = nd_raw as Dictionary
			var sid: String = str(nd.get("id", ""))
			var cur_lvl: int = GameState.get_skill_level(sid)
			var max_lvl: int = int(nd.get("max_level", 1))
			var check: Dictionary = prestige_system.can_buy_skill(sid)
			var cost: int = prestige_system.get_skill_cost(sid)
			var can_buy: bool = bool(check.get("ok", false))

			var card: PanelContainer = PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.theme_type_variation = &"CardRecommended" if can_buy else &"CardUpgrade"
			br_box.add_child(card)

			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			card.add_child(row)

			var info: VBoxContainer = VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_theme_constant_override("separation", 2)
			row.add_child(info)

			var n_lbl: Label = Label.new()
			n_lbl.text = "%s (%d/%d)" % [Localization.tr_key(str(nd.get("name_key", sid))), cur_lvl, max_lvl]
			n_lbl.clip_text = true
			n_lbl.theme_type_variation = &"LabelTitle"
			info.add_child(n_lbl)

			var d_lbl: Label = Label.new()
			d_lbl.text = Localization.tr_key(str(nd.get("desc_key", "")))
			d_lbl.theme_type_variation = &"LabelMuted"
			d_lbl.clip_text = true
			info.add_child(d_lbl)

			var btn: Button = Button.new()
			btn.custom_minimum_size = Vector2(78, 44)
			btn.focus_mode = Control.FOCUS_NONE
			UIFeedbackHelper.wire_tactile_button(btn, 12)
			if cur_lvl >= max_lvl:
				btn.text = Localization.tr_key("btn_maxed")
				btn.theme_type_variation = &"BtnBuyGray"
				btn.disabled = true
			else:
				btn.text = "%d HH" % cost
				btn.disabled = not can_buy
				btn.theme_type_variation = &"BtnGoldAd" if can_buy else &"BtnBuyGray"
				btn.pressed.connect(func() -> void:
					if prestige_system.buy_skill(sid):
						AudioManager.play_sfx("upgrade", 0.06)
						refresh_all()
				)
			row.add_child(btn)


func _on_prestige_pressed() -> void:
	if prestige_system == null or not prestige_system.can_prestige():
		return
	if not _confirming:
		_confirming = true
		AudioManager.play_sfx("click", 0.05)
		refresh_all()
		return
	var earned: int = prestige_system.execute_prestige()
	_confirming = false
	if earned > 0:
		refresh_all()
		close_requested.emit()
