class_name InteractiveEventSystem
extends Node
## Manages Pack 3 active on-field Mini-Events:
## 1. Broken Smoking Car -> drag or tow to Garage for 3x rescue bonus!
## 2. Biker / Wedding Convoy -> wave of 5-6 vehicles; serve them all for a Big Cash Chest!
## 3. Sneaky Thief -> tap to arrest (or let Chú Tư Bảo Vệ auto-bust) to protect your cash!

const BROKEN_CAR_SCENE: String = "res://scenes/entities/BrokenCar.tscn"
const THIEF_SCENE: String = "res://scenes/entities/ThiefEntity.tscn"

var _world_container: Node2D = null
var _spawner: VehicleSpawner = null
var _hud: HUD = null

var _broken_car_scene: PackedScene = null
var _thief_scene: PackedScene = null
var _active_broken_car: BrokenCar = null
var _active_thief: ThiefEntity = null

var _convoy_active: bool = false
var _convoy_kind: String = "biker" # "biker" or "wedding"
var _convoy_target: int = 5
var _convoy_served: int = 0
var _convoy_timer: float = 0.0

var _next_event_timer: float = 26.0


func initialize(world_container: Node2D, spawner: VehicleSpawner, hud_ref: HUD) -> void:
	_world_container = world_container
	_spawner = spawner
	_hud = hud_ref
	_broken_car_scene = load(BROKEN_CAR_SCENE) as PackedScene
	_thief_scene = load(THIEF_SCENE) as PackedScene
	EventBus.vehicle_served.connect(_on_vehicle_served)
	EventBus.prestige_completed.connect(_on_prestige_completed)
	_next_event_timer = 26.0


func _process(delta: float) -> void:
	if _world_container == null or _spawner == null or _hud == null:
		return

	if _convoy_active:
		_convoy_timer -= delta
		_update_convoy_banner()
		if _convoy_timer <= 0.0:
			_convoy_active = false
			if GameState.active_event_id.is_empty():
				_hud.hide_event_banner()
		return

	if is_instance_valid(_active_broken_car) or is_instance_valid(_active_thief):
		return

	# Don't overlap with macro events (oil crisis, inspector, etc.)
	if not GameState.active_event_id.is_empty():
		return

	_next_event_timer -= delta
	if _next_event_timer <= 0.0:
		var cfg: Dictionary = EconomyManager.interactive_events_config
		_next_event_timer = randf_range(
			float(cfg.get("interval_min_sec", 34.0)),
			float(cfg.get("interval_max_sec", 52.0))
		)
		var eligible: Array[String] = ["convoy_biker", "convoy_wedding", "thief"]
		if is_broken_car_eligible():
			eligible.append("broken_car")
			# Give broken_car fair weight (~1/3) when garage is unlocked
			eligible.append("broken_car")
		var chosen_evt: String = eligible[randi() % eligible.size()]
		trigger_interactive_event(chosen_evt)


func is_broken_car_eligible() -> bool:
	return GameState != null and GameState.get_upgrade_level("tire_garage") >= 1


func trigger_interactive_event(kind: String) -> void:
	if _world_container == null or _spawner == null or _hud == null:
		return
	match kind:
		"broken_car":
			_spawn_broken_car()
		"convoy_biker":
			_start_convoy("biker")
		"convoy_wedding":
			_start_convoy("wedding")
		"thief":
			_spawn_thief()


func handle_hud_action(action_type: String) -> bool:
	if action_type == "tow_broken_car" and is_instance_valid(_active_broken_car):
		_active_broken_car.tow_to_garage_automatically()
		return true
	return false


func _spawn_broken_car() -> void:
	if not is_broken_car_eligible():
		return
	if is_instance_valid(_active_broken_car) or _broken_car_scene == null:
		return
	var bc: BrokenCar = _broken_car_scene.instantiate() as BrokenCar
	_world_container.add_child(bc)
	bc.setup(Vector2(332.0, 226.0))
	bc.rescued.connect(func(_r: float) -> void:
		_active_broken_car = null
		if GameState.active_event_id.is_empty():
			_hud.hide_event_banner()
	)
	bc.timed_out.connect(func() -> void:
		_active_broken_car = null
		if GameState.active_event_id.is_empty():
			_hud.hide_event_banner()
	)
	_active_broken_car = bc
	AudioManager.play_sfx("horn", 0.06)
	_hud.show_event_banner(
		"ui_icon_garage_0",
		Localization.tr_key("evt_broken_car_banner"),
		Localization.tr_key("evt_broken_car_btn"),
		"tow_broken_car"
	)


func _start_convoy(kind: String) -> void:
	var cfg: Dictionary = EconomyManager.interactive_events_config
	_convoy_kind = kind
	_convoy_target = int(cfg.get("convoy_count", 5))
	_convoy_served = 0
	_convoy_timer = float(cfg.get("convoy_time_limit_sec", 38.0))
	_convoy_active = true

	var vid: String = "motorbike" if kind == "biker" else "vip_car"
	if kind == "wedding" and not EconomyManager.get_vehicle_def("supercar").is_empty():
		vid = "supercar" if randf() < 0.5 else "vip_car"

	for i: int in range(_convoy_target):
		_spawner.spawn_vehicle(vid)

	AudioManager.play_sfx("event", 0.04)
	var bkey: String = "convoy_biker" if kind == "biker" else "convoy_wedding"
	var bark: String = EconomyManager.get_random_bark(bkey)
	if not bark.is_empty():
		EventBus.speech_bubble_requested.emit(bark, Vector2(280.0, 178.0), Color("#ffe068"))
	_update_convoy_banner()


func _spawn_thief() -> void:
	if is_instance_valid(_active_thief) or _thief_scene == null:
		return
	var th: ThiefEntity = _thief_scene.instantiate() as ThiefEntity
	_world_container.add_child(th)
	var store_open: bool = GameState != null and GameState.get_upgrade_level("convenience_store") >= 1
	var target: Vector2 = (Vector2(268.0, 152.0) if store_open else Vector2(310.0, 188.0)) if randf() < 0.6 else Vector2(88.0, 150.0)
	th.setup(Vector2(154.0, 66.0), target)
	th.thief_caught.connect(func(_r: float) -> void:
		_active_thief = null
		if GameState.active_event_id.is_empty():
			_hud.hide_event_banner()
	)
	th.thief_escaped.connect(func(_l: float) -> void:
		_active_thief = null
		if GameState.active_event_id.is_empty():
			_hud.hide_event_banner()
	)
	_active_thief = th
	AudioManager.play_sfx("event", 0.08)
	_hud.show_event_banner("ui_icon_event_inspector_0", Localization.tr_key("evt_thief_banner"))


func _on_vehicle_served(_vid: String, _l: float, _earn: float, _vip: bool, _pos: Vector2) -> void:
	if not _convoy_active:
		return
	_convoy_served += 1
	if _convoy_served >= _convoy_target:
		_complete_convoy_chest()
	else:
		_update_convoy_banner()


func _complete_convoy_chest() -> void:
	_convoy_active = false
	var cfg: Dictionary = EconomyManager.interactive_events_config
	var reward: float = EconomyManager.compute_convoy_chest_reward(
		EconomyManager.get_analytical_income_per_sec(),
		float(cfg.get("convoy_chest_seconds_of_income", 25.0)),
		float(cfg.get("convoy_chest_min_cash", 450.0))
	)
	var fx_pos: Vector2 = Vector2(310.0, 146.0)
	GameState.add_money(reward, fx_pos, "convoy_chest", true)
	EventBus.coin_burst_requested.emit(fx_pos, 12)
	EventBus.floating_text_requested.emit(
		Localization.tr_key("evt_convoy_chest", {"val": NumberFormatter.format_currency(reward)}),
		fx_pos,
		Color("#ffe068")
	)
	EventBus.screen_shake_requested.emit(2.6, 0.25)
	AudioManager.play_sfx("prestige", 0.06)
	if GameState.active_event_id.is_empty():
		_hud.hide_event_banner()


func _update_convoy_banner() -> void:
	if not GameState.active_event_id.is_empty():
		return
	var key: String = "evt_convoy_biker_banner" if _convoy_kind == "biker" else "evt_convoy_wedding_banner"
	_hud.show_event_banner(
		"ui_icon_convoy_0",
		Localization.tr_key(key, {
			"cur": _convoy_served,
			"max": _convoy_target,
			"sec": maxi(1, int(ceilf(_convoy_timer)))
		})
	)


func _on_prestige_completed(_e: int, _t: int) -> void:
	_convoy_active = false
	if is_instance_valid(_active_broken_car):
		_active_broken_car.queue_free()
	if is_instance_valid(_active_thief):
		_active_thief.queue_free()
	_active_broken_car = null
	_active_thief = null
