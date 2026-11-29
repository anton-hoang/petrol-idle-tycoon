extends Node
## Automated multi-aspect Godot UI screenshot & zero-clipping layout verifier.
## Run via:
##   Godot_v4.7.2-stable_win64_console.exe --path d:\petrol-idle-tycoon -- res://tools/capture_ui_ratios.tscn
## Or via SceneTree script:
##   Godot_v4.7.2-stable_win64_console.exe --path d:\petrol-idle-tycoon --capture-tag=u1 --capture-ratios=450x800,1080x2400,768x1024

const BASE_W: float = 360.0
const BASE_H: float = 640.0
const ARTIFACT_DIR: String = "C:/Users/Acer/.gemini/antigravity/brain/ae85c10f-dc1a-47ff-8ae5-c4bb875d2c3d"

var _tag: String = "u1"
var _ratios: Array[Vector2i] = [
	Vector2i(450, 800),
	Vector2i(1080, 2400),
	Vector2i(768, 1024)
]
var _expand_sheet: bool = false
var _show_event: bool = false
var _show_fuel_popup: bool = false
var _show_map: bool = false
var _show_fame_popup: bool = false
var _show_panel: String = ""
var _visual_tier: String = ""
var _cam_preset: String = ""
var _fresh_start: bool = false
var _seed_money: float = 1850.0


func _ready() -> void:
	_parse_args()
	call_deferred("_run_captures")


func _parse_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="):
			_tag = arg.substr(6)
		elif arg.begins_with("--ratios="):
			_ratios.clear()
			for part: String in arg.substr(9).split(","):
				var wh: PackedStringArray = part.split("x")
				if wh.size() == 2:
					_ratios.append(Vector2i(int(wh[0]), int(wh[1])))
		elif arg.begins_with("--money="):
			_seed_money = float(arg.substr(8))
		elif arg == "--expand-sheet":
			_expand_sheet = true
		elif arg == "--show-event":
			_show_event = true
		elif arg == "--show-fuel-popup":
			_show_fuel_popup = true
		elif arg == "--show-map":
			_show_map = true
		elif arg == "--show-fame-popup":
			_show_fame_popup = true
		elif arg.begins_with("--show-panel="):
			_show_panel = arg.substr(13)
		elif arg.begins_with("--visual-tier="):
			_visual_tier = arg.substr(14)
		elif arg.begins_with("--cam-preset="):
			_cam_preset = arg.substr(13)
		elif arg == "--fresh-start":
			_fresh_start = true


func _run_captures() -> void:
	var main_packed: PackedScene = load("res://scenes/main/Main.tscn") as PackedScene
	if main_packed == null:
		printerr("[CAPTURE] Failed to load Main.tscn")
		get_tree().quit(1)
		return

	var total_clips: int = 0
	for res: Vector2i in _ratios:
		var clips: int = await _capture_one(main_packed, res)
		total_clips += clips

	print("[CAPTURE] Done tag=%s | total_clip_warnings=%d" % [_tag, total_clips])
	get_tree().quit(0)


func _capture_one(main_packed: PackedScene, target_res: Vector2i) -> int:
	var svp: SubViewport = SubViewport.new()
	svp.size = target_res
	var scale_f: float = minf(float(target_res.x) / BASE_W, float(target_res.y) / BASE_H)
	var logical_w: int = int(roundf(float(target_res.x) / scale_f))
	var logical_h: int = int(roundf(float(target_res.y) / scale_f))
	svp.size_2d_override = Vector2i(logical_w, logical_h)
	svp.size_2d_override_stretch = true
	svp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.transparent_bg = false
	add_child(svp)

	var main_inst: Node = main_packed.instantiate()
	svp.add_child(main_inst)

	# Hide splash & tutorial so we inspect the real gameplay HUD/scene
	var splash: Node = main_inst.get_node_or_null("UILayer/SplashOverlay")
	if splash != null and splash is Control:
		(splash as Control).visible = false
	var tut: Node = main_inst.get_node_or_null("UILayer/TutorialOverlay")
	if tut != null and tut is Control:
		(tut as Control).visible = false
	var off: Node = main_inst.get_node_or_null("UILayer/OfflinePopup")
	if off != null and off is Control:
		(off as Control).visible = false

	# Seed either a true Fresh Start (1 pump, all services locked, 0 Fame) or mid-game state
	if _fresh_start:
		GameState.reset_all()
		var p_sys: Node = main_inst.get_node_or_null("Systems/PumpSystem")
		if p_sys != null and p_sys.has_method("refresh_pumps"):
			p_sys.call("refresh_pumps")
		var s_sys: Node = main_inst.get_node_or_null("Systems/StaffSystem")
		if s_sys != null and s_sys.has_method("rebuild_staff"):
			s_sys.call("rebuild_staff")
		var ped_sys: Node = main_inst.get_node_or_null("Systems/PedestrianSystem")
		if ped_sys != null and ped_sys.has_method("rebuild_crowd"):
			ped_sys.call("rebuild_crowd")
		var sv: Node = main_inst.get_node_or_null("StationView")
		if sv != null and sv.has_method("refresh_all_visual_upgrades"):
			sv.call("refresh_all_visual_upgrades")
		EconomyManager.notify_reputation_update(false)
	else:
		GameState.money = _seed_money
		GameState.preferred_bulk_mode = 1
		GameState.gold_badges = 12
		GameState.set_upgrade_level("pump_count", 1)
		GameState.set_upgrade_level("pump_speed", 2)
		GameState.set_upgrade_level("tank_capacity", 3)
		GameState.set_upgrade_level("tire_garage", 1)
		GameState.set_upgrade_level("parking_lot", 2)
		GameState.set_upgrade_level("car_wash", 1)
		GameState.fuel_liters = 147.0
		EventBus.money_changed.emit(GameState.money, 0.0)
		EventBus.badges_changed.emit(GameState.gold_badges, 0)
		EventBus.fuel_changed.emit(GameState.fuel_liters, EconomyManager.get_tank_capacity())
		EconomyManager.notify_reputation_update(false)
	var bs_init: Node = main_inst.get_node_or_null("UILayer/BottomSheet")
	if bs_init != null and bs_init.has_method("set_bulk_mode"):
		bs_init.call("set_bulk_mode", 1, false)

	var hud_node: Node = main_inst.get_node_or_null("UILayer/HUD")
	if hud_node != null and hud_node.has_method("refresh_all"):
		hud_node.call("refresh_all")

	if _expand_sheet:
		var bs: Node = main_inst.get_node_or_null("UILayer/BottomSheet")
		if bs != null and bs.has_method("set_expanded"):
			bs.call("set_expanded", true, false)

	if _show_event:
		EventBus.ui_event_banner_requested.emit(
			"ui_icon_rush_0",
			"GIỜ CAO ĐIỂM x3 (28s)",
			"",
			"",
			false
		)

	if _show_fuel_popup:
		EventBus.ui_fuel_popup_requested.emit()

	if _show_fame_popup:
		EventBus.ui_fame_popup_requested.emit()

	if _show_map:
		GameState.set_branch_level("branch_town", 2)
		GameState.set_branch_level("branch_highway", 1)
		EventBus.ui_city_map_requested.emit()

	if _visual_tier != "":
		var sv_v: Node = main_inst.get_node_or_null("StationView")
		var ps_v: Node = main_inst.get_node_or_null("Systems/PumpSystem")
		match _visual_tier:
			"1":
				GameState.set_upgrade_level("pump_count", 2)
				GameState.set_upgrade_level("pump_speed", 2)
				GameState.set_upgrade_level("canopy", 2)
				GameState.set_upgrade_level("signage_lights", 2)
				GameState.set_upgrade_level("convenience_store", 0)
				GameState.market_multiplier = 1.0
				GameState.time_manager.time_of_day = 0.40
			"2":
				GameState.set_upgrade_level("pump_count", 3)
				GameState.set_upgrade_level("pump_speed", 10)
				GameState.set_upgrade_level("canopy", 10)
				GameState.set_upgrade_level("signage_lights", 10)
				GameState.set_upgrade_level("convenience_store", 3)
				GameState.set_upgrade_level("car_wash", 2)
				GameState.market_multiplier = 1.32
				GameState.time_manager.time_of_day = 0.42
			"3", "3night":
				GameState.set_upgrade_level("pump_count", 4)
				GameState.set_upgrade_level("pump_speed", 20)
				GameState.set_upgrade_level("canopy", 20)
				GameState.set_upgrade_level("signage_lights", 20)
				GameState.set_upgrade_level("convenience_store", 8)
				GameState.set_upgrade_level("car_wash", 6)
				GameState.set_upgrade_level("tire_garage", 5)
				GameState.set_upgrade_level("ev_charger", 4)
				GameState.market_multiplier = 0.76 if _visual_tier == "3night" else 1.45
				GameState.time_manager.time_of_day = 0.92 if _visual_tier == "3night" else 0.44
			"unlock":
				GameState.set_upgrade_level("pump_count", 2)
				GameState.set_upgrade_level("pump_speed", 7)
				GameState.set_upgrade_level("canopy", 7)
				GameState.set_upgrade_level("signage_lights", 7)
				GameState.set_upgrade_level("convenience_store", 0)
				GameState.set_upgrade_level("car_wash", 0)
				GameState.time_manager.time_of_day = 0.42
		if ps_v != null and ps_v.has_method("refresh_pumps"):
			ps_v.call("refresh_pumps")
		if sv_v != null and sv_v.has_method("refresh_all_visual_upgrades"):
			sv_v.call("refresh_all_visual_upgrades")
		EventBus.market_price_changed.emit(GameState.market_multiplier, EconomyManager.get_effective_fuel_price())
		if _visual_tier == "unlock" and sv_v != null and sv_v.has_method("trigger_building_unlock_fx"):
			GameState.set_upgrade_level("convenience_store", 1)
			GameState.set_upgrade_level("car_wash", 1)
			sv_v.call("trigger_building_unlock_fx", "store")
			sv_v.call("trigger_building_unlock_fx", "car_wash")

	if _show_panel != "":
		match _show_panel:
			"staff":
				GameState.set_hero_level("bac_ba", 2)
				GameState.staff_stamina["bac_ba"] = 62.0
				GameState.set_hero_level("chi_lan", 1)
				GameState.staff_stamina["chi_lan"] = 12.0
				EventBus.ui_tab_selected.emit("staff")
			"store":
				GameState.set_upgrade_level("convenience_store", 2)
				GameState.set_shelf_level("energy_drink", 3)
				GameState.set_shelf_level("iced_coffee", 1)
				EventBus.ui_building_tapped.emit("store")
			"prestige":
				GameState.run_revenue = 1850000.0
				GameState.lifetime_revenue = 1850000.0
				EventBus.ui_tab_selected.emit("empire")
			"mission":
				GameState.vehicles_served_run = 4
				GameState.vehicles_served_total = 4
				GameState.upgrades_bought_run = 2
				EventBus.ui_tab_selected.emit("missions")
			"settings":
				if hud_node != null:
					hud_node.emit_signal("settings_toggled")
			"rival", "rival_scene":
				Localization.set_language("vi")
				GameState.rival_states.clear()
				GameState.promo_cooldowns.clear()
				GameState.active_promo_id = ""
				GameState.active_promo_discount = 0.0
				GameState.active_promo_remaining_sec = 0.0
				GameState.player_price_offset = -0.05
				GameState.set_branch_level("branch_town", 2)
				GameState.active_branch_id = "branch_town"
				GameState.money = 65000.0
				GameState.set_branch_level("branch_highway", 1)
				GameState.set_branch_level("branch_downtown", 1)
				GameState.set_upgrade_level("canopy", 8)
				GameState.set_upgrade_level("pump_speed", 8)
				GameState.set_upgrade_level("convenience_store", 3)
				EventBus.active_branch_changed.emit("branch_town")
				var sv_r: Node = main_inst.get_node_or_null("StationView")
				if sv_r != null and sv_r.has_method("refresh_all_visual_upgrades"):
					sv_r.call("refresh_all_visual_upgrades")
				var rsys_c: Node = main_inst.get_node_or_null("Systems/RivalSystem")
				if rsys_c != null and rsys_c.has_method("trigger_telegraph_now"):
					rsys_c.call("trigger_telegraph_now", "branch_town", "price_cut")
				if _show_panel == "rival_scene" and sv_r != null and sv_r.has_method("get_rival_station_view"):
					var rv_node: Node = sv_r.call("get_rival_station_view")
					if rv_node != null and rv_node.has_method("spawn_ambient_rival_customer"):
						rv_node.call("spawn_ambient_rival_customer", true)
					var sp_node: Node = main_inst.get_node_or_null("Systems/VehicleSpawner")
					if sp_node != null and sp_node.has_method("spawn_vehicle"):
						var def_veh: Node = sp_node.call("spawn_vehicle", "taxi")
						if def_veh != null:
							(def_veh as Node2D).global_position = Vector2(256.0, 232.0)
							if def_veh.has_method("force_defect_to_rival"):
								def_veh.call("force_defect_to_rival", "high_price")
				if _show_panel == "rival":
					EventBus.ui_rival_panel_requested.emit()
			"pump", "pump_active":
				EventBus.ui_tab_selected.emit("pump")

	# Wait several frames so containers & camera settle
	for _i: int in range(10):
		await get_tree().process_frame

	if _cam_preset != "":
		var cam_n: Node = main_inst.get_node_or_null("StationView/StationCamera")
		if cam_n != null and cam_n.has_method("set_camera_view"):
			match _cam_preset:
				"overview":
					cam_n.call("set_camera_view", Vector2(310.0, 230.0), 0.72, true)
				"rival_pan":
					cam_n.call("set_camera_view", Vector2(325.0, 355.0), 1.25, true)
				"zoom_in":
					cam_n.call("set_camera_view", Vector2(330.0, 175.0), 1.85, true)
		for _k: int in range(4):
			await get_tree().process_frame

	if _show_panel == "pump_active":
		var mg: Node = main_inst.get_node_or_null("UILayer/ManualPumpMinigame")
		if mg != null:
			mg.set("_is_holding", true)
			mg.set("_fill_value", 0.72)
			mg.call("_update_gauge_visual")
			for _j: int in range(3):
				await get_tree().process_frame
				mg.set("_fill_value", 0.75)
				mg.call("_update_gauge_visual")

	# Check UI clipping on visible top-level Controls
	var clips: int = _audit_ui_clipping(main_inst.get_node_or_null("UILayer"), Vector2(float(logical_w), float(logical_h)))

	var img: Image = svp.get_texture().get_image()
	# Scale super-tall screenshots down slightly for fast artifact viewing while preserving exact aspect ratio
	if img.get_height() > 1200:
		var ratio: float = 1200.0 / float(img.get_height())
		img.resize(int(roundf(float(img.get_width()) * ratio)), 1200, Image.INTERPOLATE_NEAREST)

	var out_path: String = "%s/capture_%s_%dx%d.png" % [ARTIFACT_DIR, _tag, target_res.x, target_res.y]
	img.save_png(out_path)
	print("[CAPTURE] Saved %s (logical=%dx%d, clips=%d)" % [out_path, logical_w, logical_h, clips])

	svp.queue_free()
	await get_tree().process_frame
	return clips


func _audit_ui_clipping(ui_layer: Node, vp_size: Vector2) -> int:
	if ui_layer == null:
		return 0
	var warnings: int = 0
	var stack: Array[Node] = [ui_layer]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is Control:
			var ctrl: Control = cur as Control
			if not ctrl.visible:
				continue
			# Skip ScrollContainer children which intentionally scroll beyond bounds
			if ctrl.get_parent() is ScrollContainer:
				continue
			if ctrl is Button or ctrl is PanelContainer:
				var r: Rect2 = ctrl.get_global_rect()
				if r.size.x > 1.0 and r.size.y > 1.0:
					if r.end.x > vp_size.x + 2.0 or r.position.x < -2.0:
						warnings += 1
						print("[CLIP_WARN] %s rect=%s exceeds vp_w=%.1f" % [ctrl.get_path(), str(r), vp_size.x])
		for child: Node in cur.get_children():
			stack.append(child)
	return warnings
