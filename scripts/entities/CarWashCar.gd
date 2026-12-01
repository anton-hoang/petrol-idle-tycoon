class_name CarWashCar
extends Node2D
## Dirty car that enters the right-wing "RỬA XE" drive-through bay along the <- arrow,
## gets scrubbed clean by spinning blue rollers + soap bubbles (shader dirt_amount 0.40 -> 0.0),
## pays the wash fee, sparkles clean, and exits down along the v arrow!

signal wash_finished_and_exited(car: CarWashCar)

enum State {
	ENTERING,
	WASHING,
	AWAITING_PAYMENT,
	EXITING
}

const SPAWN_POS: Vector2 = Vector2(-168.0, 274.0)
const ROAD_TURN_PT: Vector2 = Vector2(458.0, 274.0)
const DRIVEWAY_TOP_PT: Vector2 = Vector2(458.0, 124.0)
const WASH_ENTRY_TOP_PT: Vector2 = Vector2(418.0, 124.0)
const BAY_CENTER: Vector2 = Vector2(418.0, 146.0)
const EXIT_TURN_PT: Vector2 = Vector2(418.0, 274.0)
const EXIT_END: Vector2 = Vector2(736.0, 274.0)

var state: State = State.ENTERING
var wash_duration: float = 5.0
var wash_elapsed: float = 0.0
var fee_due: float = 0.0
var auto_collect_timer: float = 8.0
var speed_px: float = 70.0
var _tex_up: Texture2D = null
var _tex_down: Texture2D = null
var _waypoints: Array[Vector2] = []
var _roller_timer: float = 0.0
var _roller_idx: int = 0
var _roller_frames: Array[Texture2D] = []
var _shader_mat: ShaderMaterial = null
var _initial_dirt: float = 0.42

@onready var sprite: Sprite2D = $Sprite2D
@onready var roller_sprite: Sprite2D = $RollerSprite
@onready var soap_particles: CPUParticles2D = $SoapParticles
@onready var sparkle_sprite: Sprite2D = $SparkleSprite
@onready var bar_bg: ColorRect = $BarBg
@onready var bar_fill: ColorRect = $BarBg/BarFill
@onready var pay_button: TextureButton = $PayButton


func _ready() -> void:
	var shader: Shader = load("res://assets/shaders/palette_swap.gdshader") as Shader
	if shader != null:
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = shader
		sprite.material = _shader_mat

	_roller_frames = [
		load("res://assets/sprites/fx/fx_wash_roller_01.png") as Texture2D,
		load("res://assets/sprites/fx/fx_wash_roller_02.png") as Texture2D
	]
	roller_sprite.texture = _roller_frames[0]
	roller_sprite.visible = false

	soap_particles.texture = load("res://assets/sprites/fx/fx_soap_bubble_01.png") as Texture2D
	soap_particles.emitting = false

	sparkle_sprite.texture = load("res://assets/sprites/fx/fx_clean_sparkle_01.png") as Texture2D
	sparkle_sprite.visible = false

	pay_button.texture_normal = load("res://assets/sprites/fx/fx_cash_bag_0.png") as Texture2D
	pay_button.visible = false
	pay_button.pressed.connect(_on_pay_pressed)
	bar_bg.visible = false


func setup(variant_idx: int, duration: float) -> void:
	var v_id: int = clampi(variant_idx, 1, 4)
	_tex_up = load("res://assets/sprites/vehicles/vehicle_park_0%d_up.png" % v_id) as Texture2D
	_tex_down = load("res://assets/sprites/vehicles/vehicle_park_0%d_down.png" % v_id) as Texture2D
	sprite.texture = _tex_up
	sprite.rotation = PI * 0.5
	_initial_dirt = 0.72 if (GameState != null and GameState.is_after_rain_weather()) else 0.42
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("dirt_amount", _initial_dirt)
	wash_duration = maxf(1.2, duration)
	wash_elapsed = 0.0
	fee_due = 0.0
	position = SPAWN_POS
	_waypoints = [ROAD_TURN_PT, DRIVEWAY_TOP_PT, WASH_ENTRY_TOP_PT, BAY_CENTER]
	state = State.ENTERING
	roller_sprite.visible = false
	soap_particles.emitting = false
	sparkle_sprite.visible = false
	bar_bg.visible = false
	pay_button.visible = false


func _process(delta: float) -> void:
	match state:
		State.ENTERING:
			var spd_in: float = speed_px * (1.28 if _waypoints.size() >= 4 else 0.85)
			if _advance_waypoints(spd_in, delta):
				position = BAY_CENTER
				sprite.texture = _tex_down
				sprite.rotation = 0.0
				state = State.WASHING
				roller_sprite.visible = true
				soap_particles.emitting = true
				bar_bg.visible = true
				AudioManager.play_sfx_throttled("wash_spray", 1.2, 0.08)
				if randf() < 0.78:
					var bark: String = Localization.tr_key("weather_mud_wash_bark") if (GameState != null and GameState.is_after_rain_weather() and Localization != null) else EconomyManager.get_random_bark("wash_arrive")
					if not bark.is_empty():
						EventBus.speech_bubble_requested.emit(bark, global_position + Vector2(0.0, -36.0), Color("#88e0f8"))

		State.WASHING:
			wash_elapsed += delta
			var ratio: float = clampf(wash_elapsed / wash_duration, 0.0, 1.0)
			bar_fill.size.x = bar_bg.size.x * ratio
			# Visually wash the mud off in real time!
			if _shader_mat != null:
				_shader_mat.set_shader_parameter("dirt_amount", _initial_dirt * (1.0 - ratio))
			# Spin twin blue wash rollers
			_roller_timer += delta
			if _roller_timer >= 0.12:
				_roller_timer = 0.0
				_roller_idx = (_roller_idx + 1) % _roller_frames.size()
				roller_sprite.texture = _roller_frames[_roller_idx]
			if wash_elapsed >= wash_duration:
				_finish_wash()

		State.AWAITING_PAYMENT:
			auto_collect_timer -= delta
			pay_button.position.y = -32.0 + sin(float(Time.get_ticks_msec()) * 0.008) * 2.0
			if GameState.has_cashier() or GameState.has_manager():
				_collect_and_exit(1.0)
			elif auto_collect_timer <= 0.0:
				_collect_and_exit(0.80)

		State.EXITING:
			var spd_out: float = speed_px * (0.95 if _waypoints.size() >= 2 else 1.3)
			if _advance_waypoints(spd_out, delta):
				wash_finished_and_exited.emit(self)
				queue_free()


func _advance_waypoints(spd: float, delta: float) -> bool:
	if _waypoints.is_empty():
		return true
	var wp: Vector2 = _waypoints[0]
	var diff: Vector2 = wp - position
	if diff.length() <= 1.2:
		position = wp
		_waypoints.remove_at(0)
		return _waypoints.is_empty()
	_orient_sprite(diff, delta)
	position = position.move_toward(wp, spd * delta)
	if position.distance_to(wp) <= 1.2:
		position = wp
		_waypoints.remove_at(0)
	return _waypoints.is_empty()


func _orient_sprite(dir: Vector2, delta: float) -> void:
	if absf(dir.x) >= absf(dir.y):
		sprite.texture = _tex_up
		var target_rot: float = (PI * 0.5) if dir.x >= 0.0 else (-PI * 0.5)
		sprite.rotation = lerp_angle(sprite.rotation, target_rot, minf(1.0, delta * 14.0))
	elif dir.y < 0.0:
		sprite.texture = _tex_up
		sprite.rotation = lerp_angle(sprite.rotation, 0.0, minf(1.0, delta * 14.0))
	else:
		sprite.texture = _tex_down
		sprite.rotation = lerp_angle(sprite.rotation, 0.0, minf(1.0, delta * 14.0))


func _finish_wash() -> void:
	roller_sprite.visible = false
	soap_particles.emitting = false
	bar_bg.visible = false
	sparkle_sprite.visible = true
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("dirt_amount", 0.0)
	fee_due = EconomyManager.get_car_wash_fee()
	if GameState.has_cashier() or GameState.has_manager():
		_collect_and_exit(1.0)
	else:
		state = State.AWAITING_PAYMENT
		auto_collect_timer = 8.0
		pay_button.visible = true


func _on_pay_pressed() -> void:
	if state == State.AWAITING_PAYMENT:
		_collect_and_exit(1.0)


func _collect_and_exit(ratio: float) -> void:
	var payout: float = fee_due * ratio
	fee_due = 0.0
	pay_button.visible = false
	if payout > 0.0:
		var fx_pos: Vector2 = global_position + Vector2(0.0, -24.0)
		GameState.add_money(payout, fx_pos, "car_wash", true)
		EventBus.car_wash_completed.emit(payout, fx_pos)
		EventBus.coin_burst_requested.emit(fx_pos, 4)
		EventBus.floating_text_requested.emit(
			"+" + NumberFormatter.format_currency(payout),
			fx_pos,
			Color("#88e0f8")
		)
		AudioManager.play_sfx("coin", 0.06)
	state = State.EXITING
	_waypoints = [EXIT_TURN_PT, EXIT_END]
	sprite.texture = _tex_down
	sprite.rotation = 0.0
