class_name EVChargingSystem
extends Node
## Manages 1-2 Electric Vehicle Supercharger bays on the right wing of the station.
## Unlocks via the `ev_charger` upgrade (Lv 1 = 1 bay, Lv 4 = 2 bays),
## and receives an automatic +50% bonus & free 1st EV bay when visiting Cảng Xanh!

const EV_CAR_SCENE: String = "res://scenes/entities/EVChargingCar.tscn"

var _container: Node2D = null
var _scene: PackedScene = null
var _bay_cars: Array[EVChargingCar] = [null, null]
var _spawn_timer: float = 2.0


func initialize(container: Node2D) -> void:
	_container = container
	_scene = load(EV_CAR_SCENE) as PackedScene
	EventBus.prestige_completed.connect(_on_prestige_completed)
	EventBus.active_branch_changed.connect(_on_branch_changed)
	_spawn_timer = 1.6


func _process(delta: float) -> void:
	if _container == null or _scene == null:
		return
	var unlocked_bays: int = EconomyManager.get_ev_bay_count()
	if unlocked_bays <= 0:
		return

	var free_idx: int = -1
	for i: int in range(mini(unlocked_bays, _bay_cars.size())):
		if not is_instance_valid(_bay_cars[i]):
			_bay_cars[i] = null
			free_idx = i
			break
	if free_idx < 0:
		return

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		var cfg: Dictionary = EconomyManager.economy_config.get("ev_charger", {}) as Dictionary
		_spawn_timer = float(cfg.get("spawn_interval_sec", 6.5)) * randf_range(0.75, 1.15)
		_spawn_ev_car(free_idx)


func _spawn_ev_car(bay_idx: int) -> void:
	var car: EVChargingCar = _scene.instantiate() as EVChargingCar
	_container.add_child(car)
	car.charge_finished_and_exited.connect(_on_car_exited)
	car.setup(bay_idx, randi_range(1, 2), EconomyManager.get_ev_charge_duration_sec())
	_bay_cars[bay_idx] = car


func _on_car_exited(bay_idx: int, car: EVChargingCar) -> void:
	if bay_idx >= 0 and bay_idx < _bay_cars.size() and _bay_cars[bay_idx] == car:
		_bay_cars[bay_idx] = null


func _on_branch_changed(_bid: String) -> void:
	_spawn_timer = 0.8


func _on_prestige_completed(_e: int, _t: int) -> void:
	for i: int in range(_bay_cars.size()):
		if is_instance_valid(_bay_cars[i]):
			_bay_cars[i].queue_free()
		_bay_cars[i] = null
	_spawn_timer = 2.0
