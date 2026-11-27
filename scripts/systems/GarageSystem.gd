class_name GarageSystem
extends Node
## Spawns and manages vehicles visiting the Tire & Oil Garage bay (Vá Lốp / Thay Nhớt).

const GARAGE_CAR_SCENE: String = "res://scenes/entities/GarageCar.tscn"

var _container: Node2D = null
var _scene: PackedScene = null
var _active_car: GarageCar = null
var _spawn_timer: float = 2.5


func initialize(container: Node2D) -> void:
	_container = container
	_scene = load(GARAGE_CAR_SCENE) as PackedScene
	EventBus.prestige_completed.connect(_on_prestige_completed)
	_spawn_timer = 2.0


func _process(delta: float) -> void:
	if _container == null or _scene == null:
		return
	if GameState.get_upgrade_level("tire_garage") <= 0:
		return
	if is_instance_valid(_active_car):
		return

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		var cfg: Dictionary = EconomyManager.economy_config.get("tire_garage", {}) as Dictionary
		_spawn_timer = float(cfg.get("spawn_interval_sec", 8.0)) * randf_range(0.75, 1.15)
		_spawn_garage_car()


func _spawn_garage_car() -> void:
	var car: GarageCar = _scene.instantiate() as GarageCar
	_container.add_child(car)
	car.service_finished_and_exited.connect(_on_car_exited)
	var svc: String = "tire_patch" if randf() < 0.5 else "oil_change"
	car.setup(randi_range(1, 4), EconomyManager.get_garage_service_duration_sec(), svc)
	_active_car = car


func _on_car_exited(car: GarageCar) -> void:
	if _active_car == car:
		_active_car = null


func _on_prestige_completed(_e: int, _t: int) -> void:
	if is_instance_valid(_active_car):
		_active_car.queue_free()
	_active_car = null
	_spawn_timer = 2.0
