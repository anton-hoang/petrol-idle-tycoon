class_name StaffSystem
extends Node
## Spawns and synchronizes visual Worker entities (3-tier Attendants, Cashier, Manager, Guard)
## inside StationView's YSortWorld.

const WORKER_SCENE_PATH: String = "res://scenes/entities/Worker.tscn"

var _staff_container: Node2D = null
var _pumps: Array[Pump] = []
var _attendants: Array[Worker] = []
var _cashier: Worker = null
var _manager: Worker = null
var _guard: Worker = null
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
	EventBus.store_sale_completed.connect(_on_store_sale_completed)
	rebuild_staff()


func rebuild_staff() -> void:
	if _staff_container == null or _worker_scene == null:
		return

	for w: Worker in _attendants:
		if is_instance_valid(w):
			w.queue_free()
	_attendants.clear()
	for special: Worker in [_cashier, _manager, _guard]:
		if is_instance_valid(special):
			special.queue_free()
	_cashier = null
	_manager = null
	_guard = null

	var unlocked_pumps: int = maxi(1, GameState.get_upgrade_level("pump_count"))
	var att_lvl: int = GameState.get_upgrade_level("attendants")
	var att_count: int = mini(unlocked_pumps, att_lvl)
	# Uniform upgrades visually: lv1 (1..3) -> lv2 (4..9) -> lv3 XĂNG ĐẠI GIA (10+)
	var uniform_tier: int = 3 if att_lvl >= 10 else (2 if att_lvl >= 4 else 1)

	for i: int in range(att_count):
		if i < _pumps.size():
			var p: Pump = _pumps[i]
			var w: Worker = _worker_scene.instantiate() as Worker
			_staff_container.add_child(w)
			w.setup("attendant", Vector2(p.position.x - 10.0, p.position.y + 8.0), p, uniform_tier)
			_attendants.append(w)

	# Cashier stands right BEHIND the checkout counter inside the cutaway Tạp Hóa!
	_cashier = _worker_scene.instantiate() as Worker
	_staff_container.add_child(_cashier)
	_cashier.setup("cashier", Vector2(280.0, 120.0), null, 1)

	if GameState.has_manager():
		_manager = _worker_scene.instantiate() as Worker
		_staff_container.add_child(_manager)
		_manager.setup("manager", Vector2(216.0, 174.0), null, 1)

	if GameState.get_upgrade_level("canopy") >= 2 or GameState.has_manager():
		_guard = _worker_scene.instantiate() as Worker
		_staff_container.add_child(_guard)
		_guard.setup("guard", Vector2(154.0, 74.0), null, 1)


func celebrate_all() -> void:
	for w: Worker in _attendants:
		if is_instance_valid(w):
			w.trigger_celebrate(0.9)
	if is_instance_valid(_cashier):
		_cashier.trigger_celebrate(0.9)


func _on_upgrade_purchased(upgrade_id: String, _lvl: int, _added: int, _cost: float) -> void:
	if upgrade_id in ["pump_count", "attendants", "cashier", "manager", "canopy"]:
		rebuild_staff()
	celebrate_all()


func _on_vehicle_served(_vid: String, _l: float, _earn: float, is_vip: bool, _pos: Vector2) -> void:
	if is_vip:
		celebrate_all()
	else:
		for w: Worker in _attendants:
			if is_instance_valid(w):
				w.trigger_cash_anim(0.6)
		if is_instance_valid(_cashier):
			_cashier.trigger_celebrate(0.5)


func _on_store_sale_completed(_amount: float, _pos: Vector2) -> void:
	if is_instance_valid(_cashier):
		_cashier.trigger_celebrate(0.7)


func _on_prestige_completed(_earned: int, _total: int) -> void:
	rebuild_staff()


func _on_game_loaded(_ok: bool) -> void:
	rebuild_staff()
