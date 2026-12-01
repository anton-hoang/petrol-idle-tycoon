class_name PedestrianSystem
extends Node
## Populates the station forecourt with up to 16 diverse chibi guests (char_guest_01..12)
## visiting the Convenience Store, NW Mini-Mart 24/7 Annex, and East Driver Rest Stop.

const PED_SCENE_PATH: String = "res://scenes/entities/Pedestrian.tscn"
const MAX_GUESTS: int = 16
const GUEST_SPRITE_VARIANTS: int = 12

var _container: Node2D = null
var _guests: Array[Pedestrian] = []
var _ped_scene: PackedScene = null


func initialize(container: Node2D) -> void:
	_container = container
	_ped_scene = load(PED_SCENE_PATH) as PackedScene
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.reputation_changed.connect(func(_s: int, _t: int, _lu: bool) -> void: rebuild_crowd())
	EventBus.store_land_expanded.connect(func(_l: int, _c: float) -> void: rebuild_crowd())
	EventBus.store_seating_upgraded.connect(func(_l: int, _c: float) -> void: rebuild_crowd())
	EventBus.map_land_upgraded.connect(_on_map_land_upgraded)
	EventBus.weather_changed.connect(func(_w: String, _d: float) -> void: rebuild_crowd())
	EventBus.prestige_completed.connect(_on_prestige_completed)
	EventBus.game_loaded.connect(func(_ok: bool) -> void: rebuild_crowd())
	rebuild_crowd()


func rebuild_crowd() -> void:
	if _container == null or _ped_scene == null:
		return
	# Base crowd scales with Fame, plus bonus shoppers/drivers for Mini-Mart Annex & Rest Stop!
	var desired: int = EconomyManager.get_fame_pedestrian_target()
	if GameState != null:
		if GameState.get_upgrade_level("convenience_store") >= 1 and GameState.store_land_level >= 1:
			desired += 2 + mini(2, GameState.store_seating_level)
		if GameState.get_upgrade_level("convenience_store") >= 1 and GameState.is_raining_weather():
			desired += 2 # Extra rain-sheltering customers rush into Mini-Mart & seating!
		if GameState.get_map_land_level("land_rest_stop") >= 1:
			desired += 2
	desired = clampi(desired, 1, MAX_GUESTS)
	while _guests.size() > desired:
		var extra: Pedestrian = _guests.pop_back() as Pedestrian
		if is_instance_valid(extra):
			extra.queue_free()
	while _guests.size() < desired:
		var idx: int = (_guests.size() % GUEST_SPRITE_VARIANTS) + 1
		var p: Pedestrian = _ped_scene.instantiate() as Pedestrian
		_container.add_child(p)
		var spawn_pos: Vector2 = _pick_safe_exterior_spawn()
		p.setup(idx, spawn_pos)
		_guests.append(p)


func _pick_safe_exterior_spawn() -> Vector2:
	# Strictly spawn on exterior sidewalks — NEVER inside the Convenience Store footprint!
	var minimart_open: bool = GameState != null and GameState.get_upgrade_level("convenience_store") >= 1 and GameState.store_land_level >= 1
	var rest_open: bool = GameState != null and GameState.get_map_land_level("land_rest_stop") >= 1
	var r: float = randf()
	if minimart_open and r < 0.28:
		# NW Mini-Mart 24/7 front sidewalk
		return Vector2(randf_range(62.0, 146.0), randf_range(88.0, 98.0))
	if rest_open and r < 0.52:
		# Connected East Walkway leading into Driver Rest Stop
		return Vector2(randf_range(442.0, 518.0), randf_range(48.0, 56.0))
	var zone: int = randi() % 3
	if zone == 0:
		# West sidewalk (plaza & cafe strip)
		return Vector2(randf_range(44.0, 212.0), randf_range(88.0, 102.0))
	elif zone == 1:
		# Front-left forecourt sidewalk near PriceTotem
		return Vector2(randf_range(186.0, 224.0), randf_range(164.0, 176.0))
	else:
		# Front-right sidewalk south of store & beside car wash
		return Vector2(randf_range(318.0, 446.0), randf_range(168.0, 178.0))


func _on_upgrade_purchased(uid: String, _lvl: int, _added: int, _cost: float) -> void:
	if uid in ["signage_lights", "convenience_store", "canopy"]:
		rebuild_crowd()


func _on_map_land_upgraded(plot_id: String, _new_lvl: int, _cost: float) -> void:
	if plot_id == "land_rest_stop":
		rebuild_crowd()


func _on_prestige_completed(_e: int, _t: int) -> void:
	rebuild_crowd()
