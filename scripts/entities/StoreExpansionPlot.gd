class_name StoreExpansionPlot
extends Node2D
## Expandable land lot directly north of Tạp Hóa (Rect2(232, -24, 124, 58)):
## - Hidden while Convenience Store is still locked.
## - Lv.0: Fenced vacant plot with pulsing "MUA ĐẤT" price tag (tap to open StorePanel).
## - Lv.1: Outdoor Café & Snack Patio annex (striped awning, umbrellas, patio tables).
## - Lv.2: Full 24/7 Mini-Supermarket glass wing with glowing LED roof trim.

const PLOT_RECT: Rect2 = Rect2(232.0, -24.0, 124.0, 58.0)

var _sprite: Sprite2D = null
var _tag_bg: ColorRect = null
var _tag_label: Label = null
var _tex_vacant: Texture2D = null
var _tex_lv1: Texture2D = null
var _tex_lv2: Texture2D = null
var _pulse: float = 0.0


func _ready() -> void:
	position = PLOT_RECT.position
	z_index = 1
	_tex_vacant = load("res://assets/sprites/buildings/bld_store_land_vacant_01.png") as Texture2D
	_tex_lv1 = load("res://assets/sprites/buildings/bld_store_land_lv1_01.png") as Texture2D
	_tex_lv2 = load("res://assets/sprites/buildings/bld_store_land_lv2_01.png") as Texture2D

	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture = _tex_vacant
	add_child(_sprite)

	_tag_bg = ColorRect.new()
	_tag_bg.position = Vector2(14.0, -14.0)
	_tag_bg.size = Vector2(96.0, 15.0)
	_tag_bg.color = Color(0.16, 0.08, 0.12, 0.90)
	_tag_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tag_bg)

	var font_bold: Font = load("res://assets/fonts/pixel_vi_bold.fnt") as Font
	_tag_label = Label.new()
	_tag_label.position = Vector2(0.0, 0.0)
	_tag_label.size = _tag_bg.size
	_tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if font_bold != null:
		_tag_label.add_theme_font_override("font", font_bold)
	_tag_label.add_theme_font_size_override("font_size", 11)
	_tag_label.add_theme_color_override("font_color", Color("#ffe066"))
	_tag_label.add_theme_color_override("font_shadow_color", Color(0.08, 0.05, 0.09, 1.0))
	_tag_label.add_theme_constant_override("shadow_offset_x", 1)
	_tag_label.add_theme_constant_override("shadow_offset_y", 1)
	_tag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag_bg.add_child(_tag_label)

	if EventBus != null:
		EventBus.money_changed.connect(func(_n: float, _d: float) -> void: refresh_visual())
		EventBus.store_land_expanded.connect(func(_l: int, _c: float) -> void: refresh_visual())
		EventBus.language_changed.connect(func(_l: String) -> void: refresh_visual())

	refresh_visual()


func get_world_rect() -> Rect2:
	return PLOT_RECT


func refresh_visual() -> void:
	if GameState == null or EconomyManager == null:
		visible = false
		return
	var store_open: bool = GameState.get_upgrade_level("convenience_store") >= 1
	visible = store_open
	if not store_open:
		return

	var land_lvl: int = GameState.store_land_level
	var max_lvl: int = EconomyManager.get_store_land_max_level()
	if land_lvl <= 0:
		_sprite.texture = _tex_vacant
	elif land_lvl == 1:
		_sprite.texture = _tex_lv1
	else:
		_sprite.texture = _tex_lv2

	if land_lvl < max_lvl:
		var cost: float = EconomyManager.get_store_land_next_cost()
		var can_buy: bool = EconomyManager.can_expand_store_land()
		_tag_bg.visible = (land_lvl == 0) or can_buy
		if _tag_bg.visible:
			var prefix: String = Localization.tr_key("store_land_world_tag") if Localization != null else "MUA ĐẤT"
			_tag_label.text = "%s %s" % [prefix, NumberFormatter.format_currency(cost)]
			_tag_label.add_theme_color_override("font_color", Color("#7bf28d") if can_buy else Color("#ffe066"))
			_tag_bg.color = Color(0.10, 0.24, 0.14, 0.92) if can_buy else Color(0.18, 0.09, 0.12, 0.90)
	else:
		_tag_bg.visible = false


func _process(delta: float) -> void:
	if not visible or not is_instance_valid(_tag_bg) or not _tag_bg.visible:
		return
	_pulse += delta * 4.2
	_tag_bg.position.y = -14.0 + sin(_pulse) * 1.8
