class_name VehicleSpawner
extends Node
## Spawns pooled vehicles onto the diorama road, manages waiting queue slots,
## and routes waiting cars to free pumps.

const VEHICLE_SCENE_PATH: String = "res://scenes/entities/Vehicle.tscn"
const SPAWN_X: float = -168.0
const ROAD_Y: float = 264.0
const QUEUE_FRONT_X: float = 266.0
const QUEUE_Y: float = 216.0
const QUEUE_SPACING_PX: float = 38.0
const QUEUE_FORECOURT_SLOTS: int = 3

var pool: ObjectPool = null
var pump_system: PumpSystem = null
var rival_station_view: RivalStationView = null
var queue: Array[Vehicle] = []
var weight_overrides: Dictionary = {} # Used by events like rainstorm
var _spawn_timer: float = 1.0


func initialize(container_node: Node, p_sys: PumpSystem) -> void:
	pump_system = p_sys
	pool = ObjectPool.new()
	pool.name = "VehiclePool"
	add_child(pool)
	var veh_scene: PackedScene = load(VEHICLE_SCENE_PATH) as PackedScene
	pool.configure(veh_scene, container_node, 16, 28)
	_spawn_timer = 0.8
	EventBus.prestige_completed.connect(_on_prestige_completed)
	EventBus.active_branch_changed.connect(_on_active_branch_changed)
	EventBus.rival_promo_poach_requested.connect(_on_rival_poach_requested)


func set_rival_station_view(rv: RivalStationView) -> void:
	rival_station_view = rv


func _process(delta: float) -> void:
	if pump_system == null or pool == null:
		return

	# Assign queued vehicles to any free pump
	_assign_queue_to_pumps()

	# Spawn new vehicles on interval
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = EconomyManager.get_spawn_interval_sec() * randf_range(0.85, 1.15)
		var max_q: int = EconomyManager.get_max_queue_slots()
		if queue.size() < max_q:
			var vid: String = _pick_weighted_vehicle_id()
			if not vid.is_empty():
				spawn_vehicle(vid)


func spawn_vehicle(vehicle_id: String) -> Vehicle:
	if pool == null:
		return null
	var vdef: Dictionary = EconomyManager.get_vehicle_def(vehicle_id)
	if vdef.is_empty():
		return null
	var node: Node = pool.acquire()
	if node == null or not (node is Vehicle):
		return null

	var veh: Vehicle = node as Vehicle
	if not veh.finished_and_exited.is_connected(_on_vehicle_exited):
		veh.finished_and_exited.connect(_on_vehicle_exited)
	if not veh.left_queue_or_pump.is_connected(_on_vehicle_left_early):
		veh.left_queue_or_pump.connect(_on_vehicle_left_early)

	var lane_jitter: float = randf_range(-2.0, 2.0)
	veh.set_rival_station_view(rival_station_view)
	veh.setup(vehicle_id, vdef, Vector2(SPAWN_X, ROAD_Y + lane_jitter))
	queue.append(veh)
	_update_queue_positions()
	EventBus.vehicle_spawned.emit(vehicle_id)
	return veh


func spawn_poached_from_rival(start_world_pos: Vector2, vehicle_id: String = "", reason: String = "promo") -> Vehicle:
	if pool == null:
		return null
	var vid: String = vehicle_id
	if vid.is_empty() or EconomyManager.get_vehicle_def(vid).is_empty():
		var pool_vids: Array[String] = ["taxi", "motorbike", "three_wheeler"]
		vid = pool_vids[randi() % pool_vids.size()]
	var vdef: Dictionary = EconomyManager.get_vehicle_def(vid)
	if vdef.is_empty():
		return null
	var node: Node = pool.acquire()
	if node == null or not (node is Vehicle):
		return null

	var veh: Vehicle = node as Vehicle
	if not veh.finished_and_exited.is_connected(_on_vehicle_exited):
		veh.finished_and_exited.connect(_on_vehicle_exited)
	if not veh.left_queue_or_pump.is_connected(_on_vehicle_left_early):
		veh.left_queue_or_pump.connect(_on_vehicle_left_early)

	veh.set_rival_station_view(rival_station_view)
	veh.setup(vid, vdef, start_world_pos)
	veh.mark_poached_from_rival(reason)
	queue.append(veh)
	_update_queue_positions()
	EventBus.vehicle_spawned.emit(vid)
	return veh


func _on_rival_poach_requested(reason: String) -> void:
	if not is_instance_valid(rival_station_view) or not rival_station_view.visible:
		return
	var poached: Dictionary = rival_station_view.consume_car_for_poach()
	var start_pos: Vector2 = poached.get("world_pos", rival_station_view.global_position + Vector2(106.0, 14.0)) as Vector2
	var vid: String = str(poached.get("vehicle_id", "taxi"))
	spawn_poached_from_rival(start_pos, vid, reason)


func clear_all_vehicles() -> void:
	queue.clear()
	if pool != null:
		for n: Node in pool.get_active_nodes():
			if n is Vehicle:
				var v: Vehicle = n as Vehicle
				v.release_rival_bay()
				v.state = Vehicle.State.INACTIVE
				pool.release(v)
	if pump_system != null:
		for p: Pump in pump_system.pumps:
			p.cancel_pumping()


func _assign_queue_to_pumps() -> void:
	while queue.size() > 0:
		var free_pump: Pump = pump_system.get_free_pump()
		if free_pump == null:
			break
		var next_veh: Vehicle = queue.pop_front() as Vehicle
		if is_instance_valid(next_veh) and next_veh.state != Vehicle.State.ANGRY_LEAVING and next_veh.state != Vehicle.State.INACTIVE:
			next_veh.assign_pump(free_pump)
	_update_queue_positions()


func _update_queue_positions() -> void:
	if GameState != null:
		GameState.current_queue_length = queue.size()
	for i: int in range(queue.size()):
		var v: Vehicle = queue[i]
		if is_instance_valid(v):
			if i < QUEUE_FORECOURT_SLOTS:
				v.set_queue_target(QUEUE_FRONT_X - float(i) * QUEUE_SPACING_PX, QUEUE_Y)
			else:
				# Overflow queue waits cleanly along the eastbound boulevard approach
				# instead of stacking inside the Garage or Parking Lot!
				var overflow_idx: int = i - QUEUE_FORECOURT_SLOTS
				v.set_queue_target(182.0 - float(overflow_idx) * QUEUE_SPACING_PX, ROAD_Y)


func _pick_weighted_vehicle_id() -> String:
	var vids: Array[String] = EconomyManager.get_stage_vehicle_ids()
	var total: float = 0.0
	var weights: Array[float] = []
	for vid: String in vids:
		var vdef: Dictionary = EconomyManager.get_vehicle_def(vid)
		var w: float = EconomyManager.get_branch_vehicle_weight(vid)
		if bool(vdef.get("is_vip", false)):
			w *= (1.0 + EconomyManager.get_skill_effect_total("vip_weight_mult") + EconomyManager.get_branch_empire_bonus("vip_weight_mult")) * EconomyManager.get_fame_vip_multiplier()
		if weight_overrides.has(vid):
			w *= float(weight_overrides[vid])
		weights.append(w)
		total += w

	if total <= 0.0:
		return vids[0] if not vids.is_empty() else ""

	var roll: float = randf() * total
	var acc: float = 0.0
	for i: int in range(vids.size()):
		acc += weights[i]
		if roll <= acc:
			return vids[i]
	return vids[vids.size() - 1]


func _on_vehicle_exited(veh: Vehicle) -> void:
	var idx: int = queue.find(veh)
	if idx >= 0:
		queue.remove_at(idx)
	if pool != null:
		pool.release(veh)


func _on_vehicle_left_early(veh: Vehicle) -> void:
	var idx: int = queue.find(veh)
	if idx >= 0:
		queue.remove_at(idx)
		_update_queue_positions()


func _on_prestige_completed(_earned: int, _total: int) -> void:
	clear_all_vehicles()


func _on_active_branch_changed(_branch_id: String) -> void:
	# Refresh traffic mix right away so players immediately see the new district's vehicles!
	clear_all_vehicles()
	_spawn_timer = 0.35
