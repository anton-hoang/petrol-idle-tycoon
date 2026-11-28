class_name StaffSystem
extends Node
## Spawns and synchronizes visual Worker entities: generic Attendants, Cashier, Manager,
## Guard, PLUS all hired Named Vietnamese Chibi Heroes (Bác Ba, Chị Lan, Anh Tùng, Bé Na, Chú Tư)!

const WORKER_SCENE_PATH: String = "res://scenes/entities/Worker.tscn"

var _staff_container: Node2D = null
var _pumps: Array[Pump] = []
var _roster_system: StaffRosterSystem = null
var _attendants: Array[Worker] = []
var _named_heroes: Dictionary = {} # hero_id -> Worker
var _cashier: Worker = null
var _manager: Worker = null
var _guard: Worker = null
var _worker_scene: PackedScene = null


func initialize(container: Node2D, pumps: Array[Pump], roster_sys: StaffRosterSystem = null) -> void:
	_staff_container = container
	_pumps = pumps
	_roster_system = roster_sys
	_worker_scene = load(WORKER_SCENE_PATH) as PackedScene
	EventBus.staff_updated.connect(rebuild_staff)
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.prestige_completed.connect(_on_prestige_completed)
	EventBus.game_loaded.connect(_on_game_loaded)
	EventBus.vehicle_served.connect(_on_vehicle_served)
	EventBus.store_sale_completed.connect(_on_store_sale_completed)
	EventBus.staff_tea_served.connect(_on_staff_tea_served)
	rebuild_staff()


func rebuild_staff() -> void:
	if _staff_container == null or _worker_scene == null:
		return

	for w: Worker in _attendants:
		if is_instance_valid(w):
			w.queue_free()
	_attendants.clear()
	for h: Variant in _named_heroes.values():
		if is_instance_valid(h):
			(h as Worker).queue_free()
	_named_heroes.clear()
	for special: Worker in [_cashier, _manager, _guard]:
		if is_instance_valid(special):
			special.queue_free()
	_cashier = null
	_manager = null
	_guard = null

	var unlocked_pumps: int = maxi(1, GameState.get_upgrade_level("pump_count"))
	var att_lvl: int = GameState.get_upgrade_level("attendants")
	var att_count: int = mini(unlocked_pumps, att_lvl)
	var uniform_tier: int = 3 if att_lvl >= 10 else (2 if att_lvl >= 4 else 1)

	for i: int in range(att_count):
		if i < _pumps.size():
			var p: Pump = _pumps[i]
			var w: Worker = _worker_scene.instantiate() as Worker
			_staff_container.add_child(w)
			w.setup("attendant", Vector2(p.position.x - 10.0, p.position.y + 8.0), p, uniform_tier)
			_attendants.append(w)

	# Spawn hired Named Vietnamese Chibi Heroes at their signature station posts!
	for hid: String in EconomyManager.get_hero_ids():
		if GameState.get_hero_level(hid) >= 1:
			var hdef: Dictionary = EconomyManager.get_hero_def(hid)
			var hw: Worker = _worker_scene.instantiate() as Worker
			_staff_container.add_child(hw)
			var pump_ref: Pump = _pumps[0] if (hid == "staff_bac_ba" and not _pumps.is_empty()) else null
			hw.setup_hero(hid, hdef, _roster_system, pump_ref)
			_named_heroes[hid] = hw

	# Default Cashier behind Tạp Hóa counter (only after Store or Cashier is unlocked; replaced by Chị Lan once hired!)
	var store_open: bool = GameState.get_upgrade_level("convenience_store") >= 1 or GameState.get_upgrade_level("cashier") >= 1
	if store_open and not _named_heroes.has("staff_chi_lan"):
		_cashier = _worker_scene.instantiate() as Worker
		_staff_container.add_child(_cashier)
		_cashier.setup("cashier", Vector2(280.0, 120.0), null, 1)

	if GameState.has_manager():
		_manager = _worker_scene.instantiate() as Worker
		_staff_container.add_child(_manager)
		_manager.setup("manager", Vector2(216.0, 174.0), null, 1)

	if not _named_heroes.has("staff_chu_tu") and (GameState.get_upgrade_level("canopy") >= 2 or GameState.has_manager()):
		_guard = _worker_scene.instantiate() as Worker
		_staff_container.add_child(_guard)
		_guard.setup("guard", Vector2(154.0, 74.0), null, 1)


func celebrate_all() -> void:
	for w: Worker in _attendants:
		if is_instance_valid(w):
			w.trigger_celebrate(0.9)
	for h: Variant in _named_heroes.values():
		if is_instance_valid(h):
			(h as Worker).trigger_celebrate(0.9)
	if is_instance_valid(_cashier):
		_cashier.trigger_celebrate(0.9)


func _on_staff_tea_served(hero_id: String, _dur: float) -> void:
	if _named_heroes.has(hero_id) and is_instance_valid(_named_heroes[hero_id]):
		(_named_heroes[hero_id] as Worker).trigger_celebrate(1.0)


func _on_upgrade_purchased(upgrade_id: String, _lvl: int, _added: int, _cost: float) -> void:
	if upgrade_id in ["pump_count", "attendants", "cashier", "manager", "canopy", "convenience_store"]:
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
	elif _named_heroes.has("staff_chi_lan") and is_instance_valid(_named_heroes["staff_chi_lan"]):
		(_named_heroes["staff_chi_lan"] as Worker).trigger_celebrate(0.8)


func _on_prestige_completed(_earned: int, _total: int) -> void:
	rebuild_staff()


func _on_game_loaded(_ok: bool) -> void:
	rebuild_staff()
