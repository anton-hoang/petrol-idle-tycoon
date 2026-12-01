class_name CityMapPanel
extends PanelContainer
## Redesigned Portrait City Map ("Bản Đồ Đế Chế"):
## - Dark Art Bible burgundy theme matching the main UI (no empty beige panel)
## - Clean interactive mini-map with numbered pins (1..5) and zero overlapping text
## - Full vertical scrollable list of all 5 Branch Cards, each with clear
##   "Nâng cấp / Mở chi nhánh" (Green/Gray) AND "Ghé thăm" (Blue) buttons always visible!

signal close_requested()

const MAP_DESIGN_W: float = 420.0
const MAP_DESIGN_H: float = 154.0

var branch_system: BranchSystem = null
var selected_branch_id: String = "branch_village"
var _pin_buttons: Dictionary = {} # branch_id -> Button
var _branch_cards: Dictionary = {} # branch_id -> Dictionary of widgets
var _b2b_banner_card: PanelContainer = null
var _b2b_banner_title: Label = null
var _b2b_banner_desc: Label = null
var _b2b_banner_btn: Button = null

var _tex_pin_locked: Texture2D = null
var _tex_pin_owned: Texture2D = null
var _tex_pin_active: Texture2D = null

@onready var handle_area: Control = $VBox/HandleArea
@onready var title_label: Label = $VBox/HeaderRow/TitleCol/TitleLabel
@onready var summary_label: Label = $VBox/HeaderRow/TitleCol/SummaryLabel
@onready var btn_close: Button = $VBox/HeaderRow/BtnClose
@onready var map_canvas: TextureRect = $VBox/MapCard/MapCanvas
@onready var pins_layer: Control = $VBox/MapCard/MapCanvas/PinsLayer
@onready var branch_scroll: ScrollContainer = $VBox/BranchScroll
@onready var branch_list: VBoxContainer = $VBox/BranchScroll/BranchList


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIFeedbackHelper.wire_tactile_button(btn_close, 10)
	UIFeedbackHelper.wire_swipe_to_close(handle_area, self, func() -> void:
		close_requested.emit()
	)

	_tex_pin_locked = load("res://assets/sprites/ui/ui_map_pin_locked_01.png") as Texture2D
	_tex_pin_owned = load("res://assets/sprites/ui/ui_map_pin_owned_01.png") as Texture2D
	_tex_pin_active = load("res://assets/sprites/ui/ui_map_pin_active_01.png") as Texture2D
	map_canvas.texture = load("res://assets/sprites/ui/ui_city_map_bg_01.png") as Texture2D

	btn_close.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		close_requested.emit()
	)

	EventBus.money_changed.connect(func(_n: float, _d: float) -> void:
		if visible:
			refresh_all()
	)
	EventBus.branch_unlocked.connect(func(_id: String, _c: float) -> void: refresh_all())
	EventBus.branch_upgraded.connect(func(_id: String, _l: int, _c: float) -> void: refresh_all())
	EventBus.active_branch_changed.connect(func(_id: String) -> void: refresh_all())
	EventBus.prestige_completed.connect(func(_e: int, _t: int) -> void:
		selected_branch_id = "branch_village"
		refresh_all()
	)
	EventBus.language_changed.connect(func(_l: String) -> void: refresh_all())


func bind_system(bs: BranchSystem) -> void:
	branch_system = bs
	selected_branch_id = GameState.active_branch_id
	_build_pins_and_cards()
	refresh_all()


func _build_pins_and_cards() -> void:
	for child: Node in pins_layer.get_children():
		child.queue_free()
	for child: Node in branch_list.get_children():
		child.queue_free()
	_pin_buttons.clear()
	_branch_cards.clear()

	# Quick B2B Endgame Contracts shortcut banner (auto-shown once player owns all 5/5 branches!)
	_b2b_banner_card = PanelContainer.new()
	_b2b_banner_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_b2b_banner_card.theme_type_variation = &"CardRecommended"
	_b2b_banner_card.visible = false
	branch_list.add_child(_b2b_banner_card)

	var bv: VBoxContainer = VBoxContainer.new()
	bv.add_theme_constant_override("separation", 5)
	_b2b_banner_card.add_child(bv)

	_b2b_banner_title = Label.new()
	_b2b_banner_title.theme_type_variation = &"LabelGoldValue"
	_b2b_banner_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bv.add_child(_b2b_banner_title)

	_b2b_banner_desc = Label.new()
	_b2b_banner_desc.theme_type_variation = &"LabelBody"
	_b2b_banner_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bv.add_child(_b2b_banner_desc)

	_b2b_banner_btn = Button.new()
	_b2b_banner_btn.custom_minimum_size = Vector2(0, 44)
	_b2b_banner_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_b2b_banner_btn.focus_mode = Control.FOCUS_NONE
	_b2b_banner_btn.theme_type_variation = &"BtnGoldAd"
	UIFeedbackHelper.wire_tactile_button(_b2b_banner_btn, 12)
	_b2b_banner_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.06)
		if EventBus != null:
			EventBus.ui_b2b_contracts_requested.emit()
	)
	bv.add_child(_b2b_banner_btn)

	var ids: Array[String] = EconomyManager.get_branch_ids()
	for idx: int in range(ids.size()):
		var bid: String = ids[idx]
		var bd: Dictionary = EconomyManager.get_branch_def(bid)
		var pos_arr: Array = bd.get("map_pos", [60, 60]) as Array
		var mx: float = float(pos_arr[0]) if pos_arr.size() >= 1 else 60.0
		var my: float = float(pos_arr[1]) if pos_arr.size() >= 2 else 60.0
		var nx: float = clampf(mx / MAP_DESIGN_W, 0.08, 0.92)
		var ny: float = clampf(my / MAP_DESIGN_H, 0.18, 0.82)

		# 1. Clean numbered map pin (no colliding multi-line text on the map!)
		var pin_btn: Button = Button.new()
		pin_btn.anchor_left = nx
		pin_btn.anchor_right = nx
		pin_btn.anchor_top = ny
		pin_btn.anchor_bottom = ny
		pin_btn.offset_left = -16.0
		pin_btn.offset_right = 16.0
		pin_btn.offset_top = -16.0
		pin_btn.offset_bottom = 16.0
		pin_btn.focus_mode = Control.FOCUS_NONE
		pin_btn.text = str(idx + 1)
		pin_btn.theme_type_variation = &"BtnNavDark"
		UIFeedbackHelper.wire_tactile_button(pin_btn, 10)
		pin_btn.pressed.connect(func() -> void:
			selected_branch_id = bid
			AudioManager.play_sfx("click", 0.06)
			refresh_all()
			_scroll_to_branch(bid)
		)
		pins_layer.add_child(pin_btn)
		_pin_buttons[bid] = pin_btn

		# 2. Full vertical Branch Card with both Action & Visit buttons always visible
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.theme_type_variation = &"CardUpgrade"
		branch_list.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		# Top row: Pin icon + Name + Status/Level pill
		var top_row: HBoxContainer = HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 8)
		top_row.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_child(top_row)

		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(22, 24)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top_row.add_child(icon_rect)

		var name_col: VBoxContainer = VBoxContainer.new()
		name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_col.add_theme_constant_override("separation", 1)
		top_row.add_child(name_col)

		var name_lbl: Label = Label.new()
		name_lbl.theme_type_variation = &"LabelTitle"
		name_lbl.clip_text = true
		name_col.add_child(name_lbl)

		var stats_lbl: Label = Label.new()
		stats_lbl.theme_type_variation = &"LabelGainGreen"
		stats_lbl.clip_text = true
		name_col.add_child(stats_lbl)

		var bonus_lbl: Label = Label.new()
		bonus_lbl.theme_type_variation = &"LabelMuted"
		bonus_lbl.clip_text = true
		name_col.add_child(bonus_lbl)

		# Bottom action row: Upgrade/Unlock (Green/Gray) + Visit (Blue)
		var btn_row: HBoxContainer = HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 8)
		cv.add_child(btn_row)

		var btn_action: Button = Button.new()
		btn_action.custom_minimum_size = Vector2(0, 44)
		btn_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_action.focus_mode = Control.FOCUS_NONE
		btn_action.theme_type_variation = &"BtnBuyGreen"
		UIFeedbackHelper.wire_tactile_button(btn_action, 12)
		btn_action.pressed.connect(func() -> void: _on_branch_action_pressed(bid))
		btn_row.add_child(btn_action)

		var btn_visit: Button = Button.new()
		btn_visit.custom_minimum_size = Vector2(104, 44)
		btn_visit.focus_mode = Control.FOCUS_NONE
		btn_visit.theme_type_variation = &"BtnNavBlue"
		UIFeedbackHelper.wire_tactile_button(btn_visit, 12)
		btn_visit.pressed.connect(func() -> void: _on_branch_visit_pressed(bid))
		btn_row.add_child(btn_visit)

		_branch_cards[bid] = {
			"card": card,
			"icon": icon_rect,
			"name_lbl": name_lbl,
			"stats_lbl": stats_lbl,
			"bonus_lbl": bonus_lbl,
			"btn_action": btn_action,
			"btn_visit": btn_visit
		}


func refresh_all() -> void:
	if branch_system == null:
		return
	var ids: Array[String] = EconomyManager.get_branch_ids()
	if ids.is_empty():
		return

	title_label.text = Localization.tr_key("map_title")
	var owned: int = GameState.get_unlocked_branch_count()
	var total_rate: float = EconomyManager.get_total_branch_passive_income_per_sec()
	summary_label.text = Localization.tr_key("map_summary", {
		"owned": owned,
		"total": ids.size(),
		"rate": NumberFormatter.format_currency(total_rate)
	})

	if is_instance_valid(_b2b_banner_card):
		var req_b2b: int = EconomyManager.get_b2b_unlock_branches_required()
		_b2b_banner_card.visible = (owned >= req_b2b)
		if _b2b_banner_card.visible:
			_b2b_banner_title.text = Localization.tr_key("map_b2b_banner_title")
			_b2b_banner_desc.text = Localization.tr_key("map_b2b_banner_desc")
			_b2b_banner_btn.text = Localization.tr_key("map_b2b_banner_btn")

	for idx: int in range(ids.size()):
		var bid: String = ids[idx]
		var bd: Dictionary = EconomyManager.get_branch_def(bid)
		var lvl: int = GameState.get_branch_level(bid)
		var max_lvl: int = int(bd.get("max_level", 25))
		var is_active: bool = (bid == GameState.active_branch_id)
		var is_selected: bool = (bid == selected_branch_id)

		# Update pin button color by semantic state
		var pin_btn: Button = _pin_buttons.get(bid, null) as Button
		if pin_btn != null:
			if is_active:
				pin_btn.theme_type_variation = &"BtnBuyGreen"
			elif is_selected:
				pin_btn.theme_type_variation = &"BtnNavBlue"
			elif lvl > 0:
				pin_btn.theme_type_variation = &"BtnNavDark"
			else:
				pin_btn.theme_type_variation = &"BtnBuyGray"
			pin_btn.scale = Vector2(1.12, 1.12) if is_selected else Vector2.ONE

		# Update Branch Card
		var w: Dictionary = _branch_cards.get(bid, {}) as Dictionary
		if w.is_empty():
			continue
		var card: PanelContainer = w["card"] as PanelContainer
		var icon_rect: TextureRect = w["icon"] as TextureRect
		var name_lbl: Label = w["name_lbl"] as Label
		var stats_lbl: Label = w["stats_lbl"] as Label
		var bonus_lbl: Label = w["bonus_lbl"] as Label
		var btn_action: Button = w["btn_action"] as Button
		var btn_visit: Button = w["btn_visit"] as Button

		card.theme_type_variation = &"CardRecommended" if (is_active or is_selected) else &"CardUpgrade"
		var bname: String = Localization.tr_key(str(bd.get("name_key", bid)))

		if lvl <= 0:
			icon_rect.texture = _tex_pin_locked
			name_lbl.text = bname
			var base_preview: float = EconomyManager.compute_branch_income(
				float(bd.get("base_income_per_sec", 0.0)),
				float(bd.get("income_level_growth", 1.25)),
				1,
				EconomyManager.get_global_income_multiplier()
			)
			stats_lbl.text = Localization.tr_key("map_branch_income", {"val": NumberFormatter.format_currency(base_preview)})
			var unlock_cost: float = EconomyManager.get_branch_unlock_cost(bid)
			var can_unlock: bool = GameState.money + 0.0001 >= unlock_cost
			if can_unlock:
				btn_action.text = Localization.tr_key("map_btn_open_branch", {"cost": NumberFormatter.format_currency(unlock_cost)})
				btn_action.theme_type_variation = &"BtnBuyGreen"
				btn_action.disabled = false
			else:
				btn_action.text = Localization.tr_key("card_missing_btn", {"cost": NumberFormatter.format_currency(unlock_cost - GameState.money)}).replace("\n", " ")
				btn_action.theme_type_variation = &"BtnBuyGray"
				btn_action.disabled = true
			btn_visit.visible = true
			btn_visit.text = Localization.tr_key("map_branch_locked")
			btn_visit.theme_type_variation = &"BtnBuyGray"
			btn_visit.disabled = true
		else:
			icon_rect.texture = _tex_pin_active if is_active else _tex_pin_owned
			name_lbl.text = "%s (Lv.%d)" % [bname, lvl]
			var rate: float = EconomyManager.get_branch_income_per_sec(bid)
			stats_lbl.text = Localization.tr_key("map_branch_income", {"val": NumberFormatter.format_currency(rate)})
			if lvl >= max_lvl:
				btn_action.text = Localization.tr_key("btn_maxed")
				btn_action.theme_type_variation = &"BtnBuyGray"
				btn_action.disabled = true
			else:
				var upg_cost: float = EconomyManager.get_branch_upgrade_cost(bid)
				var can_upg: bool = GameState.money + 0.0001 >= upg_cost
				if can_upg:
					btn_action.text = Localization.tr_key("map_btn_upgrade_branch", {"cost": NumberFormatter.format_currency(upg_cost)})
					btn_action.theme_type_variation = &"BtnBuyGreen"
					btn_action.disabled = false
				else:
					btn_action.text = Localization.tr_key("card_missing_btn", {"cost": NumberFormatter.format_currency(upg_cost - GameState.money)}).replace("\n", " ")
					btn_action.theme_type_variation = &"BtnBuyGray"
					btn_action.disabled = true

			btn_visit.visible = true
			if is_active:
				btn_visit.text = Localization.tr_key("map_branch_active")
				btn_visit.theme_type_variation = &"BtnBuyGray"
				btn_visit.disabled = true
			else:
				btn_visit.text = Localization.tr_key("map_btn_visit")
				btn_visit.theme_type_variation = &"BtnNavBlue"
				btn_visit.disabled = false

		var btype: String = str(bd.get("global_bonus_type", "none"))
		var bval: int = int(roundf(float(bd.get("global_bonus_value", 0.0)) * 100.0))
		match btype:
			"global_income_mult":
				bonus_lbl.text = Localization.tr_key("map_bonus_income", {"pct": bval})
			"spawn_rate_mult":
				bonus_lbl.text = Localization.tr_key("map_bonus_spawn", {"pct": bval})
			"vip_weight_mult":
				bonus_lbl.text = Localization.tr_key("map_bonus_vip", {"pct": bval})
			_:
				bonus_lbl.text = Localization.tr_key("map_bonus_none")


func _scroll_to_branch(bid: String) -> void:
	var w: Dictionary = _branch_cards.get(bid, {}) as Dictionary
	if w.is_empty():
		return
	var card: Control = w["card"] as Control
	if card != null:
		branch_scroll.ensure_control_visible(card)


func _on_branch_action_pressed(bid: String) -> void:
	if branch_system == null:
		return
	selected_branch_id = bid
	if GameState.get_branch_level(bid) <= 0:
		branch_system.unlock_branch(bid)
	else:
		branch_system.upgrade_branch(bid)
	refresh_all()


func _on_branch_visit_pressed(bid: String) -> void:
	if branch_system == null:
		return
	selected_branch_id = bid
	if branch_system.visit_branch(bid):
		close_requested.emit()
