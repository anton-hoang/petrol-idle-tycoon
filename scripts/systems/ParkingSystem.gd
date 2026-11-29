class_name ParkingSystem
extends Node
## Manages the 6-bay Hourly Paid Car Parking Lot on the left side of the station plaza.

const PARKING_CAR_SCENE: String = "res://scenes/entities/ParkingCar.tscn"

# 6 marked 'P' stalls (upper row: 0..2, lower row: 3..5) aligned to exact painted stall boxes (y=106..228)
const BAY_POSITIONS: Array[Vector2] = [
	Vector2(60.0, 146.0),  # Bay 0 (upper mid P stall -> visual y 113..143)
	Vector2(96.0, 146.0),  # Bay 1 (upper right P stall)
	Vector2(60.0, 225.0),  # Bay 2 (lower mid P stall -> visual y 192..222, cleanly above boulevard!)
	Vector2(96.0, 225.0),  # Bay 3 (lower right P stall)
	Vector2(24.0, 225.0),  # Bay 4 (lower left P stall)
	Vector2(24.0, 146.0),  # Bay 5 (upper left P stall)
]
const BAY_IS_UPPER: Array[bool] = [true, true, false, false, false, true]

var _container: Node2D = null
var _car_scene: PackedScene = null
var _occupied: Dictionary = {} # bay_index -> ParkingCar
var _spawn_timer: float = 1.5


func initialize(container: Node2D) -> void:
	_container = container
	_car_scene = load(PARKING_CAR_SCENE) as PackedScene
	EventBus.prestige_completed.connect(_on_prestige_completed)
	_spawn_timer = 1.2


func _process(delta: float) -> void:
	if _container == null or _car_scene == null:
		return
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = randf_range(2.6, 5.2)
		_try_spawn_parking_car()


func _try_spawn_parking_car() -> void:
	var max_slots: int = mini(BAY_POSITIONS.size(), EconomyManager.get_parking_slot_count())
	var free_bays: Array[int] = []
	for i: int in range(max_slots):
		if not _occupied.has(i):
			free_bays.append(i)
	if free_bays.is_empty():
		return

	var chosen_bay: int = free_bays[randi() % free_bays.size()]
	var cfg: Dictionary = EconomyManager.economy_config.get("parking", {}) as Dictionary
	var min_h: int = int(cfg.get("min_stay_hours", 1))
	var max_h: int = int(cfg.get("max_stay_hours", 4))
	var sec_per_h: float = float(cfg.get("game_hour_real_seconds", 10.0))

	var car: ParkingCar = _car_scene.instantiate() as ParkingCar
	_container.add_child(car)
	car.freed_bay.connect(_on_bay_freed)
	car.setup(
		chosen_bay,
		BAY_POSITIONS[chosen_bay],
		BAY_IS_UPPER[chosen_bay],
		randi_range(1, 4),
		randi_range(min_h, max_h),
		sec_per_h
	)
	_occupied[chosen_bay] = car


func _on_bay_freed(_car: ParkingCar, bay_index: int) -> void:
	_occupied.erase(bay_index)


func _on_prestige_completed(_e: int, _t: int) -> void:
	for k: Variant in _occupied.keys():
		var c: ParkingCar = _occupied[k] as ParkingCar
		if is_instance_valid(c):
			c.queue_free()
	_occupied.clear()
