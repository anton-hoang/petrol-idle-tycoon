class_name WorldBackgroundBuilder
extends Node2D
## Builds and animates the redesigned 7-band vertical portrait world for Gas Empire:
##   - Real Godot 4 TileMapLayer terrain (multi-variant 16x16 tiles + organic transitions)
##   - Sparse GroundDecalLayer TileMapLayer (weeds, wildflowers, pebbles, leaves, cracks, oil, puddles, manholes)
##   - Band 1 (0-12%):  Dithered sky, misty layered hills, terraced rice, drifting pixel clouds
##   - Band 2 (12-28%): Curved dirt road -> "LANG QUE" gate, 4 village house variants, palm/banana clusters,
##                      winding canal + bridge, bamboo fence, organic wind-rippled rice paddies
##   - Band 3 (28-38%): Sidewalk cafes (plastic stools), street food cart, utility poles + sagging wires
##   - Band 4 (38-58%): Focal Player Gas Station pad (stained concrete, lane markings, unified 60-deg shadows)
##   - Band 5 (58-66%): 2-lane Boulevard, connecting crosswalk to Rival, bus stop, manholes/puddles/oil
##   - Band 6 (66-86%): Opposite-street Rival Station lot (full-width framing, red-gold contrast)
##   - Band 7 (86-100%): Low-contrast pastel Vietnamese tube houses, overhead wires, lanterns, lotus pond

const TILE_SIZE: int = 16
const MIN_TX: int = -10 # world X = -160
const MAX_TX: int = 44  # world X = +704
const MIN_TY: int = -17 # world Y = -272
const MAX_TY: int = 45  # world Y = +720

var _terrain_layer: TileMapLayer = null
var _decal_layer: TileMapLayer = null
var _sky_node: Node2D = null
var _overlay_fx_node: Node2D = null
var _shadow_node: Node2D = null
var _props_root: Node2D = null
var _swaying_palms: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _time: float = 0.0
var _branch_id: String = "branch_village"
var _gate_label: Label = null


func initialize(terrain: TileMapLayer, decals: TileMapLayer) -> void:
	_terrain_layer = terrain
	_decal_layer = decals
	_build_layers()
	_populate_tilemaps()
	_populate_world_props()


func apply_branch_style(branch_id: String) -> void:
	_branch_id = branch_id
	if is_instance_valid(_gate_label):
		var short_names: Dictionary = {
			"branch_village": "LÀNG QUÊ",
			"branch_town": "THỊ TRẤN",
			"branch_highway": "QUỐC LỘ",
			"branch_downtown": "TRUNG TÂM",
			"branch_ecoport": "CẢNG XANH"
		}
		_gate_label.text = str(short_names.get(branch_id, "LÀNG QUÊ"))
	if is_instance_valid(_sky_node):
		_sky_node.queue_redraw()


func _build_layers() -> void:
	# 1. Band 1 distant sky, misty hills, terraces & drifting clouds (lowest z)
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

	# 2. Animated details layer (curved dirt road edge blending, canal ripples, rice wind waves,
	#    bamboo fence, crosswalk markings, parking/pump road markings, sagging overhead wires & lanterns)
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
	# Natural organic S-curve leading eyes from distant hills straight down to the Village Gate & Player Station!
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
			var atlas_c: Vector2i = Vector2i(v6, 0) # default hue-shifted grass

			# Band 1 (0-12%): Sky drawn on SkyBackdrop -> leave empty above Y = -144
			if wy < -144.0:
				continue

			# Band 2 (12-28%): Countryside village (grass + organic rice paddies + canal + curved dirt road)
			if wy < 16.0:
				var road_cx: float = _dirt_road_center_x(wy + 8.0)
				var dist_road: float = absf((wx + 8.0) - road_cx)
				# Winding shallow countryside canal around Y = -48..-32
				var canal_y: float = -44.0 + sin(wx * 0.018) * 6.0
				if dist_road < 18.0:
					atlas_c = Vector2i(v6, 1) # Dirt road
				elif dist_road < 32.0:
					atlas_c = Vector2i(2 if wx < road_cx else 3, 7) # Organic grass <-> dirt transition
				elif absf(wy - canal_y) < 9.0:
					atlas_c = Vector2i(v6, 6) # Canal water
				elif wy >= canal_y - 22.0 and wy < canal_y - 8.0:
					atlas_c = Vector2i(7, 7) # Grass -> canal bank
				elif wy > canal_y + 8.0 and wy <= canal_y + 22.0:
					atlas_c = Vector2i(0, 8) # Canal -> grass bank
				elif (wx < 120.0 or wx > 440.0) and wy < -48.0:
					atlas_c = Vector2i(v6, 2) # Organic rice paddies (non-uniform tufts!)
				else:
					atlas_c = Vector2i(v6, 0) # Hue-shifted grass

			# Band 3 (28-38%): Grass-to-sidewalk organic transition + village sidewalk corner
			elif wy < 32.0:
				var road_cx2: float = _dirt_road_center_x(16.0)
				if absf((wx + 8.0) - road_cx2) < 24.0:
					atlas_c = Vector2i(v6, 1) # Dirt road entering village gate
				else:
					atlas_c = Vector2i(4, 7) # Grass tufts creeping onto sidewalk!
			elif wy < 96.0:
				# Sidewalk along village street & station back plaza
				if wx >= 448.0 and wy < 48.0:
					atlas_c = Vector2i(v6, 0) # Open lawn for Driver Rest Stop
				else:
					atlas_c = Vector2i(v6, 3) # Sidewalk pavers (including NW Mini-Mart plaza!)

			# Band 4 (38-58%): FOCAL PLAYER STATION PAD (stained concrete + forecourt asphalt)
			elif wy < 208.0:
				if wx >= 224.0 and wx < 464.0 and wy < 192.0:
					atlas_c = Vector2i(v6, 4) # Stained concrete focal forecourt!
				elif wx >= 112.0 and wx < 224.0 and wy < 176.0:
					atlas_c = Vector2i(v6, 3) # Sidewalk & Garage apron
				elif wx >= 464.0 and wx < 560.0 and wy < 176.0:
					atlas_c = Vector2i(v6, 4) # EV concrete pad
				else:
					atlas_c = Vector2i(v6, 5) # Parking & station driveway asphalt
			elif wy < 224.0:
				if wx >= 224.0 and wx < 464.0:
					atlas_c = Vector2i(6, 7) # Concrete -> Asphalt station apron lip
				else:
					atlas_c = Vector2i(v6, 5)
			elif wy < 256.0:
				atlas_c = Vector2i(v6, 5) # Forecourt exit apron

			# Band 5 (58-66%): 2-LANE MAIN BOULEVARD (Y = 256..320)
			elif wy < 320.0:
				var is_crosswalk: bool = (wx >= 256.0 and wx < 296.0)
				if is_crosswalk:
					atlas_c = Vector2i(6, 8) # Zebra crosswalk linking Player <-> Rival!
				elif wy >= 272.0 and wy < 288.0:
					atlas_c = Vector2i(4, 8) # Double yellow boulevard centerline
				elif (wy >= 256.0 and wy < 272.0) or (wy >= 288.0 and wy < 304.0):
					atlas_c = Vector2i(5, 8) if (tx % 2 == 0) else Vector2i(v6, 5)
				else:
					atlas_c = Vector2i(v6, 5)

			# Band 6 (66-86%): OPPOSITE-STREET RIVAL STATION & SOUTH PARK (Y = 320..512)
			elif wy < 336.0:
				if wx >= 224.0 and wx < 464.0:
					atlas_c = Vector2i(v6, 5) # Open driveway entry into Rival station
				else:
					atlas_c = Vector2i(1, 8) # Asphalt -> South Sidewalk curb
			elif wy < 352.0:
				if wx >= 224.0 and wx < 464.0:
					atlas_c = Vector2i(v6, 5)
				else:
					atlas_c = Vector2i(2, 8) # Sidewalk -> South park grass edge
			elif wy < 496.0:
				if wx >= 224.0 and wx < 464.0 and wy < 480.0:
					atlas_c = Vector2i(v6, 4) if wy > 368.0 else Vector2i(v6, 5) # Rival forecourt & pad
				else:
					atlas_c = Vector2i(v6, 0) # Hue-shifted south park grass
			elif wy < 512.0:
				atlas_c = Vector2i(3, 8) # Park grass -> Lower pastel street sidewalk

			# Band 7 (86-100%): LOWER PASTEL TUBE HOUSE STREET & LOTUS POND (Y = 512..704)
			elif wy < 560.0:
				atlas_c = Vector2i(v6, 3) # Lower street sidewalk
			else:
				atlas_c = Vector2i(v6, 0) if wx >= 416.0 else Vector2i(v6, 3)

			_terrain_layer.set_cell(Vector2i(tx, ty), 0, atlas_c)

			# Sparse organic GroundDecalLayer scatter (ensures NO >6x6 flat patch anywhere!)
			var dh: int = _tile_hash(tx + 31, ty - 17, 100)
			if atlas_c.y == 0 and dh < 24:
				var dec: int = 0 if dh < 11 else (1 if dh < 18 else 3)
				_decal_layer.set_cell(Vector2i(tx, ty), 0, Vector2i(dec, 9))
			elif atlas_c.y == 1 and dh < 18:
				_decal_layer.set_cell(Vector2i(tx, ty), 0, Vector2i(2 if dh < 12 else 3, 9))
			elif atlas_c.y == 3 and dh < 12:
				_decal_layer.set_cell(Vector2i(tx, ty), 0, Vector2i(3 if dh < 6 else 4, 9))
			elif atlas_c.y == 4 and dh < 14:
				_decal_layer.set_cell(Vector2i(tx, ty), 0, Vector2i(4 if dh < 9 else 5, 9))
			elif atlas_c.y == 5 and wy >= 240.0 and wy < 320.0:
				if tx in [10, 22, 31] and ty == 19:
					_decal_layer.set_cell(Vector2i(tx, ty), 0, Vector2i(7, 9)) # Manhole cover
				elif dh < 8:
					_decal_layer.set_cell(Vector2i(tx, ty), 0, Vector2i(5 if dh < 4 else 6, 9)) # Oil slick / Puddle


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


func _populate_world_props() -> void:
	for child: Node in _props_root.get_children():
		child.queue_free()
	_swaying_palms.clear()

	# --- BAND 2 (12-28%): 4 Distinct Village Houses (5x4 tiles = 80x64, NO adjacent duplicates!) ---
	_add_prop("res://assets/sprites/props/prop_village_house_01.png", Vector2(118.0, -104.0), 0)
	_add_prop("res://assets/sprites/props/prop_village_house_03.png", Vector2(214.0, -118.0), 0)
	_add_prop("res://assets/sprites/props/prop_village_house_02.png", Vector2(398.0, -112.0), 0)
	_add_prop("res://assets/sprites/props/prop_village_house_04.png", Vector2(512.0, -96.0), 0)
	_add_prop("res://assets/sprites/props/prop_village_house_02.png", Vector2(-52.0, -108.0), 0)

	# Village Gate "LÀNG QUÊ" centered right on the curved dirt road north of the canal bridge
	# (zero overlap with StoreExpansionPlot at y=-24..34!)
	var gate_x: float = _dirt_road_center_x(-70.0)
	var gate_sp: Sprite2D = _add_prop("res://assets/sprites/props/prop_village_gate_01.png", Vector2(gate_x, -70.0), 2)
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
		_gate_label.text = "LÀNG QUÊ"
		_gate_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gate_sp.add_child(_gate_label)

	# Asymmetric clusters of Coconut/Areca Palms (3 variants) & Banana plants (2 variants)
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
		# South park organic clusters flanking Rival Station (broken grid!)
		{"pos": Vector2(88.0, 396.0), "p": "prop_palm_01", "ph": 0.6},
		{"pos": Vector2(126.0, 422.0), "p": "prop_banana_02", "ph": 2.0},
		{"pos": Vector2(164.0, 388.0), "p": "prop_palm_03", "ph": 1.3},
		{"pos": Vector2(496.0, 392.0), "p": "prop_palm_02", "ph": 2.5},
		{"pos": Vector2(534.0, 428.0), "p": "prop_banana_01", "ph": 0.9},
		{"pos": Vector2(562.0, 386.0), "p": "prop_palm_01", "ph": 3.1}
	]
	for pc: Dictionary in palm_clusters:
		_add_prop("res://assets/sprites/props/%s.png" % str(pc["p"]), pc["pos"] as Vector2, 1, float(pc["ph"]))

	# --- BAND 3 (28-38%): Sidewalk Cafe (plastic stools), Food Cart, Utility Poles ---
	# Positioned cleanly away from the North-West Mini-Mart Annex (x=36..160, y=24..82)
	_add_prop("res://assets/sprites/props/prop_street_cafe_01.png", Vector2(180.0, 68.0), 1)
	_add_prop("res://assets/sprites/props/prop_street_cafe_02.png", Vector2(394.0, 56.0), 1)
	_add_prop("res://assets/sprites/props/prop_food_cart_01.png", Vector2(430.0, 52.0), 1)
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(204.0, 44.0), 2)
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(452.0, 42.0), 2)
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(18.0, 46.0), 2)

	# --- BAND 5 (58-66%): Main Boulevard Bus Stop cleanly on south sidewalk (never blocking forecourt lane!) ---
	_add_prop("res://assets/sprites/props/prop_bus_stop_01.png", Vector2(156.0, 336.0), 2)

	# --- BAND 7 (86-100%): Lower Pastel Tube Houses (low contrast!) + Utility Poles + Lotus Pond ---
	var low_tint: Color = Color(0.92, 0.92, 0.96, 0.88)
	var tube_layout: Array[Dictionary] = [
		{"x": -62.0, "y": 572.0, "v": 1},
		{"x": 4.0, "y": 566.0, "v": 2},
		{"x": 66.0, "y": 576.0, "v": 3},
		{"x": 128.0, "y": 568.0, "v": 4},
		{"x": 192.0, "y": 574.0, "v": 1},
		{"x": 254.0, "y": 566.0, "v": 3},
		{"x": 316.0, "y": 574.0, "v": 2},
		{"x": 378.0, "y": 568.0, "v": 4},
		{"x": 584.0, "y": 572.0, "v": 1}
	]
	for th: Dictionary in tube_layout:
		_add_prop("res://assets/sprites/props/prop_tubehouse_0%d.png" % int(th["v"]), Vector2(float(th["x"]), float(th["y"])), 0, -1.0, low_tint)

	# Serene Lotus Pond in lower right park corner (Band 7)
	_add_prop("res://assets/sprites/props/prop_lotus_pond_01.png", Vector2(492.0, 586.0), 0, -1.0, Color(0.94, 0.96, 0.98, 0.92))
	# Lower street poles for overhead street wires & lanterns
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(180.0, 520.0), 2, -1.0, low_tint)
	_add_prop("res://assets/sprites/props/prop_utility_pole_01.png", Vector2(364.0, 520.0), 2, -1.0, low_tint)


func _process(delta: float) -> void:
	_time += delta
	var is_rain: bool = GameState != null and GameState.active_event_id == "rainstorm"

	# Drift clouds slowly across Band 1 sky
	for cl: Dictionary in _clouds:
		cl["x"] = float(cl["x"]) + float(cl["spd"]) * delta
		if float(cl["x"]) > 740.0:
			cl["x"] = -180.0
	if is_instance_valid(_sky_node):
		_sky_node.queue_redraw()

	# Gentle wind sway on palm & banana clusters
	var wind_amp: float = 0.085 if is_rain else 0.032
	for p: Dictionary in _swaying_palms:
		var sp: Sprite2D = p["sprite"] as Sprite2D
		if is_instance_valid(sp):
			sp.rotation = sin(_time * (2.8 if is_rain else 1.45) + float(p["phase"])) * wind_amp

	# Subtle animated rice ripples, canal glints & swaying lanterns
	if is_instance_valid(_overlay_fx_node):
		_overlay_fx_node.queue_redraw()


func _on_draw_sky() -> void:
	# Band 1 (0-12%, Y = -260..-140): Ordered pixel-dithered cool sky + misty hills + terraced rice + clouds
	var x0: float = -160.0
	var w: float = 864.0
	var bands: Array[Dictionary] = [
		{"y": -272.0, "h": 34.0, "c": Color("#95bed9")},
		{"y": -238.0, "h": 32.0, "c": Color("#b2d3e6")},
		{"y": -206.0, "h": 32.0, "c": Color("#d2e6f0")},
		{"y": -174.0, "h": 36.0, "c": Color("#eef5f2")}
	]
	for b: Dictionary in bands:
		_sky_node.draw_rect(Rect2(x0, float(b["y"]), w, float(b["h"])), b["c"] as Color, true)

	# Pixel dither seams between sky bands
	for seam_y: float in [-238.0, -206.0, -174.0]:
		var d_col: Color = Color("#b2d3e6") if seam_y < -220.0 else (Color("#d2e6f0") if seam_y < -190.0 else Color("#eef5f2"))
		for dx: int in range(int(x0), int(x0 + w), 8):
			_sky_node.draw_rect(Rect2(float(dx), seam_y - 3.0, 4.0, 3.0), d_col, true)

	# Slow drifting pixel clouds
	for cl: Dictionary in _clouds:
		var cx: float = float(cl["x"])
		var cy: float = float(cl["y"])
		var cw: float = float(cl["w"])
		_sky_node.draw_rect(Rect2(cx, cy + 4.0, cw, 10.0), Color("#d2e6f0"), true)
		_sky_node.draw_rect(Rect2(cx + 8.0, cy - 2.0, cw * 0.65, 10.0), Color("#eef5f2"), true)
		_sky_node.draw_rect(Rect2(cx + 18.0, cy - 6.0, cw * 0.36, 8.0), Color("#eef5f2"), true)

	# Distant misty hills (2 layered silhouettes, cool desaturated tone)
	var far_hill: PackedVector2Array = PackedVector2Array()
	far_hill.append(Vector2(x0, -138.0))
	for hx: int in range(int(x0), int(x0 + w + 24), 24):
		var hy: float = -182.0 + sin(float(hx) * 0.011) * 16.0 + cos(float(hx) * 0.023) * 8.0
		far_hill.append(Vector2(float(hx), hy))
	far_hill.append(Vector2(x0 + w, -138.0))
	_sky_node.draw_colored_polygon(far_hill, Color("#7ea89a"))

	var near_hill: PackedVector2Array = PackedVector2Array()
	near_hill.append(Vector2(x0, -138.0))
	for hx: int in range(int(x0), int(x0 + w + 20), 20):
		var hy: float = -164.0 + cos(float(hx) * 0.015 + 1.2) * 11.0 + sin(float(hx) * 0.031) * 5.0
		near_hill.append(Vector2(float(hx), hy))
	near_hill.append(Vector2(x0 + w, -138.0))
	_sky_node.draw_colored_polygon(near_hill, Color("#95ba9c"))

	# Subtle terraced rice contours on near hills
	for ty_off: float in [-156.0, -150.0, -144.0]:
		var pts: PackedVector2Array = PackedVector2Array()
		for hx: int in range(int(x0), int(x0 + w), 32):
			pts.append(Vector2(float(hx), ty_off + sin(float(hx) * 0.018 + ty_off * 0.1) * 2.5))
		_sky_node.draw_polyline(pts, Color("#aec7a2", 0.72), 1.5)


func _on_draw_world_details() -> void:
	# 1. Gentle animated rice wind ripples on Band 2 paddies (left & right)
	for rx: float in [-96.0, -32.0, 24.0, 76.0, 462.0, 526.0, 588.0]:
		for ry: float in [-126.0, -104.0, -78.0]:
			var wave: float = sin(_time * 2.2 + rx * 0.04 + ry * 0.06)
			if wave > 0.25:
				_overlay_fx_node.draw_rect(Rect2(rx + wave * 3.0, ry, 10.0, 2.0), Color("#a6c963", 0.55 * wave), true)

	# 2. Wooden footbridge where curved dirt road crosses the canal
	var bridge_x: float = _dirt_road_center_x(-44.0)
	_overlay_fx_node.draw_rect(Rect2(bridge_x - 16.0, -54.0, 32.0, 22.0), Color("#9c663e"), true)
	_overlay_fx_node.draw_rect(Rect2(bridge_x - 16.0, -54.0, 32.0, 22.0), Color("#252130"), false, 1.2)
	for plank_y: float in [-50.0, -45.0, -40.0, -35.0]:
		_overlay_fx_node.draw_line(Vector2(bridge_x - 15.0, plank_y), Vector2(bridge_x + 15.0, plank_y), Color("#78492c"), 1.0)

	# 3. Animated canal water shimmer glints
	for wx: int in range(-120, 660, 48):
		var cy: float = -44.0 + sin(float(wx) * 0.018) * 6.0
		var shift: float = fmod(_time * 10.0 + float(wx), 36.0)
		if absf(float(wx) - bridge_x) > 22.0:
			_overlay_fx_node.draw_line(Vector2(float(wx) + shift * 0.3, cy), Vector2(float(wx) + shift * 0.3 + 8.0, cy), Color("#eef5f2", 0.55), 1.0)

	# 4. Bamboo fence along village-to-sidewalk boundary (open at Village Road & Rest Stop entrance)
	var gate_cx: float = _dirt_road_center_x(10.0)
	for fx: int in range(-110, 640, 12):
		if absf(float(fx) - gate_cx) < 36.0 or (fx >= 452 and fx <= 592):
			continue
		_overlay_fx_node.draw_rect(Rect2(float(fx), 10.0, 3.0, 11.0), Color("#b08d63"), true)
		_overlay_fx_node.draw_line(Vector2(float(fx), 13.0), Vector2(float(fx) + 12.0, 13.0), Color("#9c663e"), 1.5)
		_overlay_fx_node.draw_line(Vector2(float(fx), 18.0), Vector2(float(fx) + 12.0, 18.0), Color("#78492c"), 1.5)

	# 4b. Clean paved walkway connecting east sidewalk to Driver Rest Stop entrance (x=448..540, y=46..58)
	_overlay_fx_node.draw_rect(Rect2(448.0, 46.0, 96.0, 12.0), Color("#d9cdb9"), true)
	_overlay_fx_node.draw_rect(Rect2(448.0, 46.0, 96.0, 12.0), Color("#a19688"), false, 1.0)

	# 5. Crisp Station Forecourt Parking Lot (6 P-stalls aligned to exact ParkingSystem coordinates!)
	_draw_parking_lot_surface()
	# Pump lane yellow safety box & white stop ticks (x = 296..396)
	_overlay_fx_node.draw_line(Vector2(292.0, 206.0), Vector2(400.0, 206.0), Color("#ffba38", 0.85), 1.5)
	_overlay_fx_node.draw_line(Vector2(292.0, 228.0), Vector2(400.0, 228.0), Color("#ece6d8", 0.65), 1.2)
	for bx: float in [310.0, 334.0, 358.0, 382.0]:
		_overlay_fx_node.draw_line(Vector2(bx - 8.0, 206.0), Vector2(bx - 8.0, 214.0), Color("#ece6d8", 0.65), 1.2)
		_overlay_fx_node.draw_line(Vector2(bx + 8.0, 206.0), Vector2(bx + 8.0, 214.0), Color("#ece6d8", 0.65), 1.2)
	# Forecourt flow arrows (-> -> ->) and Car Wash exit arrow (v)
	for ax: float in [264.0, 344.0, 424.0]:
		_draw_road_arrow(Vector2(ax, 240.0), Vector2(1.0, 0.0))
	_draw_road_arrow(Vector2(418.0, 196.0), Vector2(0.0, 1.0))

	# 6. Tangled sagging overhead Vietnamese electrical wires (Band 3 & Band 7!)
	_draw_sagging_wires(Vector2(18.0, 26.0), Vector2(204.0, 24.0), 10.0, 3)
	_draw_sagging_wires(Vector2(204.0, 24.0), Vector2(452.0, 22.0), 14.0, 3)
	_draw_sagging_wires(Vector2(180.0, 500.0), Vector2(364.0, 500.0), 12.0, 2)

	# 7. Swaying warm street lanterns strung across Band 7 lower street
	var nf: float = GameState.time_manager.get_night_factor() if GameState != null else 0.0
	for i: int in range(1, 6):
		var t: float = float(i) / 6.0
		var lx: float = lerpf(180.0, 364.0, t)
		var sag: float = sin(t * PI) * 14.0
		var ly: float = 502.0 + sag
		var sw: float = sin(_time * 2.1 + float(i)) * 1.4
		_overlay_fx_node.draw_rect(Rect2(lx + sw - 3.0, ly, 6.0, 7.0), Color("#f04b3e", 0.85), true)
		_overlay_fx_node.draw_rect(Rect2(lx + sw - 1.5, ly + 1.5, 3.0, 4.0), Color("#ffe484", 0.85 + 0.15 * nf), true)


func _draw_parking_lot_surface() -> void:
	# Clean paved parking apron (x=4..116, y=106..228) flush beneath the upper sidewalk curb,
	# with open driving aisle at y=150..188 (matching ParkingCar AISLE_Y=186 with -18 sprite offset)
	var pad: Rect2 = Rect2(4.0, 106.0, 112.0, 122.0)
	_overlay_fx_node.draw_rect(pad, Color("#3a3f4e", 0.96), true)
	# Concrete top & bottom lot curbs + side curb segments leaving aisle entrance/exit clear
	var curb_c: Color = Color("#c2b49f")
	var curb_dk: Color = Color("#7d7670")
	_overlay_fx_node.draw_rect(Rect2(4.0, 104.0, 112.0, 4.0), curb_c, true)
	_overlay_fx_node.draw_rect(Rect2(4.0, 108.0, 112.0, 1.5), curb_dk, true)
	_overlay_fx_node.draw_rect(Rect2(4.0, 225.0, 112.0, 3.0), curb_c, true)
	# Side curbs above & below aisle
	_overlay_fx_node.draw_rect(Rect2(4.0, 108.0, 3.0, 42.0), curb_c, true)
	_overlay_fx_node.draw_rect(Rect2(113.0, 108.0, 3.0, 42.0), curb_c, true)
	_overlay_fx_node.draw_rect(Rect2(4.0, 188.0, 3.0, 38.0), curb_c, true)
	_overlay_fx_node.draw_rect(Rect2(113.0, 188.0, 3.0, 38.0), curb_c, true)

	# 6 Crisp White Stall Boxes (centers x = 24, 60, 96; upper y=110..148, lower y=190..224)
	var line_c: Color = Color("#ece6d8", 0.85)
	_overlay_fx_node.draw_line(Vector2(7.0, 110.0), Vector2(113.0, 110.0), line_c, 1.5)
	_overlay_fx_node.draw_line(Vector2(7.0, 224.0), Vector2(113.0, 224.0), line_c, 1.5)
	for sx: float in [7.0, 42.0, 78.0, 113.0]:
		_overlay_fx_node.draw_line(Vector2(sx, 110.0), Vector2(sx, 148.0), line_c, 1.5)
		_overlay_fx_node.draw_line(Vector2(sx, 190.0), Vector2(sx, 224.0), line_c, 1.5)

	# Yellow concrete wheel-stop bumpers + crisp painted pixel "P" inside every bay
	for cx: float in [24.0, 60.0, 96.0]:
		# Upper stall wheel-stop & "P"
		_overlay_fx_node.draw_rect(Rect2(cx - 8.0, 113.0, 16.0, 2.5), Color("#ffba38", 0.90), true)
		_draw_pixel_p(Vector2(cx - 3.0, 127.0), Color("#ece6d8", 0.42))
		# Lower stall wheel-stop & "P"
		_overlay_fx_node.draw_rect(Rect2(cx - 8.0, 219.0, 16.0, 2.5), Color("#ffba38", 0.90), true)
		_draw_pixel_p(Vector2(cx - 3.0, 202.0), Color("#ece6d8", 0.42))

	# Subtle dashed aisle centerline guide
	for ax: int in range(12, 108, 16):
		_overlay_fx_node.draw_rect(Rect2(float(ax), 168.0, 8.0, 1.5), Color("#ffba38", 0.45), true)

	# Blue pixel "[P]" parking sign mounted cleanly on the sidewalk edge at top-left of lot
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
	# Consistent 60-degree sunlit cast shadows (down-right offset +6, +8) across focal & secondary buildings
	var sh_col: Color = Color("#1c1a29", 0.30)
	var rects: Array[Rect2] = [
		Rect2(244.0, 68.0, 214.0, 102.0),  # Player Station Facade + Canopy footprint
		Rect2(131.0, 122.0, 54.0, 56.0),   # Garage Building
		Rect2(468.0, 66.0, 86.0, 94.0),    # EV Station Building
		Rect2(192.0, 102.0, 42.0, 38.0),   # Underground Tank pad
		Rect2(238.0, 198.0, 18.0, 14.0),   # Price Totem base shadow
		Rect2(244.0, 398.0, 202.0, 84.0)   # Rival Station shadow
	]
	for r: Rect2 in rects:
		_shadow_node.draw_rect(r, sh_col, true)
