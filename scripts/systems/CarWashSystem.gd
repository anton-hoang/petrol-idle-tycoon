class_name CarWashSystem
extends Node
## Spawns and manages cars driving through the right-wing "RỬA XE" bay.

const CAR_WASH_SCENE: String = "res://scenes/entities/CarWashCar.tscn"

var _container: Node2D = null
var _scene: PackedScene = null
var _active_car: CarWashCar = null
var _spawn_timer: float = 2.0


func initialize(container: Node2D) -> void:
	_container = container
	_scene = load(CAR_WASH_SCENE) as PackedScene
	EventBus.prestige_completed.connect(_on_prestige_completed)
	EventBus.weather_changed.connect(_on_weather_changed)
	_spawn_timer = 1.8


func _process(delta: float) -> void:
	if _container == null or _scene == null:
		return
	if GameState.get_upgrade_level("car_wash") <= 0:
		return
	if is_instance_valid(_active_car):
		return

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		var cfg: Dictionary = EconomyManager.economy_config.get("car_wash", {}) as Dictionary
		var w_mult: float = EconomyManager.get_weather_car_wash_spawn_mult()
		_spawn_timer = maxf(1.5, float(cfg.get("spawn_interval_sec", 7.0)) * w_mult) * randf_range(0.75, 1.15)
		_spawn_wash_car()


func _on_weather_changed(weather_id: String, _dur: float) -> void:
	if weather_id == "after_rain":
		_spawn_timer = minf(_spawn_timer, 0.8)


func _spawn_wash_car() -> void:
	var car: CarWashCar = _scene.instantiate() as CarWashCar
	_container.add_child(car)
	car.wash_finished_and_exited.connect(_on_car_exited)
	car.setup(randi_range(1, 4), EconomyManager.get_car_wash_duration_sec())
	_active_car = car


func _on_car_exited(car: CarWashCar) -> void:
	if _active_car == car:
		_active_car = null


func _on_prestige_completed(_e: int, _t: int) -> void:
	if is_instance_valid(_active_car):
		_active_car.queue_free()
	_active_car = null
	_spawn_timer = 2.0
