class_name GarageCar
extends Node2D
## Car that drives into the Tire & Oil Garage bay (x=152, y=160) for a Tire Patch
## or Oil Change. Players can actively TAP the pulsing wrench icon to boost repair
## progress (+25% per tap!) or let it finish idly, earning high service revenue.

signal service_finished_and_exited(car: GarageCar)

enum State {
	ENTERING,
	SERVICING,
	AWAITING_PAYMENT,
	EXITING
}

const ENTRY_START: Vector2 = Vector2(152.0, 232.0)
const BAY_CENTER: Vector2 = Vector2(152.0, 160.0)
const EXIT_TURN_PT: Vector2 = Vector2(152.0, 246.0)
const EXIT_END: Vector2 = Vector2(612.0, 246.0)

var state: State = State.ENTERING
var service_type: String = "tire_patch" # "tire_patch" or "oil_change"
var service_duration: float = 7.5
var service_elapsed: float = 0.0
var fee_due: float = 0.0
var auto_collect_timer: float = 8.0
var speed_px: float = 54.0
var _exit_phase: int = 0
var _variant_idx: int = 1
var _progress_ring: CircularProgressIcon = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var spark_particles: CPUParticles2D = $SparkParticles
@onready var bar_bg: ColorRect = $BarBg
@onready var bar_fill: ColorRect = $BarBg/BarFill
@onready var boost_button: TextureButton = $BoostButton
@onready var pay_button: TextureButton = $PayButton


func _ready() -> void:
	spark_particles.texture = load("res://assets/sprites/fx/fx_clean_sparkle_01.png") as Texture2D
	spark_particles.emitting = false
	boost_button.texture_normal = load("res://assets/sprites/fx/fx_wrench_01.png") as Texture2D
	boost_button.visible = false
	boost_button.pressed.connect(_on_boost_tapped)
	pay_button.texture_normal = load("res://assets/sprites/fx/fx_cash_bag_0.png") as Texture2D
	pay_button.visible = false
	pay_button.pressed.connect(_on_pay_pressed)
	bar_bg.visible = false
	_progress_ring = CircularProgressIcon.new()
	_progress_ring.position = Vector2(0.0, -40.0)
	_progress_ring.setup(load("res://assets/sprites/ui/ui_icon_garage_0.png") as Texture2D, Color("#f2ba3d"), 9.5)
	_progress_ring.visible = false
	add_child(_progress_ring)


func setup(variant_idx: int, duration: float, svc_type: String) -> void:
	_variant_idx = clampi(variant_idx, 1, 4)
	service_type = svc_type
	sprite.texture = load("res://assets/sprites/vehicles/vehicle_park_0%d_up.png" % _variant_idx) as Texture2D
	service_duration = maxf(2.0, duration)
	service_elapsed = 0.0
	fee_due = 0.0
	_exit_phase = 0
	position = ENTRY_START
	state = State.ENTERING
	spark_particles.emitting = false
	boost_button.visible = false
	pay_button.visible = false
	bar_bg.visible = false
	if _progress_ring != null:
		_progress_ring.visible = false
		_progress_ring.progress = 0.0


func _process(delta: float) -> void:
	match state:
		State.ENTERING:
			position = position.move_toward(BAY_CENTER, speed_px * delta)
			if position.distance_to(BAY_CENTER) <= 1.0:
				position = BAY_CENTER
				state = State.SERVICING
				if _progress_ring != null:
					_progress_ring.visible = true
				boost_button.visible = true
				spark_particles.emitting = true
				AudioManager.play_sfx("pump", 0.08)
				if randf() < 0.78:
					var bark: String = EconomyManager.get_random_bark("garage_arrive")
					if not bark.is_empty():
						EventBus.speech_bubble_requested.emit(bark, global_position + Vector2(0.0, -36.0), Color("#ffb84d"))

		State.SERVICING:
			# Attendants also help speed up the garage slightly
			var att_bonus: float = 1.0 + float(GameState.get_upgrade_level("attendants")) * 0.04
			service_elapsed += delta * att_bonus
			var ratio: float = clampf(service_elapsed / service_duration, 0.0, 1.0)
			if _progress_ring != null:
				_progress_ring.progress = ratio
			boost_button.position.y = -34.0 + sin(float(Time.get_ticks_msec()) * 0.01) * 2.0
			if service_elapsed >= service_duration:
				_finish_service()

		State.AWAITING_PAYMENT:
			auto_collect_timer -= delta
			pay_button.position.y = -32.0 + sin(float(Time.get_ticks_msec()) * 0.008) * 2.0
			if GameState.has_cashier() or GameState.has_manager():
				_collect_and_exit(1.0)
			elif auto_collect_timer <= 0.0:
				_collect_and_exit(0.80)

		State.EXITING:
			if _exit_phase == 0:
				position = position.move_toward(EXIT_TURN_PT, speed_px * delta)
				if position.distance_to(EXIT_TURN_PT) <= 1.0:
					_exit_phase = 1
			else:
				position = position.move_toward(EXIT_END, speed_px * 1.25 * delta)
				if position.x >= EXIT_END.x - 2.0:
					service_finished_and_exited.emit(self)
					queue_free()


func _on_boost_tapped() -> void:
	if state != State.SERVICING:
		return
	var cfg: Dictionary = EconomyManager.economy_config.get("tire_garage", {}) as Dictionary
	var tap_ratio: float = float(cfg.get("tap_boost_ratio", 0.25))
	service_elapsed += service_duration * tap_ratio
	AudioManager.play_sfx("click", 0.12)
	var lbl_key: String = "svc_tire_patch" if service_type == "tire_patch" else "svc_oil_change"
	EventBus.floating_text_requested.emit(
		Localization.tr_key(lbl_key) + "!",
		global_position + Vector2(0.0, -30.0),
		Color("#ffb84d")
	)
	if service_elapsed >= service_duration:
		_finish_service()


func _finish_service() -> void:
	boost_button.visible = false
	spark_particles.emitting = false
	bar_bg.visible = false
	if _progress_ring != null:
		_progress_ring.visible = false
	sprite.texture = load("res://assets/sprites/vehicles/vehicle_park_0%d_down.png" % _variant_idx) as Texture2D
	fee_due = EconomyManager.get_garage_service_fee()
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
		GameState.add_money(payout, fx_pos, "tire_garage", true)
		EventBus.tire_garage_completed.emit(service_type, payout, fx_pos)
		EventBus.coin_burst_requested.emit(fx_pos, 5)
		EventBus.floating_text_requested.emit(
			"+" + NumberFormatter.format_currency(payout),
			fx_pos,
			Color("#ffbe4f")
		)
		AudioManager.play_sfx("coin", 0.06)
	state = State.EXITING
	_exit_phase = 0
