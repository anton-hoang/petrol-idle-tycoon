class_name BottomSheet
extends Control
## Draggable Portrait Upgrade Bottom Sheet (Collapsed ~23-28% <-> Expanded ~52%):
## - Horizontal scrollable zone filter chips (Trạm xăng / Gara / Rửa & EV)
## - Persisted Bulk Buy selector (x1 / x10 / x100 / MAX)
## - Highlighted "NÊN MUA TIẾP" card (mounted in U3) + vertical scrollable upgrade list
## - Drag handle up/down to snap smoothly; tap scene to collapse.

const ZONE_UPGRADES: Dictionary = {
	"station": [
		"pump_count", "pump_speed", "tank_capacity", "fuel_supply",
		"signage_lights", "canopy", "convenience_store",
		"attendants", "cashier", "manager"
	],
	"parking": ["parking_lot", "tire_garage"],
	"car_wash": ["car_wash", "ev_charger"]
}

const PURCHASE_CARD_SCENE: PackedScene = preload("res://scenes/ui/PurchaseCard.tscn")

const COLLAPSED_RATIO: float = 0.28
const EXPANDED_RATIO: float = 0.54
const MIN_COLLAPSED_H: float = 212.0
const MIN_EXPANDED_H: float = 340.0

var active_zone: String = "station"
var bulk_mode: int = 1
var is_expanded: bool = false

var _tab_bar_height: float = 58.0
var _current_height: float = 212.0
var _dragging: bool = false
var _drag_start_y: float = 0.0
var _drag_start_h: float = 212.0
var _drag_moved: bool = false
var _snap_tween: Tween = null
var _chip_buttons: Dictionary = {}
var _bulk_buttons: Dictionary = {}
var _recommended_card: PurchaseCard = null
var _minigame_shortcut_card: PanelContainer = null
var _minigame_shortcut_title: Label = null
var _minigame_shortcut_btn: Button = null
var _minigame_shortcut_mode: String = ""
var _list_cards: Dictionary = {} # upgrade_id -> PurchaseCard
var _built_zone: String = ""

@onready var handle_area: Control = $SheetPanel/ContentVBox/HandleArea
@onready var drag_hint_label: Label = $SheetPanel/ContentVBox/HandleArea/HandleHBox/DragHintLabel
@onready var chip_station: Button = $SheetPanel/ContentVBox/ChipScroll/ChipHBox/ChipStation
@onready var chip_garage: Button = $SheetPanel/ContentVBox/ChipScroll/ChipHBox/ChipGarage
@onready var chip_wash_ev: Button = $SheetPanel/ContentVBox/ChipScroll/ChipHBox/ChipWashEV
@onready var btn_x1: Button = $SheetPanel/ContentVBox/BulkRow/BtnX1
@onready var btn_x10: Button = $SheetPanel/ContentVBox/BulkRow/BtnX10
@onready var btn_x100: Button = $SheetPanel/ContentVBox/BulkRow/BtnX100
@onready var btn_max: Button = $SheetPanel/ContentVBox/BulkRow/BtnMax
@onready var list_scroll: ScrollContainer = $SheetPanel/ContentVBox/ListScroll
@onready var recommended_slot: VBoxContainer = $SheetPanel/ContentVBox/ListScroll/ScrollVBox/RecommendedSlot
@onready var list_container: VBoxContainer = $SheetPanel/ContentVBox/ListScroll/ScrollVBox/ListContainer


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()

	_chip_buttons = {
		"station": chip_station,
		"parking": chip_garage,
		"car_wash": chip_wash_ev
	}
	_bulk_buttons = {
		1: btn_x1,
		10: btn_x10,
		100: btn_x100,
		-1: btn_max
	}

	for b: Button in [chip_station, chip_garage, chip_wash_ev, btn_x1, btn_x10, btn_x100, btn_max]:
		UIFeedbackHelper.wire_tactile_button(b, 10)

	chip_station.pressed.connect(func() -> void: select_zone("station", true))
	chip_garage.pressed.connect(func() -> void: select_zone("parking", true))
	chip_wash_ev.pressed.connect(func() -> void: select_zone("car_wash", true))

	btn_x1.pressed.connect(func() -> void: set_bulk_mode(1, true))
	btn_x10.pressed.connect(func() -> void: set_bulk_mode(10, true))
	btn_x100.pressed.connect(func() -> void: set_bulk_mode(100, true))
	btn_max.pressed.connect(func() -> void: set_bulk_mode(-1, true))

	handle_area.gui_input.connect(_on_handle_gui_input)

	EventBus.ui_scene_tapped.connect(_on_scene_tapped)
	EventBus.money_changed.connect(func(_n: float, _d: float) -> void:
		if visible:
			refresh_cards()
	)
	EventBus.upgrade_purchased.connect(func(_id: String, _l: int, _a: int, _c: float) -> void:
		if visible:
			refresh_cards()
	)
	EventBus.prestige_completed.connect(func(_e: int, _t: int) -> void: refresh_all())
	EventBus.language_changed.connect(func(_l: String) -> void: refresh_all())
	EventBus.game_loaded.connect(func(_ok: bool) -> void:
		bulk_mode = GameState.preferred_bulk_mode
		refresh_all()
	)

	get_viewport().size_changed.connect(_recompute_geometry)

	bulk_mode = GameState.preferred_bulk_mode
	_apply_bulk_styles()
	_apply_chip_styles()
	_recompute_geometry()
	visible = false
	is_expanded = false
	EventBus.ui_bottom_sheet_height_changed.emit(0.0, false)
	refresh_all()


func is_sheet_open() -> bool:
	return visible


func open_sheet(expanded_full: bool = false, animate: bool = true) -> void:
	visible = true
	is_expanded = expanded_full
	var target_h: float = get_expanded_height() if expanded_full else get_collapsed_height()
	_update_hint_label()
	refresh_cards()
	if _snap_tween != null and _snap_tween.is_valid():
		_snap_tween.kill()
	if animate:
		_apply_height(0.0)
		modulate.a = 0.0
		_snap_tween = create_tween().set_parallel(true)
		_snap_tween.tween_method(_apply_height, 0.0, target_h, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_snap_tween.tween_property(self, "modulate:a", 1.0, 0.16)
	else:
		modulate.a = 1.0
		_apply_height(target_h)
	EventBus.ui_bottom_sheet_height_changed.emit(target_h, is_expanded)


func close_sheet(animate: bool = true) -> void:
	if not visible:
		return
	is_expanded = false
	if _snap_tween != null and _snap_tween.is_valid():
		_snap_tween.kill()
	if animate:
		var from_h: float = _current_height
		_snap_tween = create_tween().set_parallel(true)
		_snap_tween.tween_method(_apply_height, from_h, 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_snap_tween.tween_property(self, "modulate:a", 0.0, 0.16)
		_snap_tween.chain().tween_callback(func() -> void:
			visible = false
			modulate.a = 1.0
		)
	else:
		visible = false
		modulate.a = 1.0
		_apply_height(0.0)
	EventBus.ui_bottom_sheet_height_changed.emit(0.0, false)


func set_tab_bar_height(h: float) -> void:
	_tab_bar_height = maxf(48.0, h)
	_apply_height(_current_height)


func get_current_height() -> float:
	return _current_height


func get_collapsed_height() -> float:
	var vp_h: float = maxf(480.0, get_viewport_rect().size.y)
	return maxf(MIN_COLLAPSED_H, roundf(vp_h * COLLAPSED_RATIO))


func get_expanded_height() -> float:
	var vp_h: float = maxf(480.0, get_viewport_rect().size.y)
	return maxf(MIN_EXPANDED_H, roundf(vp_h * EXPANDED_RATIO))


func set_expanded(expand: bool, animate: bool = true) -> void:
	if not visible:
		open_sheet(expand, animate)
		return
	is_expanded = expand
	var target_h: float = get_expanded_height() if expand else get_collapsed_height()
	_update_hint_label()
	if _snap_tween != null and _snap_tween.is_valid():
		_snap_tween.kill()
	if animate:
		_snap_tween = create_tween()
		_snap_tween.tween_method(_apply_height, _current_height, target_h, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_apply_height(target_h)
	EventBus.ui_bottom_sheet_height_changed.emit(target_h, is_expanded)


func select_zone(zone_id: String, emit_signal_flag: bool = true) -> void:
	if not ZONE_UPGRADES.has(zone_id):
		return
	active_zone = zone_id
	_apply_chip_styles()
	list_scroll.scroll_vertical = 0
	if emit_signal_flag:
		AudioManager.play_sfx("click", 0.05)
		EventBus.ui_zone_filter_selected.emit(zone_id)
	refresh_cards()


func set_bulk_mode(mode: int, save_pref: bool = true) -> void:
	bulk_mode = mode if mode in [1, 10, 100, -1] else 1
	GameState.preferred_bulk_mode = bulk_mode
	_apply_bulk_styles()
	if save_pref:
		AudioManager.play_sfx("click", 0.05)
		SaveManager.save_game()
		EventBus.ui_bulk_mode_changed.emit(bulk_mode)
	refresh_cards()


func get_active_zone_upgrade_ids() -> Array[String]:
	var out: Array[String] = []
	var stage_ids: Array[String] = EconomyManager.get_stage_upgrade_ids()
	var zone_raw: Array = ZONE_UPGRADES.get(active_zone, []) as Array
	for item: Variant in zone_raw:
		var uid: String = str(item)
		if uid in stage_ids:
			out.append(uid)
	return out


func refresh_all() -> void:
	chip_station.text = Localization.tr_key("chip_station")
	chip_garage.text = Localization.tr_key("chip_garage")
	chip_wash_ev.text = Localization.tr_key("chip_wash_ev")
	_apply_chip_styles()
	_apply_bulk_styles()
	_update_hint_label()
	refresh_cards()


func refresh_cards() -> void:
	var zone_ids: Array[String] = get_active_zone_upgrade_ids()

	# 1. Featured "NÊN MUA TIẾP" card (always visible at top, evaluates active zone first then global fallback)
	var rec_info: Dictionary = EconomyManager.get_recommended_upgrade_info(zone_ids)
	if rec_info.is_empty():
		rec_info = EconomyManager.get_recommended_upgrade_info()
	var rec_uid: String = str(rec_info.get("upgrade_id", ""))

	if _recommended_card == null:
		_recommended_card = PURCHASE_CARD_SCENE.instantiate() as PurchaseCard
		_recommended_card.purchased.connect(func(_id: String) -> void: refresh_cards())
		recommended_slot.add_child(_recommended_card)

	if rec_uid.is_empty():
		_recommended_card.visible = false
	else:
		_recommended_card.visible = true
		_recommended_card.configure(rec_uid, true, bulk_mode, true)
		_recommended_card.refresh_data(rec_info)

	_refresh_minigame_shortcut()

	# 2. Rebuild list card pool only when switching zone (preserves hold-to-buy state across purchases!)
	if _built_zone != active_zone:
		for child: Node in list_container.get_children():
			child.queue_free()
		_list_cards.clear()
		_built_zone = active_zone
		for uid: String in zone_ids:
			var card: PurchaseCard = PURCHASE_CARD_SCENE.instantiate() as PurchaseCard
			card.purchased.connect(func(_id: String) -> void: refresh_cards())
			list_container.add_child(card)
			_list_cards[uid] = card

	# Offer mock ad-buy on the first unaffordable non-recommended card so all 3 button states stay clear & balanced
	var ad_offered_in_list: bool = false
	for uid: String in zone_ids:
		if not _list_cards.has(uid):
			continue
		var card: PurchaseCard = _list_cards[uid] as PurchaseCard
		# Hide duplicate of recommended card inside the scrollable list to keep UI clean
		if uid == rec_uid:
			card.visible = false
			continue
		card.visible = true
		var q: Dictionary = EconomyManager.get_upgrade_bulk_quote(uid, bulk_mode)
		var can_offer_ad: bool = false
		if not ad_offered_in_list and not bool(q.get("is_maxed", false)) and not bool(q.get("can_afford", false)):
			can_offer_ad = true
			ad_offered_in_list = true
		card.configure(uid, false, bulk_mode, can_offer_ad)
		card.refresh_data()


func _apply_chip_styles() -> void:
	for k: Variant in _chip_buttons.keys():
		var b: Button = _chip_buttons[k] as Button
		b.theme_type_variation = &"BtnChipActive" if str(k) == active_zone else &"BtnChipInactive"


func _refresh_minigame_shortcut() -> void:
	if _minigame_shortcut_card == null:
		_minigame_shortcut_card = PanelContainer.new()
		_minigame_shortcut_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_minigame_shortcut_card.theme_type_variation = &"CardRecommended"
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		_minigame_shortcut_card.add_child(hb)

		_minigame_shortcut_title = Label.new()
		_minigame_shortcut_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_minigame_shortcut_title.theme_type_variation = &"LabelGoldValue"
		_minigame_shortcut_title.clip_text = true
		hb.add_child(_minigame_shortcut_title)

		_minigame_shortcut_btn = Button.new()
		_minigame_shortcut_btn.custom_minimum_size = Vector2(88, 38)
		_minigame_shortcut_btn.focus_mode = Control.FOCUS_NONE
		_minigame_shortcut_btn.theme_type_variation = &"BtnGoldAd"
		UIFeedbackHelper.wire_tactile_button(_minigame_shortcut_btn, 12)
		_minigame_shortcut_btn.pressed.connect(func() -> void:
			if _minigame_shortcut_mode.is_empty():
				return
			AudioManager.play_sfx("click", 0.05)
			EventBus.ui_service_minigame_requested.emit(_minigame_shortcut_mode)
		)
		hb.add_child(_minigame_shortcut_btn)
		recommended_slot.add_child(_minigame_shortcut_card)

	var show_garage: bool = active_zone == "parking" and GameState.get_upgrade_level("tire_garage") >= 1
	var show_ev: bool = active_zone == "car_wash" and EconomyManager.get_ev_bay_count() >= 1
	if show_garage:
		_minigame_shortcut_mode = "tire_torque"
		_minigame_shortcut_title.text = Localization.tr_key("sheet_mg_garage_shortcut")
		_minigame_shortcut_btn.text = Localization.tr_key("sheet_mg_play_btn")
		_minigame_shortcut_card.visible = true
	elif show_ev:
		_minigame_shortcut_mode = "ev_balance"
		_minigame_shortcut_title.text = Localization.tr_key("sheet_mg_ev_shortcut")
		_minigame_shortcut_btn.text = Localization.tr_key("sheet_mg_play_btn")
		_minigame_shortcut_card.visible = true
	else:
		_minigame_shortcut_mode = ""
		_minigame_shortcut_card.visible = false


func _apply_bulk_styles() -> void:
	for k: Variant in _bulk_buttons.keys():
		var b: Button = _bulk_buttons[k] as Button
		b.theme_type_variation = &"BtnChipActive" if int(k) == bulk_mode else &"BtnChipInactive"


func _update_hint_label() -> void:
	drag_hint_label.text = Localization.tr_key("sheet_drag_collapse" if is_expanded else "sheet_drag_expand")


func _recompute_geometry() -> void:
	if not visible:
		EventBus.ui_bottom_sheet_height_changed.emit(0.0, false)
		return
	var target: float = get_expanded_height() if is_expanded else get_collapsed_height()
	_apply_height(target)
	EventBus.ui_bottom_sheet_height_changed.emit(target, is_expanded)


func _apply_height(h: float) -> void:
	_current_height = clampf(h, 0.0, get_expanded_height() * 1.05)
	offset_bottom = -_tab_bar_height
	offset_top = -(_tab_bar_height + _current_height)


func _on_handle_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.index == 0:
			if st.pressed:
				_begin_drag(st.position.y)
			else:
				_end_drag()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == 0 and _dragging:
			_update_drag(sd.relative.y)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_begin_drag(mb.global_position.y)
			else:
				_end_drag()
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_update_drag(mm.relative.y)


func _begin_drag(y_pos: float) -> void:
	if _snap_tween != null and _snap_tween.is_valid():
		_snap_tween.kill()
	_dragging = true
	_drag_moved = false
	_drag_start_y = y_pos
	_drag_start_h = _current_height


func _update_drag(dy: float) -> void:
	if absf(dy) > 1.5:
		_drag_moved = true
	_apply_height(_current_height - dy)


func _end_drag() -> void:
	if not _dragging:
		return
	_dragging = false
	if not _drag_moved:
		# Tap on drag handle toggles collapsed <-> expanded
		AudioManager.play_sfx("click", 0.04)
		set_expanded(not is_expanded, true)
		return
	var mid: float = (get_collapsed_height() + get_expanded_height()) * 0.5
	var delta_h: float = _current_height - _drag_start_h
	if _current_height < get_collapsed_height() * 0.72 or (not is_expanded and delta_h < -28.0):
		close_sheet(true)
	elif delta_h > 26.0:
		set_expanded(true, true)
	elif delta_h < -26.0:
		set_expanded(false, true)
	else:
		set_expanded(_current_height >= mid, true)


func _on_scene_tapped() -> void:
	if visible:
		close_sheet(true)
