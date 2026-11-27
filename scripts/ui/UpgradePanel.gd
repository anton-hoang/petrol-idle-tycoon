class_name UpgradePanel
extends Control
## Reference-matched Cozy "Xây" (Build / Upgrade) modal:
## Dimmed tap-outside-to-close backdrop, blue striped scalloped awning, red title emblem,
## 4 category folder tabs (Trạm xăng / Dịch vụ / Nhân sự / Kho xăng), warm cream parchment body,
## and 3-slot visual showcase cards with dark price pills & big tactile green "+" buy buttons!

signal close_requested()

const TAB_CATEGORIES: Dictionary = {
	"station": ["pump_count", "pump_speed", "canopy", "signage_lights"],
	"services": ["convenience_store", "parking_lot", "car_wash", "tire_garage", "ev_charger"],
	"staff": ["attendants", "cashier", "manager"],
	"supply": ["tank_capacity", "fuel_supply"]
}

var bulk_mode: int = 1 # 1, 10, 100, -1 (MAX)
var active_tab: String = "station"
var _row_widgets: Dictionary = {} # upgrade_id -> Dictionary of child controls
var _bulk_buttons: Dictionary = {} # int -> Button
var _tab_buttons: Dictionary = {} # String -> Button
var _lock_tex: Texture2D = null

@onready var dim_backdrop: Button = $DimBackdrop
@onready var body_panel: PanelContainer = $ModalWrapper/BodyPanel
@onready var title_badge: PanelContainer = $ModalWrapper/TitleBadge
@onready var title_label: Label = $ModalWrapper/TitleBadge/TitleLabel
@onready var tap_to_close_label: Label = $TapToCloseLabel

@onready var tab_station: Button = $ModalWrapper/TabsRow/TabStation
@onready var tab_services: Button = $ModalWrapper/TabsRow/TabServices
@onready var tab_staff: Button = $ModalWrapper/TabsRow/TabStaff
@onready var tab_supply: Button = $ModalWrapper/TabsRow/TabSupply

@onready var btn_x1: Button = $ModalWrapper/BodyPanel/BodyVBox/BulkBox/BtnX1
@onready var btn_x10: Button = $ModalWrapper/BodyPanel/BodyVBox/BulkBox/BtnX10
@onready var btn_x100: Button = $ModalWrapper/BodyPanel/BodyVBox/BulkBox/BtnX100
@onready var btn_max: Button = $ModalWrapper/BodyPanel/BodyVBox/BulkBox/BtnMax
@onready var list_container: VBoxContainer = $ModalWrapper/BodyPanel/BodyVBox/Scroll/ListContainer


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIThemeHelper.style_parchment_modal(body_panel)
	UIThemeHelper.style_title_badge_red(title_badge)
	_lock_tex = load("res://assets/sprites/ui/ui_icon_lock_0.png") as Texture2D

	_tab_buttons = {
		"station": tab_station,
		"services": tab_services,
		"staff": tab_staff,
		"supply": tab_supply
	}
	_bulk_buttons = {
		1: btn_x1,
		10: btn_x10,
		100: btn_x100,
		-1: btn_max
	}

	dim_backdrop.pressed.connect(_on_close_pressed)
	tab_station.pressed.connect(func() -> void: _set_active_tab("station"))
	tab_services.pressed.connect(func() -> void: _set_active_tab("services"))
	tab_staff.pressed.connect(func() -> void: _set_active_tab("staff"))
	tab_supply.pressed.connect(func() -> void: _set_active_tab("supply"))

	btn_x1.pressed.connect(func() -> void: _set_bulk_mode(1))
	btn_x10.pressed.connect(func() -> void: _set_bulk_mode(10))
	btn_x100.pressed.connect(func() -> void: _set_bulk_mode(100))
	btn_max.pressed.connect(func() -> void: _set_bulk_mode(-1))

	EventBus.money_changed.connect(_on_money_changed)
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.prestige_completed.connect(_on_prestige_completed)
	EventBus.language_changed.connect(_on_language_changed)
	EventBus.game_loaded.connect(_on_game_loaded)

	_build_rows()
	_set_bulk_mode(1)
	_set_active_tab("station")
	refresh_all()


func _build_rows() -> void:
	for child: Node in list_container.get_children():
		child.queue_free()
	_row_widgets.clear()

	for uid: String in EconomyManager.get_stage_upgrade_ids():
		var def: Dictionary = EconomyManager.get_upgrade_def(uid)
		var item_box: VBoxContainer = VBoxContainer.new()
		item_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_box.add_theme_constant_override("separation", 2)

		# Header row: "* Name" + Level badge
		var head_row: HBoxContainer = HBoxContainer.new()
		head_row.add_theme_constant_override("separation", 4)
		item_box.add_child(head_row)

		var name_lbl: Label = Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.add_theme_color_override("font_color", Color("#3a2216"))
		name_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		head_row.add_child(name_lbl)

		var lvl_lbl: Label = Label.new()
		lvl_lbl.add_theme_color_override("font_color", Color("#b86220"))
		lvl_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		head_row.add_child(lvl_lbl)

		# Hairline + description line (Reference Image 1 style)
		var desc_lbl: Label = Label.new()
		desc_lbl.clip_text = true
		desc_lbl.add_theme_color_override("font_color", Color("#9a6a3e"))
		desc_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		item_box.add_child(desc_lbl)

		# 3-Column Visual Showcase Frame (Left: Owned Icon | Center: Price Pill + Green '+' | Right: Next Tier Lock)
		var frame_row: HBoxContainer = HBoxContainer.new()
		frame_row.add_theme_constant_override("separation", 2)
		item_box.add_child(frame_row)

		var icon_name: String = str(def.get("icon", "ui_icon_pump_0"))
		var icon_tex: Texture2D = load("res://assets/sprites/ui/%s.png" % icon_name) as Texture2D

		# Slot 1: Current Tier Preview
		var slot_left: PanelContainer = PanelContainer.new()
		slot_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_left.custom_minimum_size = Vector2(0, 52)
		UIThemeHelper.style_build_slot(slot_left)
		frame_row.add_child(slot_left)

		var sl_v: VBoxContainer = VBoxContainer.new()
		sl_v.alignment = BoxContainer.ALIGNMENT_CENTER
		sl_v.add_theme_constant_override("separation", 2)
		slot_left.add_child(sl_v)

		var sl_icon: TextureRect = TextureRect.new()
		sl_icon.custom_minimum_size = Vector2(22, 22)
		sl_icon.texture = icon_tex
		sl_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sl_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sl_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		sl_v.add_child(sl_icon)

		var sl_sub: Label = Label.new()
		sl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl_sub.add_theme_color_override("font_color", Color("#2a1c18"))
		sl_sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		sl_v.add_child(sl_sub)

		# Slot 2: Center Action Slot (Dark Price Pill + Big Tactile Green "+" Buy Button!)
		var slot_mid: PanelContainer = PanelContainer.new()
		slot_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_mid.size_flags_stretch_ratio = 1.45
		slot_mid.custom_minimum_size = Vector2(0, 52)
		UIThemeHelper.style_build_slot(slot_mid)
		frame_row.add_child(slot_mid)

		var sm_v: VBoxContainer = VBoxContainer.new()
		sm_v.alignment = BoxContainer.ALIGNMENT_CENTER
		sm_v.add_theme_constant_override("separation", 2)
		slot_mid.add_child(sm_v)

		var price_pill: PanelContainer = PanelContainer.new()
		UIThemeHelper.style_price_pill_dark(price_pill)
		sm_v.add_child(price_pill)

		var price_lbl: Label = Label.new()
		price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		price_lbl.clip_text = true
		price_lbl.add_theme_color_override("font_color", Color("#fff6d6"))
		price_pill.add_child(price_lbl)

		var buy_btn: Button = Button.new()
		buy_btn.custom_minimum_size = Vector2(34, 28)
		buy_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		buy_btn.focus_mode = Control.FOCUS_NONE
		UIThemeHelper.style_green_plus(buy_btn)
		buy_btn.pressed.connect(func() -> void: _on_buy_pressed(uid))
		sm_v.add_child(buy_btn)

		# Slot 3: Next Tier / Lock Slot
		var slot_right: PanelContainer = PanelContainer.new()
		slot_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_right.custom_minimum_size = Vector2(0, 52)
		UIThemeHelper.style_build_slot(slot_right)
		frame_row.add_child(slot_right)

		var sr_v: VBoxContainer = VBoxContainer.new()
		sr_v.alignment = BoxContainer.ALIGNMENT_CENTER
		sr_v.add_theme_constant_override("separation", 2)
		slot_right.add_child(sr_v)

		var sr_icon: TextureRect = TextureRect.new()
		sr_icon.custom_minimum_size = Vector2(20, 20)
		sr_icon.texture = icon_tex
		sr_icon.modulate = Color(0.55, 0.52, 0.48, 0.72)
		sr_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sr_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sr_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		sr_v.add_child(sr_icon)

		var lock_icon: TextureRect = TextureRect.new()
		lock_icon.custom_minimum_size = Vector2(12, 12)
		lock_icon.texture = _lock_tex
		lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		sr_v.add_child(lock_icon)

		list_container.add_child(item_box)
		_row_widgets[uid] = {
			"root": item_box,
			"name_lbl": name_lbl,
			"lvl_lbl": lvl_lbl,
			"desc_lbl": desc_lbl,
			"sl_sub": sl_sub,
			"price_lbl": price_lbl,
			"buy_btn": buy_btn,
			"lock_icon": lock_icon,
			"sr_icon": sr_icon
		}


func refresh_all() -> void:
	title_label.text = Localization.tr_key("dock_build")
	tap_to_close_label.text = Localization.tr_key("tap_to_close")
	tab_station.text = Localization.tr_key("tab_station")
	tab_services.text = Localization.tr_key("tab_services")
	tab_staff.text = Localization.tr_key("tab_staff")
	tab_supply.text = Localization.tr_key("tab_supply")

	var allowed_ids: Array = TAB_CATEGORIES.get(active_tab, []) as Array
	var rec_id: String = EconomyManager.get_recommended_upgrade_id()

	for uid: String in _row_widgets.keys():
		var def: Dictionary = EconomyManager.get_upgrade_def(uid)
		var w: Dictionary = _row_widgets[uid] as Dictionary
		var root_node: Control = w["root"] as Control
		root_node.visible = (uid in allowed_ids)
		if not root_node.visible:
			continue

		var name_lbl: Label = w["name_lbl"] as Label
		var lvl_lbl: Label = w["lvl_lbl"] as Label
		var desc_lbl: Label = w["desc_lbl"] as Label
		var sl_sub: Label = w["sl_sub"] as Label
		var price_lbl: Label = w["price_lbl"] as Label
		var buy_btn: Button = w["buy_btn"] as Button
		var lock_icon: TextureRect = w["lock_icon"] as TextureRect
		var sr_icon: TextureRect = w["sr_icon"] as TextureRect

		var lvl: int = GameState.get_upgrade_level(uid)
		var quote: Dictionary = EconomyManager.get_upgrade_bulk_quote(uid, bulk_mode)
		var is_maxed: bool = bool(quote.get("is_maxed", false))
		var can_afford: bool = bool(quote.get("can_afford", false))
		var count: int = int(quote.get("count", 1))
		var cost: float = float(quote.get("cost", 0.0))

		var star_mark: String = " *" if (uid == rec_id and not is_maxed) else ""
		name_lbl.text = "* " + Localization.tr_key(str(def.get("name_key", uid))) + star_mark
		lvl_lbl.text = Localization.tr_key("lvl_short", {"lvl": lvl})
		desc_lbl.text = Localization.tr_key(str(def.get("desc_key", "")))
		sl_sub.text = Localization.tr_key("lvl_short", {"lvl": lvl})

		if is_maxed:
			price_lbl.text = Localization.tr_key("btn_maxed")
			buy_btn.disabled = true
			lock_icon.visible = false
			sr_icon.modulate = Color(1, 1, 1, 1)
		else:
			var cost_str: String = NumberFormatter.format_currency(cost)
			if count > 1:
				price_lbl.text = "+%d %s" % [count, cost_str]
			elif lvl == 0:
				price_lbl.text = Localization.tr_key("build_unlock", {"cost": cost_str})
			else:
				price_lbl.text = Localization.tr_key("build_upgrade", {"cost": cost_str})
			buy_btn.disabled = not can_afford
			lock_icon.visible = true
			sr_icon.modulate = Color(0.55, 0.52, 0.48, 0.72)


func _set_active_tab(tab_id: String) -> void:
	active_tab = tab_id
	for k: Variant in _tab_buttons.keys():
		var btn: Button = _tab_buttons[k] as Button
		UIThemeHelper.style_folder_tab(btn, str(k) == tab_id)
	AudioManager.play_sfx("click", 0.05)
	refresh_all()


func _set_bulk_mode(mode: int) -> void:
	bulk_mode = mode
	for key: Variant in _bulk_buttons.keys():
		var btn: Button = _bulk_buttons[key] as Button
		UIThemeHelper.style_button_variant(btn, "gold" if int(key) == mode else "dark")
	AudioManager.play_sfx("click", 0.05)
	refresh_all()


func _on_buy_pressed(uid: String) -> void:
	if EconomyManager.buy_upgrade(uid, bulk_mode):
		AudioManager.play_sfx("upgrade", 0.06)
		refresh_all()


func _on_close_pressed() -> void:
	AudioManager.play_sfx("click", 0.05)
	close_requested.emit()


func _on_money_changed(_new: float, _delta: float) -> void:
	if visible:
		refresh_all()


func _on_upgrade_purchased(_id: String, _lvl: int, _added: int, _cost: float) -> void:
	if visible:
		refresh_all()


func _on_prestige_completed(_e: int, _t: int) -> void:
	refresh_all()


func _on_language_changed(_lang: String) -> void:
	refresh_all()


func _on_game_loaded(_ok: bool) -> void:
	refresh_all()
