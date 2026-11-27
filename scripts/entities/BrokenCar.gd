class_name BrokenCar
extends Node2D
## Smoking broken-down car on the main road!
## Players can DRAG it directly onto the Tire & Oil Garage bay (x=125..195, y=110..195)
## OR tap the HUD "Kéo vào Gara" button to tow it in for a 3x Rescue Bonus!

signal rescued(reward_amount: float)
signal timed_out()

const GARAGE_DROP_RECT: Rect2 = Rect2(108.0, 98.0, 94.0, 102.0)
const GARAGE_TARGET_POS: Vector2 = Vector2(152.0, 160.0)

var _lifetime: float = 24.0
var _is_dragging: bool = false
var _is_towing_auto: bool = false
var _resolved: bool = false
var _origin_pos: Vector2 = Vector2(326.0, 224.0)

@onready var sprite: Sprite2D = $Sprite2D
@onready var smoke_particles: CPUParticles2D = $SmokeParticles
@onready var alert_icon: Sprite2D = $AlertIcon
@onready var drag_button: Button = $DragButton


func _ready() -> void:
	sprite.texture = load("res://assets/sprites/vehicles/vehicle_taxi_idle_01.png") as Texture2D
	sprite.modulate = Color(0.88, 0.84, 0.84, 1.0)
	smoke_particles.texture = load("res://assets/sprites/fx/fx_smoke_01.png") as Texture2D
	alert_icon.texture = load("res://assets/sprites/fx/fx_alert_red_01.png") as Texture2D
	drag_button.button_down.connect(_on_drag_start)
	drag_button.button_up.connect(_on_drag_end)


func setup(spawn_pos: Vector2) -> void:
	_origin_pos = spawn_pos
	position = spawn_pos
	_lifetime = 24.0
	_is_dragging = false
	_is_towing_auto = false
	_resolved = false
	var bark: String = EconomyManager.get_random_bark("broken_car_help")
	if not bark.is_empty():
		EventBus.speech_bubble_requested.emit(bark, global_position + Vector2(0.0, -38.0), Color("#ff8a66"))


func tow_to_garage_automatically() -> void:
	if _resolved:
		return
	_is_dragging = false
	_is_towing_auto = true
	EventBus.broken_car_dragging.emit(false)
	AudioManager.play_sfx("click", 0.08)


func _process(delta: float) -> void:
	if _resolved:
		return
	alert_icon.position.y = -34.0 + sin(float(Time.get_ticks_msec()) * 0.012) * 3.0

	if _is_towing_auto:
		position = position.move_toward(GARAGE_TARGET_POS, 190.0 * delta)
		if position.distance_to(GARAGE_TARGET_POS) <= 4.0:
			_complete_rescue()
		return

	if _is_dragging:
		global_position = get_global_mouse_position()
		if GARAGE_DROP_RECT.has_point(global_position):
			_complete_rescue()
		return

	# Sputter subtly while waiting on road
	sprite.position.x = sin(float(Time.get_ticks_msec()) * 0.04) * 0.8
	_lifetime -= delta
	if _lifetime <= 0.0:
		_resolved = true
		EventBus.broken_car_dragging.emit(false)
		timed_out.emit()
		queue_free()


func _on_drag_start() -> void:
	if _resolved or _is_towing_auto:
		return
	_is_dragging = true
	scale = Vector2(1.08, 1.08)
	EventBus.broken_car_dragging.emit(true)
	AudioManager.play_sfx("click", 0.05)


func _on_drag_end() -> void:
	if not _is_dragging or _resolved:
		return
	_is_dragging = false
	scale = Vector2.ONE
	EventBus.broken_car_dragging.emit(false)
	if GARAGE_DROP_RECT.has_point(global_position) or global_position.x < 220.0:
		tow_to_garage_automatically()
	else:
		position = _origin_pos


func _complete_rescue() -> void:
	if _resolved:
		return
	_resolved = true
	_is_dragging = false
	_is_towing_auto = false
	EventBus.broken_car_dragging.emit(false)

	var mult: float = float(EconomyManager.interactive_events_config.get("broken_car_rescue_mult", 3.0))
	var base_g: float = EconomyManager.get_garage_service_fee()
	if base_g <= 0.0:
		base_g = 75.0 * EconomyManager.get_global_income_multiplier()
	var reward: float = base_g * mult

	GameState.add_money(reward, GARAGE_TARGET_POS, "broken_car_rescue", true)
	EventBus.coin_burst_requested.emit(GARAGE_TARGET_POS + Vector2(0.0, -20.0), 8)
	EventBus.floating_text_requested.emit(
		Localization.tr_key("evt_broken_car_saved", {"val": NumberFormatter.format_currency(reward)}),
		GARAGE_TARGET_POS + Vector2(0.0, -32.0),
		Color("#ffe066")
	)
	var bark: String = EconomyManager.get_random_bark("broken_car_saved")
	if not bark.is_empty():
		EventBus.speech_bubble_requested.emit(bark, GARAGE_TARGET_POS + Vector2(0.0, -42.0), Color("#66f2a6"))
	EventBus.screen_shake_requested.emit(2.2, 0.2)
	AudioManager.play_sfx("upgrade", 0.06)
	rescued.emit(reward)
	queue_free()
