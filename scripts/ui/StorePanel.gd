class_name StorePanel
extends Control
## Cozy "Kệ Hàng Tạp Hóa" modal allowing players to unlock, upgrade, and select a
## Featured (+25%) shelf from 4 Vietnamese convenience store products:
## Nước tăng lực -> Cà phê phin -> Bánh mì nóng -> Phụ kiện ô tô!

signal close_requested()

var _widgets: Dictionary = {} # shelf_id -> Dictionary

@onready var dim_backdrop: Button = $DimBackdrop
@onready var body_panel: PanelContainer = $ModalWrapper/BodyPanel
@onready var title_badge: PanelContainer = $ModalWrapper/TitleBadge
@onready var title_label: Label = $ModalWrapper/TitleBadge/TitleLabel
@onready var summary_label: Label = $ModalWrapper/BodyPanel/BodyVBox/SummaryLabel
@onready var list_container: VBoxContainer = $ModalWrapper/BodyPanel/BodyVBox/Scroll/ListContainer
@onready var tap_to_close_label: Label = $TapToCloseLabel


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIThemeHelper.style_parchment_modal(body_panel)
	UIThemeHelper.style_title_badge_red(title_badge)

	dim_backdrop.pressed.connect(func() -> void:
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

	for sid: String in EconomyManager.get_shelf_ids():
		var sd: Dictionary = EconomyManager.get_shelf_def(sid)
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIThemeHelper.style_card_cream(card)
		list_container.add_child(card)

		var root_v: VBoxContainer = VBoxContainer.new()
		root_v.add_theme_constant_override("separation", 3)
		card.add_child(root_v)

		var top_h: HBoxContainer = HBoxContainer.new()
		top_h.add_theme_constant_override("separation", 6)
		root_v.add_child(top_h)

		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(24, 24)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var ic_name: String = str(sd.get("icon", "ui_icon_store_0"))
		icon_rect.texture = load("res://assets/sprites/ui/%s.png" % ic_name) as Texture2D
		top_h.add_child(icon_rect)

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

		var desc_lbl: Label = Label.new()
		desc_lbl.clip_text = true
		desc_lbl.add_theme_color_override("font_color", Color("#5e402b"))
		desc_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		info_v.add_child(desc_lbl)

		var btn_row: HBoxContainer = HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 4)
		root_v.add_child(btn_row)

		var btn_buy: Button = Button.new()
		btn_buy.custom_minimum_size = Vector2(0, 22)
		btn_buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_buy.focus_mode = Control.FOCUS_NONE
		btn_buy.pressed.connect(func() -> void:
			if EconomyManager.buy_or_upgrade_shelf(sid):
				AudioManager.play_sfx("upgrade", 0.06)
				SaveManager.save_game()
				refresh_all()
		)
		btn_row.add_child(btn_buy)

		var btn_feat: Button = Button.new()
		btn_feat.custom_minimum_size = Vector2(86, 22)
		btn_feat.focus_mode = Control.FOCUS_NONE
		btn_feat.pressed.connect(func() -> void:
			if EconomyManager.set_featured_shelf(sid):
				AudioManager.play_sfx("click", 0.06)
				SaveManager.save_game()
				refresh_all()
		)
		btn_row.add_child(btn_feat)

		_widgets[sid] = {
			"name_lbl": name_lbl,
			"lvl_lbl": lvl_lbl,
			"desc_lbl": desc_lbl,
			"btn_buy": btn_buy,
			"btn_feat": btn_feat
		}


func refresh_all() -> void:
	title_label.text = Localization.tr_key("store_panel_title")
	tap_to_close_label.text = Localization.tr_key("tap_to_close")
	var basket_v: float = EconomyManager.get_store_customer_basket_value()
	summary_label.text = Localization.tr_key("store_panel_summary", {"val": NumberFormatter.format_currency(basket_v)})

	for sid: String in _widgets.keys():
		var sd: Dictionary = EconomyManager.get_shelf_def(sid)
		var w: Dictionary = _widgets[sid] as Dictionary
		var name_lbl: Label = w["name_lbl"] as Label
		var lvl_lbl: Label = w["lvl_lbl"] as Label
		var desc_lbl: Label = w["desc_lbl"] as Label
		var btn_buy: Button = w["btn_buy"] as Button
		var btn_feat: Button = w["btn_feat"] as Button

		var lvl: int = GameState.get_shelf_level(sid)
		var max_lvl: int = int(sd.get("max_level", 25))
		var is_feat: bool = (GameState.featured_shelf_id == sid) and lvl >= 1
		var preview_val: float = EconomyManager.get_shelf_value(sid) if lvl >= 1 else float(sd.get("base_value", 8.0))

		name_lbl.text = Localization.tr_key(str(sd.get("name_key", sid)))
		desc_lbl.text = Localization.tr_key(str(sd.get("desc_key", "")), {"val": "%.0f" % preview_val})

		if lvl <= 0:
			lvl_lbl.text = Localization.tr_key("map_branch_locked")
			var u_cost: float = EconomyManager.get_shelf_next_cost(sid)
			btn_buy.text = Localization.tr_key("store_btn_unlock", {"cost": NumberFormatter.format_currency(u_cost)})
			btn_buy.disabled = GameState.money + 0.0001 < u_cost
			UIThemeHelper.style_button_variant(btn_buy, "gold")
			btn_feat.visible = false
		else:
			lvl_lbl.text = Localization.tr_key("lvl_short", {"lvl": lvl})
			if lvl >= max_lvl:
				btn_buy.text = Localization.tr_key("btn_maxed")
				btn_buy.disabled = true
			else:
				var upg_cost: float = EconomyManager.get_shelf_next_cost(sid)
				btn_buy.text = Localization.tr_key("store_btn_upgrade", {"cost": NumberFormatter.format_currency(upg_cost)})
				btn_buy.disabled = GameState.money + 0.0001 < upg_cost
				UIThemeHelper.style_button_variant(btn_buy, "green")
			btn_feat.visible = true
			if is_feat:
				btn_feat.text = Localization.tr_key("store_btn_featured")
				UIThemeHelper.style_button_variant(btn_feat, "gold")
				btn_feat.disabled = true
			else:
				btn_feat.text = Localization.tr_key("store_btn_feature")
				UIThemeHelper.style_button_variant(btn_feat, "dark")
				btn_feat.disabled = false
