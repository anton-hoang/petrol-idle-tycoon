class_name PurchaseCard
extends PanelContainer
## Reusable Upgrade Purchase Card supporting:
## - Standard list row OR highlighted "★ NÊN MUA TIẾP" card (with +% gain & affordability bar)
## - 3-state Buy button:
##   1. Green (Affordable): press-and-hold auto-repeat buy with acceleration
##   2. Gray (Unaffordable): displays "Còn thiếu $X"
##   3. Soft Gold + video icon (Mock Ad instant +1 buy when eligible)

signal purchased(upgrade_id: String)

enum BuyState {
	MAXED,
	AFFORDABLE,
	MISSING_CASH,
	AD_BUY
}

const AD_BUY_COOLDOWN_SEC: float = 60.0
const HOLD_START_DELAY: float = 0.35
const HOLD_INITIAL_INTERVAL: float = 0.18
const HOLD_MIN_INTERVAL: float = 0.05

static var _ad_cooldown_until_ms: Dictionary = {} # upgrade_id -> int msec

var upgrade_id: String = ""
var is_recommended: bool = false
var bulk_mode: int = 1
var allow_ad_offer: bool = false

var _buy_state: BuyState = BuyState.MISSING_CASH
var _holding: bool = false
var _hold_elapsed: float = 0.0
var _repeat_accum: float = 0.0
var _repeat_interval: float = HOLD_INITIAL_INTERVAL
var _did_repeat: bool = false
var _ad_icon_tex: Texture2D = null

@onready var rec_header: HBoxContainer = $CardVBox/RecHeader
@onready var rec_tag: Label = $CardVBox/RecHeader/RecTag
@onready var rec_gain_label: Label = $CardVBox/RecHeader/RecGainLabel
@onready var icon_rect: TextureRect = $CardVBox/MainRow/IconRect
@onready var name_label: Label = $CardVBox/MainRow/InfoCol/TitleRow/NameLabel
@onready var lvl_label: Label = $CardVBox/MainRow/InfoCol/TitleRow/LvlLabel
@onready var desc_label: Label = $CardVBox/MainRow/InfoCol/DescLabel
@onready var progress_bar: ProgressBar = $CardVBox/MainRow/InfoCol/ProgressBar
@onready var btn_buy: Button = $CardVBox/MainRow/BtnBuy


func _ready() -> void:
	_ad_icon_tex = load("res://assets/sprites/ui/ui_icon_ad_0.png") as Texture2D
	UIFeedbackHelper.wire_tactile_button(btn_buy, 12)
	btn_buy.button_down.connect(_on_buy_down)
	btn_buy.button_up.connect(_on_buy_up)
	btn_buy.mouse_exited.connect(_on_buy_up)
	btn_buy.pressed.connect(_on_buy_pressed)
	if not upgrade_id.is_empty():
		refresh_data()


func configure(uid: String, recommended: bool, mode: int, can_offer_ad: bool = false) -> void:
	upgrade_id = uid
	is_recommended = recommended
	bulk_mode = mode
	allow_ad_offer = can_offer_ad
	theme_type_variation = &"CardRecommended" if is_recommended else &"CardUpgrade"
	if is_node_ready():
		refresh_data()


func refresh_data(rec_info: Dictionary = {}) -> void:
	if upgrade_id.is_empty() or not is_node_ready():
		return
	var def: Dictionary = EconomyManager.get_upgrade_def(upgrade_id)
	if def.is_empty():
		visible = false
		return
	visible = true

	var icon_name: String = str(def.get("icon", "ui_icon_pump_0"))
	var icon_path: String = "res://assets/sprites/ui/%s.png" % icon_name
	if ResourceLoader.exists(icon_path):
		icon_rect.texture = load(icon_path) as Texture2D

	var lvl: int = GameState.get_upgrade_level(upgrade_id)
	name_label.text = Localization.tr_key(str(def.get("name_key", upgrade_id)))
	lvl_label.text = "Lv.%d" % lvl

	var quote: Dictionary = EconomyManager.get_upgrade_bulk_quote(upgrade_id, bulk_mode)
	var is_maxed: bool = bool(quote.get("is_maxed", false))
	var can_afford: bool = bool(quote.get("can_afford", false))
	var count: int = int(quote.get("count", 1))
	var cost: float = float(quote.get("cost", 0.0))

	var gain_pct: float = float(rec_info.get("income_gain_pct", -1.0))
	if is_recommended:
		if gain_pct < 0.0:
			var g: Dictionary = EconomyManager.estimate_upgrade_income_gain(upgrade_id)
			gain_pct = float(g.get("income_gain_pct", 0.0))
		rec_header.visible = true
		rec_tag.text = Localization.tr_key("card_best_next")
		var pct_int: int = maxi(1, int(roundf(gain_pct)))
		rec_gain_label.text = Localization.tr_key("card_gain_pct", {"pct": pct_int})
		progress_bar.visible = not is_maxed
		var single_cost: float = float(rec_info.get("cost", cost))
		progress_bar.value = clampf(GameState.money / maxf(1.0, single_cost), 0.0, 1.0)
		desc_label.text = Localization.tr_key(str(def.get("desc_key", "")))
	else:
		rec_header.visible = false
		progress_bar.visible = false
		desc_label.text = Localization.tr_key(str(def.get("desc_key", "")))

	# Determine 3-state Buy Button (+ Maxed)
	if is_maxed:
		_buy_state = BuyState.MAXED
		btn_buy.theme_type_variation = &"BtnBuyGray"
		btn_buy.disabled = true
		btn_buy.icon = null
		btn_buy.text = Localization.tr_key("card_maxed_btn")
		_holding = false
	elif can_afford:
		_buy_state = BuyState.AFFORDABLE
		btn_buy.theme_type_variation = &"BtnBuyGreen"
		btn_buy.disabled = false
		btn_buy.icon = null
		btn_buy.text = Localization.tr_key("card_buy_btn", {
			"cnt": count,
			"cost": NumberFormatter.format_currency(cost)
		})
	else:
		_holding = false
		var missing: float = maxf(1.0, cost - GameState.money)
		if _is_ad_buy_available(cost):
			_buy_state = BuyState.AD_BUY
			btn_buy.theme_type_variation = &"BtnBuyAd"
			btn_buy.disabled = false
			btn_buy.icon = _ad_icon_tex
			btn_buy.text = Localization.tr_key("card_ad_buy_btn")
		else:
			_buy_state = BuyState.MISSING_CASH
			btn_buy.theme_type_variation = &"BtnBuyGray"
			btn_buy.disabled = true
			btn_buy.icon = null
			btn_buy.text = Localization.tr_key("card_missing_btn", {
				"cost": NumberFormatter.format_currency(missing)
			})


func _is_ad_buy_available(cost: float) -> bool:
	if not allow_ad_offer:
		return false
	var now_ms: int = Time.get_ticks_msec()
	if now_ms < int(_ad_cooldown_until_ms.get(upgrade_id, 0)):
		return false
	# Offer Ad-Buy for near-reach upgrades so both Gray ("Còn thiếu $X") and Soft-Gold Ad states remain distinct & balanced
	var reach_cap: float = maxf(650.0, GameState.money * 3.5 + 350.0)
	return cost <= reach_cap


func _process(delta: float) -> void:
	if not _holding or _buy_state != BuyState.AFFORDABLE:
		return
	_hold_elapsed += delta
	if _hold_elapsed < HOLD_START_DELAY:
		return
	_repeat_accum += delta
	if _repeat_accum >= _repeat_interval:
		_repeat_accum = 0.0
		_did_repeat = true
		if _execute_cash_buy():
			_repeat_interval = maxf(HOLD_MIN_INTERVAL, _repeat_interval * 0.82)
		else:
			_holding = false


func _on_buy_down() -> void:
	if _buy_state == BuyState.AFFORDABLE and not btn_buy.disabled:
		_holding = true
		_hold_elapsed = 0.0
		_repeat_accum = 0.0
		_repeat_interval = HOLD_INITIAL_INTERVAL
		_did_repeat = false


func _on_buy_up() -> void:
	_holding = false


func _on_buy_pressed() -> void:
	if _did_repeat:
		_did_repeat = false
		return
	if _buy_state == BuyState.AFFORDABLE:
		_execute_cash_buy()
	elif _buy_state == BuyState.AD_BUY:
		_execute_ad_buy()


func _execute_cash_buy() -> bool:
	if EconomyManager.buy_upgrade(upgrade_id, bulk_mode):
		AudioManager.play_sfx("upgrade", 0.06)
		UIFeedbackHelper.trigger_haptic(14)
		UIFeedbackHelper.pop_label(lvl_label, Color("#8cf5a8"))
		purchased.emit(upgrade_id)
		refresh_data()
		return true
	return false


func _execute_ad_buy() -> void:
	var uid_copy: String = upgrade_id
	AudioManager.play_sfx("click", 0.05)
	EventBus.mock_ad_requested.emit("instant_upgrade_" + uid_copy, func(ok: bool) -> void:
		if ok:
			_ad_cooldown_until_ms[uid_copy] = Time.get_ticks_msec() + int(AD_BUY_COOLDOWN_SEC * 1000.0)
			if EconomyManager.grant_free_upgrade_level(uid_copy, 1):
				AudioManager.play_sfx("upgrade", 0.06)
				UIFeedbackHelper.trigger_haptic(18)
				purchased.emit(uid_copy)
				refresh_data()
	)
