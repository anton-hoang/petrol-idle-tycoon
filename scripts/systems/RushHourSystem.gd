class_name RushHourSystem
extends Node
## Manages the Combo Fever meter & 30-second "GIỜ CAO ĐIỂM" (Rush Hour x3) frenzy!
## Serving cars, shoppers, wash/garage/EV without angry customers fills the combo bar;
## when full, triggers x3 global revenue, rapid traffic surge, upbeat BGM & neon party lights!

var _target_combo: int = 12
var _rush_duration: float = 30.0
var _ui_emit_accum: float = 0.0


func _ready() -> void:
	var cfg: Dictionary = EconomyManager.rush_hour_config
	_target_combo = maxi(4, int(cfg.get("combo_target", 12)))
	_rush_duration = float(cfg.get("duration_sec", 30.0))

	EventBus.vehicle_served.connect(func(_v: String, _l: float, _e: float, _vip: bool, _p: Vector2) -> void: _add_combo(1))
	EventBus.store_sale_completed.connect(func(_a: float, _p: Vector2) -> void: _add_combo(1))
	EventBus.car_wash_completed.connect(func(_a: float, _p: Vector2) -> void: _add_combo(1))
	EventBus.tire_garage_completed.connect(func(_t: String, _a: float, _p: Vector2) -> void: _add_combo(2))
	EventBus.ev_charge_completed.connect(func(_b: int, _a: float, _p: Vector2) -> void: _add_combo(2))
	EventBus.vehicle_left_angry.connect(_on_vehicle_left_angry)
	EventBus.prestige_completed.connect(func(_e: int, _t: int) -> void: _reset_rush())
	_emit_state()


func _process(delta: float) -> void:
	if GameState == null:
		return
	if GameState.rush_hour_remaining_sec > 0.0:
		GameState.rush_hour_remaining_sec = maxf(0.0, GameState.rush_hour_remaining_sec - delta)
		_ui_emit_accum += delta
		if GameState.rush_hour_remaining_sec <= 0.0:
			GameState.rush_combo = 0
			AudioManager.set_rush_hour_mode(false)
			EventBus.rush_hour_ended.emit()
			_emit_state()
		elif _ui_emit_accum >= 0.25:
			_ui_emit_accum = 0.0
			_emit_state()


func trigger_rush_hour_now() -> void:
	GameState.rush_combo = _target_combo
	GameState.rush_hour_remaining_sec = _rush_duration
	AudioManager.set_rush_hour_mode(true)
	AudioManager.play_sfx("prestige", 0.04)
	EventBus.screen_shake_requested.emit(2.6, 0.28)
	EventBus.rush_hour_started.emit(_rush_duration)
	EventBus.floating_text_requested.emit(
		Localization.tr_key("rush_started_fx"),
		Vector2(310.0, 128.0),
		Color("#ff66d9")
	)
	_emit_state()


func _add_combo(amount: int) -> void:
	if GameState == null or GameState.is_rush_hour_active():
		return
	GameState.rush_combo += amount
	if GameState.rush_combo >= _target_combo:
		trigger_rush_hour_now()
	else:
		_emit_state()


func _on_vehicle_left_angry(_vid: String, _reason: String, _pos: Vector2) -> void:
	if GameState == null or GameState.is_rush_hour_active():
		return
	if GameState.rush_combo > 0:
		GameState.rush_combo = 0
		_emit_state()


func _reset_rush() -> void:
	GameState.rush_combo = 0
	GameState.rush_hour_remaining_sec = 0.0
	AudioManager.set_rush_hour_mode(false)
	EventBus.rush_hour_ended.emit()
	_emit_state()


func _emit_state() -> void:
	EventBus.rush_combo_changed.emit(
		GameState.rush_combo,
		_target_combo,
		GameState.rush_hour_remaining_sec,
		_rush_duration
	)
