class_name WorldBackgroundBuilder
extends Node2D
## Builds and animates 5 distinct regional 7-band vertical portrait worlds for Gas Empire:
##   1. branch_village  ("LÀNG QUÊ"):   Misty hills, rice paddies, winding canal, wooden bridge, village huts, bamboo fence, lotus pond.
##   2. branch_town     ("THỊ TRẤN"):   Golden town skyline, brick market avenue, shophouses, striped vendor stalls, stone rail, town fountain.
##   3. branch_highway  ("QUỐC LỘ 1A"): Rugged mountains, viaduct, horizontal expressway + live cars + QL1A gantry, chevron barriers, warehouses.
##   4. branch_downtown ("TRUNG TÂM"):  Twilight skyscrapers, glass office towers, urban pocket park + fountain, sleek steel bollards, LED plaza.
##   5. branch_ecoport  ("CẢNG XANH"):  Coastal horizon + spinning wind turbines, harbor ocean, docked cargo ship, gantry cranes, containers, marina.
## Focal gameplay pad (Band 4 + Band 5 Boulevard + Rival Lot + Landmarks) stays 100% aligned across all 5 maps!

const TILE_SIZE: int = 16
const MIN_TX: int = -10 # world X = -160
const MAX_TX: int = 44  # world X = +704
const MIN_TY: int = -17 # world Y = -272
const MAX_TY: int = 45  # world Y = +720

const BRANCH_SKY_TOP_COLORS: Dictionary = {
	"branch_village": Color("#95bed9"),
	"branch_town": Color("#c8b8d6"),
	"branch_highway": Color("#7fa2bd"),
	"branch_downtown": Color("#465884"),
	"branch_ecoport": Color("#7ac4d6")
}

const BRANCH_BOTTOM_COLORS: Dictionary = {
	"branch_village": Color("#6d9073"),
	"branch_town": Color("#8b8075"),
	"branch_highway": Color("#555a66"),
	"branch_downtown": Color("#4a4f5e"),
	"branch_ecoport": Color("#4a8298")
}

var _terrain_layer: TileMapLayer = null
var _decal_layer: TileMapLayer = null
var _sky_node: Node2D = null
var _overlay_fx_node: Node2D = null
var _shadow_node: Node2D = null
var _props_root: Node2D = null
var _swaying_palms: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _highway_cars: Array[Dictionary] = []
var _time: float = 0.0
var _branch_id: String = "branch_village"
var _gate_label: Label = null
var _initialized: bool = false


func initialize(terrain: TileMapLayer, decals: TileMapLayer) -> void:
	_terrain_layer = terrain
	_decal_layer = decals
	_build_layers()
	_initialized = true
	_rebuild_for_active_branch()


func get_active_branch_id() -> String:
	return _branch_id


static func get_branch_sky_top_color(branch_id: String) -> Color:
	return BRANCH_SKY_TOP_COLORS.get(branch_id, Color("#95bed9")) as Color


static func get_branch_bottom_color(branch_id: String) -> Color:
	return BRANCH_BOTTOM_COLORS.get(branch_id, Color("#6d9073")) as Color


func apply_branch_style(branch_id: String) -> void:
	var normalized: String = branch_id if BRANCH_SKY_TOP_COLORS.has(branch_id) else "branch_village"
	_branch_id = normalized
	if not _initialized:
		return
	_rebuild_for_active_branch()


func _rebuild_for_active_branch() -> void:
	_populate_tilemaps()
	_populate_world_props()
	if is_instance_valid(_sky_node):
		_sky_node.queue_redraw()
	if is_instance_valid(_overlay_fx_node):
		_overlay_fx_node.queue_redraw()
	if is_instance_valid(_shadow_node):
		_shadow_node.queue_redraw()


func _build_layers() -> void:
	# 1. Band 1 distant sky, horizon & drifting clouds (lowest z)
	_sky_node = Node2D.new()
	_sky_node.name = "SkyBackdrop"
	_sky_node.z_index = -3
	_sky_node.draw.connect(_on_draw_sky)
	add_child(_sky_node)

	_clouds = [
		{"x": -60.0, "y": -236.0, "w": 66.0, "spd": 4.2},
		{"x": 140.0, "y": -220.0, "w": 84.0, "spd": 3.1},
		{"x": 340.0, "y": -242.0, "w": 72.0, "spd": 3.8},
		{"x": 520.0, "y": -218.0, "w": 58.0, "spd": 4.7}
	]

	_highway_cars = [
		{"x": -120.0, "y": -94.0, "dir": 1.0, "spd": 78.0, "w": 22.0, "col": Color("#e05246")},
		{"x": 190.0, "y": -94.0, "dir": 1.0, "spd": 64.0, "w": 30.0, "col": Color("#3878c8")},
		{"x": 490.0, "y": -94.0, "dir": 1.0, "spd": 86.0, "w": 20.0, "col": Color("#f2c144")},
		{"x": 580.0, "y": -64.0, "dir": -1.0, "spd": 72.0, "w": 28.0, "col": Color("#ece6d8")},
		{"x": 240.0, "y": -64.0, "dir": -1.0, "spd": 88.0, "w": 20.0, "col": Color("#40a89a")},
		{"x": -40.0, "y": -64.0, "dir": -1.0, "spd": 66.0, "w": 26.0, "col": Color("#d47e3c")}
	]

	# 2. Animated regional landmarks & road/parking markings layer
	_overlay_fx_node = Node2D.new()
	_overlay_fx_node.name = "WorldDetailsOverlay"
	_overlay_fx_node.z_index = 0
	_overlay_fx_node.draw.connect(_on_draw_world_details)
	add_child(_overlay_fx_node)

	# 3. Unified 60-degree directional shadow layer for focal architecture
	_shadow_node = Node2D.new()
	_shadow_node.name = "UnifiedShadowLayer"
	_shadow_node.z_index = 1
	_shadow_node.draw.connect(_on_draw_unified_shadows)
	add_child(_shadow_node)

	# 4. Multi-variant pixel-art world props container
	_props_root = Node2D.new()
	_props_root.name = "WorldProps"
	_props_root.z_index = 1
	add_child(_props_root)


func _dirt_road_center_x(world_y: float) -> float:
	var t: float = clampf((world_y + 150.0) / 160.0, 0.0, 1.0)
	return 268.0 + sin(t * PI * 1.15) * 34.0 + t * 24.0


func _tile_hash(tx: int, ty: int, mod_n: int) -> int:
	var h: int = abs((tx * 73856093) ^ (ty * 19349663) ^ 192837)
	return h % maxi(1, mod_n)


func _populate_tilemaps() -> void:
	if _terrain_layer == null or _decal_layer == null:
		return
	var ts: TileSet = load("res://assets/tilesets/world_ground_tileset.tres") as TileSet
	if ts == null:
		return
	_terrain_layer.tile_set = ts
	_decal_layer.tile_set = ts
	_terrain_layer.clear()
	_decal_layer.clear()

	for ty: int in range(MIN_TY, MAX_TY):
		var wy: float = float(ty * TILE_SIZE)
		for tx: int in range(MIN_TX, MAX_TX):
			var wx: float = float(tx * TILE_SIZE)
			var v6: int = _tile_hash(tx, ty, 6)
			if wy < -144.0:
				continue

			var atlas_c: Vector2i = _pick_branch_tile(tx, ty, wx, wy, v6)
			_terrain_layer.set_cell(Vector2i(tx, ty), 0, atlas_c)
			_scatter_branch_decal(tx, ty, wy, atlas_c)


func _pick_branch_tile(tx: int, ty: int, wx: float, wy: float, v6: int) -> Vector2i:
	# --- BAND 2 (Y = -144..16): COMPLETELY DISTINCT PER MAP! ---
	if wy < 16.0:
		match _branch_id:
			"branch_town":
				# Straight brick market avenue + wide paved town market square!
				if wx >= 240.0 and wx < 320.0:
					return Vector2i(v6, 5) # Paved town street
				elif wy >= -48.0:
					return Vector2i(v6, 3) # Brick market square plaza
				elif wx >= 192.0 and wx < 368.0:
					return Vector2i(v6, 3) # Shophouse sidewalk apron
				else:
					return Vector2i(v6, 0) # Town backyard gardens
			"branch_highway":
				# Elevated horizontal 2-lane Expressway (y=-112..-48) + off-ramp + red-dirt embankment!
				if wy >= -112.0 and wy < -48.0:
					if wy >= -80.0 and wy < -64.0:
						return Vector2i(4, 8) # Double yellow expressway divider
					elif (wy >= -96.0 and wy < -80.0) or (wy >= -64.0 and wy < -48.0):
						return Vector2i(5, 8) if (tx % 2 == 0) else Vector2i(v6, 5)
					else:
						return Vector2i(v6, 5)
				elif wy >= -48.0 and wx >= 240.0 and wx < 320.0:
					return Vector2i(v6, 5) # Asphalt highway off-ramp into station!
				elif wy >= -48.0 and (wx >= 224.0 and wx < 336.0):
					return Vector2i(v6, 4) # Concrete ramp shoulder
				else:
					return Vector2i(v6, 1) # Red-earth rocky highway embankment
			"branch_downtown":
				# Concrete urban district + manicured central Urban Pocket Park!
				if wx >= 208.0 and wx < 368.0 and wy >= -112.0 and wy < -16.0:
					if (wx >= 272.0 and wx < 304.0) or (wy >= -80.0 and wy < -64.0):
						return Vector2i(v6, 3) # Cross-shaped park promenade paths
					return Vector2i(v6, 0) # Lush downtown pocket park lawn
				elif wy >= -16.0 and wx >= 240.0 and wx < 336.0:
					return Vector2i(v6, 4) # Grand downtown stone entry plaza
				else:
					return Vector2i(v6, 4) # Concrete modern urban city blocks
			"branch_ecoport":
				# Deep harbor ocean (y=-144..-64) + seawall + concrete container pier!
				if wy < -64.0:
					return Vector2i(v6, 6) # Open coastal harbor water
				elif wy < -48.0:
					return Vector2i(v6, 4) # Harbor concrete quay edge
				else:
					if wx >= 448.0 and wy >= -32.0:
						return Vector2i(v6, 0) # Eco green lawn for Rest Stop
					return Vector2i(v6, 4) # Container terminal concrete pier
			_:
				# branch_village: Curved dirt road + winding canal + organic rice paddies!
				var road_cx: float = _dirt_road_center_x(wy + 8.0)
				var dist_road: float = absf((wx + 8.0) - road_cx)
				var canal_y: float = -44.0 + sin(wx * 0.018) * 6.0
				if dist_road < 18.0:
					return Vector2i(v6, 1)
				elif dist_road < 32.0:
					return Vector2i(2 if wx < road_cx else 3, 7)
				elif absf(wy - canal_y) < 9.0:
					return Vector2i(v6, 6)
				elif wy >= canal_y - 22.0 and wy < canal_y - 8.0:
					return Vector2i(7, 7)
				elif wy > canal_y + 8.0 and wy <= canal_y + 22.0:
					return Vector2i(0, 8)
				elif (wx < 120.0 or wx > 440.0) and wy < -48.0:
					return Vector2i(v6, 2)
				else:
					return Vector2i(v6, 0)

	# --- BAND 3 (Y = 16..96): Sidewalk & transition strip ---
	if wy < 32.0:
		match _branch_id:
			"branch_town":
				return Vector2i(v6, 5) if (wx >= 240.0 and wx < 320.0) else Vector2i(v6, 3)
			"branch_highway":
				if wx >= 240.0 and wx < 320.0:
					return Vector2i(v6, 5)
				return Vector2i(v6, 4)
			"branch_downtown", "branch_ecoport":
				return Vector2i(v6, 3) if wx < 448.0 else Vector2i(v6, 0)
			_:
				var road_cx2: float = _dirt_road_center_x(16.0)
				if absf((wx + 8.0) - road_cx2) < 24.0:
					return Vector2i(v6, 1)
				return Vector2i(4, 7)
	if wy < 96.0:
		if wx >= 448.0 and wy < 48.0:
			return Vector2i(v6, 0) if _branch_id in ["branch_village", "branch_town", "branch_ecoport"] else Vector2i(v6, 4)
		if _branch_id == "branch_highway":
			return Vector2i(v6, 4) # Industrial concrete highway apron
		return Vector2i(v6, 3) # Sidewalk pavers (including NW Mini-Mart plaza!)

	# --- BAND 4 (Y = 96..256): FOCAL PLAYER STATION PAD (100% consistent gameplay layout!) ---
	if wy < 208.0:
		if wx >= 224.0 and wx < 464.0 and wy < 192.0:
			return Vector2i(v6, 4)
		elif wx >= 112.0 and wx < 224.0 and wy < 176.0:
			return Vector2i(v6, 4) if _branch_id == "branch_highway" else Vector2i(v6, 3)
		elif wx >= 464.0 and wx < 560.0 and wy < 176.0:
			return Vector2i(v6, 4)
		else:
			return Vector2i(v6, 5)
	if wy < 224.0:
		return Vector2i(6, 7) if (wx >= 224.0 and wx < 464.0) else Vector2i(v6, 5)
	if wy < 256.0:
		return Vector2i(v6, 5)

	# --- BAND 5 (Y = 256..320): 2-LANE MAIN BOULEVARD ---
	if wy < 320.0:
		var is_crosswalk: bool = (wx >= 256.0 and wx < 296.0)
		if is_crosswalk:
			return Vector2i(6, 8)
		elif wy >= 272.0 and wy < 288.0:
			return Vector2i(4, 8)
		elif (wy >= 256.0 and wy < 272.0) or (wy >= 288.0 and wy < 304.0):
			return Vector2i(5, 8) if (tx % 2 == 0) else Vector2i(v6, 5)
		return Vector2i(v6, 5)

	# --- BAND 6 (Y = 320..512): OPPOSITE-STREET RIVAL LOT + REGIONAL SOUTH SURROUNDINGS ---
	if wy < 336.0:
		if wx >= 224.0 and wx < 464.0:
			return Vector2i(v6, 5)
		return Vector2i(1, 8)
	if wy < 352.0:
		if wx >= 224.0 and wx < 464.0:
			return Vector2i(v6, 5)
		if _branch_id in ["branch_town", "branch_downtown"]:
			return Vector2i(v6, 3)
		elif _branch_id in ["branch_highway", "branch_ecoport"]:
			return Vector2i(v6, 4)
		return Vector2i(2, 8)
	if wy < 496.0:
		if wx >= 224.0 and wx < 464.0 and wy < 480.0:
			return Vector2i(v6, 4) if wy > 368.0 else Vector2i(v6, 5)
		match _branch_id:
			"branch_town":
				return Vector2i(v6, 3) if wx < 224.0 else Vector2i(v6, 0) # Left brick promenade, right town park
			"branch_highway":
				return Vector2i(v6, 1) # Dry rocky highway shoulder
			"branch_downtown":
				return Vector2i(v6, 3) # Granite downtown square
			"branch_ecoport":
				return Vector2i(v6, 4) if wx < 224.0 else Vector2i(v6, 0) # Left container yard, right solar eco-park
			_:
				return Vector2i(v6, 0)
	if wy < 512.0:
		if _branch_id in ["branch_highway", "branch_downtown", "branch_ecoport"]:
			return Vector2i(v6, 4)
		return Vector2i(3, 8)

	# --- BAND 7 (Y = 512..704): REGIONAL LOWER DISTRICT ---
	match _branch_id:
		"branch_highway":
			return Vector2i(v6, 5) if wy < 560.0 else Vector2i(v6, 4) # Service road + warehouse concrete pad
		"branch_downtown":
			return Vector2i(v6, 4) if wy < 560.0 else Vector2i(v6, 3) # Downtown commercial promenade
		"branch_ecoport":
			if wx >= 384.0 and wy >= 544.0:
				return Vector2i(v6, 6) # Harbor marina slip!
			return Vector2i(v6, 4) if wy < 560.0 else Vector2i(v6, 3)
		"branch_town":
			return Vector2i(v6, 3) # Full tiled town market lane & fountain square
		_:
			if wy < 560.0:
				return Vector2i(v6, 3)
			return Vector2i(v6, 0) if wx >= 416.0 else Vector2i(v6, 3)


func _scatter_branch_decal(tx: int, ty: int, wy: float, atlas_c: Vector2i) -> void:
	var dh: int = _tile_hash(tx + 31, ty - 17, 100)
	if atlas_c.y == 0 and dh < 22:
		var dec: int = 0 if dh < 10 else (1 if dh < 17 else 3)
		_decal_layer.set_cell(Vector2i(tx, ty), 0, Vector2i(dec, 9))
	elif atlas_c.y == 1 and dh < 18:
		_decal_layer.set_cell(Vector2i(tx, ty), 0, Vector2i(2 if dh < 12 else 3, 9))
	elif atlas_c.y == 3 and dh < 11:
		_decal_layer.set_cell(Vector2i(tx, ty), 0, Vector2i(3 if dh < 5 else 4, 9))
	elif atlas_c.y == 4 and dh < 12:
		_decal_layer.set_cell(Vector2i(tx, ty), 0, Vector2i(4 if dh < 7 else 5, 9))
	elif atlas_c.y == 5 and wy >= 240.0 and wy < 320.0:
		if tx in [10, 22, 31] and ty == 19:
			_decal_layer.set_cell(Vector2i(tx, ty), 0, Vector2i(7, 9))
		elif dh < 8:
			_decal_layer.set_cell(Vector2i(tx, ty), 0, Vector2i(5 if dh < 4 else 6, 9))


func _add_prop(tex_path: String, pos: Vector2, z_off: int = 0, sway_phase: float = -1.0, mod_c: Color = Color.WHITE) -> Sprite2D:
	if not ResourceLoader.exists(tex_path):
		return null
	var sp: Sprite2D = Sprite2D.new()
	sp.texture = load(tex_path) as Texture2D
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.position = pos
	sp.z_index = z_off
	sp.modulate = mod_c
	if sway_phase >= 0.0:
		sp.offset = Vector2(0.0, -18.0)
		_swaying_palms.append({"sprite": sp, "phase": sway_phase})
	_props_root.add_child(sp)
	return sp


func _add_gate_sign(pos: Vector2, text_str: String, mod_c: Color = Color.WHITE) -> void:
	var gate_sp: Sprite2D = _add_prop("res://assets/sprites/props/prop_village_gate_01.png", pos, 2, -1.0, mod_c)
	if gate_sp != null:
		var font_b: Font = load("res://assets/fonts/pixel_vi_bold.fnt") as Font
		_gate_label = Label.new()
		_gate_label.position = Vector2(-26.0, -10.0)
		_gate_label.size = Vector2(52.0, 12.0)
		_gate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_gate_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if font_b != null:
			_gate_label.add_theme_font_override("font", font_b)
		_gate_label.add_theme_font_size_override("font_size", 9)
		_gate_label.add_theme_color_override("font_color", Color("#ffe484"))
		_gate_label.text = text_str
		_gate_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gate_sp.add_child(_gate_label)


func _populate_world_props() -> void:
	for child: Node in _props_root.get_children():
		child.queue_free()
	_swaying_palms.clear()
	_gate_label = null

	match _branch_id:
		"branch_town":
			_populate_props_town()
		"branch_highway":
			_populate_props_highway()
		"branch_downtown":
			_populate_props_downtown()
		"branch_ecoport":
			_populate_props_ecoport()
		_:
			_populate_props_village()


func _populate_props_village() -> void:
	# Band 2: Countryside houses, Village Gate & organic palm/banana clusters
	_add_prop("res://assets/sprites/props/prop_village_house_01.png", Vector2(118.0, -104.0), 0)
	_add_prop("res://assets/sprites/props/prop_village_house_03.png", Vector2(214.0, -118.0), 0)
	_add_prop("res://assets/sprites/props/prop_village_house_02.png", Vector2(398.0, -112.0), 0)
	_add_prop("res://assets/sprites/props/prop_village_house_04.png", Vector2(512.0, -96.0), 0)
	_add_prop("res://assets/sprites/props/prop_village_house_02.png", Vector2(-52.0, -108.0), 0)
	_add_gate_sign(Vector2(_dirt_road_center_x(-70.0), -70.0), "LÀNG QUÊ")

	var palm_clusters: Array[Dictionary] = [
		{"pos": Vector2(42.0, -76.0), "p": "prop_palm_01", "ph": 0.2},
		{"pos": Vector2(68.0, -64.0), "p": "prop_palm_02", "ph": 1.1},
		{"pos": Vector2(54.0, -48.0), "p": "prop_banana_01", "ph": 1.9},
		{"pos": Vector2(166.0, -62.0), "p": "prop_palm_03", "ph": 0.7},
		{"pos": Vector2(188.0, -54.0), "p": "prop_banana_02", "ph": 2.3},
		{"pos": Vector2(354.0, -68.0), "p": "prop_palm_02", "ph": 1.4},
		{"pos": Vector2(442.0, -62.0), "p": "prop_palm_01", "ph": 2.8},
		{"pos": Vector2(466.0, -54.0), "p": "prop_banana_01", "ph": 0.5},
		{"pos": Vector2(586.0, -82.0), "p": "prop_palm_03", "ph": 1.8},
		{"pos": Vector2(88.0, 396.0), "p": "prop_palm_01", "ph": 0.6},
		{"pos": Vector2(126.0, 422.0), "p": "prop_banana_02", "ph": 2.0},
		{"pos": Vector2(164.0, 388.0), "p": "prop_palm_03", "ph": 1.3},
		{"pos": Vector2(496.0, 392.0), "p": "prop_palm_02", "ph": 2.5},
		{"pos": Vector2(534.0, 428.0), "p": "prop_banana_01", "ph": 0.9},
		{"pos": Vector2(562.0, 386.0), "p": "prop_palm_01", "ph": 3.1}
	]
	for pc: Dictionary in palm_clusters:
		_add_prop("res://assets/sprites/props/%s.png" % str(pc["p"]), pc["pos"] as Vector2, 1, float(pc["ph"]))

	# Band 3 Sidewalk
	_add_prop("res://assets/sprites/props/prop_street_cafe_01.png", Vector2(180.0, 68.0), 1)
	_add_prop("res://assets/sprites/props/prop_street_cafe_02.png", Vector2(394.0, 56.0), 1)
	_add_prop("res://assets/sprites/props/prop_food_cart_01.png", Vector2(430.0, 52.0), 1)
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(204.0, 44.0), 2)
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(452.0, 42.0), 2)
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(18.0, 46.0), 2)

	# Band 5 Bus stop on left south sidewalk
	_add_prop("res://assets/sprites/props/prop_bus_stop_01.png", Vector2(156.0, 336.0), 2)

	# Band 7 Lower Pastel Tube Houses & Lotus Pond
	var low_tint: Color = Color(0.92, 0.92, 0.96, 0.88)
	for th: Dictionary in [
		{"x": -62.0, "y": 572.0, "v": 1}, {"x": 4.0, "y": 566.0, "v": 2},
		{"x": 66.0, "y": 576.0, "v": 3}, {"x": 128.0, "y": 568.0, "v": 4},
		{"x": 192.0, "y": 574.0, "v": 1}, {"x": 254.0, "y": 566.0, "v": 3},
		{"x": 316.0, "y": 574.0, "v": 2}, {"x": 378.0, "y": 568.0, "v": 4},
		{"x": 584.0, "y": 572.0, "v": 1}
	]:
		_add_prop("res://assets/sprites/props/prop_tubehouse_0%d.png" % int(th["v"]), Vector2(float(th["x"]), float(th["y"])), 0, -1.0, low_tint)
	_add_prop("res://assets/sprites/props/prop_lotus_pond_01.png", Vector2(492.0, 586.0), 0, -1.0, Color(0.94, 0.96, 0.98, 0.92))
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(180.0, 520.0), 2, -1.0, low_tint)
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(364.0, 520.0), 2, -1.0, low_tint)


func _populate_props_town() -> void:
	# Band 2: Bustling Market Town Shophouses flanking straight paved avenue + "THỊ TRẤN" archway
	var shophouses: Array[Dictionary] = [
		{"x": -48.0, "y": -104.0, "v": 2},
		{"x": 18.0, "y": -98.0, "v": 1},
		{"x": 86.0, "y": -106.0, "v": 4},
		{"x": 154.0, "y": -96.0, "v": 3},
		{"x": 388.0, "y": -98.0, "v": 2},
		{"x": 454.0, "y": -106.0, "v": 1},
		{"x": 522.0, "y": -96.0, "v": 4},
		{"x": 588.0, "y": -104.0, "v": 3}
	]
	for sh: Dictionary in shophouses:
		_add_prop("res://assets/sprites/props/prop_tubehouse_0%d.png" % int(sh["v"]), Vector2(float(sh["x"]), float(sh["y"])), 0)
	_add_gate_sign(Vector2(280.0, -56.0), "THỊ TRẤN", Color("#fff4dc"))

	# Tidy town street trees (no banana groves!)
	for pt: Dictionary in [
		{"pos": Vector2(216.0, -68.0), "p": "prop_palm_02", "ph": 0.4},
		{"pos": Vector2(344.0, -68.0), "p": "prop_palm_03", "ph": 1.6},
		{"pos": Vector2(516.0, 396.0), "p": "prop_palm_01", "ph": 0.8},
		{"pos": Vector2(562.0, 424.0), "p": "prop_palm_02", "ph": 2.1}
	]:
		_add_prop("res://assets/sprites/props/%s.png" % str(pt["p"]), pt["pos"] as Vector2, 1, float(pt["ph"]))

	# Band 3: Market street food cart moved left, double cafes on east!
	_add_prop("res://assets/sprites/props/prop_food_cart_01.png", Vector2(184.0, 58.0), 1)
	_add_prop("res://assets/sprites/props/prop_street_cafe_02.png", Vector2(368.0, 56.0), 1)
	_add_prop("res://assets/sprites/props/prop_street_cafe_01.png", Vector2(416.0, 58.0), 1)
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(18.0, 46.0), 2)
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(214.0, 44.0), 2)
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(452.0, 42.0), 2)

	# Band 5: Bus stop relocated to East south sidewalk!
	_add_prop("res://assets/sprites/props/prop_bus_stop_01.png", Vector2(494.0, 336.0), 2)

	# Band 6: Left town promenade street café beside Rival
	_add_prop("res://assets/sprites/props/prop_street_cafe_01.png", Vector2(138.0, 404.0), 1)
	_add_prop("res://assets/sprites/props/prop_food_cart_01.png", Vector2(178.0, 400.0), 1)

	# Band 7: Market Town lower street flanking Central Fountain (drawn in overlay at x=280, y=586)
	var low_tint: Color = Color(0.95, 0.92, 0.90, 0.90)
	for th: Dictionary in [
		{"x": -34.0, "y": 570.0, "v": 3}, {"x": 34.0, "y": 566.0, "v": 1},
		{"x": 102.0, "y": 572.0, "v": 4}, {"x": 170.0, "y": 566.0, "v": 2},
		{"x": 392.0, "y": 568.0, "v": 1}, {"x": 460.0, "y": 574.0, "v": 3},
		{"x": 528.0, "y": 566.0, "v": 2}, {"x": 594.0, "y": 572.0, "v": 4}
	]:
		_add_prop("res://assets/sprites/props/prop_tubehouse_0%d.png" % int(th["v"]), Vector2(float(th["x"]), float(th["y"])), 0, -1.0, low_tint)
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(198.0, 520.0), 2, -1.0, low_tint)
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(362.0, 520.0), 2, -1.0, low_tint)


func _populate_props_highway() -> void:
	# Band 2: Sparse rugged roadside palms on embankment (Expressway + QL1A Gantry drawn in overlay!)
	for pt: Dictionary in [
		{"pos": Vector2(-58.0, -124.0), "p": "prop_palm_03", "ph": 0.3},
		{"pos": Vector2(96.0, -126.0), "p": "prop_palm_01", "ph": 1.2},
		{"pos": Vector2(452.0, -124.0), "p": "prop_palm_02", "ph": 2.4},
		{"pos": Vector2(590.0, -120.0), "p": "prop_palm_03", "ph": 0.9},
		{"pos": Vector2(118.0, 416.0), "p": "prop_palm_03", "ph": 1.5},
		{"pos": Vector2(544.0, 408.0), "p": "prop_palm_01", "ph": 2.8}
	]:
		_add_prop("res://assets/sprites/props/%s.png" % str(pt["p"]), pt["pos"] as Vector2, 1, float(pt["ph"]), Color("#e8eedc"))

	# Band 3: Highway roadside rest food cart & café
	_add_prop("res://assets/sprites/props/prop_street_cafe_02.png", Vector2(182.0, 62.0), 1)
	_add_prop("res://assets/sprites/props/prop_food_cart_01.png", Vector2(420.0, 54.0), 1)
	# Band 5: Intercity Coach Bus Stop on left south shoulder
	_add_prop("res://assets/sprites/props/prop_bus_stop_01.png", Vector2(148.0, 336.0), 2)


func _populate_props_downtown() -> void:
	# Band 2: Urban Pocket Park trimmed trees (Glass Office Towers + Fountain + Steel Arch drawn in overlay!)
	for pt: Dictionary in [
		{"pos": Vector2(232.0, -96.0), "p": "prop_palm_01", "ph": 0.5},
		{"pos": Vector2(344.0, -96.0), "p": "prop_palm_01", "ph": 1.7},
		{"pos": Vector2(232.0, -34.0), "p": "prop_palm_02", "ph": 2.2},
		{"pos": Vector2(344.0, -34.0), "p": "prop_palm_02", "ph": 0.9}
	]:
		_add_prop("res://assets/sprites/props/%s.png" % str(pt["p"]), pt["pos"] as Vector2, 1, float(pt["ph"]))

	# Band 3: Trendy urban street cafes
	_add_prop("res://assets/sprites/props/prop_street_cafe_02.png", Vector2(182.0, 62.0), 1)
	_add_prop("res://assets/sprites/props/prop_street_cafe_02.png", Vector2(388.0, 56.0), 1)
	_add_prop("res://assets/sprites/props/prop_bus_stop_01.png", Vector2(500.0, 336.0), 2)

	# Band 7: Dense downtown commercial shophouses in cool evening-chic tint
	var urb_tint: Color = Color(0.86, 0.90, 0.98, 0.90)
	for th: Dictionary in [
		{"x": -48.0, "y": 570.0, "v": 4}, {"x": 16.0, "y": 566.0, "v": 2},
		{"x": 80.0, "y": 572.0, "v": 1}, {"x": 144.0, "y": 566.0, "v": 3},
		{"x": 208.0, "y": 570.0, "v": 4}, {"x": 384.0, "y": 568.0, "v": 2},
		{"x": 448.0, "y": 572.0, "v": 1}, {"x": 512.0, "y": 566.0, "v": 4},
		{"x": 576.0, "y": 570.0, "v": 3}
	]:
		_add_prop("res://assets/sprites/props/prop_tubehouse_0%d.png" % int(th["v"]), Vector2(float(th["x"]), float(th["y"])), 0, -1.0, urb_tint)


func _populate_props_ecoport() -> void:
	# Band 2 & Band 6: Coastal palms on eco-green strips (Harbor, Ship, Cranes & Containers drawn in overlay!)
	for pt: Dictionary in [
		{"pos": Vector2(186.0, 62.0), "p": "prop_street_cafe_02", "ph": -1.0},
		{"pos": Vector2(406.0, 56.0), "p": "prop_street_cafe_01", "ph": -1.0},
		{"pos": Vector2(512.0, 388.0), "p": "prop_palm_01", "ph": 0.4},
		{"pos": Vector2(548.0, 418.0), "p": "prop_palm_02", "ph": 1.6},
		{"pos": Vector2(582.0, 392.0), "p": "prop_palm_03", "ph": 2.7}
	]:
		_add_prop("res://assets/sprites/props/%s.png" % str(pt["p"]), pt["pos"] as Vector2, 1, float(pt["ph"]))
	_add_prop("res://assets/sprites/props/prop_bus_stop_01.png", Vector2(162.0, 336.0), 2)


func _process(delta: float) -> void:
	_time += delta
	var is_rain: bool = GameState != null and GameState.active_event_id == "rainstorm"

	for cl: Dictionary in _clouds:
		cl["x"] = float(cl["x"]) + float(cl["spd"]) * delta
		if float(cl["x"]) > 740.0:
			cl["x"] = -180.0
	if is_instance_valid(_sky_node):
		_sky_node.queue_redraw()

	# Animate distant expressway cars on Map 3 (Quốc Lộ 1A)
	if _branch_id == "branch_highway":
		for hc: Dictionary in _highway_cars:
			var nx: float = float(hc["x"]) + float(hc["dir"]) * float(hc["spd"]) * delta
			if nx > 740.0:
				nx = -180.0
			elif nx < -190.0:
				nx = 730.0
			hc["x"] = nx

	var wind_amp: float = 0.085 if is_rain else 0.032
	for p: Dictionary in _swaying_palms:
		var sp: Sprite2D = p["sprite"] as Sprite2D
		if is_instance_valid(sp):
			sp.rotation = sin(_time * (2.8 if is_rain else 1.45) + float(p["phase"])) * wind_amp

	if is_instance_valid(_overlay_fx_node):
		_overlay_fx_node.queue_redraw()


func _on_draw_sky() -> void:
	var x0: float = -160.0
	var w: float = 864.0
	var bands: Array[Dictionary] = []
	match _branch_id:
		"branch_town":
			bands = [
				{"y": -272.0, "h": 34.0, "c": Color("#c8b8d6")},
				{"y": -238.0, "h": 32.0, "c": Color("#e4c7cf")},
				{"y": -206.0, "h": 32.0, "c": Color("#f4dbc4")},
				{"y": -174.0, "h": 36.0, "c": Color("#faecd6")}
			]
		"branch_highway":
			bands = [
				{"y": -272.0, "h": 34.0, "c": Color("#7fa2bd")},
				{"y": -238.0, "h": 32.0, "c": Color("#9dbbd0")},
				{"y": -206.0, "h": 32.0, "c": Color("#c2d7e2")},
				{"y": -174.0, "h": 36.0, "c": Color("#e0eae8")}
			]
		"branch_downtown":
			bands = [
				{"y": -272.0, "h": 34.0, "c": Color("#465884")},
				{"y": -238.0, "h": 32.0, "c": Color("#696c9a")},
				{"y": -206.0, "h": 32.0, "c": Color("#9e83a4")},
				{"y": -174.0, "h": 36.0, "c": Color("#d8a69e")}
			]
		"branch_ecoport":
			bands = [
				{"y": -272.0, "h": 34.0, "c": Color("#7ac4d6")},
				{"y": -238.0, "h": 32.0, "c": Color("#9bd8e0")},
				{"y": -206.0, "h": 32.0, "c": Color("#c2ebe8")},
				{"y": -174.0, "h": 36.0, "c": Color("#e2f7f2")}
			]
		_:
			bands = [
				{"y": -272.0, "h": 34.0, "c": Color("#95bed9")},
				{"y": -238.0, "h": 32.0, "c": Color("#b2d3e6")},
				{"y": -206.0, "h": 32.0, "c": Color("#d2e6f0")},
				{"y": -174.0, "h": 36.0, "c": Color("#eef5f2")}
			]

	for b: Dictionary in bands:
		_sky_node.draw_rect(Rect2(x0, float(b["y"]), w, float(b["h"])), b["c"] as Color, true)

	for i: int in range(1, bands.size()):
		var seam_y: float = float(bands[i]["y"])
		var d_col: Color = bands[i]["c"] as Color
		for dx: int in range(int(x0), int(x0 + w), 8):
			_sky_node.draw_rect(Rect2(float(dx), seam_y - 3.0, 4.0, 3.0), d_col, true)

	# Drifting pixel clouds
	var cl_hi: Color = Color("#f6e0d4") if _branch_id == "branch_downtown" else Color("#eef5f2")
	var cl_lo: Color = Color("#b895a8") if _branch_id == "branch_downtown" else Color("#d2e6f0")
	for cl: Dictionary in _clouds:
		var cx: float = float(cl["x"])
		var cy: float = float(cl["y"])
		var cw: float = float(cl["w"])
		_sky_node.draw_rect(Rect2(cx, cy + 4.0, cw, 10.0), cl_lo, true)
		_sky_node.draw_rect(Rect2(cx + 8.0, cy - 2.0, cw * 0.65, 10.0), cl_hi, true)
		_sky_node.draw_rect(Rect2(cx + 18.0, cy - 6.0, cw * 0.36, 8.0), cl_hi, true)

	match _branch_id:
		"branch_town":
			_draw_sky_town(x0, w)
		"branch_highway":
			_draw_sky_highway(x0, w)
		"branch_downtown":
			_draw_sky_downtown(x0, w)
		"branch_ecoport":
			_draw_sky_ecoport(x0, w)
		_:
			_draw_sky_village(x0, w)


func _draw_sky_village(x0: float, w: float) -> void:
	var far_hill: PackedVector2Array = PackedVector2Array([Vector2(x0, -138.0)])
	for hx: int in range(int(x0), int(x0 + w + 24), 24):
		far_hill.append(Vector2(float(hx), -182.0 + sin(float(hx) * 0.011) * 16.0 + cos(float(hx) * 0.023) * 8.0))
	far_hill.append(Vector2(x0 + w, -138.0))
	_sky_node.draw_colored_polygon(far_hill, Color("#7ea89a"))

	var near_hill: PackedVector2Array = PackedVector2Array([Vector2(x0, -138.0)])
	for hx: int in range(int(x0), int(x0 + w + 20), 20):
		near_hill.append(Vector2(float(hx), -164.0 + cos(float(hx) * 0.015 + 1.2) * 11.0 + sin(float(hx) * 0.031) * 5.0))
	near_hill.append(Vector2(x0 + w, -138.0))
	_sky_node.draw_colored_polygon(near_hill, Color("#95ba9c"))

	for ty_off: float in [-156.0, -150.0, -144.0]:
		var pts: PackedVector2Array = PackedVector2Array()
		for hx: int in range(int(x0), int(x0 + w), 32):
			pts.append(Vector2(float(hx), ty_off + sin(float(hx) * 0.018 + ty_off * 0.1) * 2.5))
		_sky_node.draw_polyline(pts, Color("#aec7a2", 0.72), 1.5)


func _draw_sky_town(x0: float, w: float) -> void:
	# Gentle warm hills + distant provincial town roofs & iconic water tower!
	var hill: PackedVector2Array = PackedVector2Array([Vector2(x0, -138.0)])
	for hx: int in range(int(x0), int(x0 + w + 24), 24):
		hill.append(Vector2(float(hx), -168.0 + sin(float(hx) * 0.012 + 0.6) * 10.0))
	hill.append(Vector2(x0 + w, -138.0))
	_sky_node.draw_colored_polygon(hill, Color("#a89fb0"))
	# Distant tile-roof town skyline silhouettes
	for bx: int in range(-120, 660, 44):
		var bh: float = 14.0 + float((abs(bx * 17) % 16))
		_sky_node.draw_rect(Rect2(float(bx), -138.0 - bh, 34.0, bh), Color("#918194"), true)
		_sky_node.draw_rect(Rect2(float(bx) - 2.0, -142.0 - bh, 38.0, 5.0), Color("#b86b5c"), true)
	# Town Water Tower silhouette on right horizon
	_sky_node.draw_rect(Rect2(442.0, -196.0, 24.0, 18.0), Color("#7e7488"), true)
	_sky_node.draw_rect(Rect2(448.0, -178.0, 12.0, 40.0), Color("#6f657a"), true)


func _draw_sky_highway(x0: float, w: float) -> void:
	# Dramatic jagged Truong Son mountain range + elevated highway viaduct + power pylons!
	var mtn: PackedVector2Array = PackedVector2Array([Vector2(x0, -138.0)])
	for hx: int in range(int(x0), int(x0 + w + 36), 36):
		var peak: float = -196.0 + absf(sin(float(hx) * 0.013)) * 34.0 - cos(float(hx) * 0.029) * 14.0
		mtn.append(Vector2(float(hx), peak))
	mtn.append(Vector2(x0 + w, -138.0))
	_sky_node.draw_colored_polygon(mtn, Color("#6b8399"))

	var ridge: PackedVector2Array = PackedVector2Array([Vector2(x0, -138.0)])
	for hx: int in range(int(x0), int(x0 + w + 28), 28):
		ridge.append(Vector2(float(hx), -168.0 + sin(float(hx) * 0.02 + 1.5) * 14.0))
	ridge.append(Vector2(x0 + w, -138.0))
	_sky_node.draw_colored_polygon(ridge, Color("#7e9692"))

	# Distant highway concrete viaduct arches & high-voltage transmission pylons
	_sky_node.draw_rect(Rect2(x0, -154.0, w, 4.0), Color("#a8b2bd"), true)
	for px: int in range(-120, 680, 48):
		_sky_node.draw_rect(Rect2(float(px), -150.0, 6.0, 12.0), Color("#88929e"), true)
	for tx: float in [64.0, 336.0, 560.0]:
		_sky_node.draw_line(Vector2(tx - 7.0, -138.0), Vector2(tx, -198.0), Color("#586778"), 1.5)
		_sky_node.draw_line(Vector2(tx + 7.0, -138.0), Vector2(tx, -198.0), Color("#586778"), 1.5)
		_sky_node.draw_line(Vector2(tx - 12.0, -184.0), Vector2(tx + 12.0, -184.0), Color("#586778"), 1.5)
		_sky_node.draw_line(Vector2(tx - 9.0, -172.0), Vector2(tx + 9.0, -172.0), Color("#586778"), 1.5)


func _draw_sky_downtown(x0: float, w: float) -> void:
	# Layered twilight skyscraper skyline with lit golden & cyan office windows!
	var far_towers: Array[Dictionary] = [
		{"x": -110.0, "w": 42.0, "h": 68.0}, {"x": -48.0, "w": 36.0, "h": 88.0},
		{"x": 16.0, "w": 48.0, "h": 62.0}, {"x": 86.0, "w": 34.0, "h": 96.0},
		{"x": 148.0, "w": 44.0, "h": 76.0}, {"x": 222.0, "w": 38.0, "h": 106.0},
		{"x": 292.0, "w": 46.0, "h": 92.0}, {"x": 366.0, "w": 36.0, "h": 112.0},
		{"x": 430.0, "w": 52.0, "h": 80.0}, {"x": 512.0, "w": 40.0, "h": 94.0},
		{"x": 582.0, "w": 48.0, "h": 72.0}
	]
	for t: Dictionary in far_towers:
		var tx: float = float(t["x"])
		var tw: float = float(t["w"])
		var th: float = float(t["h"])
		_sky_node.draw_rect(Rect2(tx, -138.0 - th, tw, th), Color("#3c466b"), true)
		_sky_node.draw_rect(Rect2(tx + 2.0, -138.0 - th, 4.0, th), Color("#525e8a"), true)
		# Rooftop antenna spire on tall towers
		if th >= 90.0:
			_sky_node.draw_line(Vector2(tx + tw * 0.5, -138.0 - th), Vector2(tx + tw * 0.5, -154.0 - th), Color("#8c96b8"), 1.2)
			_sky_node.draw_rect(Rect2(tx + tw * 0.5 - 1.5, -156.0 - th, 3.0, 3.0), Color("#ff5b5b"), true)
		# Glowing pixel windows
		for wy_i: int in range(int(-134.0 - th + 8.0), -144, 9):
			for wx_i: int in range(int(tx + 6.0), int(tx + tw - 8.0), 8):
				if ((wx_i * 13 + wy_i * 7) % 5) != 0:
					var wcol: Color = Color("#ffe082", 0.78) if ((wx_i + wy_i) % 3 != 0) else Color("#7ef2f0", 0.70)
					_sky_node.draw_rect(Rect2(float(wx_i), float(wy_i), 4.0, 4.0), wcol, true)


func _draw_sky_ecoport(x0: float, w: float) -> void:
	# Bright sea horizon + distant islands + cargo ship silhouette + 3 SPINNING WIND TURBINES!
	_sky_node.draw_rect(Rect2(x0, -162.0, w, 24.0), Color("#4695b3"), true)
	for sx: int in range(int(x0), int(x0 + w), 36):
		var sh: float = sin(_time * 2.0 + float(sx) * 0.04) * 3.0
		_sky_node.draw_line(Vector2(float(sx) + sh, -152.0), Vector2(float(sx) + sh + 14.0, -152.0), Color("#c2f0f2", 0.55), 1.0)
	# Distant misty coastal island
	var isl: PackedVector2Array = PackedVector2Array([
		Vector2(360.0, -162.0), Vector2(410.0, -176.0), Vector2(470.0, -172.0), Vector2(530.0, -162.0)
	])
	_sky_node.draw_colored_polygon(isl, Color("#6fa8a2"))
	# 3 Animated Rotating Offshore Wind Turbines!
	for wt: Dictionary in [
		{"x": 42.0, "y": -162.0, "h": 46.0, "ph": 0.0},
		{"x": 156.0, "y": -162.0, "h": 54.0, "ph": 1.1},
		{"x": 548.0, "y": -162.0, "h": 50.0, "ph": 2.3}
	]:
		var wx: float = float(wt["x"])
		var wy: float = float(wt["y"])
		var wh: float = float(wt["h"])
		var hub: Vector2 = Vector2(wx, wy - wh)
		_sky_node.draw_line(Vector2(wx, wy), hub, Color("#eef7f5"), 2.5)
		_sky_node.draw_circle(hub, 2.5, Color("#d4e6e2"))
		var base_ang: float = _time * 1.35 + float(wt["ph"])
		for b_i: int in range(3):
			var ang: float = base_ang + float(b_i) * (TAU / 3.0)
			var tip: Vector2 = hub + Vector2(cos(ang), sin(ang)) * 18.0
			_sky_node.draw_line(hub, tip, Color("#ffffff"), 2.0)


func _on_draw_world_details() -> void:
	# 1. Branch-specific North & South landmarks/details!
	match _branch_id:
		"branch_town":
			_draw_details_town()
		"branch_highway":
			_draw_details_highway()
		"branch_downtown":
			_draw_details_downtown()
		"branch_ecoport":
			_draw_details_ecoport()
		_:
			_draw_details_village()

	# 2. Shared Focal Gameplay Forecourt Markings (Parking Lot + Pump Box + Rest Stop Walkway!)
	_overlay_fx_node.draw_rect(Rect2(448.0, 46.0, 96.0, 12.0), Color("#d9cdb9"), true)
	_overlay_fx_node.draw_rect(Rect2(448.0, 46.0, 96.0, 12.0), Color("#a19688"), false, 1.0)
	_draw_parking_lot_surface()

	_overlay_fx_node.draw_line(Vector2(292.0, 206.0), Vector2(400.0, 206.0), Color("#ffba38", 0.85), 1.5)
	_overlay_fx_node.draw_line(Vector2(292.0, 228.0), Vector2(400.0, 228.0), Color("#ece6d8", 0.65), 1.2)
	for bx: float in [310.0, 334.0, 358.0, 382.0]:
		_overlay_fx_node.draw_line(Vector2(bx - 8.0, 206.0), Vector2(bx - 8.0, 214.0), Color("#ece6d8", 0.65), 1.2)
		_overlay_fx_node.draw_line(Vector2(bx + 8.0, 206.0), Vector2(bx + 8.0, 214.0), Color("#ece6d8", 0.65), 1.2)
	for ax: float in [264.0, 344.0, 424.0]:
		_draw_road_arrow(Vector2(ax, 240.0), Vector2(1.0, 0.0))
	_draw_road_arrow(Vector2(418.0, 196.0), Vector2(0.0, 1.0))


func _draw_details_village() -> void:
	# Rice wind ripples
	for rx: float in [-96.0, -32.0, 24.0, 76.0, 462.0, 526.0, 588.0]:
		for ry: float in [-126.0, -104.0, -78.0]:
			var wave: float = sin(_time * 2.2 + rx * 0.04 + ry * 0.06)
			if wave > 0.25:
				_overlay_fx_node.draw_rect(Rect2(rx + wave * 3.0, ry, 10.0, 2.0), Color("#a6c963", 0.55 * wave), true)

	# Wooden footbridge over winding canal
	var bridge_x: float = _dirt_road_center_x(-44.0)
	_overlay_fx_node.draw_rect(Rect2(bridge_x - 16.0, -54.0, 32.0, 22.0), Color("#9c663e"), true)
	_overlay_fx_node.draw_rect(Rect2(bridge_x - 16.0, -54.0, 32.0, 22.0), Color("#252130"), false, 1.2)
	for plank_y: float in [-50.0, -45.0, -40.0, -35.0]:
		_overlay_fx_node.draw_line(Vector2(bridge_x - 15.0, plank_y), Vector2(bridge_x + 15.0, plank_y), Color("#78492c"), 1.0)

	# Canal water shimmer
	for wx: int in range(-120, 660, 48):
		var cy: float = -44.0 + sin(float(wx) * 0.018) * 6.0
		var shift: float = fmod(_time * 10.0 + float(wx), 36.0)
		if absf(float(wx) - bridge_x) > 22.0:
			_overlay_fx_node.draw_line(Vector2(float(wx) + shift * 0.3, cy), Vector2(float(wx) + shift * 0.3 + 8.0, cy), Color("#eef5f2", 0.55), 1.0)

	# Bamboo fence along y=10
	var gate_cx: float = _dirt_road_center_x(10.0)
	for fx: int in range(-110, 640, 12):
		if absf(float(fx) - gate_cx) < 36.0 or (fx >= 452 and fx <= 592):
			continue
		_overlay_fx_node.draw_rect(Rect2(float(fx), 10.0, 3.0, 11.0), Color("#b08d63"), true)
		_overlay_fx_node.draw_line(Vector2(float(fx), 13.0), Vector2(float(fx) + 12.0, 13.0), Color("#9c663e"), 1.5)
		_overlay_fx_node.draw_line(Vector2(float(fx), 18.0), Vector2(float(fx) + 12.0, 18.0), Color("#78492c"), 1.5)

	# Sagging village wires & warm Band 7 street lanterns
	_draw_sagging_wires(Vector2(18.0, 26.0), Vector2(204.0, 24.0), 10.0, 3)
	_draw_sagging_wires(Vector2(204.0, 24.0), Vector2(452.0, 22.0), 14.0, 3)
	_draw_sagging_wires(Vector2(180.0, 500.0), Vector2(364.0, 500.0), 12.0, 2)
	_draw_hanging_lanterns(180.0, 364.0, 502.0)


func _draw_details_town() -> void:
	var ink: Color = Color("#252130")
	# Paved town avenue dashed centerline & pedestrian zebra crossing
	for ay: int in range(-136, 20, 20):
		_overlay_fx_node.draw_rect(Rect2(279.0, float(ay), 2.5, 10.0), Color("#ffba38", 0.82), true)
	for zx: int in range(244, 316, 10):
		_overlay_fx_node.draw_rect(Rect2(float(zx), -22.0, 6.0, 12.0), Color("#ece6d8", 0.85), true)

	# 4 Colorful Striped Market Vendor Stalls on Band 2 Town Square!
	var stalls: Array[Dictionary] = [
		{"x": 42.0, "y": -32.0, "c1": Color("#e04f44"), "c2": Color("#fff2d6")},
		{"x": 124.0, "y": -32.0, "c1": Color("#2d86d6"), "c2": Color("#fff2d6")},
		{"x": 362.0, "y": -32.0, "c1": Color("#2ca68c"), "c2": Color("#fff2d6")},
		{"x": 438.0, "y": -32.0, "c1": Color("#e89a2c"), "c2": Color("#fff2d6")}
	]
	for st: Dictionary in stalls:
		var sx: float = float(st["x"])
		var sy: float = float(st["y"])
		_overlay_fx_node.draw_rect(Rect2(sx + 2.0, sy + 20.0, 44.0, 5.0), Color("#1c1a29", 0.25), true)
		_overlay_fx_node.draw_rect(Rect2(sx, sy, 44.0, 22.0), st["c1"] as Color, true)
		for stripe_x: int in range(0, 44, 10):
			_overlay_fx_node.draw_rect(Rect2(sx + float(stripe_x), sy, 5.0, 22.0), st["c2"] as Color, true)
		_overlay_fx_node.draw_rect(Rect2(sx, sy, 44.0, 22.0), ink, false, 1.2)
		# Tiny fruit/goods crates protruding at front of stall
		_overlay_fx_node.draw_rect(Rect2(sx + 4.0, sy + 21.0, 12.0, 5.0), Color("#9c663e"), true)
		_overlay_fx_node.draw_rect(Rect2(sx + 26.0, sy + 21.0, 12.0, 5.0), Color("#58b85c"), true)

	# Stone brick low parapet wall along y=10 (replacing bamboo fence!)
	for fx: int in range(-110, 640, 20):
		if (fx >= 232 and fx <= 324) or (fx >= 452 and fx <= 592):
			continue
		_overlay_fx_node.draw_rect(Rect2(float(fx), 11.0, 18.0, 7.0), Color("#c2b49f"), true)
		_overlay_fx_node.draw_rect(Rect2(float(fx), 11.0, 18.0, 2.0), Color("#e6dccb"), true)
		_overlay_fx_node.draw_rect(Rect2(float(fx), 11.0, 18.0, 7.0), ink, false, 1.0)

	# Town wires & festive warm market lanterns
	_draw_sagging_wires(Vector2(18.0, 26.0), Vector2(214.0, 24.0), 9.0, 2)
	_draw_sagging_wires(Vector2(214.0, 24.0), Vector2(452.0, 22.0), 12.0, 2)
	_draw_sagging_wires(Vector2(198.0, 500.0), Vector2(362.0, 500.0), 12.0, 2)
	_draw_hanging_lanterns(198.0, 362.0, 502.0)

	# Band 6 Right Town Park flowerbeds & wooden park benches
	_overlay_fx_node.draw_rect(Rect2(486.0, 444.0, 58.0, 18.0), Color("#c2b49f"), true)
	_overlay_fx_node.draw_rect(Rect2(490.0, 448.0, 50.0, 10.0), Color("#589e52"), true)
	for fl_x: float in [496.0, 508.0, 520.0, 532.0]:
		_overlay_fx_node.draw_rect(Rect2(fl_x, 451.0, 4.0, 4.0), Color("#f2685a") if int(fl_x) % 16 == 0 else Color("#ffe066"), true)

	# Band 7 Central Town Stone Fountain (x=280, y=586)
	var fc: Vector2 = Vector2(280.0, 586.0)
	_overlay_fx_node.draw_circle(fc, 28.0, Color("#b5aa9c"))
	_overlay_fx_node.draw_circle(fc, 23.0, Color("#56acc4"))
	var rip: float = 8.0 + fmod(_time * 12.0, 14.0)
	_overlay_fx_node.draw_arc(fc, rip, 0.0, TAU, 20, Color("#dff8ff", 1.0 - (rip - 8.0) / 14.0), 1.5)
	_overlay_fx_node.draw_circle(fc, 6.0, Color("#d4c8b8"))
	_overlay_fx_node.draw_circle(fc, 2.5, Color("#eefcff"))


func _draw_details_highway() -> void:
	var ink: Color = Color("#252130")
	# 1. Steel highway guardrails flanking northern Expressway (y=-112 and y=-48)
	_overlay_fx_node.draw_rect(Rect2(-150.0, -114.0, 840.0, 4.0), Color("#c8d2dc"), true)
	_overlay_fx_node.draw_rect(Rect2(-150.0, -114.0, 840.0, 4.0), ink, false, 1.0)
	for gx: int in range(-140, 680, 28):
		if gx >= 232 and gx <= 324:
			continue
		_overlay_fx_node.draw_rect(Rect2(float(gx), -50.0, 26.0, 4.0), Color("#c8d2dc"), true)
		_overlay_fx_node.draw_rect(Rect2(float(gx), -50.0, 26.0, 4.0), ink, false, 1.0)

	# 2. Live expressway cars zipping horizontally across Band 2 Expressway!
	for hc: Dictionary in _highway_cars:
		var cx: float = float(hc["x"])
		var cy: float = float(hc["y"])
		var cw: float = float(hc["w"])
		_overlay_fx_node.draw_rect(Rect2(cx + 2.0, cy + 8.0, cw, 4.0), Color("#1c1a29", 0.35), true)
		_overlay_fx_node.draw_rect(Rect2(cx, cy, cw, 10.0), hc["col"] as Color, true)
		_overlay_fx_node.draw_rect(Rect2(cx + 4.0, cy + 2.0, cw - 8.0, 5.0), Color("#b4e6f7"), true)
		_overlay_fx_node.draw_rect(Rect2(cx, cy, cw, 10.0), ink, false, 1.0)

	# 3. Iconic Green Overhead Highway Gantry Sign ("QL1A — BẮC NAM") spanning off-ramp!
	_overlay_fx_node.draw_rect(Rect2(226.0, -120.0, 5.0, 82.0), Color("#9aa6b4"), true)
	_overlay_fx_node.draw_rect(Rect2(330.0, -120.0, 5.0, 82.0), Color("#9aa6b4"), true)
	_overlay_fx_node.draw_rect(Rect2(224.0, -120.0, 112.0, 5.0), Color("#b8c4d0"), true)
	_overlay_fx_node.draw_rect(Rect2(240.0, -132.0, 80.0, 22.0), Color("#1c7a4c"), true)
	_overlay_fx_node.draw_rect(Rect2(242.0, -130.0, 76.0, 18.0), Color("#eef7f2"), false, 1.2)
	_overlay_fx_node.draw_rect(Rect2(240.0, -132.0, 80.0, 22.0), ink, false, 1.2)
	# Crisp highway directional chevrons & white route bar on gantry sign
	_overlay_fx_node.draw_rect(Rect2(252.0, -126.0, 26.0, 4.0), Color("#ffe066"), true)
	_overlay_fx_node.draw_rect(Rect2(284.0, -126.0, 26.0, 4.0), Color("#ffffff"), true)
	_draw_road_arrow(Vector2(280.0, -117.0), Vector2(0.0, 1.0))

	# 4. Yellow-Black Highway Chevron Crash Barriers along y=10 (replacing bamboo fence!)
	for bx: int in range(-110, 640, 18):
		if (bx >= 232 and bx <= 324) or (bx >= 452 and bx <= 592):
			continue
		var is_y: bool = ((bx / 18) % 2 == 0)
		_overlay_fx_node.draw_rect(Rect2(float(bx), 10.0, 16.0, 8.0), Color("#ffba38") if is_y else Color("#2e3240"), true)
		_overlay_fx_node.draw_rect(Rect2(float(bx), 10.0, 16.0, 8.0), ink, false, 1.0)

	# 5. Band 6 South Highway Milestone "KM 142" + rocky boulders
	_overlay_fx_node.draw_rect(Rect2(486.0, 366.0, 14.0, 20.0), Color("#ece6d8"), true)
	_overlay_fx_node.draw_rect(Rect2(486.0, 366.0, 14.0, 6.0), Color("#e04b3e"), true)
	_overlay_fx_node.draw_rect(Rect2(486.0, 366.0, 14.0, 20.0), ink, false, 1.0)

	# 6. Band 7 Corrugated Logistics Warehouses & Truck Depots (low contrast)
	for wh_x: float in [-40.0, 124.0, 292.0, 458.0]:
		_overlay_fx_node.draw_rect(Rect2(wh_x, 560.0, 136.0, 56.0), Color("#637282", 0.90), true)
		for rib_x: int in range(int(wh_x) + 8, int(wh_x) + 132, 10):
			_overlay_fx_node.draw_line(Vector2(float(rib_x), 562.0), Vector2(float(rib_x), 614.0), Color("#515e6d", 0.8), 1.5)
		_overlay_fx_node.draw_rect(Rect2(wh_x, 560.0, 136.0, 56.0), Color("#252130", 0.7), false, 1.2)
		_overlay_fx_node.draw_rect(Rect2(wh_x + 18.0, 554.0, 24.0, 6.0), Color("#d96b43", 0.85), true)


func _draw_details_downtown() -> void:
	var ink: Color = Color("#252130")
	var nf: float = GameState.time_manager.get_night_factor() if GameState != null else 0.0
	# 1. Twin Modern Mid-Rise Glass Office Towers flanking the Urban Pocket Park (Band 2)!
	for tw: Dictionary in [
		{"x": -64.0, "y": -132.0, "w": 110.0, "h": 114.0, "col": Color("#4a6b8a"), "trim": Color("#64d6e8")},
		{"x": 66.0, "y": -128.0, "w": 122.0, "h": 110.0, "col": Color("#5c637a"), "trim": Color("#ffba38")},
		{"x": 388.0, "y": -130.0, "w": 118.0, "h": 112.0, "col": Color("#4d6282"), "trim": Color("#58cf9a")},
		{"x": 524.0, "y": -126.0, "w": 106.0, "h": 108.0, "col": Color("#565c78"), "trim": Color("#64d6e8")}
	]:
		var x: float = float(tw["x"])
		var y: float = float(tw["y"])
		var w: float = float(tw["w"])
		var h: float = float(tw["h"])
		_overlay_fx_node.draw_rect(Rect2(x, y, w, h), tw["col"] as Color, true)
		_overlay_fx_node.draw_rect(Rect2(x + 4.0, y + 4.0, w - 8.0, 6.0), tw["trim"] as Color, true)
		for ry: int in range(int(y) + 18, int(y + h) - 10, 14):
			for rx: int in range(int(x) + 10, int(x + w) - 14, 16):
				var wc: Color = Color("#92d4ee") if ((rx + ry) % 3 != 0) else Color("#ffe69a", 0.85 + 0.15 * nf)
				_overlay_fx_node.draw_rect(Rect2(float(rx), float(ry), 10.0, 8.0), wc, true)
		_overlay_fx_node.draw_rect(Rect2(x, y, w, h), ink, false, 1.4)

	# 2. Central Urban Pocket Park Water-Jet Fountain (x=288, y=-72)
	var fc: Vector2 = Vector2(288.0, -72.0)
	_overlay_fx_node.draw_rect(Rect2(fc.x - 22.0, fc.y - 14.0, 44.0, 28.0), Color("#c4c8d0"), true)
	_overlay_fx_node.draw_rect(Rect2(fc.x - 18.0, fc.y - 10.0, 36.0, 20.0), Color("#4eb8d4"), true)
	var jet_r: float = 4.0 + fmod(_time * 10.0, 10.0)
	_overlay_fx_node.draw_arc(fc, jet_r, 0.0, TAU, 16, Color("#e4fbff", 1.0 - (jet_r - 4.0) / 10.0), 1.4)
	_overlay_fx_node.draw_circle(fc, 3.0, Color("#ffffff"))

	# 3. Sleek Steel Bollards & Glowing LED Urban Lamps along y=12 (no village fence or tangled wires!)
	for bx: int in range(-100, 630, 24):
		if (bx >= 236 and bx <= 332) or (bx >= 452 and bx <= 592):
			continue
		_overlay_fx_node.draw_rect(Rect2(float(bx), 10.0, 4.0, 9.0), Color("#383e4f"), true)
		_overlay_fx_node.draw_rect(Rect2(float(bx), 10.0, 4.0, 2.0), Color("#64e6f2", 0.75 + 0.25 * nf), true)

	# 4. Band 6 Granite Downtown Planter Boxes flanking Rival Station
	for px: float in [88.0, 152.0, 488.0, 552.0]:
		_overlay_fx_node.draw_rect(Rect2(px, 386.0, 38.0, 20.0), Color("#9fa6b2"), true)
		_overlay_fx_node.draw_rect(Rect2(px + 4.0, 390.0, 30.0, 12.0), Color("#469964"), true)
		_overlay_fx_node.draw_rect(Rect2(px, 386.0, 38.0, 20.0), ink, false, 1.0)

	# 5. Band 7 Reflective Plaza Pool (x=296, y=584)
	_overlay_fx_node.draw_rect(Rect2(252.0, 566.0, 96.0, 34.0), Color("#4498b8", 0.88), true)
	_overlay_fx_node.draw_rect(Rect2(252.0, 566.0, 96.0, 34.0), Color("#b8c2d0"), false, 2.0)


func _draw_details_ecoport() -> void:
	var ink: Color = Color("#252130")
	# 1. Animated coastal harbor waves across Band 2 ocean (y=-140..-68)
	for wy_i: int in range(-136, -68, 16):
		for wx_i: int in range(-120, 660, 52):
			var sh: float = sin(_time * 2.2 + float(wx_i) * 0.03 + float(wy_i) * 0.05) * 4.0
			_overlay_fx_node.draw_line(Vector2(float(wx_i) + sh, float(wy_i)), Vector2(float(wx_i) + sh + 12.0, float(wy_i)), Color("#d8f6fa", 0.52), 1.2)

	# 2. Docked Container Cargo Ship gently bobbing at the Harbor Pier!
	var bob: float = sin(_time * 1.6) * 1.6
	var ship_y: float = -108.0 + bob
	_overlay_fx_node.draw_rect(Rect2(138.0, ship_y, 174.0, 34.0), Color("#364558"), true)
	_overlay_fx_node.draw_rect(Rect2(138.0, ship_y + 28.0, 174.0, 6.0), Color("#c2463c"), true)
	_overlay_fx_node.draw_rect(Rect2(138.0, ship_y, 174.0, 34.0), ink, false, 1.4)
	# Bridge wheelhouse on stern
	_overlay_fx_node.draw_rect(Rect2(146.0, ship_y - 12.0, 26.0, 24.0), Color("#eef4f6"), true)
	_overlay_fx_node.draw_rect(Rect2(150.0, ship_y - 8.0, 18.0, 6.0), Color("#58b8d6"), true)
	_overlay_fx_node.draw_rect(Rect2(146.0, ship_y - 12.0, 26.0, 24.0), ink, false, 1.0)
	# Stacked colorful containers on deck
	var deck_cols: Array[Color] = [Color("#e05246"), Color("#2e78c8"), Color("#2fa68e"), Color("#eb9e32")]
	for ci: int in range(4):
		var cx: float = 180.0 + float(ci) * 30.0
		_overlay_fx_node.draw_rect(Rect2(cx, ship_y + 4.0, 26.0, 10.0), deck_cols[ci], true)
		_overlay_fx_node.draw_rect(Rect2(cx, ship_y + 16.0, 26.0, 10.0), deck_cols[(ci + 2) % 4], true)

	# 3. Harbor Quay Yellow-Black Safety Curb (y=-50) + 2 Tall Port Gantry Cranes!
	for qx: int in range(-140, 680, 16):
		_overlay_fx_node.draw_rect(Rect2(float(qx), -52.0, 14.0, 4.0), Color("#ffba38") if ((qx / 16) % 2 == 0) else Color("#2c3240"), true)
	for crane_x: float in [24.0, 376.0]:
		_overlay_fx_node.draw_rect(Rect2(crane_x, -124.0, 8.0, 92.0), Color("#e69e2c"), true)
		_overlay_fx_node.draw_rect(Rect2(crane_x + 42.0, -124.0, 8.0, 92.0), Color("#e69e2c"), true)
		_overlay_fx_node.draw_rect(Rect2(crane_x - 16.0, -124.0, 82.0, 10.0), Color("#e04f44"), true)
		_overlay_fx_node.draw_rect(Rect2(crane_x - 16.0, -124.0, 82.0, 10.0), ink, false, 1.2)

	# 4. Stacked Shipping Containers on West & East Quay Yards + South Container Yard!
	var yards: Array[Dictionary] = [
		{"x": -88.0, "y": -34.0, "c": Color("#2e78c8")}, {"x": -40.0, "y": -34.0, "c": Color("#e05246")},
		{"x": 86.0, "y": -32.0, "c": Color("#2fa68e")}, {"x": 140.0, "y": -32.0, "c": Color("#eb9e32")},
		{"x": 348.0, "y": -32.0, "c": Color("#2e78c8")},
		{"x": 74.0, "y": 384.0, "c": Color("#2fa68e")}, {"x": 124.0, "y": 384.0, "c": Color("#e05246")},
		{"x": 74.0, "y": 414.0, "c": Color("#eb9e32")}, {"x": 124.0, "y": 414.0, "c": Color("#2e78c8")}
	]
	for ct: Dictionary in yards:
		var x: float = float(ct["x"])
		var y: float = float(ct["y"])
		_overlay_fx_node.draw_rect(Rect2(x, y, 42.0, 20.0), ct["c"] as Color, true)
		for rib: int in range(int(x) + 6, int(x) + 38, 7):
			_overlay_fx_node.draw_line(Vector2(float(rib), y + 2.0), Vector2(float(rib), y + 18.0), Color(0, 0, 0, 0.22), 1.0)
		_overlay_fx_node.draw_rect(Rect2(x, y, 42.0, 20.0), ink, false, 1.2)

	# 5. Eco-Green Solar Hedge & Railing along y=10 + Solar Panel Park in Band 6 Right!
	for ex: int in range(-110, 640, 22):
		if (ex >= 232 and ex <= 324) or (ex >= 452 and ex <= 592):
			continue
		_overlay_fx_node.draw_rect(Rect2(float(ex), 11.0, 18.0, 6.0), Color("#3ea87e"), true)
		_overlay_fx_node.draw_rect(Rect2(float(ex), 11.0, 18.0, 6.0), ink, false, 1.0)

	for sx: float in [484.0, 526.0]:
		_overlay_fx_node.draw_rect(Rect2(sx, 434.0, 32.0, 18.0), Color("#235080"), true)
		_overlay_fx_node.draw_line(Vector2(sx, 443.0), Vector2(sx + 32.0, 443.0), Color("#70d6f0"), 1.0)
		_overlay_fx_node.draw_line(Vector2(sx + 16.0, 434.0), Vector2(sx + 16.0, 452.0), Color("#70d6f0"), 1.0)
		_overlay_fx_node.draw_rect(Rect2(sx, 434.0, 32.0, 18.0), ink, false, 1.0)

	# 6. Band 7 Port Terminal + Shimmering Marina Slip with 2 Bobbing Sailboats!
	for ptx: float in [16.0, 186.0]:
		_overlay_fx_node.draw_rect(Rect2(ptx, 562.0, 140.0, 48.0), Color("#4c7084", 0.90), true)
		_overlay_fx_node.draw_rect(Rect2(ptx + 12.0, 570.0, 116.0, 8.0), Color("#62d4be", 0.85), true)
		_overlay_fx_node.draw_rect(Rect2(ptx, 562.0, 140.0, 48.0), Color("#252130", 0.7), false, 1.2)
	# Wooden marina finger pier + 2 moored boats
	_overlay_fx_node.draw_rect(Rect2(384.0, 564.0, 92.0, 10.0), Color("#9c6e46"), true)
	for bi: int in range(2):
		var bx: float = 414.0 + float(bi) * 58.0
		var by: float = 592.0 + sin(_time * 2.0 + float(bi) * 1.4) * 1.5
		_overlay_fx_node.draw_rect(Rect2(bx, by, 26.0, 12.0), Color("#eef7f5"), true)
		_overlay_fx_node.draw_rect(Rect2(bx + 5.0, by + 2.0, 12.0, 7.0), Color("#3896b8"), true)
		_overlay_fx_node.draw_rect(Rect2(bx, by, 26.0, 12.0), ink, false, 1.0)


func _draw_hanging_lanterns(x1: float, x2: float, y_base: float) -> void:
	var nf: float = GameState.time_manager.get_night_factor() if GameState != null else 0.0
	for i: int in range(1, 6):
		var t: float = float(i) / 6.0
		var lx: float = lerpf(x1, x2, t)
		var sag: float = sin(t * PI) * 14.0
		var ly: float = y_base + sag
		var sw: float = sin(_time * 2.1 + float(i)) * 1.4
		_overlay_fx_node.draw_rect(Rect2(lx + sw - 3.0, ly, 6.0, 7.0), Color("#f04b3e", 0.85), true)
		_overlay_fx_node.draw_rect(Rect2(lx + sw - 1.5, ly + 1.5, 3.0, 4.0), Color("#ffe484", 0.85 + 0.15 * nf), true)


func _draw_parking_lot_surface() -> void:
	# Clean paved parking apron (x=4..116, y=106..228) flush beneath the upper sidewalk curb,
	# with open driving aisle at y=150..188 (matching ParkingCar AISLE_Y=186 with -18 sprite offset)
	var pad: Rect2 = Rect2(4.0, 106.0, 112.0, 122.0)
	_overlay_fx_node.draw_rect(pad, Color("#3a3f4e", 0.96), true)
	var curb_c: Color = Color("#c2b49f")
	var curb_dk: Color = Color("#7d7670")
	_overlay_fx_node.draw_rect(Rect2(4.0, 104.0, 112.0, 4.0), curb_c, true)
	_overlay_fx_node.draw_rect(Rect2(4.0, 108.0, 112.0, 1.5), curb_dk, true)
	_overlay_fx_node.draw_rect(Rect2(4.0, 225.0, 112.0, 3.0), curb_c, true)
	_overlay_fx_node.draw_rect(Rect2(4.0, 108.0, 3.0, 42.0), curb_c, true)
	_overlay_fx_node.draw_rect(Rect2(113.0, 108.0, 3.0, 42.0), curb_c, true)
	_overlay_fx_node.draw_rect(Rect2(4.0, 188.0, 3.0, 38.0), curb_c, true)
	_overlay_fx_node.draw_rect(Rect2(113.0, 188.0, 3.0, 38.0), curb_c, true)

	var line_c: Color = Color("#ece6d8", 0.85)
	_overlay_fx_node.draw_line(Vector2(7.0, 110.0), Vector2(113.0, 110.0), line_c, 1.5)
	_overlay_fx_node.draw_line(Vector2(7.0, 224.0), Vector2(113.0, 224.0), line_c, 1.5)
	for sx: float in [7.0, 42.0, 78.0, 113.0]:
		_overlay_fx_node.draw_line(Vector2(sx, 110.0), Vector2(sx, 148.0), line_c, 1.5)
		_overlay_fx_node.draw_line(Vector2(sx, 190.0), Vector2(sx, 224.0), line_c, 1.5)

	for cx: float in [24.0, 60.0, 96.0]:
		_overlay_fx_node.draw_rect(Rect2(cx - 8.0, 113.0, 16.0, 2.5), Color("#ffba38", 0.90), true)
		_draw_pixel_p(Vector2(cx - 3.0, 127.0), Color("#ece6d8", 0.42))
		_overlay_fx_node.draw_rect(Rect2(cx - 8.0, 219.0, 16.0, 2.5), Color("#ffba38", 0.90), true)
		_draw_pixel_p(Vector2(cx - 3.0, 202.0), Color("#ece6d8", 0.42))

	for ax: int in range(12, 108, 16):
		_overlay_fx_node.draw_rect(Rect2(float(ax), 168.0, 8.0, 1.5), Color("#ffba38", 0.45), true)

	_overlay_fx_node.draw_rect(Rect2(17.0, 99.0, 2.0, 6.0), Color("#7d7670"), true)
	_overlay_fx_node.draw_rect(Rect2(12.0, 88.0, 12.0, 12.0), Color("#1d6fd6"), true)
	_overlay_fx_node.draw_rect(Rect2(12.0, 88.0, 12.0, 12.0), Color("#252130"), false, 1.0)
	_draw_pixel_p(Vector2(15.5, 90.5), Color("#fff8e8"))


func _draw_pixel_p(pos: Vector2, col: Color) -> void:
	_overlay_fx_node.draw_rect(Rect2(pos.x, pos.y, 1.8, 7.0), col, true)
	_overlay_fx_node.draw_rect(Rect2(pos.x, pos.y, 5.5, 1.6), col, true)
	_overlay_fx_node.draw_rect(Rect2(pos.x, pos.y + 3.0, 5.5, 1.6), col, true)
	_overlay_fx_node.draw_rect(Rect2(pos.x + 4.0, pos.y, 1.6, 4.5), col, true)


func _draw_road_arrow(center: Vector2, dir: Vector2) -> void:
	var col: Color = Color("#ece6d8", 0.78)
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	_overlay_fx_node.draw_line(center - dir * 5.0, center + dir * 4.0, col, 2.0)
	_overlay_fx_node.draw_line(center + dir * 4.0, center + dir * 1.0 + perp * 3.5, col, 1.5)
	_overlay_fx_node.draw_line(center + dir * 4.0, center + dir * 1.0 - perp * 3.5, col, 1.5)


func _draw_sagging_wires(a: Vector2, b: Vector2, sag_px: float, count: int) -> void:
	for w_i: int in range(count):
		var pts: PackedVector2Array = PackedVector2Array()
		var extra_sag: float = sag_px + float(w_i) * 4.0
		var y_off: float = float(w_i) * 3.0
		for step: int in range(13):
			var t: float = float(step) / 12.0
			var p: Vector2 = a.lerp(b, t)
			p.y += y_off + sin(t * PI) * extra_sag
			pts.append(p)
		_overlay_fx_node.draw_polyline(pts, Color("#252130", 0.62), 1.0)


func _on_draw_unified_shadows() -> void:
	var sh_col: Color = Color("#1c1a29", 0.30)
	var rects: Array[Rect2] = [
		Rect2(244.0, 68.0, 214.0, 102.0),
		Rect2(131.0, 122.0, 54.0, 56.0),
		Rect2(468.0, 66.0, 86.0, 94.0),
		Rect2(192.0, 102.0, 42.0, 38.0),
		Rect2(238.0, 198.0, 18.0, 14.0),
		Rect2(244.0, 398.0, 202.0, 84.0)
	]
	for r: Rect2 in rects:
		_shadow_node.draw_rect(r, sh_col, true)
