class_name StorePanel
extends PanelContainer
## Unified Art Bible "Kệ Hàng Tạp Hóa" (Mini-Mart Shelves) slide-up sheet:
## Dark burgundy cards, >=44px buy/feature buttons, swipe-down & tap-scene close.

signal close_requested()

var _widgets: Dictionary = {} # shelf_id -> Dictionary
var _land_card: PanelContainer = null
var _land_name_lbl: Label = null
var _land_lvl_lbl: Label = null
var _land_desc_lbl: Label = null
var _land_btn_buy: Button = null
var _seat_card: PanelContainer = null
var _seat_name_lbl: Label = null
var _seat_lvl_lbl: Label = null
var _seat_desc_lbl: Label = null
var _seat_btn_buy: Button = null

@onready var handle_area: Control = $VBox/HandleArea
@onready var title_label: Label = $VBox/HeaderRow/TitleCol/TitleLabel
@onready var summary_label: Label = $VBox/HeaderRow/TitleCol/SummaryLabel
@onready var btn_close: Button = $VBox/HeaderRow/BtnClose
@onready var list_container: VBoxContainer = $VBox/Scroll/ListContainer


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIFeedbackHelper.wire_tactile_button(btn_close, 10)
	UIFeedbackHelper.wire_swipe_to_close(handle_area, self, func() -> void: close_requested.emit())

	btn_close.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		close_requested.emit()
	)

	EventBus.money_changed.connect(func(_n: float, _d: float) -> void:
		if visible:
			refresh_all()
	)
	EventBus.store_shelf_updated.connect(func(_s: String, _l: int) -> void:
		if visible:
			refresh_all()
	)
	EventBus.store_land_expanded.connect(func(_l: int, _c: float) -> void:
		if visible:
			refresh_all()
	)
	EventBus.store_seating_upgraded.connect(func(_l: int, _c: float) -> void:
		if visible:
			refresh_all()
	)
	EventBus.featured_shelf_changed.connect(func(_s: String) -> void:
		if visible:
			refresh_all()
	)
	EventBus.language_changed.connect(func(_l: String) -> void: refresh_all())

	_build_shelf_cards()
	refresh_all()


func _build_shelf_cards() -> void:
	for child: Node in list_container.get_children():
		child.queue_free()
	_widgets.clear()
	_build_land_expansion_card()
	_build_seating_upgrade_card()

	for sid: String in EconomyManager.get_shelf_ids():
		var sd: Dictionary = EconomyManager.get_shelf_def(sid)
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

		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(34, 34)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var ic_name: String = str(sd.get("icon", "ui_icon_store_0"))
		var ic_path: String = "res://assets/sprites/ui/%s.png" % ic_name
		if ResourceLoader.exists(ic_path):
			icon_rect.texture = load(ic_path) as Texture2D
		top_h.add_child(icon_rect)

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

		var desc_lbl: Label = Label.new()
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.theme_type_variation = &"LabelMuted"
		info_v.add_child(desc_lbl)

		var btn_row: HBoxContainer = HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 8)
		root_v.add_child(btn_row)

		var btn_buy: Button = Button.new()
		btn_buy.custom_minimum_size = Vector2(0, 44)
		btn_buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_buy.focus_mode = Control.FOCUS_NONE
		btn_buy.theme_type_variation = &"BtnBuyGreen"
		UIFeedbackHelper.wire_tactile_button(btn_buy, 12)
		btn_buy.pressed.connect(func() -> void:
			if EconomyManager.buy_or_upgrade_shelf(sid):
				AudioManager.play_sfx("upgrade", 0.06)
				SaveManager.save_game()
				refresh_all()
		)
		btn_row.add_child(btn_buy)

		var btn_feat: Button = Button.new()
		btn_feat.custom_minimum_size = Vector2(114, 44)
		btn_feat.focus_mode = Control.FOCUS_NONE
		btn_feat.theme_type_variation = &"BtnNavBlue"
		UIFeedbackHelper.wire_tactile_button(btn_feat, 12)
		btn_feat.pressed.connect(func() -> void:
			if EconomyManager.set_featured_shelf(sid):
				AudioManager.play_sfx("click", 0.06)
				SaveManager.save_game()
				refresh_all()
		)
		btn_row.add_child(btn_feat)

		_widgets[sid] = {
			"card": card,
			"name_lbl": name_lbl,
			"lvl_lbl": lvl_lbl,
			"desc_lbl": desc_lbl,
			"btn_buy": btn_buy,
			"btn_feat": btn_feat
		}


func _build_land_expansion_card() -> void:
	_land_card = PanelContainer.new()
	_land_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_land_card.theme_type_variation = &"CardRecommended"
	list_container.add_child(_land_card)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 6)
	_land_card.add_child(root_v)

	var top_h: HBoxContainer = HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 8)
	top_h.alignment = BoxContainer.ALIGNMENT_CENTER
	root_v.add_child(top_h)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(36, 36)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ic_path: String = "res://assets/sprites/ui/ui_icon_store_land_01.png"
	if ResourceLoader.exists(ic_path):
		icon_rect.texture = load(ic_path) as Texture2D
	top_h.add_child(icon_rect)

	var info_v: VBoxContainer = VBoxContainer.new()
	info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.add_theme_constant_override("separation", 2)
	top_h.add_child(info_v)

	var name_row: HBoxContainer = HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	info_v.add_child(name_row)

	_land_name_lbl = Label.new()
	_land_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_land_name_lbl.clip_text = true
	_land_name_lbl.theme_type_variation = &"LabelTitle"
	name_row.add_child(_land_name_lbl)

	_land_lvl_lbl = Label.new()
	_land_lvl_lbl.theme_type_variation = &"LabelGoldValue"
	name_row.add_child(_land_lvl_lbl)

	_land_desc_lbl = Label.new()
	_land_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_land_desc_lbl.theme_type_variation = &"LabelMuted"
	info_v.add_child(_land_desc_lbl)

	_land_btn_buy = Button.new()
	_land_btn_buy.custom_minimum_size = Vector2(0, 44)
	_land_btn_buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_land_btn_buy.focus_mode = Control.FOCUS_NONE
	_land_btn_buy.theme_type_variation = &"BtnBuyGreen"
	UIFeedbackHelper.wire_tactile_button(_land_btn_buy, 12)
	_land_btn_buy.pressed.connect(func() -> void:
		if EconomyManager.buy_store_land_expansion():
			AudioManager.play_sfx("upgrade", 0.06)
			SaveManager.save_game()
			refresh_all()
	)
	root_v.add_child(_land_btn_buy)


func _build_seating_upgrade_card() -> void:
	_seat_card = PanelContainer.new()
	_seat_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seat_card.theme_type_variation = &"CardUpgrade"
	list_container.add_child(_seat_card)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 6)
	_seat_card.add_child(root_v)

	var top_h: HBoxContainer = HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 8)
	top_h.alignment = BoxContainer.ALIGNMENT_CENTER
	root_v.add_child(top_h)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(36, 36)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ic_path: String = "res://assets/sprites/props/prop_street_cafe_01.png"
	if ResourceLoader.exists(ic_path):
		icon_rect.texture = load(ic_path) as Texture2D
	top_h.add_child(icon_rect)

	var info_v: VBoxContainer = VBoxContainer.new()
	info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.add_theme_constant_override("separation", 2)
	top_h.add_child(info_v)

	var name_row: HBoxContainer = HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	info_v.add_child(name_row)

	_seat_name_lbl = Label.new()
	_seat_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seat_name_lbl.clip_text = true
	_seat_name_lbl.theme_type_variation = &"LabelTitle"
	name_row.add_child(_seat_name_lbl)

	_seat_lvl_lbl = Label.new()
	_seat_lvl_lbl.theme_type_variation = &"LabelGoldValue"
	name_row.add_child(_seat_lvl_lbl)

	_seat_desc_lbl = Label.new()
	_seat_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_seat_desc_lbl.theme_type_variation = &"LabelMuted"
	info_v.add_child(_seat_desc_lbl)

	_seat_btn_buy = Button.new()
	_seat_btn_buy.custom_minimum_size = Vector2(0, 44)
	_seat_btn_buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seat_btn_buy.focus_mode = Control.FOCUS_NONE
	_seat_btn_buy.theme_type_variation = &"BtnBuyGreen"
	UIFeedbackHelper.wire_tactile_button(_seat_btn_buy, 12)
	_seat_btn_buy.pressed.connect(func() -> void:
		if EconomyManager.buy_store_seating_upgrade():
			AudioManager.play_sfx("upgrade", 0.06)
			SaveManager.save_game()
			refresh_all()
	)
	root_v.add_child(_seat_btn_buy)


func _refresh_seating_card(store_unlocked: bool) -> void:
	if _seat_card == null:
		return
	var minimart_unlocked: bool = store_unlocked and GameState.store_land_level >= 1
	var cur_lvl: int = GameState.store_seating_level
	var max_lvl: int = EconomyManager.get_store_seating_max_level()
	_seat_lvl_lbl.text = "Lv.%d/%d" % [cur_lvl, max_lvl]

	if cur_lvl >= max_lvl:
		var cur_def: Dictionary = EconomyManager.get_store_seating_def(cur_lvl)
		_seat_card.theme_type_variation = &"CardUpgrade"
		_seat_name_lbl.text = Localization.tr_key("store_seating_card_title") + ": " + Localization.tr_key(str(cur_def.get("name_key", "")))
		_seat_desc_lbl.text = Localization.tr_key("store_seating_maxed_desc", {
			"seats": EconomyManager.get_store_seating_seat_count(),
			"pct": int(roundf((EconomyManager.get_store_seating_basket_multiplier() - 1.0) * 100.0)),
			"fame": EconomyManager.get_store_seating_fame_bonus()
		})
		_seat_btn_buy.text = Localization.tr_key("store_seating_btn_maxed")
		_seat_btn_buy.theme_type_variation = &"BtnBuyGray"
		_seat_btn_buy.disabled = true
		return

	var nxt_def: Dictionary = EconomyManager.get_store_seating_next_def()
	var cost: float = EconomyManager.get_store_seating_next_cost()
	_seat_card.theme_type_variation = &"CardRecommended" if minimart_unlocked else &"CardUpgrade"
	_seat_name_lbl.text = Localization.tr_key("store_seating_card_title") + " — " + Localization.tr_key(str(nxt_def.get("name_key", "")))
	_seat_desc_lbl.text = Localization.tr_key(str(nxt_def.get("desc_key", "")), {
		"pct": int(roundf(float(nxt_def.get("basket_mult_bonus", 0.15)) * 100.0)),
		"fame": int(nxt_def.get("fame_bonus", 8))
	})
	if not minimart_unlocked:
		_seat_btn_buy.text = Localization.tr_key("store_seating_need_minimart")
		_seat_btn_buy.theme_type_variation = &"BtnBuyGray"
		_seat_btn_buy.disabled = true
	elif GameState.money + 0.0001 >= cost:
		_seat_btn_buy.text = Localization.tr_key("store_seating_btn_buy", {"cost": NumberFormatter.format_currency(cost)})
		_seat_btn_buy.theme_type_variation = &"BtnBuyGreen"
		_seat_btn_buy.disabled = false
	else:
		_seat_btn_buy.text = Localization.tr_key("card_missing_btn", {"cost": NumberFormatter.format_currency(maxf(1.0, cost - GameState.money))}).replace("\n", " ")
		_seat_btn_buy.theme_type_variation = &"BtnBuyGray"
		_seat_btn_buy.disabled = true


func _refresh_land_card(store_unlocked: bool) -> void:
	if _land_card == null:
		return
	var cur_lvl: int = GameState.store_land_level
	var max_lvl: int = EconomyManager.get_store_land_max_level()
	_land_lvl_lbl.text = "Lv.%d/%d" % [cur_lvl, max_lvl]

	if cur_lvl >= max_lvl:
		var cur_def: Dictionary = EconomyManager.get_store_land_def(cur_lvl)
		_land_card.theme_type_variation = &"CardUpgrade"
		_land_name_lbl.text = Localization.tr_key("store_land_card_title") + ": " + Localization.tr_key(str(cur_def.get("name_key", "")))
		_land_desc_lbl.text = Localization.tr_key("store_land_maxed_desc", {
			"pct": int(roundf((EconomyManager.get_store_land_basket_multiplier() - 1.0) * 100.0)),
			"fame": EconomyManager.get_store_land_fame_bonus()
		})
		_land_btn_buy.text = Localization.tr_key("store_land_btn_maxed")
		_land_btn_buy.theme_type_variation = &"BtnBuyGray"
		_land_btn_buy.disabled = true
		return

	var nxt_def: Dictionary = EconomyManager.get_store_land_next_def()
	var cost: float = EconomyManager.get_store_land_next_cost()
	_land_card.theme_type_variation = &"CardRecommended"
	_land_name_lbl.text = Localization.tr_key("store_land_card_title") + " — " + Localization.tr_key(str(nxt_def.get("name_key", "")))
	_land_desc_lbl.text = Localization.tr_key(str(nxt_def.get("desc_key", "")), {
		"pct": int(roundf(float(nxt_def.get("basket_mult_bonus", 0.35)) * 100.0)),
		"fame": int(nxt_def.get("fame_bonus", 15))
	})
	if not store_unlocked:
		_land_btn_buy.text = Localization.tr_key("store_land_need_store")
		_land_btn_buy.theme_type_variation = &"BtnBuyGray"
		_land_btn_buy.disabled = true
	elif GameState.money + 0.0001 >= cost:
		_land_btn_buy.text = Localization.tr_key("store_land_btn_buy", {"cost": NumberFormatter.format_currency(cost)})
		_land_btn_buy.theme_type_variation = &"BtnBuyGreen"
		_land_btn_buy.disabled = false
	else:
		_land_btn_buy.text = Localization.tr_key("card_missing_btn", {"cost": NumberFormatter.format_currency(maxf(1.0, cost - GameState.money))}).replace("\n", " ")
		_land_btn_buy.theme_type_variation = &"BtnBuyGray"
		_land_btn_buy.disabled = true


func refresh_all() -> void:
	title_label.text = Localization.tr_key("store_panel_title")
	var store_unlocked: bool = GameState.get_upgrade_level("convenience_store") >= 1
	if not store_unlocked:
		summary_label.text = Localization.tr_key("store_locked_notice")
		summary_label.theme_type_variation = &"LabelMuted"
	else:
		var basket_v: float = EconomyManager.get_store_customer_basket_value()
		summary_label.text = Localization.tr_key("store_panel_summary", {"val": NumberFormatter.format_currency(basket_v)})
		summary_label.theme_type_variation = &"LabelGainGreen"

	_refresh_land_card(store_unlocked)
	_refresh_seating_card(store_unlocked)

	for sid: String in _widgets.keys():
		var sd: Dictionary = EconomyManager.get_shelf_def(sid)
		var w: Dictionary = _widgets[sid] as Dictionary
		var card: PanelContainer = w["card"] as PanelContainer
		var name_lbl: Label = w["name_lbl"] as Label
		var lvl_lbl: Label = w["lvl_lbl"] as Label
		var desc_lbl: Label = w["desc_lbl"] as Label
		var btn_buy: Button = w["btn_buy"] as Button
		var btn_feat: Button = w["btn_feat"] as Button

		var lvl: int = GameState.get_shelf_level(sid)
		var max_lvl: int = int(sd.get("max_level", 25))
		var is_feat: bool = (GameState.featured_shelf_id == sid) and lvl >= 1
		var preview_val: float = EconomyManager.get_shelf_value(sid) if lvl >= 1 else float(sd.get("base_value", 8.0))

		card.theme_type_variation = &"CardRecommended" if is_feat else &"CardUpgrade"
		name_lbl.text = Localization.tr_key(str(sd.get("name_key", sid)))
		desc_lbl.text = Localization.tr_key(str(sd.get("desc_key", "")), {"val": "%.0f" % preview_val})

		if lvl <= 0:
			lvl_lbl.text = Localization.tr_key("map_branch_locked")
			var u_cost: float = EconomyManager.get_shelf_next_cost(sid)
			var can_unlock: bool = store_unlocked and (GameState.money + 0.0001 >= u_cost)
			if can_unlock:
				btn_buy.text = Localization.tr_key("store_btn_unlock", {"cost": NumberFormatter.format_currency(u_cost)})
				btn_buy.theme_type_variation = &"BtnBuyGreen"
				btn_buy.disabled = false
			else:
				btn_buy.text = Localization.tr_key("card_missing_btn", {"cost": NumberFormatter.format_currency(maxf(1.0, u_cost - GameState.money))}).replace("\n", " ")
				btn_buy.theme_type_variation = &"BtnBuyGray"
				btn_buy.disabled = true
			btn_feat.visible = false
		else:
			lvl_lbl.text = "Lv.%d" % lvl
			if lvl >= max_lvl:
				btn_buy.text = Localization.tr_key("btn_maxed")
				btn_buy.theme_type_variation = &"BtnBuyGray"
				btn_buy.disabled = true
			else:
				var upg_cost: float = EconomyManager.get_shelf_next_cost(sid)
				if GameState.money + 0.0001 >= upg_cost:
					btn_buy.text = Localization.tr_key("store_btn_upgrade", {"cost": NumberFormatter.format_currency(upg_cost)})
					btn_buy.theme_type_variation = &"BtnBuyGreen"
					btn_buy.disabled = false
				else:
					btn_buy.text = Localization.tr_key("card_missing_btn", {"cost": NumberFormatter.format_currency(upg_cost - GameState.money)}).replace("\n", " ")
					btn_buy.theme_type_variation = &"BtnBuyGray"
					btn_buy.disabled = true
			btn_feat.visible = true
			if is_feat:
				btn_feat.text = Localization.tr_key("store_btn_featured")
				btn_feat.theme_type_variation = &"BtnBuyGray"
				btn_feat.disabled = true
			else:
				btn_feat.text = Localization.tr_key("store_btn_feature")
				btn_feat.theme_type_variation = &"BtnNavBlue"
				btn_feat.disabled = false
