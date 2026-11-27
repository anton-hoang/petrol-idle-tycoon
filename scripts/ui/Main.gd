class_name Main
extends Node
## Root scene orchestrator connecting StationView, core gameplay/meta systems,
## UI panels, Mock Monetization, and Debug tools.

const AD_BOOST_DURATION_SEC: float = 1800.0 # 30 minutes

@onready var station_view: StationView = $StationView
@onready var pump_system: PumpSystem = $Systems/PumpSystem
@onready var vehicle_spawner: VehicleSpawner = $Systems/VehicleSpawner
@onready var staff_system: StaffSystem = $Systems/StaffSystem
@onready var event_system: EventSystem = $Systems/EventSystem
@onready var offline_system: OfflineSystem = $Systems/OfflineSystem
@onready var prestige_system: PrestigeSystem = $Systems/PrestigeSystem
@onready var mission_system: MissionSystem = $Systems/MissionSystem
@onready var tutorial_system: TutorialSystem = $Systems/TutorialSystem
@onready var ad_service: MockAdService = $Systems/MockAdService
@onready var iap_service: MockIAPService = $Systems/MockIAPService
@onready var branch_system: BranchSystem = $Systems/BranchSystem
@onready var pedestrian_system: PedestrianSystem = $Systems/PedestrianSystem
@onready var parking_system: ParkingSystem = $Systems/ParkingSystem
@onready var car_wash_system: CarWashSystem = $Systems/CarWashSystem
@onready var garage_system: GarageSystem = $Systems/GarageSystem
@onready var ev_charging_system: EVChargingSystem = $Systems/EVChargingSystem
@onready var staff_roster_system: StaffRosterSystem = $Systems/StaffRosterSystem
@onready var rush_hour_system: RushHourSystem = $Systems/RushHourSystem
@onready var interactive_event_system: InteractiveEventSystem = $Systems/InteractiveEventSystem

@onready var hud: HUD = $UILayer/HUD
@onready var upgrade_panel: UpgradePanel = $UILayer/UpgradePanel
@onready var staff_panel: StaffPanel = $UILayer/StaffPanel
@onready var store_panel: StorePanel = $UILayer/StorePanel
@onready var city_map_panel: CityMapPanel = $UILayer/CityMapPanel
@onready var prestige_panel: PrestigePanel = $UILayer/PrestigePanel
@onready var mission_panel: MissionPanel = $UILayer/MissionPanel
@onready var settings_panel: SettingsPanel = $UILayer/SettingsPanel
@onready var offline_popup: OfflinePopup = $UILayer/OfflinePopup
@onready var minigame_panel: ManualPumpMinigame = $UILayer/ManualPumpMinigame
@onready var tutorial_overlay: TutorialOverlay = $UILayer/TutorialOverlay
@onready var debug_panel: DebugPanel = $UILayer/DebugPanel
@onready var mock_ad_overlay: PanelContainer = $UILayer/MockAdOverlay
@onready var mock_ad_label: Label = $UILayer/MockAdOverlay/AdLabel

var _modal_panels: Array[Control] = []


func _ready() -> void:
	_modal_panels = [
		upgrade_panel,
		staff_panel,
		store_panel,
		city_map_panel,
		prestige_panel,
		mission_panel,
		settings_panel,
		minigame_panel,
		debug_panel
	]
	_hide_all_modals()
	offline_popup.visible = false
	mock_ad_overlay.visible = false
	mock_ad_overlay.theme = UIThemeHelper.get_pixel_theme()

	# Load persisted player save before initializing visual systems
	var had_save: bool = SaveManager.has_save_file()
	if had_save:
		SaveManager.load_game(true)

	# Initialize gameplay & meta systems
	var pumps: Array[Pump] = station_view.get_pump_nodes()
	pump_system.initialize(pumps, station_view.tanker_node)
	vehicle_spawner.initialize(station_view.vehicles_container, pump_system)
	staff_system.initialize(station_view.staff_container, pumps, staff_roster_system)
	pedestrian_system.initialize(station_view.pedestrians_container)
	parking_system.initialize(station_view.parking_cars_container)
	car_wash_system.initialize(station_view.car_wash_container)
	garage_system.initialize(station_view.garage_cars_container)
	ev_charging_system.initialize(station_view.ev_cars_container)
	event_system.initialize(vehicle_spawner, pump_system, hud)
	interactive_event_system.initialize(station_view.ysort_world, vehicle_spawner, hud)
	tutorial_system.initialize(tutorial_overlay)

	prestige_panel.bind_system(prestige_system)
	mission_panel.bind_system(mission_system)
	city_map_panel.bind_system(branch_system)
	staff_panel.bind_system(staff_roster_system)

	_connect_signals()

	# Start background chiptune music
	AudioManager.start_bgm()

	# Evaluate offline earnings if returning from a saved session
	if had_save:
		var offline_res: Dictionary = offline_system.evaluate_offline_on_launch()
		if bool(offline_res.get("eligible", false)):
			offline_popup.show_offline(
				float(offline_res.get("away_seconds", 0.0)),
				float(offline_res.get("earnings", 0.0))
			)
			_sync_camera_modal_lock()

	if "--debug-panel" in OS.get_cmdline_args():
		debug_panel.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_F12:
			if _is_debug_allowed():
				_toggle_modal(debug_panel)


func _connect_signals() -> void:
	hud.upgrades_toggled.connect(func() -> void:
		_toggle_modal(upgrade_panel)
		if upgrade_panel.visible:
			upgrade_panel.refresh_all()
	)
	hud.staff_roster_toggled.connect(func() -> void:
		_toggle_modal(staff_panel)
		if staff_panel.visible:
			staff_panel.refresh_all()
	)
	hud.store_menu_toggled.connect(func() -> void:
		_toggle_modal(store_panel)
		if store_panel.visible:
			store_panel.refresh_all()
	)
	hud.city_map_toggled.connect(func() -> void:
		_toggle_modal(city_map_panel)
		if city_map_panel.visible:
			city_map_panel.refresh_all()
	)
	hud.prestige_toggled.connect(func() -> void:
		_toggle_modal(prestige_panel)
		if prestige_panel.visible:
			prestige_panel.refresh_all()
	)
	hud.missions_toggled.connect(func() -> void:
		_toggle_modal(mission_panel)
		if mission_panel.visible:
			mission_panel.refresh_all()
	)
	hud.minigame_toggled.connect(func() -> void:
		_toggle_modal(minigame_panel)
		if minigame_panel.visible:
			minigame_panel.refresh_ui()
	)
	hud.settings_toggled.connect(func() -> void:
		_toggle_modal(settings_panel)
		if settings_panel.visible:
			settings_panel.refresh_ui()
	)
	hud.debug_requested.connect(func() -> void:
		if _is_debug_allowed():
			_toggle_modal(debug_panel)
	)
	hud.ad_boost_requested.connect(_on_ad_boost_requested)
	hud.event_action_pressed.connect(func(action_type: String) -> void:
		if not interactive_event_system.handle_hud_action(action_type):
			event_system.handle_hud_action(action_type)
	)
	hud.camera_zone_requested.connect(func(zone_id: String) -> void:
		if is_instance_valid(station_view.camera):
			station_view.camera.focus_zone(zone_id)
	)
	hud.camera_zoom_toggled.connect(func() -> void:
		if is_instance_valid(station_view.camera):
			var is_ov: bool = station_view.camera.toggle_overview_zoom()
			hud.set_zoom_state(is_ov)
	)

	EventBus.money_changed.connect(func(_n: float, _d: float) -> void: _refresh_hud_badges())
	EventBus.upgrade_purchased.connect(func(_id: String, _l: int, _a: int, _c: float) -> void: _refresh_hud_badges())
	EventBus.vehicle_served.connect(func(_v: String, _l: float, _e: float, _vip: bool, _p: Vector2) -> void: _refresh_hud_badges())
	EventBus.mission_claimed.connect(func(_id: String, _t: String, _a: float) -> void: _refresh_hud_badges())
	EventBus.prestige_completed.connect(func(_e: int, _tot: int) -> void: _refresh_hud_badges())
	EventBus.staff_stamina_changed.connect(func(_h: String, _s: float, _th: bool, _f: float) -> void: _refresh_hud_badges())
	EventBus.staff_tea_served.connect(func(_h: String, _d: float) -> void: _refresh_hud_badges())
	EventBus.staff_updated.connect(func() -> void: _refresh_hud_badges())
	_refresh_hud_badges()

	upgrade_panel.close_requested.connect(_hide_all_modals)
	staff_panel.close_requested.connect(_hide_all_modals)
	store_panel.close_requested.connect(_hide_all_modals)
	city_map_panel.close_requested.connect(_hide_all_modals)
	prestige_panel.close_requested.connect(_hide_all_modals)
	mission_panel.close_requested.connect(_hide_all_modals)
	settings_panel.close_requested.connect(_hide_all_modals)
	minigame_panel.close_requested.connect(_hide_all_modals)
	debug_panel.close_requested.connect(_hide_all_modals)

	tutorial_overlay.next_pressed.connect(tutorial_system.advance_step)

	offline_popup.claim_normal.connect(func() -> void:
		offline_system.claim_offline_earnings(1.0)
		_sync_camera_modal_lock()
	)
	offline_popup.claim_double_ad.connect(func() -> void:
		ad_service.show_rewarded_ad("offline_2x", func(ok: bool) -> void:
			offline_system.claim_offline_earnings(2.0 if ok else 1.0)
			_sync_camera_modal_lock()
		)
	)

	settings_panel.mock_iap_requested.connect(func(sku: String) -> void:
		iap_service.purchase_product(sku, func(_ok: bool, _s: String) -> void:
			settings_panel.refresh_ui()
		)
	)
	settings_panel.reset_save_requested.connect(_on_reset_save)

	# Mock Ad Service overlay hooks
	EventBus.mock_ad_requested.connect(func(placement: String, cb: Callable) -> void:
		ad_service.show_rewarded_ad(placement, cb)
	)
	ad_service.mock_ad_started.connect(func(_pl: String, dur: float) -> void:
		mock_ad_overlay.visible = true
		mock_ad_label.text = Localization.tr_key("ad_watching", {"sec": int(ceilf(dur))})
		_sync_camera_modal_lock()
	)
	ad_service.mock_ad_tick.connect(func(rem: float) -> void:
		mock_ad_label.text = Localization.tr_key("ad_watching", {"sec": maxi(1, int(ceilf(rem)))})
	)
	ad_service.mock_ad_finished.connect(func(_pl: String, _ok: bool) -> void:
		mock_ad_overlay.visible = false
		_sync_camera_modal_lock()
	)

	# Debug Panel actions
	debug_panel.add_money_requested.connect(func(amt: float) -> void:
		GameState.add_money(amt, Vector2(160.0, 90.0), "debug", true)
	)
	debug_panel.simulate_offline_requested.connect(func(hours: float) -> void:
		var now_u: float = GameState.time_manager.get_unix_time()
		var fake_last: float = now_u - hours * 3600.0
		var res: Dictionary = offline_system.evaluate_offline_interval(fake_last, now_u)
		if bool(res.get("eligible", false)):
			_hide_all_modals()
			offline_popup.show_offline(float(res["away_seconds"]), float(res["earnings"]))
		else:
			EventBus.floating_text_requested.emit("Need Manager!", Vector2(160.0, 80.0), Color("#e86a73"))
	)
	debug_panel.trigger_event_requested.connect(func(eid: String) -> void:
		_hide_all_modals()
		event_system.trigger_event(eid)
	)
	debug_panel.stress_spawn_requested.connect(func(cnt: int) -> void:
		var vids: Array[String] = EconomyManager.get_stage_vehicle_ids()
		for i: int in range(cnt):
			if not vids.is_empty():
				vehicle_spawner.spawn_vehicle(vids[i % vids.size()])
	)
	debug_panel.unlock_manager_requested.connect(func() -> void:
		if GameState.get_upgrade_level("manager") < 1:
			GameState.set_upgrade_level("manager", 1)
			EventBus.staff_updated.emit()
	)
	debug_panel.reset_save_requested.connect(_on_reset_save)


func _on_ad_boost_requested() -> void:
	ad_service.show_rewarded_ad("income_2x_30m", func(ok: bool) -> void:
		if ok:
			GameState.ad_boost_remaining_sec += AD_BOOST_DURATION_SEC
			EventBus.ad_boost_changed.emit(GameState.ad_boost_remaining_sec)
			EventBus.floating_text_requested.emit("x2 INCOME 30m!", Vector2(160.0, 80.0), Color("#f2d152"))
			AudioManager.play_sfx("upgrade", 0.05)
			SaveManager.save_game()
	)


func _on_reset_save() -> void:
	SaveManager.delete_save()
	vehicle_spawner.clear_all_vehicles()
	GameState.reset_all()
	pump_system.refresh_pumps()
	staff_system.rebuild_staff()
	station_view.refresh_all_visual_upgrades()
	tutorial_system.refresh_tutorial()
	hud.refresh_all()
	_hide_all_modals()


func _toggle_modal(target: Control) -> void:
	var was_open: bool = target.visible
	_hide_all_modals()
	target.visible = not was_open
	_sync_camera_modal_lock()


func _hide_all_modals() -> void:
	for panel: Control in _modal_panels:
		if is_instance_valid(panel):
			panel.visible = false
	_sync_camera_modal_lock()


func _sync_camera_modal_lock() -> void:
	if not is_instance_valid(station_view) or not is_instance_valid(station_view.camera):
		return
	var any_open: bool = offline_popup.visible or mock_ad_overlay.visible
	if not any_open:
		for panel: Control in _modal_panels:
			if is_instance_valid(panel) and panel.visible:
				any_open = true
				break
	station_view.camera.set_modal_open(any_open)


func _refresh_hud_badges() -> void:
	if is_instance_valid(hud) and is_instance_valid(mission_system):
		hud.set_claimable_missions(mission_system.count_claimable())
	if is_instance_valid(hud):
		hud.set_thirsty_staff_count(GameState.count_thirsty_heroes())


func _is_debug_allowed() -> bool:
	return OS.is_debug_build() or ("--debug-panel" in OS.get_cmdline_args())
