class_name TruckParkTraffic
extends Node2D
## Dedicated live heavy-truck traffic controller for the Long-Haul Truck Park
## ("Bãi Đỗ Xe Tải Đường Dài", plot_id = "land_truck_park").
## ONLY heavy freight trucks (vehicle_heavy_truck_01/02) are permitted to enter and park:
## - Lv.0: 0 bays open (no trucks enter).
## - Lv.1: 1 bay open (Bay 0 at world x=-82, y=184).
## - Lv.2: 2 bays open (Bay 0 at x=-82 & Bay 1 at x=-42, y=184).

const ALLOWED_VEHICLE_CLASS: String = "heavy_truck_only"
const ENTRY_LANE_Y: float = 274.0
const SPAWN_X: float = -178.0
const EXIT_X: float = 748.0
const DRIVE_ROAD_SPEED: float = 56.0
const DRIVE_BAY_SPEED: float = 34.0

const BAY_CENTERS: Array[Vector2] = [
	Vector2(-82.0, 170.0),
	Vector2(-42.0, 170.0)
]

const HEAVY_TRUCK_VARIANTS: Array[Dictionary] = [
	{
		"id": "heavy_truck_01",
		"up": "res://assets/sprites/vehicles/vehicle_heavy_truck_01_up.png",
		"down": "res://assets/sprites/vehicles/vehicle_heavy_truck_01_down.png"
	},
	{
		"id": "heavy_truck_02",
		"up": "res://assets/sprites/vehicles/vehicle_heavy_truck_02_up.png",
		"down": "res://assets/sprites/vehicles/vehicle_heavy_truck_02_down.png"
	}
]

enum BayState {
	IDLE,
	DRIVING_IN_ROAD,
	PULLING_INTO_BAY,
	PARKED,
	LEAVING_BAY,
	EXITING_ROAD
}

var _bays: Array[Dictionary] = []
var _variant_tex: Array[Dictionary] = []
var _headlight_layer: Node2D = null
var _progress_layer: Node2D = null


func _ready() -> void:
	z_index = 2
	_load_truck_textures()

	_headlight_layer = Node2D.new()
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_headlight_layer.material = add_mat
	_headlight_layer.z_index = 4
	_headlight_layer.draw.connect(_on_draw_headlights)
	add_child(_headlight_layer)

	_progress_layer = Node2D.new()
	_progress_layer.z_index = 5
	_progress_layer.draw.connect(_on_draw_rest_bars)
	add_child(_progress_layer)

	_init_bays()

	if EventBus != null:
		EventBus.map_land_upgraded.connect(_on_map_land_upgraded)
		EventBus.prestige_completed.connect(func(_e: int, _t: int) -> void: refresh_bays())
		EventBus.game_loaded.connect(func(_ok: bool) -> void: refresh_bays())

	refresh_bays()


func get_allowed_vehicle_class() -> String:
	return ALLOWED_VEHICLE_CLASS


func get_unlocked_bay_count() -> int:
	if GameState == null:
		return 0
	var lvl: int = GameState.get_map_land_level("land_truck_park")
	if lvl <= 0:
		return 0
	return mini(lvl, BAY_CENTERS.size())


func get_active_truck_count() -> int:
	var n: int = 0
	for bay: Dictionary in _bays:
		if int(bay["state"]) != BayState.IDLE:
			n += 1
	return n


func _load_truck_textures() -> void:
	_variant_tex.clear()
	for v: Dictionary in HEAVY_TRUCK_VARIANTS:
		var up_path: String = str(v["up"])
		var dn_path: String = str(v["down"])
		if ResourceLoader.exists(up_path) and ResourceLoader.exists(dn_path):
			_variant_tex.append({
				"id": str(v["id"]),
				"up": load(up_path) as Texture2D,
				"down": load(dn_path) as Texture2D
			})


func _init_bays() -> void:
	_bays.clear()
	for i: int in range(BAY_CENTERS.size()):
		var sp: Sprite2D = Sprite2D.new()
		sp.centered = true
		sp.visible = false
		add_child(sp)
		_bays.append({
			"index": i,
			"bay_pos": BAY_CENTERS[i],
			"state": BayState.IDLE,
			"timer": 0.6 + float(i) * 2.4,
			"park_duration": 10.0,
			"variant_idx": i % maxi(1, _variant_tex.size()),
			"sprite": sp,
			"pos": Vector2(SPAWN_X, ENTRY_LANE_Y),
			"heading": Vector2(1.0, 0.0)
		})


func refresh_bays() -> void:
	var open_bays: int = get_unlocked_bay_count()
	for i: int in range(_bays.size()):
		var bay: Dictionary = _bays[i]
		var sp: Sprite2D = bay["sprite"] as Sprite2D
		if i >= open_bays:
			bay["state"] = BayState.IDLE
			bay["timer"] = 0.8 + float(i) * 1.8
			if is_instance_valid(sp):
				sp.visible = false
		elif int(bay["state"]) == BayState.IDLE and float(bay["timer"]) > 2.2:
			bay["timer"] = 0.5 + float(i) * 1.4
	if is_instance_valid(_headlight_layer):
		_headlight_layer.queue_redraw()
	if is_instance_valid(_progress_layer):
		_progress_layer.queue_redraw()


func _on_map_land_upgraded(plot_id: String, _new_lvl: int, _cost: float) -> void:
	if plot_id == "land_truck_park":
		refresh_bays()


func _process(delta: float) -> void:
	var open_bays: int = get_unlocked_bay_count()
	if open_bays <= 0 or _variant_tex.is_empty():
		return

	var any_active: bool = false
	for i: int in range(open_bays):
		var bay: Dictionary = _bays[i]
		_step_bay(bay, delta)
		if int(bay["state"]) != BayState.IDLE:
			any_active = true

	if is_instance_valid(_headlight_layer):
		var nf: float = GameState.time_manager.get_night_factor() if GameState != null else 0.0
		_headlight_layer.visible = any_active and nf > 0.18
		if _headlight_layer.visible:
			_headlight_layer.queue_redraw()
	if is_instance_valid(_progress_layer):
		_progress_layer.visible = any_active
		if any_active:
			_progress_layer.queue_redraw()


func _step_bay(bay: Dictionary, delta: float) -> void:
	var st: int = int(bay["state"])
	var bay_pos: Vector2 = bay["bay_pos"] as Vector2
	var sp: Sprite2D = bay["sprite"] as Sprite2D

	match st:
		BayState.IDLE:
			bay["timer"] = float(bay["timer"]) - delta
			if float(bay["timer"]) <= 0.0:
				_spawn_heavy_truck_in_bay(bay)

		BayState.DRIVING_IN_ROAD:
			var p: Vector2 = bay["pos"] as Vector2
			var target_x: float = bay_pos.x
			p.x = move_toward(p.x, target_x, DRIVE_ROAD_SPEED * delta)
			p.y = ENTRY_LANE_Y
			bay["pos"] = p
			bay["heading"] = Vector2(1.0, 0.0)
			if is_instance_valid(sp):
				sp.position = p
				sp.rotation = PI * 0.5
			if absf(p.x - target_x) <= 1.0:
				bay["state"] = BayState.PULLING_INTO_BAY
				if is_instance_valid(sp):
					sp.rotation = 0.0

		BayState.PULLING_INTO_BAY:
			var p: Vector2 = bay["pos"] as Vector2
			p.x = bay_pos.x
			p.y = move_toward(p.y, bay_pos.y, DRIVE_BAY_SPEED * delta)
			bay["pos"] = p
			bay["heading"] = Vector2(0.0, -1.0)
			if is_instance_valid(sp):
				sp.position = p
				sp.rotation = 0.0
			if absf(p.y - bay_pos.y) <= 1.0:
				var dur: float = randf_range(8.5, 13.0)
				bay["state"] = BayState.PARKED
				bay["park_duration"] = dur
				bay["timer"] = dur
				bay["pos"] = bay_pos
				if is_instance_valid(sp):
					sp.position = bay_pos
					sp.rotation = 0.0
				if randf() < 0.45 and EventBus != null and Localization != null:
					EventBus.speech_bubble_requested.emit(
						Localization.tr_key("truck_park_bark_1"),
						bay_pos + Vector2(0.0, -34.0),
						Color("#ffba38")
					)

		BayState.PARKED:
			bay["timer"] = float(bay["timer"]) - delta
			if float(bay["timer"]) <= 0.0:
				_award_truck_park_fee(bay_pos)
				bay["state"] = BayState.LEAVING_BAY
				var vt: Dictionary = _variant_tex[int(bay["variant_idx"]) % _variant_tex.size()]
				if is_instance_valid(sp):
					sp.texture = vt["down"] as Texture2D
					sp.rotation = 0.0

		BayState.LEAVING_BAY:
			var p: Vector2 = bay["pos"] as Vector2
			p.x = bay_pos.x
			p.y = move_toward(p.y, ENTRY_LANE_Y, DRIVE_BAY_SPEED * delta)
			bay["pos"] = p
			bay["heading"] = Vector2(0.0, 1.0)
			if is_instance_valid(sp):
				sp.position = p
				sp.rotation = 0.0
			if absf(p.y - ENTRY_LANE_Y) <= 1.0:
				bay["state"] = BayState.EXITING_ROAD
				var vt: Dictionary = _variant_tex[int(bay["variant_idx"]) % _variant_tex.size()]
				if is_instance_valid(sp):
					sp.texture = vt["up"] as Texture2D
					sp.rotation = PI * 0.5

		BayState.EXITING_ROAD:
			var p: Vector2 = bay["pos"] as Vector2
			p.x = move_toward(p.x, EXIT_X, DRIVE_ROAD_SPEED * delta)
			p.y = ENTRY_LANE_Y
			bay["pos"] = p
			bay["heading"] = Vector2(1.0, 0.0)
			if is_instance_valid(sp):
				sp.position = p
				sp.rotation = PI * 0.5
			if p.x >= EXIT_X - 2.0:
				bay["state"] = BayState.IDLE
				bay["timer"] = randf_range(1.8, 4.2)
				if is_instance_valid(sp):
					sp.visible = false


func _spawn_heavy_truck_in_bay(bay: Dictionary) -> void:
	if _variant_tex.is_empty():
		return
	var v_idx: int = randi() % _variant_tex.size()
	var vt: Dictionary = _variant_tex[v_idx]
	bay["variant_idx"] = v_idx
	bay["pos"] = Vector2(SPAWN_X, ENTRY_LANE_Y)
	bay["heading"] = Vector2(1.0, 0.0)
	bay["state"] = BayState.DRIVING_IN_ROAD
	var sp: Sprite2D = bay["sprite"] as Sprite2D
	if is_instance_valid(sp):
		sp.texture = vt["up"] as Texture2D
		sp.position = bay["pos"] as Vector2
		sp.rotation = PI * 0.5
		sp.visible = true


func _award_truck_park_fee(bay_pos: Vector2) -> void:
	if GameState == null or EconomyManager == null:
		return
	var lvl: int = maxi(1, GameState.get_map_land_level("land_truck_park"))
	var base_ips: float = EconomyManager.get_map_plot_income_per_sec("land_truck_park")
	var fee: float = maxf(18.0 * float(lvl), base_ips * 1.4)
	var fx_pos: Vector2 = bay_pos + Vector2(0.0, -32.0)
	GameState.add_money(fee, fx_pos, "map_land", true)
	if EventBus != null:
		EventBus.coin_burst_requested.emit(fx_pos, 2)
		EventBus.floating_text_requested.emit(
			"+" + NumberFormatter.format_currency(fee),
			fx_pos,
			Color("#ffba38")
		)
	if AudioManager != null:
		AudioManager.play_sfx_throttled("coin", 1.5, 0.08)


func _on_draw_rest_bars() -> void:
	for bay: Dictionary in _bays:
		if int(bay["state"]) != BayState.PARKED:
			continue
		var bay_pos: Vector2 = bay["bay_pos"] as Vector2
		var dur: float = maxf(0.1, float(bay["park_duration"]))
		var rem: float = clampf(float(bay["timer"]), 0.0, dur)
		var pct: float = 1.0 - (rem / dur)
		var bx: float = bay_pos.x - 12.0
		var by: float = bay_pos.y - 34.0
		_progress_layer.draw_rect(Rect2(bx, by, 24.0, 4.0), Color("#1c1a29", 0.85), true)
		_progress_layer.draw_rect(Rect2(bx + 1.0, by + 1.0, 22.0 * pct, 2.0), Color("#ffba38", 0.95), true)


func _on_draw_headlights() -> void:
	if GameState == null:
		return
	var nf: float = clampf((GameState.time_manager.get_night_factor() - 0.18) / 0.55, 0.0, 1.0)
	if nf <= 0.01:
		return
	var beam_col: Color = Color(1.0, 0.92, 0.62, 0.36 * nf)
	for bay: Dictionary in _bays:
		var st: int = int(bay["state"])
		if st == BayState.IDLE or st == BayState.PARKED:
			continue
		var p: Vector2 = bay["pos"] as Vector2
		var h: Vector2 = bay["heading"] as Vector2
		var perp: Vector2 = Vector2(-h.y, h.x)
		var front: Vector2 = p + h * 26.0
		var tip: Vector2 = p + h * 64.0
		var poly: PackedVector2Array = PackedVector2Array([
			front - perp * 8.0,
			front + perp * 8.0,
			tip + perp * 16.0,
			tip - perp * 16.0
		])
		_headlight_layer.draw_colored_polygon(poly, beam_col)
