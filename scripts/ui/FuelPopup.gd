class_name FuelPopup
extends Control
## Compact non-fullscreen Fuel Supply & Market Price popup anchored directly below HUD.
## Opened by tapping the HUD fuel bar or tapping the Tank building; dismissed by X or tapping scene.

signal close_requested()

var pump_system: PumpSystem = null
var _tween: Tween = null
var _base_top_y: float = 88.0

@onready var popup_panel: PanelContainer = $PopupMargin/PopupPanel
@onready var title_label: Label = $PopupMargin/PopupPanel/VBox/HeaderRow/TitleLabel
@onready var btn_close: Button = $PopupMargin/PopupPanel/VBox/HeaderRow/BtnClose
@onready var stock_label: Label = $PopupMargin/PopupPanel/VBox/StockLabel
@onready var stock_bar: ProgressBar = $PopupMargin/PopupPanel/VBox/StockBar
@onready var price_label: Label = $PopupMargin/PopupPanel/VBox/PriceLabel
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
	EventBus.ui_scene_tapped.connect(func() -> void:
		if visible:
			close_popup()
	)
	EventBus.language_changed.connect(func(_l: String) -> void:
		if visible:
			refresh_ui()
	)
	get_viewport().size_changed.connect(_apply_safe_offset)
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
