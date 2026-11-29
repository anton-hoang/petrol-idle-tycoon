class_name StoreExpansionPlot
extends Node2D
## Expandable Mini-Mart 24/7 Annex situated cleanly on the North-West sidewalk plaza
## (Rect2(36, 24, 124, 58)) with:
## - Animated automatic sliding glass doors at (98, 82)
## - 3-tier upgradeable outdoor Seating Tables & Chairs (2 / 4 / 6 seats) where guests sit & sip coffee!

const PLOT_RECT: Rect2 = Rect2(36.0, 24.0, 124.0, 58.0)
const ENTRANCE_WORLD_POS: Vector2 = Vector2(98.0, 82.0)
const DOOR_INSIDE_WORLD_POS: Vector2 = Vector2(98.0, 70.0)
const INTERIOR_SHOP_SPOTS: Array[Vector2] = [
	Vector2(78.0, 78.0),
	Vector2(98.0, 76.0),
	Vector2(118.0, 78.0)
]

# 3 upgradeable table sets (local to PLOT_RECT.position = (36, 24)):
# Table 0 (Lv.1+): Left apron of Mini-Mart (world x=58, y=92)
# Table 1 (Lv.2+): Right apron of Mini-Mart (world x=138, y=92)
# Table 2 (Lv.3):  West sidewalk lounge beside utility pole (world x=-10, y=82)
const TABLE_LOCAL_CENTERS: Array[Vector2] = [
	Vector2(22.0, 68.0),
	Vector2(102.0, 68.0),
	Vector2(-46.0, 58.0)
]

# Exact pixel bounds of the double sliding glass doors inside bld_store_land_lv2_01.png (124x58)
const DOOR_OPENING_RECT: Rect2 = Rect2(49.0, 34.0, 27.0, 14.0)
const DOOR_OPEN_SPEED: float = 4.4
const DOOR_CLOSE_SPEED: float = 2.6

static var _active_instance: StoreExpansionPlot = null

var _sprite: Sprite2D = null
var _door_node: Node2D = null
var _seating_node: Node2D = null
var _tag_bg: ColorRect = null
var _tag_label: Label = null
var _tex_vacant: Texture2D = null
var _tex_lv1: Texture2D = null
var _tex_lv2: Texture2D = null
var _neon_node: Node2D = null
var _pulse: float = 0.0
var _neon_time: float = 0.0
var _door_open: float = 0.0 # 0.0 = closed, 1.0 = fully slid open
var _door_hold_timer: float = 0.0
var _seat_occupants: Dictionary = {} # seat_idx (int) -> owner_id (int)


static func get_active() -> StoreExpansionPlot:
	if is_instance_valid(_active_instance):
		return _active_instance
	return null


func _ready() -> void:
	_active_instance = self
	position = PLOT_RECT.position
	z_index = 0
	_tex_vacant = load("res://assets/sprites/buildings/bld_store_land_vacant_01.png") as Texture2D
	_tex_lv1 = load("res://assets/sprites/buildings/bld_store_land_lv1_01.png") as Texture2D
	_tex_lv2 = load("res://assets/sprites/buildings/bld_store_land_lv2_01.png") as Texture2D

	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture = _tex_vacant
	add_child(_sprite)

	# Animated automatic sliding glass doors for Lv.2 24H Mini-Mart
	_door_node = Node2D.new()
	_door_node.z_index = 0
	_door_node.draw.connect(_on_draw_sliding_doors)
	add_child(_door_node)

	# Upgradeable Mini-Mart outdoor tables & chairs (Lv.1 = 2 seats, Lv.2 = 4 seats, Lv.3 = 6 seats)
	_seating_node = Node2D.new()
	_seating_node.z_index = 0
	_seating_node.draw.connect(_on_draw_seating)
	add_child(_seating_node)

	# Additive night neon glow for Lv.2 "24H" Mini-Mart Wing & Lv.1/Lv.3 warm café string lights
	_neon_node = Node2D.new()
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_neon_node.material = add_mat
	_neon_node.z_index = 1
	_neon_node.draw.connect(_on_draw_night_neon)
	add_child(_neon_node)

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
		EventBus.store_seating_upgraded.connect(func(_l: int, _c: float) -> void: refresh_visual())
		EventBus.minimart_door_triggered.connect(trigger_door)
		EventBus.language_changed.connect(func(_l: String) -> void: refresh_visual())

	refresh_visual()


func _exit_tree() -> void:
	if _active_instance == self:
		_active_instance = null


func get_world_rect() -> Rect2:
	return PLOT_RECT


func trigger_door(hold_sec: float = 1.2) -> void:
	if GameState == null or GameState.store_land_level < 2:
		return
	_door_hold_timer = maxf(_door_hold_timer, hold_sec)
	if is_instance_valid(_door_node):
		_door_node.queue_redraw()


func get_door_open_amount() -> float:
	return _door_open


func get_seating_slot_defs() -> Array[Dictionary]:
	## Returns currently unlocked seat descriptors (2 per seating upgrade level, up to 6).
	var out: Array[Dictionary] = []
	if GameState == null or GameState.get_upgrade_level("convenience_store") <= 0 or GameState.store_land_level <= 0:
		return out
	var seat_lvl: int = clampi(GameState.store_seating_level, 0, TABLE_LOCAL_CENTERS.size())
	for t_i: int in range(seat_lvl):
		var tc_world: Vector2 = PLOT_RECT.position + TABLE_LOCAL_CENTERS[t_i]
		out.append({
			"seat_idx": t_i * 2,
			"table_idx": t_i,
			"world_pos": tc_world + Vector2(-13.0, 2.0),
			"table_pos": tc_world,
			"face_left": false
		})
		out.append({
			"seat_idx": t_i * 2 + 1,
			"table_idx": t_i,
			"world_pos": tc_world + Vector2(13.0, 2.0),
			"table_pos": tc_world,
			"face_left": true
		})
	return out


func reserve_seat(owner_id: int) -> Dictionary:
	var slots: Array[Dictionary] = get_seating_slot_defs()
	if slots.is_empty():
		return {}
	# Shuffle preference so guests spread naturally across tables
	var free_slots: Array[Dictionary] = []
	for s: Dictionary in slots:
		var idx: int = int(s["seat_idx"])
		if not _seat_occupants.has(idx):
			free_slots.append(s)
	if free_slots.is_empty():
		return {}
	var chosen: Dictionary = free_slots[randi() % free_slots.size()]
	_seat_occupants[int(chosen["seat_idx"])] = owner_id
	return chosen


func release_seat(seat_idx: int, owner_id: int = -1) -> void:
	if seat_idx < 0 or not _seat_occupants.has(seat_idx):
		return
	if owner_id < 0 or int(_seat_occupants[seat_idx]) == owner_id:
		_seat_occupants.erase(seat_idx)


func get_occupied_seat_count() -> int:
	return _seat_occupants.size()


func refresh_visual() -> void:
	if GameState == null or EconomyManager == null:
		visible = false
		return
	var store_open: bool = GameState.get_upgrade_level("convenience_store") >= 1
	visible = store_open
	if not store_open:
		_door_open = 0.0
		_door_hold_timer = 0.0
		_seat_occupants.clear()
		return

	var land_lvl: int = GameState.store_land_level
	var max_lvl: int = EconomyManager.get_store_land_max_level()
	if land_lvl <= 0:
		_sprite.texture = _tex_vacant
	elif land_lvl == 1:
		_sprite.texture = _tex_lv1
	else:
		_sprite.texture = _tex_lv2

	if is_instance_valid(_door_node):
		_door_node.visible = (land_lvl >= 2)
		if not _door_node.visible:
			_door_open = 0.0
			_door_hold_timer = 0.0
		else:
			_door_node.queue_redraw()

	var max_seats: int = EconomyManager.get_store_seating_seat_count()
	for occ_k: Variant in _seat_occupants.keys().duplicate():
		if int(occ_k) >= max_seats:
			_seat_occupants.erase(occ_k)

	if is_instance_valid(_seating_node):
		_seating_node.visible = (land_lvl >= 1 and GameState.store_seating_level >= 1)
		if _seating_node.visible:
			_seating_node.queue_redraw()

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
	if not visible:
		return
	if is_instance_valid(_tag_bg) and _tag_bg.visible:
		_pulse += delta * 4.2
		_tag_bg.position.y = -14.0 + sin(_pulse) * 1.8

	# Smooth automatic sliding glass door motion (Lv.2 24H Mini-Mart)
	if is_instance_valid(_door_node) and _door_node.visible:
		var prev_open: float = _door_open
		if _door_hold_timer > 0.0:
			_door_hold_timer = maxf(0.0, _door_hold_timer - delta)
			_door_open = move_toward(_door_open, 1.0, DOOR_OPEN_SPEED * delta)
		else:
			_door_open = move_toward(_door_open, 0.0, DOOR_CLOSE_SPEED * delta)
		if absf(_door_open - prev_open) > 0.0005:
			_door_node.queue_redraw()

	if is_instance_valid(_neon_node):
		var nf: float = GameState.time_manager.get_night_factor() if GameState != null else 0.0
		var show_neon: bool = nf > 0.14 and GameState != null and GameState.store_land_level >= 1
		_neon_node.visible = show_neon
		if show_neon:
			_neon_time += delta * 3.6
			_neon_node.queue_redraw()


func _on_draw_sliding_doors() -> void:
	# Smooth ease-out curve for crisp mechanical automatic sliding door feel
	var eased: float = 1.0 - pow(1.0 - clampf(_door_open, 0.0, 1.0), 2.0)

	# Motion sensor LED centered on lintel above doorway (amber idle -> bright emerald when open)
	var sensor_col: Color = Color("#58f28d") if eased > 0.08 else Color("#ffba38")
	_door_node.draw_rect(Rect2(60.0, 32.0, 5.0, 2.0), Color("#252130"), true)
	_door_node.draw_rect(Rect2(61.0, 32.0, 3.0, 1.5), sensor_col, true)

	if eased <= 0.005:
		return

	# 1. Warm lit Mini-Mart interior revealed behind sliding glass doors
	var dx: float = DOOR_OPENING_RECT.position.x
	var dy: float = DOOR_OPENING_RECT.position.y
	var dw: float = DOOR_OPENING_RECT.size.x
	var dh: float = DOOR_OPENING_RECT.size.y

	_door_node.draw_rect(Rect2(dx, dy, dw, dh), Color("#f6e7c1"), true)
	_door_node.draw_rect(Rect2(dx, dy, dw, 3.0), Color("#463e54"), true)
	_door_node.draw_rect(Rect2(dx + 2.0, dy + 4.0, dw - 4.0, 2.0), Color("#e6584f"), true)
	_door_node.draw_rect(Rect2(dx + 2.0, dy + 7.0, dw - 4.0, 2.0), Color("#3baea0"), true)
	for tx: int in range(int(dx), int(dx + dw), 4):
		_door_node.draw_rect(Rect2(float(tx), dy + 10.0, 2.0, 4.0), Color("#e2cf9e"), true)

	# Warm welcoming interior light spill onto the red doormat as doors part!
	var spill_w: float = 10.0 + 15.0 * eased
	_door_node.draw_rect(
		Rect2(62.5 - spill_w * 0.5, 48.0, spill_w, 6.0),
		Color(1.0, 0.92, 0.62, 0.34 * eased),
		true
	)

	# 2. Left & Right glass door leaves sliding cleanly apart into side pockets
	var leaf_full_w: float = 13.0
	var vis_w: float = maxf(2.5, leaf_full_w * (1.0 - eased * 0.78))
	var frame_c: Color = Color("#5cb2d6")
	var glass_c: Color = Color("#a4e8fa", 0.92)
	var shine_c: Color = Color("#eefcff", 0.75)
	var stile_c: Color = Color("#252130")

	_door_node.draw_rect(Rect2(dx, dy, vis_w, dh), frame_c, true)
	if vis_w > 3.0:
		_door_node.draw_rect(Rect2(dx + 1.0, dy + 1.0, vis_w - 2.0, dh - 2.0), glass_c, true)
		_door_node.draw_line(
			Vector2(dx + 2.0, dy + 2.0),
			Vector2(dx + minf(vis_w - 2.0, 5.0), dy + 6.0),
			shine_c,
			1.0
		)
	_door_node.draw_rect(Rect2(dx + vis_w - 1.0, dy, 1.0, dh), stile_c, true)

	var right_x: float = (dx + dw) - vis_w
	_door_node.draw_rect(Rect2(right_x, dy, vis_w, dh), frame_c, true)
	if vis_w > 3.0:
		_door_node.draw_rect(Rect2(right_x + 1.0, dy + 1.0, vis_w - 2.0, dh - 2.0), glass_c, true)
		_door_node.draw_line(
			Vector2(right_x + 2.0, dy + 2.0),
			Vector2(right_x + minf(vis_w - 2.0, 5.0), dy + 6.0),
			shine_c,
			1.0
		)
	_door_node.draw_rect(Rect2(right_x, dy, 1.0, dh), stile_c, true)


func _on_draw_seating() -> void:
	if GameState == null or GameState.store_land_level <= 0:
		return
	var seat_lvl: int = clampi(GameState.store_seating_level, 0, TABLE_LOCAL_CENTERS.size())
	if seat_lvl <= 0:
		return
	var ink: Color = Color("#252130")
	var sh_col: Color = Color("#1c1a29", 0.28)

	for t_i: int in range(seat_lvl):
		var c: Vector2 = TABLE_LOCAL_CENTERS[t_i]

		# Lv.3 deluxe wooden patio deck mat under each seating group
		if seat_lvl >= 3:
			_seating_node.draw_rect(Rect2(c.x - 19.0, c.y - 8.0, 38.0, 17.0), Color("#b59872", 0.72), true)
			_seating_node.draw_rect(Rect2(c.x - 19.0, c.y - 8.0, 38.0, 17.0), Color("#7d6040", 0.80), false, 1.0)

		# Ground shadows under chairs & table
		_seating_node.draw_rect(Rect2(c.x - 16.0, c.y - 2.0, 32.0, 10.0), sh_col, true)

		# Left & Right Chairs / Stools
		for side: float in [-13.0, 13.0]:
			var sx: float = c.x + side
			var sy: float = c.y
			if seat_lvl == 1:
				# Vietnamese blue plastic sidewalk stools
				_seating_node.draw_rect(Rect2(sx - 4.0, sy - 3.0, 8.0, 7.0), Color("#2b78d6"), true)
				_seating_node.draw_rect(Rect2(sx - 3.0, sy - 2.0, 6.0, 3.0), Color("#5aa4f5"), true)
				_seating_node.draw_rect(Rect2(sx - 4.0, sy - 3.0, 8.0, 7.0), ink, false, 1.0)
			elif seat_lvl == 2:
				# Warm cedar wooden cafe chairs with backrest
				var back_x: float = sx - 5.0 if side < 0.0 else sx + 2.0
				_seating_node.draw_rect(Rect2(sx - 4.0, sy - 3.0, 8.0, 7.0), Color("#b87a4b"), true)
				_seating_node.draw_rect(Rect2(back_x, sy - 5.0, 3.0, 9.0), Color("#8c522c"), true)
				_seating_node.draw_rect(Rect2(sx - 4.0, sy - 3.0, 8.0, 7.0), ink, false, 1.0)
			else:
				# Lv.3 cushioned teal bistro chairs with dark wood frame
				var back_x3: float = sx - 5.0 if side < 0.0 else sx + 2.0
				_seating_node.draw_rect(Rect2(sx - 4.5, sy - 3.5, 9.0, 8.0), Color("#2e8b7d"), true)
				_seating_node.draw_rect(Rect2(sx - 3.0, sy - 2.0, 6.0, 4.0), Color("#54bfaa"), true)
				_seating_node.draw_rect(Rect2(back_x3, sy - 6.0, 3.0, 10.0), Color("#6e3d20"), true)
				_seating_node.draw_rect(Rect2(sx - 4.5, sy - 3.5, 9.0, 8.0), ink, false, 1.0)

		# Center Table
		var tbl_top: Color = Color("#ece6d8") if seat_lvl == 1 else (Color("#c48652") if seat_lvl == 2 else Color("#8c4f2b"))
		var tbl_edge: Color = Color("#b8b0a2") if seat_lvl == 1 else (Color("#8f5630") if seat_lvl == 2 else Color("#5e3219"))
		_seating_node.draw_rect(Rect2(c.x - 8.0, c.y - 5.0, 16.0, 11.0), tbl_top, true)
		_seating_node.draw_rect(Rect2(c.x - 8.0, c.y + 4.0, 16.0, 2.5), tbl_edge, true)
		_seating_node.draw_rect(Rect2(c.x - 8.0, c.y - 5.0, 16.0, 11.5), ink, false, 1.0)

		# Lv.3 cream linen table runner
		if seat_lvl >= 3:
			_seating_node.draw_rect(Rect2(c.x - 7.0, c.y - 1.5, 14.0, 3.5), Color("#f6ebd2"), true)

		# Pixel drinks & snacks on the tabletop (iced tea / iced coffee cups)
		_seating_node.draw_rect(Rect2(c.x - 5.0, c.y - 3.0, 3.0, 3.5), Color("#6b3e26"), true)
		_seating_node.draw_rect(Rect2(c.x - 4.5, c.y - 3.5, 2.0, 1.5), Color("#eefcff"), true)
		_seating_node.draw_rect(Rect2(c.x + 2.0, c.y - 2.0, 3.0, 3.5), Color("#d89a3c"), true)
		_seating_node.draw_rect(Rect2(c.x + 2.5, c.y - 2.5, 2.0, 1.5), Color("#eefcff"), true)

		# Lv.2+ Striped Café Parasol / Umbrella tucked cleanly at top-back corner of table
		if seat_lvl >= 2:
			var uc: Vector2 = c + Vector2(0.0, -7.0)
			var u_col1: Color = Color("#e04f44") if (t_i % 2 == 0) else Color("#2ca69c")
			var u_col2: Color = Color("#fff4dc")
			if t_i == 2:
				u_col1 = Color("#f0a830")
			_seating_node.draw_line(Vector2(c.x, c.y - 1.0), uc, Color("#5e3c24"), 1.5)
			_seating_node.draw_rect(Rect2(uc.x - 7.0, uc.y - 4.0, 14.0, 5.0), u_col1, true)
			_seating_node.draw_rect(Rect2(uc.x - 3.0, uc.y - 4.0, 6.0, 5.0), u_col2, true)
			_seating_node.draw_rect(Rect2(uc.x - 7.0, uc.y - 4.0, 14.0, 5.0), ink, false, 1.0)
			_seating_node.draw_rect(Rect2(uc.x - 1.0, uc.y - 5.0, 2.0, 1.5), Color("#ffe066"), true)


func _on_draw_night_neon() -> void:
	if GameState == null:
		return
	var nf: float = clampf((GameState.time_manager.get_night_factor() - 0.14) / 0.55, 0.0, 1.0)
	if nf <= 0.01:
		return
	var shimmer: float = 0.82 + 0.18 * sin(_neon_time)
	if GameState.store_land_level >= 2:
		# Glowing 24H rooftop neon plaque halo (cyan + gold)
		_neon_node.draw_rect(Rect2(32.0, 4.0, 60.0, 22.0), Color(0.28, 0.96, 0.94, 0.34 * nf * shimmer), true)
		_neon_node.draw_rect(Rect2(38.0, 8.0, 48.0, 14.0), Color(1.0, 0.85, 0.30, 0.48 * nf * shimmer), true)
		# Cyan LED roof fascia strip glow
		_neon_node.draw_rect(Rect2(4.0, 24.0, 116.0, 7.0), Color(0.24, 0.95, 0.96, 0.44 * nf), true)
		# Warm golden glass storefront spill onto front apron
		_neon_node.draw_rect(Rect2(10.0, 34.0, 34.0, 16.0), Color(1.0, 0.88, 0.56, 0.32 * nf), true)
		_neon_node.draw_rect(Rect2(80.0, 34.0, 34.0, 16.0), Color(1.0, 0.88, 0.56, 0.32 * nf), true)
		_neon_node.draw_rect(Rect2(48.0, 36.0, 28.0, 20.0), Color(0.55, 0.94, 1.0, 0.30 * nf), true)
	elif GameState.store_land_level == 1:
		# Warm cafe patio string lights along striped awning
		for lx: float in [14.0, 32.0, 50.0, 68.0, 86.0, 104.0]:
			_neon_node.draw_circle(Vector2(lx, 20.0), 4.5, Color(1.0, 0.84, 0.42, 0.45 * nf * shimmer))

	# Lv.3 Fairy-light warm lantern glow over outdoor seating lounge tables at night
	if GameState.store_seating_level >= 3:
		for tc: Vector2 in TABLE_LOCAL_CENTERS:
			_neon_node.draw_circle(tc + Vector2(0.0, -6.0), 9.0, Color(1.0, 0.86, 0.44, 0.34 * nf * shimmer))
