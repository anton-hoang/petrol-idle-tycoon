class_name FuelPopup
extends Control
## Compact non-fullscreen Fuel Supply & Market Price popup anchored directly below HUD.
## Opened by tapping the HUD fuel bar or tapping the Tank building; dismissed by X or tapping scene.

signal close_requested()

var pump_system: PumpSystem = null
var _tween: Tween = null
var _base_top_y: float = 88.0
var _fuel_rows: Dictionary = {} # fuel_type_id -> Dictionary

@onready var popup_panel: PanelContainer = $PopupMargin/PopupPanel
@onready var title_label: Label = $PopupMargin/PopupPanel/VBox/HeaderRow/TitleLabel
@onready var btn_close: Button = $PopupMargin/PopupPanel/VBox/HeaderRow/BtnClose
@onready var stock_label: Label = $PopupMargin/PopupPanel/VBox/StockLabel
@onready var stock_bar: ProgressBar = $PopupMargin/PopupPanel/VBox/StockBar
@onready var price_label: Label = $PopupMargin/PopupPanel/VBox/PriceLabel
@onready var fuel_types_box: VBoxContainer = $PopupMargin/PopupPanel/VBox/FuelTypesBox
@onready var tanker_label: Label = $PopupMargin/PopupPanel/VBox/TankerLabel
@onready var btn_order: Button = $PopupMargin/PopupPanel/VBox/BtnOrder
@onready var btn_ad_refill: Button = $PopupMargin/PopupPanel/VBox/BtnAdRefill


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIFeedbackHelper.wire_tactile_button(btn_close, 10)
	UIFeedbackHelper.wire_tactile_button(btn_order, 12)
	UIFeedbackHelper.wire_tactile_button(btn_ad_refill, 12)

	btn_close.pressed.connect(close_popup)
	btn_order.pressed.connect(_on_order_pressed)
	btn_ad_refill.pressed.connect(_on_ad_refill_pressed)

	EventBus.fuel_changed.connect(func(_c: float, _m: float) -> void:
		if visible:
			refresh_ui()
	)
	EventBus.market_price_changed.connect(func(_m: float, _p: float) -> void:
		if visible:
			refresh_ui()
	)
	EventBus.money_changed.connect(func(_n: float, _d: float) -> void:
		if visible:
			refresh_ui()
	)
	EventBus.fuel_type_unlocked.connect(func(_f: String, _c: float) -> void:
		if visible:
			refresh_ui()
	)
	EventBus.ui_scene_tapped.connect(func() -> void:
		if visible:
			close_popup()
	)
	EventBus.language_changed.connect(func(_l: String) -> void:
		if visible:
			refresh_ui()
	)
	get_viewport().size_changed.connect(_apply_safe_offset)
	_build_fuel_type_rows()
	_apply_safe_offset()


func bind_system(ps: PumpSystem) -> void:
	pump_system = ps


func open_popup() -> void:
	_apply_safe_offset()
	refresh_ui()
	visible = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	modulate.a = 0.0
	offset_top = _base_top_y - 18.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "offset_top", _base_top_y, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, 0.16)


func close_popup() -> void:
	if not visible:
		return
	AudioManager.play_sfx("click", 0.05)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "offset_top", _base_top_y - 14.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "modulate:a", 0.0, 0.14)
	_tween.chain().tween_callback(func() -> void:
		visible = false
		close_requested.emit()
	)


func refresh_ui() -> void:
	title_label.text = Localization.tr_key("fuel_popup_title")
	var cur_l: float = GameState.fuel_liters
	var max_l: float = EconomyManager.get_tank_capacity()
	var ratio: float = clampf(cur_l / maxf(1.0, max_l), 0.0, 1.0)
	stock_bar.value = ratio
	stock_label.text = Localization.tr_key("fuel_popup_stock", {
		"cur": int(roundf(cur_l)),
		"max": int(roundf(max_l)),
		"pct": int(roundf(ratio * 100.0))
	})
	price_label.text = Localization.tr_key("fuel_popup_price", {
		"price": "%.1f" % EconomyManager.get_effective_fuel_price()
	})
	_refresh_fuel_type_rows()
	btn_ad_refill.text = Localization.tr_key("fuel_popup_btn_ad_refill")

	var space_left: float = maxf(0.0, max_l - cur_l)
	var batch_l: float = minf(EconomyManager.get_tanker_refill_liters(), space_left)
	var tanker_busy: bool = (pump_system != null and pump_system.tanker != null and pump_system.tanker.is_busy())

	if tanker_busy:
		tanker_label.text = Localization.tr_key("fuel_popup_tanker_busy")
		btn_order.text = Localization.tr_key("fuel_popup_tanker_busy")
		btn_order.theme_type_variation = &"BtnBuyGray"
		btn_order.disabled = true
	elif batch_l <= 2.0:
		tanker_label.text = Localization.tr_key("fuel_popup_btn_full")
		btn_order.text = Localization.tr_key("fuel_popup_btn_full")
		btn_order.theme_type_variation = &"BtnBuyGray"
		btn_order.disabled = true
	else:
		var cost: float = EconomyManager.get_restock_cost(batch_l, false)
		tanker_label.text = Localization.tr_key("fuel_popup_tanker_ready", {"liters": int(roundf(batch_l))})
		if GameState.money + 0.001 >= cost:
			btn_order.text = Localization.tr_key("fuel_popup_btn_order", {
				"liters": int(roundf(batch_l)),
				"cost": NumberFormatter.format_currency(cost)
			})
			btn_order.theme_type_variation = &"BtnBuyGreen"
			btn_order.disabled = false
		else:
			btn_order.text = Localization.tr_key("card_missing_btn", {
				"cost": NumberFormatter.format_currency(cost - GameState.money)
			}).replace("\n", " ")
			btn_order.theme_type_variation = &"BtnBuyGray"
			btn_order.disabled = true

	btn_ad_refill.disabled = (space_left <= 2.0)


func _on_order_pressed() -> void:
	if pump_system != null and pump_system.dispatch_manual_tanker_order():
		AudioManager.play_sfx("upgrade", 0.05)
		UIFeedbackHelper.trigger_haptic(14)
		refresh_ui()


func _on_ad_refill_pressed() -> void:
	if pump_system == null:
		return
	AudioManager.play_sfx("click", 0.05)
	EventBus.mock_ad_requested.emit("fuel_free_refill", func(ok: bool) -> void:
		if ok and pump_system != null:
			pump_system.trigger_emergency_refill(true)
			refresh_ui()
	)


func _apply_safe_offset() -> void:
	var insets: Dictionary = UIThemeHelper.get_safe_area_insets(get_viewport())
	_base_top_y = 86.0 + float(int(insets.get("top", 4)))
	if visible:
		offset_top = _base_top_y


func _build_fuel_type_rows() -> void:
	for child: Node in fuel_types_box.get_children():
		child.queue_free()
	_fuel_rows.clear()

	for fid: String in EconomyManager.get_fuel_type_ids():
		var fdef: Dictionary = EconomyManager.get_fuel_type_def(fid)
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.theme_type_variation = &"CardUpgrade"
		fuel_types_box.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(row)

		var dot: ColorRect = ColorRect.new()
		dot.custom_minimum_size = Vector2(8, 30)
		dot.color = Color(str(fdef.get("color", "#58cf7a")))
		row.add_child(dot)

		var info_v: VBoxContainer = VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 1)
		row.add_child(info_v)

		var top_lbl: Label = Label.new()
		top_lbl.theme_type_variation = &"LabelTitle"
		top_lbl.clip_text = true
		info_v.add_child(top_lbl)

		var sub_lbl: Label = Label.new()
		sub_lbl.theme_type_variation = &"LabelMuted"
		sub_lbl.clip_text = true
		info_v.add_child(sub_lbl)

		var btn_unlock: Button = Button.new()
		btn_unlock.custom_minimum_size = Vector2(108, 36)
		btn_unlock.focus_mode = Control.FOCUS_NONE
		btn_unlock.theme_type_variation = &"BtnBuyGreen"
		UIFeedbackHelper.wire_tactile_button(btn_unlock, 10)
		btn_unlock.pressed.connect(func() -> void:
			if EconomyManager.unlock_fuel_type(fid):
				AudioManager.play_sfx("upgrade", 0.06)
				SaveManager.save_game()
				refresh_ui()
		)
		row.add_child(btn_unlock)

		_fuel_rows[fid] = {
			"card": card,
			"top_lbl": top_lbl,
			"sub_lbl": sub_lbl,
			"btn": btn_unlock
		}


func _refresh_fuel_type_rows() -> void:
	for fid: String in EconomyManager.get_fuel_type_ids():
		if not _fuel_rows.has(fid):
			continue
		var fdef: Dictionary = EconomyManager.get_fuel_type_def(fid)
		var w: Dictionary = _fuel_rows[fid] as Dictionary
		var card: PanelContainer = w["card"] as PanelContainer
		var top_lbl: Label = w["top_lbl"] as Label
		var sub_lbl: Label = w["sub_lbl"] as Label
		var btn: Button = w["btn"] as Button

		var unlocked: bool = GameState.is_fuel_type_unlocked(fid)
		var eff_p: float = EconomyManager.get_fuel_type_effective_price(fid)
		var margin: float = EconomyManager.get_fuel_type_margin(fid)
		var mult: float = EconomyManager.get_fuel_type_market_mult(fid)
		var arrow: String = "▲" if mult >= 1.03 else ("▼" if mult <= 0.97 else "•")
		var fname: String = Localization.tr_key(str(fdef.get("name_key", fid)))
		var aud: String = Localization.tr_key(str(fdef.get("audience_key", "")))

		top_lbl.text = "%s  $%.1f/L %s" % [fname, eff_p, arrow]
		sub_lbl.text = Localization.tr_key("fuel_type_sub_info", {
			"margin": "$%.1f" % margin,
			"aud": aud
		})

		if unlocked:
			card.theme_type_variation = &"CardUpgrade"
			btn.text = Localization.tr_key("fuel_type_active")
			btn.theme_type_variation = &"BtnBuyGray"
			btn.disabled = true
		else:
			card.theme_type_variation = &"CardRecommended"
			var cost: float = EconomyManager.get_fuel_type_unlock_cost(fid)
			if GameState.money + 0.0001 >= cost:
				btn.text = Localization.tr_key("fuel_type_btn_unlock", {"cost": NumberFormatter.format_currency(cost)})
				btn.theme_type_variation = &"BtnBuyGreen"
				btn.disabled = false
			else:
				btn.text = NumberFormatter.format_currency(cost)
				btn.theme_type_variation = &"BtnBuyGray"
				btn.disabled = true
