class_name RivalPanel
extends PanelContainer
## Art Bible slide-up Competitor & Market Share control sheet:
## - Live Market Share bar with 25% safety floor marker
## - 4-factor weighted comparison (Price / Service / Brand / Queue)
## - Player price tuning (-15%..+15%), timed -10%/-20% promotions,
##   shortcut to long-term upgrades, and Stage 4+ Rival Buyout!

signal close_requested()
signal open_upgrades_requested()

var rival_system: RivalSystem = null
var _refresh_accum: float = 0.0

@onready var handle_area: Control = $VBox/HandleArea
@onready var title_label: Label = $VBox/HeaderRow/TitleCol/TitleLabel
@onready var sub_label: Label = $VBox/HeaderRow/TitleCol/SubLabel
@onready var btn_close: Button = $VBox/HeaderRow/BtnClose
@onready var telegraph_card: PanelContainer = $VBox/Scroll/ContentVBox/TelegraphCard
@onready var telegraph_label: Label = $VBox/Scroll/ContentVBox/TelegraphCard/TelegraphLabel
@onready var share_summary_label: Label = $VBox/Scroll/ContentVBox/ShareCard/ShareVBox/ShareSummaryLabel
@onready var rival_fill: ColorRect = $VBox/Scroll/ContentVBox/ShareCard/ShareVBox/ShareBarTrack/RivalFill
@onready var player_fill: ColorRect = $VBox/Scroll/ContentVBox/ShareCard/ShareVBox/ShareBarTrack/PlayerFill
@onready var floor_note_label: Label = $VBox/Scroll/ContentVBox/ShareCard/ShareVBox/FloorNoteLabel
@onready var compare_card: PanelContainer = $VBox/Scroll/ContentVBox/CompareCard
@onready var compare_vbox: VBoxContainer = $VBox/Scroll/ContentVBox/CompareCard/CompareVBox
@onready var price_card: PanelContainer = $VBox/Scroll/ContentVBox/PriceCard
@onready var price_title: Label = $VBox/Scroll/ContentVBox/PriceCard/PriceVBox/PriceTitle
@onready var price_value_label: Label = $VBox/Scroll/ContentVBox/PriceCard/PriceVBox/PriceValueLabel
@onready var price_slider: HSlider = $VBox/Scroll/ContentVBox/PriceCard/PriceVBox/PriceSlider
@onready var btn_minus5: Button = $VBox/Scroll/ContentVBox/PriceCard/PriceVBox/PriceBtnRow/BtnMinus5
@onready var btn_reset_price: Button = $VBox/Scroll/ContentVBox/PriceCard/PriceVBox/PriceBtnRow/BtnResetPrice
@onready var btn_plus5: Button = $VBox/Scroll/ContentVBox/PriceCard/PriceVBox/PriceBtnRow/BtnPlus5
@onready var promo_card: PanelContainer = $VBox/Scroll/ContentVBox/PromoCard
@onready var promo_title: Label = $VBox/Scroll/ContentVBox/PromoCard/PromoVBox/PromoTitle
@onready var btn_promo10: Button = $VBox/Scroll/ContentVBox/PromoCard/PromoVBox/PromoBtnRow/BtnPromo10
@onready var btn_promo20: Button = $VBox/Scroll/ContentVBox/PromoCard/PromoVBox/PromoBtnRow/BtnPromo20
@onready var btn_upgrade_long: Button = $VBox/Scroll/ContentVBox/ActionsVBox/BtnUpgradeLongTerm
@onready var btn_buyout: Button = $VBox/Scroll/ContentVBox/ActionsVBox/BtnBuyout


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	for b: Button in [btn_close, btn_minus5, btn_reset_price, btn_plus5, btn_promo10, btn_promo20, btn_upgrade_long, btn_buyout]:
		UIFeedbackHelper.wire_tactile_button(b, 12)
	UIFeedbackHelper.wire_swipe_to_close(handle_area, self, func() -> void: close_requested.emit())

	btn_close.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		close_requested.emit()
	)
	price_slider.value_changed.connect(func(v: float) -> void:
		if rival_system != null:
			rival_system.set_player_price_offset(v / 100.0)
			refresh_all()
	)
	btn_minus5.pressed.connect(func() -> void:
		if rival_system != null:
			AudioManager.play_sfx("click", 0.05)
			rival_system.set_player_price_offset(GameState.player_price_offset - 0.05)
			refresh_all()
	)
	btn_reset_price.pressed.connect(func() -> void:
		if rival_system != null:
			AudioManager.play_sfx("click", 0.05)
			rival_system.set_player_price_offset(0.0)
			refresh_all()
	)
	btn_plus5.pressed.connect(func() -> void:
		if rival_system != null:
			AudioManager.play_sfx("click", 0.05)
			rival_system.set_player_price_offset(GameState.player_price_offset + 0.05)
			refresh_all()
	)
	btn_promo10.pressed.connect(func() -> void:
		if rival_system != null and rival_system.activate_promotion("promo_10"):
			refresh_all()
	)
	btn_promo20.pressed.connect(func() -> void:
		if rival_system != null and rival_system.activate_promotion("promo_20"):
			refresh_all()
	)
	btn_upgrade_long.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		open_upgrades_requested.emit()
	)
	btn_buyout.pressed.connect(func() -> void:
		if rival_system != null and rival_system.buyout_rival():
			refresh_all()
	)

	EventBus.rival_state_changed.connect(func(_b: String, _s: float) -> void:
		if visible:
			refresh_all()
	)
	EventBus.rival_bought_out.connect(func(_b: String, _n: String) -> void:
		if visible:
			refresh_all()
	)
	EventBus.money_changed.connect(func(_n: float, _d: float) -> void:
		if visible:
			refresh_all()
	)
	EventBus.language_changed.connect(func(_l: String) -> void:
		if visible:
			refresh_all()
	)


func bind_system(rs: RivalSystem) -> void:
	rival_system = rs
	refresh_all()


func _process(delta: float) -> void:
	if not visible:
		return
	_refresh_accum += delta
	if _refresh_accum >= 0.45:
		_refresh_accum = 0.0
		refresh_all()


func refresh_all() -> void:
	if EconomyManager == null or GameState == null:
		return
	var snap: Dictionary = EconomyManager.get_competition_snapshot()
	var rdef: Dictionary = snap.get("rival_def", {}) as Dictionary
	var st: Dictionary = snap.get("rival_state", {}) as Dictionary
	var weights: Dictionary = snap.get("weights", {}) as Dictionary
	var rname: String = str(rdef.get("name", "Tân Phát Oil"))
	var pers_id: String = str(rdef.get("personality", "gentle"))
	var pers_def: Dictionary = EconomyManager.get_rival_personality_def(pers_id)
	var pers_name: String = Localization.tr_key(str(pers_def.get("name_key", "rival_pers_gentle")))
	var trait_txt: String = Localization.tr_key(str(rdef.get("district_trait_key", "rival_trait_balanced")))

	var is_unlocked: bool = bool(snap.get("is_unlocked", false))
	var bought_out: bool = bool(snap.get("is_bought_out", false))

	title_label.text = "%s — %s" % [Localization.tr_key("rival_panel_title"), rname]
	sub_label.text = "%s • %s" % [pers_name, trait_txt]

	# 1. Telegraph alert card (15s advance warning)
	var pending: String = str(st.get("pending_action", ""))
	if not bought_out and is_unlocked and not pending.is_empty():
		telegraph_card.visible = true
		var sec_i: int = maxi(1, int(ceilf(float(st.get("telegraph_remaining", 15.0)))))
		telegraph_label.text = "! " + Localization.tr_key("rival_telegraph_%s" % pending, {"name": rname, "sec": sec_i})
	else:
		telegraph_card.visible = false

	# 2. Share Bar
	var p_share: float = float(snap.get("player_share", 1.0))
	var p_pct: int = int(roundf(p_share * 100.0))
	var r_pct: int = 100 - p_pct
	rival_fill.color = Color(str(rdef.get("primary_color", "#d93b3b")))
	player_fill.anchor_right = clampf(p_share, 0.0, 1.0)
	player_fill.offset_right = 0.0

	if not is_unlocked:
		share_summary_label.text = Localization.tr_key("rival_inactive_notice")
		floor_note_label.text = Localization.tr_key("rival_share_floor_note")
	elif bought_out:
		share_summary_label.text = Localization.tr_key("rival_buyout_done_title", {"name": rname})
		floor_note_label.text = Localization.tr_key("rival_buyout_done_desc")
	else:
		share_summary_label.text = Localization.tr_key("rival_share_summary", {"you": p_pct, "name": rname, "rival": r_pct})
		floor_note_label.text = Localization.tr_key("rival_share_floor_note")

	# 3. 4-Factor Comparison Grid
	compare_card.visible = is_unlocked and not bought_out
	if compare_card.visible:
		_rebuild_compare_rows(snap, weights)

	# 4. Price Tuning Card (±15%)
	price_title.text = Localization.tr_key("rival_price_title")
	var off_pct: int = int(roundf(GameState.player_price_offset * 100.0))
	var off_str: String = ("+%d%%" % off_pct) if off_pct > 0 else ("%d%%" % off_pct)
	price_value_label.text = Localization.tr_key("rival_price_value", {
		"sell": "%.2f" % float(snap.get("player_price", 5.0)),
		"offset": off_str,
		"base": "%.2f" % float(snap.get("market_price", 5.0))
	})
	price_slider.set_value_no_signal(float(off_pct))

	# 5. Promotions Card (-10% 2m / -20% 5m)
	promo_title.text = Localization.tr_key("rival_promo_title")
	_update_promo_button(btn_promo10, "promo_10")
	_update_promo_button(btn_promo20, "promo_20")

	# 6. Action Buttons (Long-term Upgrade + Stage 4+ Buyout)
	btn_upgrade_long.text = Localization.tr_key("rival_btn_upgrade_longterm")
	if bought_out:
		btn_buyout.visible = false
	elif not is_unlocked:
		btn_buyout.visible = false
	else:
		btn_buyout.visible = true
		var can_stage: bool = bool(snap.get("can_buyout_stage", false))
		var cost: float = float(snap.get("buyout_cost", 45000.0))
		if not can_stage:
			btn_buyout.text = Localization.tr_key("rival_btn_buyout_locked")
			btn_buyout.theme_type_variation = &"BtnBuyGray"
			btn_buyout.disabled = true
		elif GameState.money + 0.0001 >= cost:
			btn_buyout.text = Localization.tr_key("rival_btn_buyout", {"name": rname, "cost": NumberFormatter.format_currency(cost)})
			btn_buyout.theme_type_variation = &"BtnBuyGreen"
			btn_buyout.disabled = false
		else:
			btn_buyout.text = Localization.tr_key("card_missing_btn", {"cost": NumberFormatter.format_currency(cost - GameState.money)}).replace("\n", " ") + " (" + rname + ")"
			btn_buyout.theme_type_variation = &"BtnBuyGray"
			btn_buyout.disabled = true


func _rebuild_compare_rows(snap: Dictionary, weights: Dictionary) -> void:
	for child: Node in compare_vbox.get_children():
		child.queue_free()

	# Header row
	_add_compare_row("", Localization.tr_key("rival_col_you"), Localization.tr_key("rival_col_rival"), true)

	var wp: int = int(roundf(float(weights.get("price", 0.35)) * 100.0))
	var ws: int = int(roundf(float(weights.get("service", 0.25)) * 100.0))
	var wb: int = int(roundf(float(weights.get("brand", 0.20)) * 100.0))
	var ww: int = int(roundf(float(weights.get("wait", 0.20)) * 100.0))

	var p_price: float = float(snap.get("player_price", 5.0))
	var r_price: float = float(snap.get("rival_price", 5.0))
	_add_compare_row(
		Localization.tr_key("rival_metric_price", {"w": wp}),
		"$%.2f" % p_price,
		"$%.2f" % r_price,
		false,
		p_price <= r_price
	)

	var p_svc: float = float(snap.get("player_service", 1.0))
	var r_svc: float = float(snap.get("rival_service", 1.0))
	_add_compare_row(
		Localization.tr_key("rival_metric_service", {"w": ws}),
		"%.2f" % p_svc,
		"%.2f" % r_svc,
		false,
		p_svc >= r_svc
	)

	var p_brand: float = float(snap.get("player_brand", 1.0))
	var r_brand: float = float(snap.get("rival_brand", 1.0))
	_add_compare_row(
		Localization.tr_key("rival_metric_brand", {"w": wb}),
		"%.2f" % p_brand,
		"%.2f" % r_brand,
		false,
		p_brand >= r_brand
	)

	var p_q: float = float(snap.get("player_queue", 0.0))
	var r_q: float = float(snap.get("rival_queue", 1.2))
	_add_compare_row(
		Localization.tr_key("rival_metric_wait", {"w": ww}),
		"%d" % int(roundf(p_q)),
		"%.1f" % r_q,
		false,
		p_q <= r_q
	)


func _add_compare_row(metric: String, you_val: String, rival_val: String, is_header: bool, you_wins: bool = true) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	compare_vbox.add_child(row)

	var m_lbl: Label = Label.new()
	m_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_lbl.text = metric
	m_lbl.clip_text = true
	m_lbl.theme_type_variation = &"LabelMuted" if not is_header else &"LabelTitle"
	row.add_child(m_lbl)

	var y_lbl: Label = Label.new()
	y_lbl.custom_minimum_size = Vector2(68, 0)
	y_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	y_lbl.text = you_val
	y_lbl.theme_type_variation = &"LabelTitle" if is_header else (&"LabelGainGreen" if you_wins else &"LabelBody")
	row.add_child(y_lbl)

	var r_lbl: Label = Label.new()
	r_lbl.custom_minimum_size = Vector2(68, 0)
	r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r_lbl.text = rival_val
	r_lbl.theme_type_variation = &"LabelTitle" if is_header else (&"LabelMuted" if you_wins else &"LabelGoldValue")
	row.add_child(r_lbl)


func _update_promo_button(btn: Button, promo_id: String) -> void:
	var pdef: Dictionary = EconomyManager.get_promotion_def(promo_id)
	var cd_rem: float = float(GameState.promo_cooldowns.get(promo_id, 0.0))
	if GameState.active_promo_id == promo_id and GameState.active_promo_remaining_sec > 0.0:
		var pct: int = int(roundf(GameState.active_promo_discount * 100.0))
		btn.text = Localization.tr_key("rival_promo_active", {"pct": pct, "sec": _fmt_mmss(GameState.active_promo_remaining_sec)})
		btn.theme_type_variation = &"BtnNavBlue"
		btn.disabled = true
	elif cd_rem > 0.0:
		btn.text = Localization.tr_key("rival_promo_cd", {"sec": _fmt_mmss(cd_rem)})
		btn.theme_type_variation = &"BtnBuyGray"
		btn.disabled = true
	elif GameState.active_promo_remaining_sec > 0.0:
		btn.text = Localization.tr_key(str(pdef.get("name_key", promo_id)))
		btn.theme_type_variation = &"BtnBuyGray"
		btn.disabled = true
	else:
		btn.text = Localization.tr_key(str(pdef.get("name_key", promo_id)))
		btn.theme_type_variation = &"BtnBuyGreen"
		btn.disabled = false


func _fmt_mmss(sec: float) -> String:
	var total: int = maxi(0, int(ceilf(sec)))
	var m: int = total / 60
	var s: int = total % 60
	return "%d:%02d" % [m, s] if m > 0 else "%ds" % s
