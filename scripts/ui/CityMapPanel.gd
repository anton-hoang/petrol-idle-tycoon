class_name CityMapPanel
extends PanelContainer
## Mobile-portrait responsive City Map allowing players to unlock, upgrade,
## and visit multiple gas station branches across the city for compounding profits.

signal close_requested()

const MAP_DESIGN_W: float = 420.0
const MAP_DESIGN_H: float = 154.0

var branch_system: BranchSystem = null
var selected_branch_id: String = "branch_village"
var _pin_buttons: Dictionary = {} # branch_id -> TextureButton
var _pin_labels: Dictionary = {} # branch_id -> Label

var _tex_pin_locked: Texture2D = null
var _tex_pin_owned: Texture2D = null
var _tex_pin_active: Texture2D = null

@onready var header_ribbon: PanelContainer = $VBox/HeaderRibbon
@onready var title_label: Label = $VBox/HeaderRibbon/Header/TitleLabel
@onready var btn_close: Button = $VBox/HeaderRibbon/Header/BtnClose
@onready var summary_label: Label = $VBox/SummaryLabel
@onready var map_canvas: TextureRect = $VBox/MapFrame/MapCanvas
@onready var pins_layer: Control = $VBox/MapFrame/MapCanvas/PinsLayer
@onready var inspector_card: PanelContainer = $VBox/InspectorCard

@onready var info_name_lbl: Label = $VBox/InspectorCard/Inspector/InfoVBox/NameLabel
@onready var info_income_lbl: Label = $VBox/InspectorCard/Inspector/InfoVBox/IncomeLabel
@onready var info_bonus_lbl: Label = $VBox/InspectorCard/Inspector/InfoVBox/BonusLabel
@onready var btn_action: Button = $VBox/InspectorCard/Inspector/ActionVBox/BtnAction
@onready var btn_visit: Button = $VBox/InspectorCard/Inspector/ActionVBox/BtnVisit


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIThemeHelper.style_ribbon_header(header_ribbon)
	UIThemeHelper.style_card_cream(inspector_card)
	UIThemeHelper.style_button_variant(btn_close, "red")
	UIThemeHelper.style_button_variant(btn_visit, "blue")

	_tex_pin_locked = load("res://assets/sprites/ui/ui_map_pin_locked_01.png") as Texture2D
	_tex_pin_owned = load("res://assets/sprites/ui/ui_map_pin_owned_01.png") as Texture2D
	_tex_pin_active = load("res://assets/sprites/ui/ui_map_pin_active_01.png") as Texture2D
	map_canvas.texture = load("res://assets/sprites/ui/ui_city_map_bg_01.png") as Texture2D

	btn_close.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		close_requested.emit()
	)
	btn_action.pressed.connect(_on_action_pressed)
	btn_visit.pressed.connect(_on_visit_pressed)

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
	_build_map_pins()
	refresh_all()


func _build_map_pins() -> void:
	for child: Node in pins_layer.get_children():
		child.queue_free()
	_pin_buttons.clear()
	_pin_labels.clear()

	for bid: String in EconomyManager.get_branch_ids():
		var bd: Dictionary = EconomyManager.get_branch_def(bid)
		var pos_arr: Array = bd.get("map_pos", [60, 60]) as Array
		var mx: float = float(pos_arr[0]) if pos_arr.size() >= 1 else 60.0
		var my: float = float(pos_arr[1]) if pos_arr.size() >= 2 else 60.0
		var nx: float = clampf(mx / MAP_DESIGN_W, 0.06, 0.94)
		var ny: float = clampf(my / MAP_DESIGN_H, 0.14, 0.86)

		var btn: TextureButton = TextureButton.new()
		btn.texture_normal = _tex_pin_locked
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		btn.anchor_left = nx
		btn.anchor_right = nx
		btn.anchor_top = ny
		btn.anchor_bottom = ny
		btn.offset_left = -10.0
		btn.offset_right = 10.0
		btn.offset_top = -22.0
		btn.offset_bottom = 2.0
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void:
			selected_branch_id = bid
			AudioManager.play_sfx("click", 0.06)
			refresh_all()
		)
		pins_layer.add_child(btn)
		_pin_buttons[bid] = btn

		var tag: Label = Label.new()
		tag.anchor_left = nx
		tag.anchor_right = nx
		tag.anchor_top = ny
		tag.anchor_bottom = ny
		tag.offset_left = -24.0
		tag.offset_right = 24.0
		tag.offset_top = 1.0
		tag.offset_bottom = 14.0
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.add_theme_color_override("font_color", Color("#fff6bd"))
		tag.add_theme_color_override("font_shadow_color", Color("#1a2134"))
		tag.add_theme_constant_override("shadow_offset_x", 1)
		tag.add_theme_constant_override("shadow_offset_y", 1)
		pins_layer.add_child(tag)
		_pin_labels[bid] = tag


func refresh_all() -> void:
	if branch_system == null:
		return
	var ids: Array[String] = EconomyManager.get_branch_ids()
	if ids.is_empty():
		return
	if not _pin_buttons.has(selected_branch_id):
		selected_branch_id = ids[0]

	title_label.text = Localization.tr_key("map_title")
	var owned: int = GameState.get_unlocked_branch_count()
	var total_rate: float = EconomyManager.get_total_branch_passive_income_per_sec()
	summary_label.text = Localization.tr_key("map_summary", {
		"owned": owned,
		"total": ids.size(),
		"rate": NumberFormatter.format_currency(total_rate)
	})

	for bid: String in ids:
		var lvl: int = GameState.get_branch_level(bid)
		var btn: TextureButton = _pin_buttons[bid] as TextureButton
		var tag: Label = _pin_labels[bid] as Label
		if lvl <= 0:
			btn.texture_normal = _tex_pin_locked
			var ucost: float = EconomyManager.get_branch_unlock_cost(bid)
			tag.text = NumberFormatter.format_currency(ucost)
			tag.add_theme_color_override("font_color", Color("#e6dccf"))
		else:
			btn.texture_normal = _tex_pin_active if bid == GameState.active_branch_id else _tex_pin_owned
			var rate: float = EconomyManager.get_branch_income_per_sec(bid)
			tag.text = "Lv%d %s" % [lvl, NumberFormatter.format_currency(rate)]
			tag.add_theme_color_override("font_color", Color("#ffe066") if bid == selected_branch_id else Color("#fff6bd"))

		btn.scale = Vector2(1.15, 1.15) if bid == selected_branch_id else Vector2.ONE

	_refresh_inspector()


func _refresh_inspector() -> void:
	var bd: Dictionary = EconomyManager.get_branch_def(selected_branch_id)
	if bd.is_empty():
		return
	var lvl: int = GameState.get_branch_level(selected_branch_id)
	var max_lvl: int = int(bd.get("max_level", 25))
	var bname: String = Localization.tr_key(str(bd.get("name_key", selected_branch_id)))

	if lvl <= 0:
		info_name_lbl.text = "%s (%s)" % [bname, Localization.tr_key("map_branch_locked")]
		var base_preview: float = EconomyManager.compute_branch_income(
			float(bd.get("base_income_per_sec", 0.0)),
			float(bd.get("income_level_growth", 1.25)),
			1,
			EconomyManager.get_global_income_multiplier()
		)
		info_income_lbl.text = Localization.tr_key("map_branch_income", {"val": NumberFormatter.format_currency(base_preview)})
		var unlock_cost: float = EconomyManager.get_branch_unlock_cost(selected_branch_id)
		btn_action.text = Localization.tr_key("map_btn_open_branch", {"cost": NumberFormatter.format_currency(unlock_cost)})
		btn_action.disabled = GameState.money + 0.0001 < unlock_cost
		UIThemeHelper.style_button_variant(btn_action, "gold")
		btn_visit.visible = false
	else:
		var status_suffix: String = (" [%s]" % Localization.tr_key("map_branch_active")) if selected_branch_id == GameState.active_branch_id else ""
		info_name_lbl.text = "%s - %s%s" % [bname, Localization.tr_key("lvl_short", {"lvl": lvl}), status_suffix]
		var rate: float = EconomyManager.get_branch_income_per_sec(selected_branch_id)
		info_income_lbl.text = Localization.tr_key("map_branch_income", {"val": NumberFormatter.format_currency(rate)})
		if lvl >= max_lvl:
			btn_action.text = Localization.tr_key("btn_maxed")
			btn_action.disabled = true
		else:
			var upg_cost: float = EconomyManager.get_branch_upgrade_cost(selected_branch_id)
			btn_action.text = Localization.tr_key("map_btn_upgrade_branch", {"cost": NumberFormatter.format_currency(upg_cost)})
			btn_action.disabled = GameState.money + 0.0001 < upg_cost
			UIThemeHelper.style_button_variant(btn_action, "green")
		btn_visit.visible = true
		btn_visit.text = Localization.tr_key("map_btn_visit")
		btn_visit.disabled = (selected_branch_id == GameState.active_branch_id)

	var btype: String = str(bd.get("global_bonus_type", "none"))
	var bval: int = int(roundf(float(bd.get("global_bonus_value", 0.0)) * 100.0))
	match btype:
		"global_income_mult":
			info_bonus_lbl.text = Localization.tr_key("map_bonus_income", {"pct": bval})
		"spawn_rate_mult":
			info_bonus_lbl.text = Localization.tr_key("map_bonus_spawn", {"pct": bval})
		"vip_weight_mult":
			info_bonus_lbl.text = Localization.tr_key("map_bonus_vip", {"pct": bval})
		_:
			info_bonus_lbl.text = Localization.tr_key("map_bonus_none")


func _on_action_pressed() -> void:
	if branch_system == null:
		return
	if GameState.get_branch_level(selected_branch_id) <= 0:
		branch_system.unlock_branch(selected_branch_id)
	else:
		branch_system.upgrade_branch(selected_branch_id)
	refresh_all()


func _on_visit_pressed() -> void:
	if branch_system == null:
		return
	if branch_system.visit_branch(selected_branch_id):
		close_requested.emit()
