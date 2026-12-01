class_name B2BConvoyView
extends Node2D
## Live B2B Mega-Tanker & Aviation Jet-A1 Fueler Convoy!
## Whenever a B2B Endgame contract is signed or actively delivering, dispatches
## a custom pixel-art heavy fueler truck (RON 95 Gold / Diesel Heavy / Airport Jet-A1)
## along the boulevard to the underground tank intake (x=204), deploys an animated
## glowing fuel transfer hose with flowing droplets & beacon strobe, then departs!

enum Phase {
	IDLE,
	DRIVING_IN,
	LOADING_FUEL,
	DRIVING_OUT
}

const LANE_Y: float = 264.0
const SPAWN_X: float = -188.0
const TANK_STOP_X: float = 204.0
const EXIT_X: float = 758.0
const TANK_PORT_POS: Vector2 = Vector2(204.0, 134.0)
const DRIVE_SPEED: float = 72.0
const LOAD_DURATION_SEC: float = 3.6

var phase: Phase = Phase.IDLE
var active_contract_id: String = ""
var truck_x: float = SPAWN_X
var _load_elapsed: float = 0.0
var _respawn_timer: float = 2.0
var _anim_t: float = 0.0

var _truck_node: Node2D = null
var _glow_node: Node2D = null


func _ready() -> void:
	z_index = 4
	_truck_node = Node2D.new()
	_truck_node.draw.connect(_on_draw_convoy)
	add_child(_truck_node)

	_glow_node = Node2D.new()
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_node.material = add_mat
	_glow_node.z_index = 2
	_glow_node.draw.connect(_on_draw_glow)
	add_child(_glow_node)

	if EventBus != null:
		EventBus.b2b_contract_signed.connect(_on_contract_signed)
		EventBus.prestige_completed.connect(func(_e: int, _t: int) -> void: _reset_convoy())


func _reset_convoy() -> void:
	phase = Phase.IDLE
	active_contract_id = ""
	truck_x = SPAWN_X
	_load_elapsed = 0.0
	_respawn_timer = 1.5
	if is_instance_valid(_truck_node):
		_truck_node.queue_redraw()
	if is_instance_valid(_glow_node):
		_glow_node.queue_redraw()


func _on_contract_signed(contract_id: String, _tier: int, _cost: float) -> void:
	dispatch_for_contract(contract_id)


func dispatch_for_contract(contract_id: String) -> void:
	if phase != Phase.IDLE:
		return
	active_contract_id = contract_id
	truck_x = SPAWN_X
	_load_elapsed = 0.0
	phase = Phase.DRIVING_IN
	if AudioManager != null:
		AudioManager.play_sfx_throttled("horn", 2.0, 0.10)
	if is_instance_valid(_truck_node):
		_truck_node.queue_redraw()


func is_active() -> bool:
	return phase != Phase.IDLE


func _pick_active_b2b_id() -> String:
	if GameState == null or GameState.b2b_active.is_empty():
		return ""
	for cid: Variant in GameState.b2b_active.keys():
		var d: Dictionary = GameState.b2b_active[cid] as Dictionary
		if float(d.get("remaining", 0.0)) > 0.5:
			return str(cid)
	return ""


func _process(delta: float) -> void:
	_anim_t += delta
	match phase:
		Phase.IDLE:
			var next_cid: String = _pick_active_b2b_id()
			if not next_cid.is_empty():
				_respawn_timer -= delta
				if _respawn_timer <= 0.0:
					dispatch_for_contract(next_cid)
			return
		Phase.DRIVING_IN:
			truck_x = move_toward(truck_x, TANK_STOP_X, DRIVE_SPEED * delta)
			if absf(truck_x - TANK_STOP_X) <= 1.0:
				truck_x = TANK_STOP_X
				_load_elapsed = 0.0
				phase = Phase.LOADING_FUEL
				if EventBus != null and Localization != null:
					var bkey: String = _get_bark_key_for_contract(active_contract_id)
					EventBus.speech_bubble_requested.emit(
						Localization.tr_key(bkey),
						Vector2(truck_x, LANE_Y - 34.0),
						_get_accent_color(active_contract_id)
					)
		Phase.LOADING_FUEL:
			_load_elapsed += delta
			if _load_elapsed >= LOAD_DURATION_SEC:
				phase = Phase.DRIVING_OUT
				if EventBus != null:
					EventBus.floating_text_requested.emit(
						"B2B OK!",
						Vector2(truck_x, LANE_Y - 28.0),
						_get_accent_color(active_contract_id)
					)
				if AudioManager != null:
					AudioManager.play_sfx_throttled("horn", 2.0, 0.08)
		Phase.DRIVING_OUT:
			truck_x += DRIVE_SPEED * 1.15 * delta
			if truck_x >= EXIT_X:
				phase = Phase.IDLE
				active_contract_id = ""
				_respawn_timer = 3.5

	if is_instance_valid(_truck_node):
		_truck_node.queue_redraw()
	if is_instance_valid(_glow_node):
		_glow_node.queue_redraw()


func _get_accent_color(cid: String) -> Color:
	match cid:
		"b2b_airline":
			return Color("#54e6ff")
		"b2b_container_fleet":
			return Color("#ff8a3d")
		_:
			return Color("#ffe066")


func _get_bark_key_for_contract(cid: String) -> String:
	match cid:
		"b2b_airline":
			return "b2b_convoy_bark_airline"
		"b2b_container_fleet":
			return "b2b_convoy_bark_container"
		_:
			return "b2b_convoy_bark_taxi"


func _on_draw_convoy() -> void:
	if phase == Phase.IDLE:
		return
	var ink: Color = Color("#252130")
	var accent: Color = _get_accent_color(active_contract_id)
	var x: float = truck_x
	var y: float = LANE_Y

	# 1. Animated pressurized fuel transfer hose when loading beside underground tank!
	if phase == Phase.LOADING_FUEL:
		var start_p: Vector2 = Vector2(x - 6.0, y - 10.0)
		var end_p: Vector2 = TANK_PORT_POS
		var pts: PackedVector2Array = PackedVector2Array()
		for i: int in range(11):
			var t: float = float(i) / 10.0
			var p: Vector2 = start_p.lerp(end_p, t)
			p.x -= sin(t * PI) * 14.0
			pts.append(p)
		_truck_node.draw_polyline(pts, ink, 5.0)
		_truck_node.draw_polyline(pts, Color("#495062"), 3.0)
		# Flowing glowing fuel droplets traveling from underground tank into the B2B mega-tanker!
		for d_i: int in range(5):
			var dt: float = fmod(_anim_t * 1.15 + float(d_i) * 0.20, 1.0)
			var dp: Vector2 = end_p.lerp(start_p, dt)
			dp.x -= sin(dt * PI) * 14.0
			_truck_node.draw_circle(dp, 2.5, accent)

		# Crisp progress bar above the B2B fueler
		var pct: float = clampf(_load_elapsed / LOAD_DURATION_SEC, 0.0, 1.0)
		_truck_node.draw_rect(Rect2(x - 24.0, y - 32.0, 48.0, 6.0), ink, true)
		_truck_node.draw_rect(Rect2(x - 23.0, y - 31.0, 46.0 * pct, 4.0), accent, true)

	# 2. Ground shadow under the long mega-tanker (68x24 px pixel-art silhouette!)
	_truck_node.draw_rect(Rect2(x - 36.0, y + 6.0, 74.0, 7.0), Color("#1c1a29", 0.36), true)

	# 3. Rear Cylindrical Tank Trailer (colors tailored to Taxi RON95 / Container Diesel / Airline Jet-A1)
	var body_col: Color = Color("#ece6d8")
	var cab_col: Color = Color("#d99a26")
	if active_contract_id == "b2b_airline":
		body_col = Color("#dff6ff")
		cab_col = Color("#1f78c8")
	elif active_contract_id == "b2b_container_fleet":
		body_col = Color("#c8cfd8")
		cab_col = Color("#c93c34")

	# Trailer tank cylinder
	_truck_node.draw_rect(Rect2(x - 36.0, y - 14.0, 48.0, 20.0), body_col, true)
	_truck_node.draw_rect(Rect2(x - 36.0, y - 14.0, 48.0, 4.0), Color(1.0, 1.0, 1.0, 0.45), true)
	_truck_node.draw_rect(Rect2(x - 36.0, y - 5.0, 48.0, 5.0), accent, true)
	_truck_node.draw_rect(Rect2(x - 36.0, y + 2.0, 48.0, 4.0), Color("#6b7485"), true)
	# Tank steel reinforcement ribs
	for rib_x: float in [-24.0, -12.0, 0.0]:
		_truck_node.draw_line(Vector2(x + rib_x, y - 14.0), Vector2(x + rib_x, y + 6.0), Color("#252130", 0.35), 1.2)
	_truck_node.draw_rect(Rect2(x - 36.0, y - 14.0, 48.0, 20.0), ink, false, 1.4)

	# Heavy Tractor Cab (front right)
	_truck_node.draw_rect(Rect2(x + 14.0, y - 13.0, 22.0, 19.0), cab_col, true)
	_truck_node.draw_rect(Rect2(x + 24.0, y - 10.0, 9.0, 8.0), Color("#9ce6ff"), true) # Windshield
	_truck_node.draw_rect(Rect2(x + 14.0, y - 13.0, 22.0, 19.0), ink, false, 1.4)
	# Coupling hitch
	_truck_node.draw_rect(Rect2(x + 11.0, y - 2.0, 4.0, 5.0), Color("#383d4a"), true)

	# Flashing safety roof strobe beacon
	var flash_on: bool = fmod(_anim_t * 6.0, 1.0) > 0.45
	var beacon_c: Color = accent if flash_on else Color("#6e4c18")
	_truck_node.draw_rect(Rect2(x + 19.0, y - 17.0, 6.0, 4.0), beacon_c, true)
	_truck_node.draw_rect(Rect2(x + 19.0, y - 17.0, 6.0, 4.0), ink, false, 1.0)

	# Animated rolling heavy wheels (6 axles)
	var wheel_shift: float = fmod(_anim_t * 14.0, 2.0) if phase != Phase.LOADING_FUEL else 0.0
	for wx: float in [-30.0, -21.0, -6.0, 3.0, 18.0, 29.0]:
		_truck_node.draw_rect(Rect2(x + wx - 3.0, y + 4.0, 6.0, 5.0), ink, true)
		_truck_node.draw_rect(Rect2(x + wx - 1.0 + wheel_shift * 0.5, y + 5.5, 2.0, 2.0), Color("#b4bcc8"), true)


func _on_draw_glow() -> void:
	if phase == Phase.IDLE:
		return
	var accent: Color = _get_accent_color(active_contract_id)
	var flash: float = 0.55 + 0.45 * sin(_anim_t * 12.0)
	# Flashing beacon halo
	_glow_node.draw_circle(Vector2(truck_x + 22.0, LANE_Y - 15.0), 10.0, Color(accent.r, accent.g, accent.b, 0.35 * flash))

	# Warm night headlights cone
	var nf: float = GameState.time_manager.get_night_factor() if GameState != null else 0.0
	if nf > 0.18:
		var a: float = clampf((nf - 0.18) / 0.55, 0.0, 1.0)
		var front: Vector2 = Vector2(truck_x + 36.0, LANE_Y - 3.0)
		var cone: PackedVector2Array = PackedVector2Array([
			front + Vector2(0.0, -6.0),
			front + Vector2(0.0, 6.0),
			front + Vector2(56.0, 16.0),
			front + Vector2(56.0, -16.0)
		])
		_glow_node.draw_colored_polygon(cone, Color(1.0, 0.94, 0.64, 0.36 * a))
