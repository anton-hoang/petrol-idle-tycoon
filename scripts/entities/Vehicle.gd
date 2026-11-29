class_name Vehicle
extends Node2D
## Pooled 3/4 top-down pixel-art vehicle entity with 4-frame animation, cargo/Tet variants,
## 4-6 color palette swap + clean/dirty shader, waypoint pathing, and 12x12 emote bubbles.

signal finished_and_exited(vehicle: Vehicle)
signal left_queue_or_pump(vehicle: Vehicle)

enum State {
	INACTIVE,
	APPROACHING,
	QUEUING,
	MOVING_TO_PUMP,
	PUMPING,
	LEAVING,
	ANGRY_LEAVING,
	DEFECTING_TO_RIVAL,
	RIVAL_PUMPING
}

var vehicle_id: String = "motorbike"
var vehicle_def: Dictionary = {}
var state: State = State.INACTIVE
var target_pos: Vector2 = Vector2.ZERO
var speed_px: float = 68.0
var liters_needed: float = 2.0
var is_vip: bool = false
var vip_tapped_already: bool = false

var patience_max: float = 18.0
var patience_remaining: float = 18.0
var assigned_pump: Pump = null
var _rival_view: RivalStationView = null
var _rival_bay_idx: int = -1
var _rival_pump_timer: float = 0.0
var _rival_pump_dur: float = 2.6
var _checked_price_defection: bool = false
var _checked_wait_defection: bool = false

var _run_frames: Array[Texture2D] = []
var _idle_tex: Texture2D = null
var _anim_timer: float = 0.0
var _frame_idx: int = 0
var _shader_mat: ShaderMaterial = null
var _tex_emote_happy: Texture2D = null
var _tex_emote_angry: Texture2D = null
var _tex_emote_wait: Texture2D = null
var _tex_emote_money: Texture2D = null
var _headlight_poly: Polygon2D = null
var _taillight_poly: Polygon2D = null

const EXIT_X: float = 736.0
const ENTRY_ROAD_Y: float = 264.0
const FORECOURT_TURN_X: float = 188.0
const FORECOURT_LANE_Y: float = 216.0
const EXIT_LANE_Y: float = 248.0
const RIVAL_EXIT_LANE_Y: float = 304.0

var _waypoints: Array[Vector2] = []

@onready var sprite: Sprite2D = $Sprite2D
@onready var patience_bg: ColorRect = $PatienceBg
@onready var patience_fill: ColorRect = $PatienceBg/PatienceFill
@onready var status_icon: Sprite2D = $StatusIcon
@onready var vip_button: Button = $VipButton


func _ready() -> void:
	var shader: Shader = load("res://assets/shaders/palette_swap.gdshader") as Shader
	if shader != null:
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = shader
		sprite.material = _shader_mat
	_tex_emote_happy = load("res://assets/sprites/fx/fx_emote_happy_01.png") as Texture2D
	_tex_emote_angry = load("res://assets/sprites/fx/fx_emote_angry_01.png") as Texture2D
	_tex_emote_wait = load("res://assets/sprites/fx/fx_emote_wait_01.png") as Texture2D
	_tex_emote_money = load("res://assets/sprites/fx/fx_emote_money_01.png") as Texture2D

	vip_button.pressed.connect(_on_vip_tapped)
	vip_button.visible = false
	status_icon.visible = false
	patience_bg.visible = false

	# Additive night headlight beam & taillight glow
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_headlight_poly = Polygon2D.new()
	_headlight_poly.material = add_mat
	_headlight_poly.color = Color(1.0, 0.90, 0.56, 0.0)
	_headlight_poly.visible = false
	_headlight_poly.z_index = 2
	add_child(_headlight_poly)

	_taillight_poly = Polygon2D.new()
	_taillight_poly.material = add_mat
	_taillight_poly.color = Color(1.0, 0.24, 0.18, 0.0)
	_taillight_poly.visible = false
	_taillight_poly.z_index = 2
	add_child(_taillight_poly)


func setup(v_id: String, v_def: Dictionary, spawn_pos: Vector2) -> void:
	vehicle_id = v_id
	vehicle_def = v_def
	global_position = spawn_pos
	speed_px = float(v_def.get("speed_px", 68.0))
	liters_needed = float(v_def.get("liters", 2.0))
	is_vip = bool(v_def.get("is_vip", false))
	vip_tapped_already = false
	patience_max = float(v_def.get("patience_sec", 18.0)) * EconomyManager.get_patience_multiplier()
	patience_remaining = patience_max
	assigned_pump = null
	release_rival_bay()
	_checked_price_defection = false
	_checked_wait_defection = false
	_waypoints.clear()
	state = State.APPROACHING

	# Choose primary or alt variant (e.g., cargo motorbike or Tet kumquat truck!)
	var prefix: String = str(v_def.get("sprite_prefix", "vehicle_motorbike"))
	var alt_prefix: String = str(v_def.get("alt_sprite_prefix", ""))
	var alt_chance: float = float(v_def.get("alt_chance", 0.0))
	if not alt_prefix.is_empty() and randf() < alt_chance:
		prefix = alt_prefix

	# Load 4 run frames + 1 idle frame (fallback to legacy _0/_1 if custom mod asset lacks _run_01)
	_run_frames.clear()
	var frame_count: int = maxi(1, int(v_def.get("frames", 4)))
	for i: int in range(1, frame_count + 1):
		var p_run: String = "res://assets/sprites/vehicles/%s_run_0%d.png" % [prefix, i]
		if ResourceLoader.exists(p_run):
			_run_frames.append(load(p_run) as Texture2D)
	if _run_frames.is_empty():
		for i: int in range(2):
			var p_leg: String = "res://assets/sprites/vehicles/%s_%d.png" % [prefix, i]
			if ResourceLoader.exists(p_leg):
				_run_frames.append(load(p_leg) as Texture2D)

	var p_idle: String = "res://assets/sprites/vehicles/%s_idle_01.png" % prefix
	_idle_tex = (load(p_idle) as Texture2D) if ResourceLoader.exists(p_idle) else (_run_frames[0] if not _run_frames.is_empty() else null)
	if not _run_frames.is_empty():
		sprite.texture = _run_frames[0]
		var h_px: float = float(v_def.get("height_px", 24))
		var w_px: float = float(v_def.get("width_px", 48))
		sprite.position = Vector2(0.0, -h_px * 0.5 + 2.0)
		patience_bg.position = Vector2(-12.0, -h_px - 4.0)
		status_icon.position = Vector2(0.0, -h_px - 10.0)
		if is_instance_valid(_headlight_poly):
			var cy: float = -h_px * 0.28
			var nx: float = w_px * 0.44
			_headlight_poly.polygon = PackedVector2Array([
				Vector2(nx, cy - 4.0),
				Vector2(nx + 52.0, cy - 15.0),
				Vector2(nx + 52.0, cy + 13.0),
				Vector2(nx, cy + 4.0)
			])
		if is_instance_valid(_taillight_poly):
			var cy2: float = -h_px * 0.28
			var bx: float = -w_px * 0.44
			_taillight_poly.polygon = PackedVector2Array([
				Vector2(bx, cy2 - 3.0),
				Vector2(bx - 9.0, cy2 - 6.0),
				Vector2(bx - 9.0, cy2 + 6.0),
				Vector2(bx, cy2 + 3.0)
			])

	# Apply palette swap (4-6 colors) + clean/dirty variant
	var variants: Array = v_def.get("color_variants", []) as Array
	if _shader_mat != null and not variants.is_empty():
		var chosen: Array = variants[randi() % variants.size()] as Array
		if chosen.size() >= 2:
			_shader_mat.set_shader_parameter("target_primary", Color(str(chosen[0])))
			_shader_mat.set_shader_parameter("target_shade", Color(str(chosen[1])))
		var dirt: float = 0.0 if (is_vip or randf() < 0.6) else randf_range(0.16, 0.30)
		_shader_mat.set_shader_parameter("dirt_amount", dirt)

	patience_bg.visible = false
	if is_vip:
		status_icon.texture = _tex_emote_money
		status_icon.visible = true
		vip_button.visible = true
		AudioManager.play_sfx("horn", 0.05)
	else:
		status_icon.visible = false
		vip_button.visible = false


func set_rival_station_view(rv: RivalStationView) -> void:
	_rival_view = rv


func release_rival_bay() -> void:
	if _rival_bay_idx >= 0 and is_instance_valid(_rival_view):
		_rival_view.release_defector_bay(_rival_bay_idx)
	_rival_bay_idx = -1


func force_defect_to_rival(reason: String = "high_price") -> bool:
	return _defect_to_rival(reason)


func set_queue_target(qx: float, qy: float = FORECOURT_LANE_Y) -> void:
	target_pos = Vector2(qx, qy)
	_waypoints.clear()
	if global_position.y > ENTRY_ROAD_Y + 24.0:
		# Poached customer crossing UP from opposite-street rival station -> smooth U-turn onto forecourt!
		var cross_x: float = clampf(global_position.x - 36.0, FORECOURT_TURN_X, 340.0)
		_waypoints.append(Vector2(cross_x, RIVAL_EXIT_LANE_Y))
		_waypoints.append(Vector2(FORECOURT_TURN_X, ENTRY_ROAD_Y))
		_waypoints.append(Vector2(FORECOURT_TURN_X, qy))
	elif qy < ENTRY_ROAD_Y - 8.0 and global_position.y >= ENTRY_ROAD_Y - 12.0 and global_position.x < FORECOURT_TURN_X:
		# Stay on the boulevard past the Parking Lot & Garage before turning up into the station!
		var turn_x: float = minf(qx, FORECOURT_TURN_X)
		_waypoints.append(Vector2(turn_x, ENTRY_ROAD_Y))
		_waypoints.append(Vector2(turn_x, qy))
	_waypoints.append(target_pos)
	if state == State.APPROACHING or state == State.QUEUING:
		state = State.APPROACHING


func mark_poached_from_rival(reason: String = "promo") -> void:
	_checked_price_defection = true
	status_icon.texture = _tex_emote_happy
	status_icon.visible = true
	var key: String = "rival_poach_promo" if reason == "promo" else "rival_poach_price"
	var bark: String = Localization.tr_key(key) if Localization != null else "Bên kia giảm giá kìa!"
	EventBus.speech_bubble_requested.emit(bark, global_position + Vector2(0.0, -34.0), Color("#7bf28d"))
	EventBus.vehicle_poached_from_rival.emit(vehicle_id, reason, global_position)
	AudioManager.play_sfx("horn", 0.08)


func assign_pump(pump: Pump) -> void:
	assigned_pump = pump
	pump.reserve_for_vehicle(self)
	target_pos = Vector2(pump.global_position.x, pump.global_position.y + 20.0)
	_waypoints.clear()
	# Follow road -> forecourt entrance -> pump lane cleanly without cutting through buildings
	if global_position.y >= ENTRY_ROAD_Y - 12.0 and global_position.x < FORECOURT_TURN_X:
		_waypoints.append(Vector2(FORECOURT_TURN_X, ENTRY_ROAD_Y))
		_waypoints.append(Vector2(FORECOURT_TURN_X, FORECOURT_LANE_Y))
	elif global_position.y > FORECOURT_LANE_Y + 8.0:
		_waypoints.append(Vector2(maxf(global_position.x, FORECOURT_TURN_X), FORECOURT_LANE_Y))
	if absf(global_position.x - target_pos.x) > 10.0:
		_waypoints.append(Vector2(target_pos.x, FORECOURT_LANE_Y))
	_waypoints.append(target_pos)
	state = State.MOVING_TO_PUMP
	patience_bg.visible = false
	if randf() < (0.75 if is_vip else 0.42):
		var bark: String = EconomyManager.get_random_bark("vip_arrive" if is_vip else "fuel_arrive")
		if not bark.is_empty():
			EventBus.speech_bubble_requested.emit(bark, global_position + Vector2(0.0, -34.0), Color("#ffe068") if is_vip else Color.WHITE)


func on_fueling_complete() -> float:
	var earnings: float = EconomyManager.calculate_vehicle_income(vehicle_id)
	GameState.vehicles_served_run += 1
	GameState.vehicles_served_total += 1
	if is_vip:
		GameState.vips_served_total += 1
	EventBus.vehicle_served.emit(vehicle_id, liters_needed, earnings, is_vip, global_position)
	assigned_pump = null
	patience_bg.visible = false
	status_icon.texture = _tex_emote_happy
	status_icon.visible = true
	_begin_leaving(State.LEAVING)
	return earnings


func _process(delta: float) -> void:
	if state == State.INACTIVE:
		if is_instance_valid(_headlight_poly):
			_headlight_poly.visible = false
		if is_instance_valid(_taillight_poly):
			_taillight_poly.visible = false
		return

	_update_night_lights()

	match state:
		State.APPROACHING:
			_animate_wheels(delta)
			if _follow_waypoints(speed_px * delta):
				state = State.QUEUING
				patience_bg.visible = true
				if _idle_tex != null:
					sprite.texture = _idle_tex
				return
			# Price-shock check once vehicle passes the price totem view
			if not _checked_price_defection and global_position.x >= 176.0:
				_checked_price_defection = true
				if _should_defect_for_high_price():
					if _defect_to_rival("high_price"):
						return

		State.QUEUING:
			_tick_patience(delta, "queue_timeout")

		State.MOVING_TO_PUMP:
			_animate_wheels(delta)
			if _follow_waypoints(speed_px * delta) and assigned_pump != null:
				state = State.PUMPING
				if _idle_tex != null:
					sprite.texture = _idle_tex
				var dur: float = EconomyManager.get_vehicle_pump_duration(vehicle_id, assigned_pump.has_attendant)
				assigned_pump.start_pumping(self, liters_needed, dur)

		State.PUMPING:
			if GameState.fuel_liters <= 0.001:
				patience_bg.visible = true
				_tick_patience(delta * 1.8, "out_of_fuel")
			else:
				patience_bg.visible = false

		State.DEFECTING_TO_RIVAL:
			_animate_wheels(delta)
			if _follow_waypoints(speed_px * 1.15 * delta):
				state = State.RIVAL_PUMPING
				_rival_pump_timer = 0.0
				_rival_pump_dur = randf_range(2.2, 3.2)
				if _idle_tex != null:
					sprite.texture = _idle_tex
				if is_instance_valid(_rival_view) and _rival_bay_idx >= 0:
					_rival_view.notify_defector_arrived(_rival_bay_idx, _rival_pump_dur)

		State.RIVAL_PUMPING:
			_rival_pump_timer += delta
			var ratio_r: float = clampf(_rival_pump_timer / maxf(0.5, _rival_pump_dur), 0.0, 1.0)
			if is_instance_valid(_rival_view) and _rival_bay_idx >= 0:
				_rival_view.update_defector_progress(_rival_bay_idx, ratio_r)
			if ratio_r >= 1.0:
				if is_instance_valid(_rival_view) and _rival_bay_idx >= 0:
					_rival_view.notify_defector_finished(_rival_bay_idx)
				_rival_bay_idx = -1
				status_icon.texture = _tex_emote_happy
				status_icon.visible = true
				_begin_leaving(State.LEAVING)

		State.LEAVING, State.ANGRY_LEAVING:
			_animate_wheels(delta)
			if _waypoints.is_empty():
				_begin_leaving(state)
			if _follow_waypoints(speed_px * 1.25 * delta) or global_position.x >= EXIT_X - 2.0:
				state = State.INACTIVE
				vip_button.visible = false
				finished_and_exited.emit(self)


func _tick_patience(delta: float, reason: String) -> void:
	patience_remaining -= delta
	var ratio: float = clampf(patience_remaining / maxf(0.1, patience_max), 0.0, 1.0)
	patience_fill.size.x = patience_bg.size.x * ratio
	if ratio < 0.35:
		patience_fill.color = Color("#e03a34")
		if not is_vip:
			status_icon.texture = _tex_emote_wait
			status_icon.visible = true
	elif ratio < 0.65:
		patience_fill.color = Color("#f5cc30")
	else:
		patience_fill.color = Color("#429442")

	if ratio < 0.28 and not _checked_wait_defection and reason == "queue_timeout":
		_checked_wait_defection = true
		if EconomyManager != null and EconomyManager.is_rival_active_in_branch() and randf() < 0.55:
			if _defect_to_rival("long_wait"):
				return

	if patience_remaining <= 0.0:
		if reason == "queue_timeout" and EconomyManager != null and EconomyManager.is_rival_active_in_branch():
			if _defect_to_rival("long_wait"):
				return
		_leave_angry(reason)


func _should_defect_for_high_price() -> bool:
	if EconomyManager == null or not EconomyManager.is_rival_active_in_branch():
		return false
	if not is_instance_valid(_rival_view) or not _rival_view.has_free_rival_bay():
		return false
	var snap: Dictionary = EconomyManager.get_competition_snapshot()
	var w_price: float = float((snap.get("weights", {}) as Dictionary).get("price", 0.35))
	var chance: float = EconomyManager.compute_price_defection_chance(
		float(snap.get("player_price", 5.0)),
		float(snap.get("rival_price", 5.0)),
		float(snap.get("market_price", 5.0)),
		w_price
	)
	return chance > 0.0 and randf() < chance


func _defect_to_rival(reason: String) -> bool:
	if not is_instance_valid(_rival_view) or not _rival_view.has_free_rival_bay():
		return false
	var res: Dictionary = _rival_view.reserve_rival_bay_for_defector(self)
	if not bool(res.get("ok", false)):
		return false

	if assigned_pump != null:
		assigned_pump.cancel_pumping()
		assigned_pump = null

	_rival_bay_idx = int(res.get("bay_idx", -1))
	target_pos = res.get("world_pos", Vector2(308.0, 340.0)) as Vector2
	_waypoints.clear()
	# Cross down to south boulevard lane first, then pull smoothly into rival pump bay
	_waypoints.append(Vector2(maxf(global_position.x, 212.0), RIVAL_EXIT_LANE_Y))
	_waypoints.append(Vector2(target_pos.x, RIVAL_EXIT_LANE_Y))
	_waypoints.append(target_pos)
	state = State.DEFECTING_TO_RIVAL
	patience_bg.visible = false
	vip_button.visible = false
	status_icon.texture = _tex_emote_angry
	status_icon.visible = true

	var rdef: Dictionary = EconomyManager.get_rival_def() if EconomyManager != null else {}
	var rname: String = str(rdef.get("name", "Tân Phát Oil"))
	var key: String = "rival_defect_price" if reason == "high_price" else "rival_defect_wait"
	var bark: String = Localization.tr_key(key, {"name": rname}) if Localization != null else ("Sang %s!" % rname)
	var accent: Color = Color("#ff8a7a") if reason == "high_price" else Color("#ffd066")
	EventBus.speech_bubble_requested.emit(bark, global_position + Vector2(0.0, -34.0), accent)
	EventBus.vehicle_defected_to_rival.emit(vehicle_id, reason, global_position)
	AudioManager.play_sfx("angry", 0.08)
	left_queue_or_pump.emit(self)
	return true


func _leave_angry(reason: String) -> void:
	if assigned_pump != null:
		assigned_pump.cancel_pumping()
		assigned_pump = null
	_begin_leaving(State.ANGRY_LEAVING)
	patience_bg.visible = false
	vip_button.visible = false
	status_icon.texture = _tex_emote_angry
	status_icon.visible = true
	AudioManager.play_sfx("angry", 0.08)
	EventBus.vehicle_left_angry.emit(vehicle_id, reason, global_position)
	left_queue_or_pump.emit(self)


func _begin_leaving(leave_state: State) -> void:
	state = leave_state
	_waypoints.clear()
	if global_position.y > ENTRY_ROAD_Y + 20.0:
		# Exiting from opposite-street Rival station -> pull out onto south lane and drive east
		_waypoints.append(Vector2(global_position.x + 26.0, RIVAL_EXIT_LANE_Y))
		_waypoints.append(Vector2(EXIT_X, RIVAL_EXIT_LANE_Y))
	else:
		# Exiting from our pumps/queue -> merge smoothly onto forecourt exit lane & boulevard
		if global_position.y < EXIT_LANE_Y - 2.0:
			_waypoints.append(Vector2(global_position.x + 28.0, EXIT_LANE_Y))
		_waypoints.append(Vector2(maxf(global_position.x + 56.0, 444.0), EXIT_LANE_Y))
		_waypoints.append(Vector2(maxf(global_position.x + 86.0, 474.0), ENTRY_ROAD_Y))
		_waypoints.append(Vector2(EXIT_X, ENTRY_ROAD_Y))


func _follow_waypoints(step_px: float) -> bool:
	if _waypoints.is_empty():
		global_position = global_position.move_toward(target_pos, step_px)
		return global_position.distance_to(target_pos) <= 1.2
	var remaining: float = step_px
	while remaining > 0.0 and not _waypoints.is_empty():
		var wp: Vector2 = _waypoints[0]
		var dist: float = global_position.distance_to(wp)
		if dist <= remaining or dist <= 1.2:
			global_position = wp
			remaining = maxf(0.0, remaining - dist)
			_waypoints.remove_at(0)
		else:
			global_position = global_position.move_toward(wp, remaining)
			remaining = 0.0
	return _waypoints.is_empty()


func _on_vip_tapped() -> void:
	if not is_vip or vip_tapped_already:
		return
	vip_tapped_already = true
	vip_button.visible = false
	var base_bonus: float = maxf(60.0, EconomyManager.get_analytical_income_per_sec() * 20.0)
	var tip_mult: float = 1.0 + EconomyManager.get_skill_effect_total("tip_mult")
	var reward: float = base_bonus * tip_mult
	var pos: Vector2 = global_position + Vector2(0.0, -24.0)
	GameState.add_money(reward, pos, "vip_tap", true)
	EventBus.vip_tapped.emit(reward, pos)
	EventBus.coin_burst_requested.emit(pos, 6)
	EventBus.floating_text_requested.emit("VIP +" + NumberFormatter.format_currency(reward), pos, Color(1.0, 0.85, 0.25))
	AudioManager.play_sfx("upgrade", 0.08)


func _update_night_lights() -> void:
	if not is_instance_valid(_headlight_poly):
		return
	var nf: float = GameState.time_manager.get_night_factor() if GameState != null else 0.0
	var alpha: float = clampf((nf - 0.16) / 0.55, 0.0, 1.0)
	_headlight_poly.visible = alpha > 0.02
	if is_instance_valid(_taillight_poly):
		_taillight_poly.visible = alpha > 0.02
	if _headlight_poly.visible:
		_headlight_poly.color.a = alpha * 0.44
		if is_instance_valid(_taillight_poly):
			_taillight_poly.color.a = alpha * 0.46


func _animate_wheels(delta: float) -> void:
	if _run_frames.size() <= 1:
		return
	_anim_timer += delta
	if _anim_timer >= 0.11:
		_anim_timer = 0.0
		_frame_idx = (_frame_idx + 1) % _run_frames.size()
		sprite.texture = _run_frames[_frame_idx]
