class_name PedestrianSystem
extends Node
## Populates the station forecourt with 10-12 diverse chibi guests (char_guest_01..12)
## for a lively, bustling Vietnamese gas station atmosphere at 60 FPS.

const PED_SCENE_PATH: String = "res://scenes/entities/Pedestrian.tscn"
const MAX_GUESTS: int = 12

var _container: Node2D = null
var _guests: Array[Pedestrian] = []
var _ped_scene: PackedScene = null


func initialize(container: Node2D) -> void:
	_container = container
	_ped_scene = load(PED_SCENE_PATH) as PackedScene
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.reputation_changed.connect(func(_s: int, _t: int, _lu: bool) -> void: rebuild_crowd())
	EventBus.prestige_completed.connect(_on_prestige_completed)
	EventBus.game_loaded.connect(func(_ok: bool) -> void: rebuild_crowd())
	rebuild_crowd()


func rebuild_crowd() -> void:
	if _container == null or _ped_scene == null:
		return
	# Start quiet with 2 pedestrians at Fame Lv0, scaling up to 12 as station Reputation grows!
	var desired: int = clampi(EconomyManager.get_fame_pedestrian_target(), 1, MAX_GUESTS)
	while _guests.size() > desired:
		var extra: Pedestrian = _guests.pop_back() as Pedestrian
		if is_instance_valid(extra):
			extra.queue_free()
	while _guests.size() < desired:
		var idx: int = (_guests.size() % MAX_GUESTS) + 1
		var p: Pedestrian = _ped_scene.instantiate() as Pedestrian
		_container.add_child(p)
		var spawn_pos: Vector2 = _pick_safe_exterior_spawn()
		p.setup(idx, spawn_pos)
		_guests.append(p)


func _pick_safe_exterior_spawn() -> Vector2:
	# Strictly spawn on exterior sidewalks — NEVER inside the Convenience Store footprint!
	var zone: int = randi() % 3
	if zone == 0:
		# West sidewalk (bus shelter, parking kiosks, crosswalk, plaza left of tank)
		return Vector2(randf_range(34.0, 214.0), randf_range(86.0, 104.0))
	elif zone == 1:
		# Front-left forecourt sidewalk near PriceTotem
		return Vector2(randf_range(186.0, 232.0), randf_range(164.0, 176.0))
	else:
		# Front-right sidewalk south of store & beside car wash
		return Vector2(randf_range(318.0, 446.0), randf_range(168.0, 178.0))


func _on_upgrade_purchased(uid: String, _lvl: int, _added: int, _cost: float) -> void:
	if uid in ["signage_lights", "convenience_store", "canopy"]:
		rebuild_crowd()


func _on_prestige_completed(_e: int, _t: int) -> void:
	rebuild_crowd()
