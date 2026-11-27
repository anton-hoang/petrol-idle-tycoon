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
	ANGRY_LEAVING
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

var _run_frames: Array[Texture2D] = []
var _idle_tex: Texture2D = null
var _anim_timer: float = 0.0
var _frame_idx: int = 0
var _shader_mat: ShaderMaterial = null
var _tex_emote_happy: Texture2D = null
var _tex_emote_angry: Texture2D = null
var _tex_emote_wait: Texture2D = null
var _tex_emote_money: Texture2D = null

const EXIT_X: float = 612.0
const EXIT_LANE_Y: float = 246.0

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
		sprite.position = Vector2(0.0, -h_px * 0.5 + 2.0)
		patience_bg.position = Vector2(-12.0, -h_px - 4.0)
		status_icon.position = Vector2(0.0, -h_px - 10.0)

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


func set_queue_target(qx: float) -> void:
	target_pos = Vector2(qx, 218.0)
	if state == State.APPROACHING or state == State.QUEUING:
		state = State.APPROACHING


func assign_pump(pump: Pump) -> void:
	assigned_pump = pump
	pump.reserve_for_vehicle(self)
	target_pos = Vector2(pump.global_position.x, pump.global_position.y + 20.0)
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
	state = State.LEAVING
	patience_bg.visible = false
	status_icon.texture = _tex_emote_happy
	status_icon.visible = true
	return earnings


func _process(delta: float) -> void:
	if state == State.INACTIVE:
		return

	match state:
		State.APPROACHING:
			_animate_wheels(delta)
			global_position = global_position.move_toward(target_pos, speed_px * delta)
			if global_position.distance_to(target_pos) <= 1.0:
				state = State.QUEUING
				patience_bg.visible = true
				if _idle_tex != null:
					sprite.texture = _idle_tex

		State.QUEUING:
			_tick_patience(delta, "queue_timeout")

		State.MOVING_TO_PUMP:
			_animate_wheels(delta)
			global_position = global_position.move_toward(target_pos, speed_px * delta)
			if global_position.distance_to(target_pos) <= 1.0 and assigned_pump != null:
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

		State.LEAVING, State.ANGRY_LEAVING:
			_animate_wheels(delta)
			var exit_target: Vector2 = Vector2(EXIT_X, EXIT_LANE_Y)
			if global_position.y < EXIT_LANE_Y - 2.0:
				var merge_pt: Vector2 = Vector2(global_position.x + 38.0, EXIT_LANE_Y)
				global_position = global_position.move_toward(merge_pt, speed_px * 1.15 * delta)
			else:
				global_position = global_position.move_toward(exit_target, speed_px * 1.3 * delta)
			if global_position.x >= EXIT_X - 2.0:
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

	if patience_remaining <= 0.0:
		_leave_angry(reason)


func _leave_angry(reason: String) -> void:
	if assigned_pump != null:
		assigned_pump.cancel_pumping()
		assigned_pump = null
	state = State.ANGRY_LEAVING
	patience_bg.visible = false
	vip_button.visible = false
	status_icon.texture = _tex_emote_angry
	status_icon.visible = true
	AudioManager.play_sfx("angry", 0.08)
	EventBus.vehicle_left_angry.emit(vehicle_id, reason, global_position)
	left_queue_or_pump.emit(self)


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


func _animate_wheels(delta: float) -> void:
	if _run_frames.size() <= 1:
		return
	_anim_timer += delta
	if _anim_timer >= 0.11:
		_anim_timer = 0.0
		_frame_idx = (_frame_idx + 1) % _run_frames.size()
		sprite.texture = _run_frames[_frame_idx]
