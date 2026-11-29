class_name MapLandPlotView
extends Node2D
## Expandable landmark plot on the 800x960 station map (Billboard / Truck Park / Driver Rest Stop).
## Displays vacant fenced plot -> Lv.1 landmark -> Lv.2 upgraded landmark with pulsing price tag.

var plot_id: String = ""
var _world_rect: Rect2 = Rect2()
var _sprite: Sprite2D = null
var _tag_bg: ColorRect = null
var _tag_label: Label = null
var _tex_vacant: Texture2D = null
var _tex_lv1: Texture2D = null
var _tex_lv2: Texture2D = null
var _night_glow: Node2D = null
var _pulse: float = 0.0
var _glow_t: float = 0.0


func setup(pid: String) -> void:
	plot_id = pid
	var pdef: Dictionary = EconomyManager.get_map_plot_def(pid)
	var r_arr: Array = pdef.get("world_rect", [0, 0, 96, 64]) as Array
	if r_arr.size() >= 4:
		_world_rect = Rect2(float(r_arr[0]), float(r_arr[1]), float(r_arr[2]), float(r_arr[3]))
	position = _world_rect.position
	z_index = 0

	var p_vac: String = str(pdef.get("sprite_vacant", ""))
	var p_1: String = str(pdef.get("sprite_lv1", ""))
	var p_2: String = str(pdef.get("sprite_lv2", ""))
	if ResourceLoader.exists(p_vac):
		_tex_vacant = load(p_vac) as Texture2D
	if ResourceLoader.exists(p_1):
		_tex_lv1 = load(p_1) as Texture2D
	if ResourceLoader.exists(p_2):
		_tex_lv2 = load(p_2) as Texture2D

	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture = _tex_vacant
	add_child(_sprite)

	_night_glow = Node2D.new()
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_night_glow.material = add_mat
	_night_glow.z_index = 2
	_night_glow.draw.connect(_on_draw_night_glow)
	add_child(_night_glow)

	_tag_bg = ColorRect.new()
	var tag_w: float = clampf(_world_rect.size.x - 6.0, 86.0, 120.0)
	_tag_bg.position = Vector2((_world_rect.size.x - tag_w) * 0.5, -14.0)
	_tag_bg.size = Vector2(tag_w, 15.0)
	_tag_bg.color = Color(0.16, 0.08, 0.12, 0.90)
	_tag_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tag_bg)

	var font_bold: Font = load("res://assets/fonts/pixel_vi_bold.fnt") as Font
	_tag_label = Label.new()
	_tag_label.position = Vector2.ZERO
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
		EventBus.map_land_upgraded.connect(func(up_id: String, _l: int, _c: float) -> void:
			if up_id == plot_id:
				refresh_visual()
		)
		EventBus.language_changed.connect(func(_l: String) -> void: refresh_visual())

	refresh_visual()


func get_world_rect() -> Rect2:
	return _world_rect


func refresh_visual() -> void:
	if GameState == null or EconomyManager == null or _sprite == null:
		return
	var lvl: int = GameState.get_map_land_level(plot_id)
	var max_lvl: int = EconomyManager.get_map_plot_max_level(plot_id)
	if lvl <= 0:
		_sprite.texture = _tex_vacant
	elif lvl == 1:
		_sprite.texture = _tex_lv1
	else:
		_sprite.texture = _tex_lv2

	if lvl < max_lvl:
		var cost: float = EconomyManager.get_map_plot_next_cost(plot_id)
		var can_buy: bool = EconomyManager.can_upgrade_map_plot(plot_id)
		_tag_bg.visible = (lvl == 0) or can_buy
		if _tag_bg.visible:
			var prefix: String = Localization.tr_key("store_land_world_tag") if Localization != null else "MUA ĐẤT"
			_tag_label.text = "%s %s" % [prefix, NumberFormatter.format_currency(cost)]
			_tag_label.add_theme_color_override("font_color", Color("#7bf28d") if can_buy else Color("#ffe066"))
			_tag_bg.color = Color(0.10, 0.24, 0.14, 0.92) if can_buy else Color(0.18, 0.09, 0.12, 0.90)
	else:
		_tag_bg.visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	if is_instance_valid(_tag_bg) and _tag_bg.visible:
		_pulse += delta * 4.0
		_tag_bg.position.y = -14.0 + sin(_pulse) * 1.8
	if is_instance_valid(_night_glow) and GameState != null:
		var nf: float = GameState.time_manager.get_night_factor()
		var show_g: bool = nf > 0.25 and GameState.get_map_land_level(plot_id) >= 1
		_night_glow.visible = show_g
		if show_g:
			_glow_t += delta * 3.2
			_night_glow.queue_redraw()


func _on_draw_night_glow() -> void:
	if GameState == null:
		return
	var lvl: int = GameState.get_map_land_level(plot_id)
	var nf: float = clampf((GameState.time_manager.get_night_factor() - 0.25) / 0.55, 0.0, 1.0)
	if lvl <= 0 or nf <= 0.01:
		return
	var sh: float = 0.85 + 0.15 * sin(_glow_t)
	if plot_id == "land_billboard":
		var col: Color = Color(0.28, 0.96, 0.96, 0.36 * nf * sh) if lvl >= 2 else Color(1.0, 0.82, 0.36, 0.30 * nf * sh)
		_night_glow.draw_rect(Rect2(6.0, 4.0, _world_rect.size.x - 12.0, 38.0), col, true)
	elif plot_id == "land_rest_stop":
		_night_glow.draw_rect(Rect2(14.0, 12.0, _world_rect.size.x - 28.0, 34.0), Color(1.0, 0.86, 0.48, 0.28 * nf * sh), true)
	elif plot_id == "land_truck_park":
		# Crisp warm pixel floodlight beams along top logistics mast (no flat grey circles!)
		_night_glow.draw_rect(Rect2(12.0, 6.0, _world_rect.size.x - 24.0, 8.0), Color(1.0, 0.88, 0.48, 0.34 * nf * sh), true)
