class_name ParkingCar
extends Node2D
## Top-down vertical car for the Hourly Paid Car Parking Lot.
## Drives into an assigned P bay, tracks stay duration in game-hours (1h-4h),
## pays hourly parking fee (auto with Cashier/Manager, tap-to-collect otherwise), and exits.

signal freed_bay(car: ParkingCar, bay_index: int)

enum State {
	DRIVING_IN,
	PARKED,
	AWAITING_PAYMENT,
	EXITING
}

const SPAWN_POS: Vector2 = Vector2(-168.0, 274.0)
const ROAD_Y: float = 274.0
const WEST_ENTRANCE_X: float = -6.0
const EAST_EXIT_X: float = 116.0
const EXIT_END_X: float = 736.0
const AISLE_Y: float = 222.0

var bay_index: int = 0
var bay_pos: Vector2 = Vector2.ZERO
var aisle_y: float = AISLE_Y
var is_upper_bay: bool = true
var state: State = State.DRIVING_IN
var stay_hours: int = 2
var elapsed_sec: float = 0.0
var hour_duration_sec: float = 10.0
var fee_due: float = 0.0
var auto_collect_timer: float = 8.0
var speed_px: float = 64.0

var _tex_up: Texture2D = null
var _tex_down: Texture2D = null
var _waypoints: Array[Vector2] = []
var _progress_ring: CircularProgressIcon = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var timer_label: Label = $TimerLabel
@onready var bar_bg: ColorRect = $BarBg
@onready var bar_fill: ColorRect = $BarBg/BarFill
@onready var pay_button: TextureButton = $PayButton


func _ready() -> void:
	pay_button.texture_normal = load("res://assets/sprites/fx/fx_cash_bag_0.png") as Texture2D
	pay_button.visible = false
	pay_button.pressed.connect(_on_pay_button_pressed)
	bar_bg.visible = false
	timer_label.visible = false
	timer_label.text = ""
	_progress_ring = CircularProgressIcon.new()
	_progress_ring.position = Vector2(0.0, -40.0)
	_progress_ring.setup(load("res://assets/sprites/ui/ui_icon_parking_0.png") as Texture2D, Color("#60c99a"), 9.0)
	_progress_ring.visible = false
	add_child(_progress_ring)


func setup(b_idx: int, target_bay_pos: Vector2, upper_bay: bool, variant_idx: int, hours: int, sec_per_hour: float) -> void:
	bay_index = b_idx
	bay_pos = target_bay_pos
	is_upper_bay = upper_bay
	stay_hours = maxi(1, hours)
	hour_duration_sec = maxf(2.0, sec_per_hour)
	elapsed_sec = 0.0
	fee_due = 0.0
	state = State.DRIVING_IN
	var v_id: int = clampi(variant_idx, 1, 4)
	_tex_up = load("res://assets/sprites/vehicles/vehicle_park_0%d_up.png" % v_id) as Texture2D
	_tex_down = load("res://assets/sprites/vehicles/vehicle_park_0%d_down.png" % v_id) as Texture2D
	sprite.texture = _tex_up
	sprite.rotation = PI * 0.5
	position = SPAWN_POS
	_waypoints = [
		Vector2(WEST_ENTRANCE_X, ROAD_Y),
		Vector2(WEST_ENTRANCE_X, aisle_y),
		Vector2(bay_pos.x, aisle_y),
		bay_pos
	]
	bar_bg.visible = false
	pay_button.visible = false
	timer_label.visible = false
	timer_label.text = ""
	if _progress_ring != null:
		_progress_ring.visible = false
		_progress_ring.progress = 0.0


func _process(delta: float) -> void:
	match state:
		State.DRIVING_IN:
			var spd: float = speed_px * (1.2 if _waypoints.size() >= 3 else 0.88)
			if _advance_waypoints(spd, delta):
				position = bay_pos
				sprite.rotation = 0.0
				sprite.texture = _tex_down if is_upper_bay else _tex_up
				state = State.PARKED
				if _progress_ring != null:
					_progress_ring.visible = true

		State.PARKED:
			elapsed_sec += delta
			var total_sec: float = float(stay_hours) * hour_duration_sec
			var ratio: float = clampf(elapsed_sec / total_sec, 0.0, 1.0)
			if _progress_ring != null:
				_progress_ring.progress = ratio
			if elapsed_sec >= total_sec:
				_complete_stay()

		State.AWAITING_PAYMENT:
			auto_collect_timer -= delta
			pay_button.position.y = -34.0 + sin(float(Time.get_ticks_msec()) * 0.008) * 2.0
			if GameState.has_cashier() or GameState.has_manager():
				_collect_and_exit(1.0)
			elif auto_collect_timer <= 0.0:
				_collect_and_exit(0.80)

		State.EXITING:
			var spd_out: float = speed_px * (0.85 if _waypoints.size() >= 4 else 1.25)
			if _advance_waypoints(spd_out, delta):
				freed_bay.emit(self, bay_index)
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


func _complete_stay() -> void:
	bar_bg.visible = false
	if _progress_ring != null:
		_progress_ring.visible = false
	fee_due = EconomyManager.compute_parking_fee(
		stay_hours,
		EconomyManager.get_parking_hourly_rate(),
		EconomyManager.get_global_income_multiplier()
	)
	if GameState.has_cashier() or GameState.has_manager():
		_collect_and_exit(1.0)
	else:
		state = State.AWAITING_PAYMENT
		auto_collect_timer = 8.0
		pay_button.visible = true


func _on_pay_button_pressed() -> void:
	if state == State.AWAITING_PAYMENT:
		_collect_and_exit(1.0)


func _collect_and_exit(ratio: float) -> void:
	var payout: float = fee_due * ratio
	fee_due = 0.0
	pay_button.visible = false
	timer_label.text = ""
	if payout > 0.0:
		var fx_pos: Vector2 = global_position + Vector2(0.0, -24.0)
		GameState.add_money(payout, fx_pos, "parking", true)
		EventBus.parking_fee_paid.emit(bay_index, stay_hours, payout, fx_pos)
		EventBus.coin_burst_requested.emit(fx_pos, 3)
		EventBus.floating_text_requested.emit(
			"+%s (%dh)" % [NumberFormatter.format_currency(payout), stay_hours],
			fx_pos,
			Color("#63d4a3")
		)
		AudioManager.play_sfx("coin", 0.08)
	state = State.EXITING
	_waypoints = [
		Vector2(bay_pos.x, aisle_y),
		Vector2(EAST_EXIT_X, aisle_y),
		Vector2(EAST_EXIT_X, ROAD_Y),
		Vector2(EXIT_END_X, ROAD_Y)
	]
	sprite.texture = _tex_down if is_upper_bay else _tex_up
	sprite.rotation = 0.0
