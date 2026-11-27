class_name EVChargingCar
extends Node2D
## Electric Vehicle that pulls into one of the 2 right-wing EV Supercharger bays
## (x=488 or x=528, y=152), charges slowly with glowing cyan lightning particles,
## does NOT consume petrol fuel, and pays a high EV charging fee!

signal charge_finished_and_exited(bay_index: int, car: EVChargingCar)

enum State {
	ENTERING,
	CHARGING,
	AWAITING_PAYMENT,
	EXITING
}

const BAY_POSITIONS: Array[Vector2] = [
	Vector2(488.0, 152.0),
	Vector2(528.0, 152.0)
]
const ROAD_Y: float = 232.0
const EXIT_END_X: float = 612.0

var bay_index: int = 0
var state: State = State.ENTERING
var charge_duration: float = 14.0
var charge_elapsed: float = 0.0
var fee_due: float = 0.0
var auto_collect_timer: float = 8.0
var speed_px: float = 52.0
var _bay_pos: Vector2 = Vector2(488.0, 152.0)
var _exit_phase: int = 0
var _progress_ring: CircularProgressIcon = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var bolt_particles: CPUParticles2D = $BoltParticles
@onready var bar_bg: ColorRect = $BarBg
@onready var bar_fill: ColorRect = $BarBg/BarFill
@onready var pay_button: TextureButton = $PayButton


func _ready() -> void:
	bolt_particles.texture = load("res://assets/sprites/fx/fx_ev_bolt_01.png") as Texture2D
	bolt_particles.emitting = false
	pay_button.texture_normal = load("res://assets/sprites/fx/fx_cash_bag_0.png") as Texture2D
	pay_button.visible = false
	pay_button.pressed.connect(_on_pay_pressed)
	bar_bg.visible = false
	_progress_ring = CircularProgressIcon.new()
	_progress_ring.position = Vector2(0.0, -40.0)
	_progress_ring.setup(load("res://assets/sprites/ui/ui_icon_ev_0.png") as Texture2D, Color("#5cf7e4"), 9.5)
	_progress_ring.visible = false
	add_child(_progress_ring)


func setup(b_idx: int, variant_idx: int, duration: float) -> void:
	bay_index = clampi(b_idx, 0, BAY_POSITIONS.size() - 1)
	_bay_pos = BAY_POSITIONS[bay_index]
	var v_id: int = clampi(variant_idx, 1, 2)
	sprite.texture = load("res://assets/sprites/vehicles/vehicle_ev_park_0%d_up.png" % v_id) as Texture2D
	charge_duration = maxf(4.0, duration)
	charge_elapsed = 0.0
	fee_due = 0.0
	_exit_phase = 0
	position = Vector2(_bay_pos.x, ROAD_Y)
	state = State.ENTERING
	bolt_particles.emitting = false
	pay_button.visible = false
	bar_bg.visible = false
	if _progress_ring != null:
		_progress_ring.visible = false
		_progress_ring.progress = 0.0


func _process(delta: float) -> void:
	match state:
		State.ENTERING:
			position = position.move_toward(_bay_pos, speed_px * delta)
			if position.distance_to(_bay_pos) <= 1.0:
				position = _bay_pos
				state = State.CHARGING
				if _progress_ring != null:
					_progress_ring.visible = true
				bolt_particles.emitting = true
				if randf() < 0.85:
					var bark: String = EconomyManager.get_random_bark("ev_arrive")
					if not bark.is_empty():
						EventBus.speech_bubble_requested.emit(bark, global_position + Vector2(0.0, -38.0), Color("#5cf7e4"))

		State.CHARGING:
			charge_elapsed += delta
			var ratio: float = clampf(charge_elapsed / charge_duration, 0.0, 1.0)
			if _progress_ring != null:
				_progress_ring.progress = ratio
				_progress_ring.ring_color = Color(0.24, 0.88, 0.96, 1.0).lerp(Color(0.45, 0.98, 0.56, 1.0), ratio)
			if charge_elapsed >= charge_duration:
				_finish_charge()

		State.AWAITING_PAYMENT:
			auto_collect_timer -= delta
			pay_button.position.y = -32.0 + sin(float(Time.get_ticks_msec()) * 0.008) * 2.0
			if GameState.has_cashier() or GameState.has_manager():
				_collect_and_exit(1.0)
			elif auto_collect_timer <= 0.0:
				_collect_and_exit(0.85)

		State.EXITING:
			var turn_pt: Vector2 = Vector2(_bay_pos.x, 246.0)
			if _exit_phase == 0:
				position = position.move_toward(turn_pt, speed_px * delta)
				if position.distance_to(turn_pt) <= 1.0:
					_exit_phase = 1
			else:
				position = position.move_toward(Vector2(EXIT_END_X, 246.0), speed_px * 1.3 * delta)
				if position.x >= EXIT_END_X - 2.0:
					charge_finished_and_exited.emit(bay_index, self)
					queue_free()


func _finish_charge() -> void:
	bolt_particles.emitting = false
	bar_bg.visible = false
	if _progress_ring != null:
		_progress_ring.visible = false
	fee_due = EconomyManager.get_ev_charge_fee()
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
		var fx_pos: Vector2 = global_position + Vector2(0.0, -26.0)
		GameState.add_money(payout, fx_pos, "ev_charger", true)
		EventBus.ev_charge_completed.emit(bay_index, payout, fx_pos)
		EventBus.coin_burst_requested.emit(fx_pos, 6)
		EventBus.floating_text_requested.emit(
			"+" + NumberFormatter.format_currency(payout) + " EV",
			fx_pos,
			Color("#5cf7e4")
		)
		AudioManager.play_sfx("coin", 0.08)
	state = State.EXITING
	_exit_phase = 0
