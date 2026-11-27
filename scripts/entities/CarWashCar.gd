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

const ENTRY_START: Vector2 = Vector2(458.0, 212.0)
const BAY_CENTER: Vector2 = Vector2(418.0, 146.0)
const EXIT_TURN_PT: Vector2 = Vector2(418.0, 244.0)
const EXIT_END: Vector2 = Vector2(612.0, 244.0)

var state: State = State.ENTERING
var wash_duration: float = 5.0
var wash_elapsed: float = 0.0
var fee_due: float = 0.0
var auto_collect_timer: float = 8.0
var speed_px: float = 56.0
var _exit_phase: int = 0
var _roller_timer: float = 0.0
var _roller_idx: int = 0
var _roller_frames: Array[Texture2D] = []
var _shader_mat: ShaderMaterial = null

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
	sprite.texture = load("res://assets/sprites/vehicles/vehicle_park_0%d_down.png" % v_id) as Texture2D
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("dirt_amount", 0.42)
	wash_duration = maxf(1.2, duration)
	wash_elapsed = 0.0
	fee_due = 0.0
	_exit_phase = 0
	position = ENTRY_START
	state = State.ENTERING
	roller_sprite.visible = false
	soap_particles.emitting = false
	sparkle_sprite.visible = false
	bar_bg.visible = false
	pay_button.visible = false


func _process(delta: float) -> void:
	match state:
		State.ENTERING:
			position = position.move_toward(BAY_CENTER, speed_px * delta)
			if position.distance_to(BAY_CENTER) <= 1.0:
				position = BAY_CENTER
				state = State.WASHING
				roller_sprite.visible = true
				soap_particles.emitting = true
				bar_bg.visible = true
				AudioManager.play_sfx("pump", 0.14)
				if randf() < 0.78:
					var bark: String = EconomyManager.get_random_bark("wash_arrive")
					if not bark.is_empty():
						EventBus.speech_bubble_requested.emit(bark, global_position + Vector2(0.0, -36.0), Color("#88e0f8"))

		State.WASHING:
			wash_elapsed += delta
			var ratio: float = clampf(wash_elapsed / wash_duration, 0.0, 1.0)
			bar_fill.size.x = bar_bg.size.x * ratio
			# Visually wash the mud off in real time!
			if _shader_mat != null:
				_shader_mat.set_shader_parameter("dirt_amount", 0.42 * (1.0 - ratio))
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
			if _exit_phase == 0:
				position = position.move_toward(EXIT_TURN_PT, speed_px * 1.05 * delta)
				if position.distance_to(EXIT_TURN_PT) <= 1.0:
					_exit_phase = 1
			else:
				position = position.move_toward(EXIT_END, speed_px * 1.25 * delta)
				if position.x >= EXIT_END.x - 2.0:
					wash_finished_and_exited.emit(self)
					queue_free()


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
	_exit_phase = 0
