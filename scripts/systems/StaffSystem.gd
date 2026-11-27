class_name StaffSystem
extends Node
## Spawns and synchronizes visual Worker entities (Attendants, Cashier, Manager) on StationView.

const WORKER_SCENE_PATH: String = "res://scenes/entities/Worker.tscn"

var _staff_container: Node2D = null
var _pumps: Array[Pump] = []
var _attendants: Array[Worker] = []
var _cashier: Worker = null
var _manager: Worker = null
var _worker_scene: PackedScene = null


func initialize(container: Node2D, pumps: Array[Pump]) -> void:
	_staff_container = container
	_pumps = pumps
	_worker_scene = load(WORKER_SCENE_PATH) as PackedScene
	EventBus.staff_updated.connect(rebuild_staff)
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.prestige_completed.connect(_on_prestige_completed)
	EventBus.game_loaded.connect(_on_game_loaded)
	EventBus.vehicle_served.connect(_on_vehicle_served)
	rebuild_staff()


func rebuild_staff() -> void:
	if _staff_container == null or _worker_scene == null:
		return

	# Clear existing staff nodes cleanly
	for w: Worker in _attendants:
		if is_instance_valid(w):
			w.queue_free()
	_attendants.clear()
	if is_instance_valid(_cashier):
		_cashier.queue_free()
		_cashier = null
	if is_instance_valid(_manager):
		_manager.queue_free()
		_manager = null

	var unlocked_pumps: int = maxi(1, GameState.get_upgrade_level("pump_count"))
	var att_lvl: int = GameState.get_upgrade_level("attendants")
	var att_count: int = mini(unlocked_pumps, att_lvl)

	for i: int in range(att_count):
		if i < _pumps.size():
			var p: Pump = _pumps[i]
			var w: Worker = _worker_scene.instantiate() as Worker
			_staff_container.add_child(w)
			w.setup("attendant", Vector2(p.position.x - 14.0, p.position.y + 4.0), p)
			_attendants.append(w)

	if GameState.has_cashier():
		_cashier = _worker_scene.instantiate() as Worker
		_staff_container.add_child(_cashier)
		_cashier.setup("cashier", Vector2(360.0, 192.0), null)

	if GameState.has_manager():
		_manager = _worker_scene.instantiate() as Worker
		_staff_container.add_child(_manager)
		_manager.setup("manager", Vector2(240.0, 198.0), null)


func celebrate_all() -> void:
	for w: Worker in _attendants:
		if is_instance_valid(w):
			w.trigger_celebrate(1.0)
	if is_instance_valid(_cashier):
		_cashier.trigger_celebrate(1.0)


func _on_upgrade_purchased(upgrade_id: String, _lvl: int, _added: int, _cost: float) -> void:
	if upgrade_id in ["pump_count", "attendants", "cashier", "manager"]:
		rebuild_staff()
	celebrate_all()


func _on_vehicle_served(_vid: String, _l: float, _earn: float, is_vip: bool, _pos: Vector2) -> void:
	if is_vip:
		celebrate_all()
	elif is_instance_valid(_cashier):
		_cashier.trigger_celebrate(0.5)


func _on_prestige_completed(_earned: int, _total: int) -> void:
	rebuild_staff()


func _on_game_loaded(_ok: bool) -> void:
	rebuild_staff()
