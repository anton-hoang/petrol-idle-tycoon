class_name StationView
extends Node2D
## 560x270 High-Angle ~60-Degree Top-Down RPG Gas Station Plaza ("XĂNG ĐẠI GIA").
## Dynamically switches visual architecture, plaza ground, roof canopy, and fill palette
## across 5 distinct city branches (Làng Quê, Thị Trấn, Quốc Lộ 1A, Trung Tâm, Cảng Xanh),
## and hosts Parking, Tire & Oil Garage, Store, 4 Pumps, Car Wash, and EV Supercharger!

const HUD_MONEY_TARGET: Vector2 = Vector2(56.0, 12.0)

var _shake_intensity: float = 0.0
var _shake_remaining: float = 0.0
var _base_pos: Vector2 = Vector2.ZERO
var _branch_tint: Color = Color.WHITE

var _coin_pool: Array[CoinFX] = []
var _text_pool: Array[FloatingText] = []
var _bubble_pool: Array[SpeechBubble] = []
var _active_coins: Array[CoinFX] = []
var _active_texts: Array[FloatingText] = []
var _active_bubbles: Array[SpeechBubble] = []
var _bubble_cooldown: float = 0.0
var _neon_nodes: Array[Sprite2D] = []
var _garage_drop_highlight: ColorRect = null
var _alert_bubbles: Dictionary = {} # building_key -> UpgradeAlertBubble
var _lock_overlays: Dictionary = {} # building_key -> ConstructionSiteView
var _lock_rects: Dictionary = {} # building_key -> Rect2
var _unlocking_buildings: Dictionary = {} # building_key -> true while ConstructionSiteView builds
var _hud_money_screen_pos: Vector2 = Vector2(180.0, 28.0)
var _ground_tier_overlay: StationGroundTierOverlay = null
var _world_builder: WorldBackgroundBuilder = null
var _canopy_led_strip: CanopyLedStrip = null
var _price_totem_display: PriceTotemDisplay = null
var _rival_station_view: RivalStationView = null
var _store_expansion_plot: StoreExpansionPlot = null
var _map_land_plots: Dictionary = {} # plot_id -> MapLandPlotView
var _ambient_traffic: AmbientBoulevardTraffic = null
var _ambient_trees: AmbientSwayTrees = null
var _truck_park_traffic: TruckParkTraffic = null
var _b2b_convoy: B2BConvoyView = null
var _tycoon_trophy: TycoonTrophyView = null
var _weather_overlay: WeatherOverlayView = null
var _roof_skin_overlay: Node2D = null
var _canopy_tier: int = 1
var _active_branch_roof_path: String = "res://assets/sprites/buildings/bld_roof_branch_village_01.png"

@onready var camera: StationCamera = $StationCamera
@onready var ground_layer: Node2D = $GroundLayer
@onready var canopy_overlay: Node2D = $CanopyOverlay
@onready var top_forest_fill: ColorRect = $GroundLayer/TopForestFill
@onready var bottom_road_fill: ColorRect = $GroundLayer/BottomRoadFill
@onready var ground_terrain_layer: TileMapLayer = $GroundLayer/GroundTerrainLayer
@onready var ground_decal_layer: TileMapLayer = $GroundLayer/GroundDecalLayer
@onready var plaza_bg: Sprite2D = $GroundLayer/PlazaBg
@onready var facade_sprite: Sprite2D = $GroundLayer/StationFacade
@onready var garage_sprite: Sprite2D = $GroundLayer/GarageBuilding
@onready var ev_station_sprite: Sprite2D = $GroundLayer/EVStationBuilding
@onready var ysort_world: Node2D = $YSortWorld
@onready var store_counter_sprite: Sprite2D = $YSortWorld/StoreCounter
@onready var totem_sprite: Sprite2D = $YSortWorld/PriceTotem
@onready var tank_node: Tank = $YSortWorld/Tank
@onready var pumps_container: Node2D = $YSortWorld/Pumps
@onready var staff_container: Node2D = $YSortWorld/Staff
@onready var pedestrians_container: Node2D = $YSortWorld/Pedestrians
@onready var parking_cars_container: Node2D = $YSortWorld/ParkingCars
@onready var garage_cars_container: Node2D = $YSortWorld/GarageCars
@onready var car_wash_container: Node2D = $YSortWorld/CarWashCars
@onready var ev_cars_container: Node2D = $YSortWorld/EVChargingCars
@onready var vehicles_container: Node2D = $YSortWorld/Vehicles
@onready var tanker_node: TankerTruck = $YSortWorld/TankerTruck

@onready var canopy_sprite: Sprite2D = $CanopyOverlay/RoofSprite
@onready var lighting_overlay: Node2D = $LightingOverlay
@onready var fx_container: Node2D = $FxLayer
@onready var rain_particles: CPUParticles2D = $FxLayer/RainParticles
@onready var day_night_modulate: CanvasModulate = $DayNightModulate


func _ready() -> void:
	_base_pos = position
	rain_particles.texture = load("res://assets/sprites/fx/fx_rain_0.png") as Texture2D
	rain_particles.emitting = false
	_build_lights()
	_setup_fx_pools()

	EventBus.visual_upgrade_changed.connect(_on_visual_upgrade_changed)
	EventBus.prestige_completed.connect(_on_prestige_completed)
	EventBus.game_loaded.connect(_on_game_loaded)
	EventBus.screen_shake_requested.connect(_on_screen_shake_requested)
	EventBus.floating_text_requested.connect(_on_floating_text_requested)
	EventBus.speech_bubble_requested.connect(_on_speech_bubble_requested)
	EventBus.coin_burst_requested.connect(_on_coin_burst_requested)
	EventBus.event_started.connect(_on_event_started)
	EventBus.event_ended.connect(_on_event_ended)
	EventBus.weather_changed.connect(_on_weather_changed)
	EventBus.active_branch_changed.connect(_on_active_branch_changed)
	EventBus.broken_car_dragging.connect(_on_broken_car_dragging)
	EventBus.money_changed.connect(func(_n: float, _d: float) -> void:
		_refresh_lock_overlays()
		_refresh_upgrade_alert_bubbles()
	)
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased_visuals)
	EventBus.store_shelf_updated.connect(func(_s: String, _l: int) -> void: _refresh_upgrade_alert_bubbles())
	EventBus.store_land_expanded.connect(_on_store_land_expanded)
	EventBus.store_seating_upgraded.connect(func(_l: int, _c: float) -> void:
		if is_instance_valid(_store_expansion_plot):
			_store_expansion_plot.refresh_visual()
		_refresh_upgrade_alert_bubbles()
	)
	EventBus.cosmetic_updated.connect(func(_cat: String, _sid: String) -> void:
		_update_canopy_visual(GameState.get_upgrade_level("canopy"), false)
		if is_instance_valid(_tycoon_trophy):
			_tycoon_trophy.refresh_visual()
	)
	EventBus.map_land_upgraded.connect(_on_map_land_upgraded)
	EventBus.language_changed.connect(func(_l: String) -> void:
		for ov: Variant in _lock_overlays.values():
			if ov is ConstructionSiteView:
				(ov as ConstructionSiteView).refresh_text()
	)
	EventBus.ui_money_target_updated.connect(func(sp: Vector2) -> void: _hud_money_screen_pos = sp)
	if is_instance_valid(camera):
		camera.world_tapped.connect(_on_world_tapped)

	_build_visual_progression_layers()
	_build_rush_neon_and_drop_zone()
	_build_lock_overlays()
	_build_upgrade_alert_bubbles()
	apply_branch_theme(GameState.active_branch_id)
	refresh_all_visual_upgrades()
	_refresh_upgrade_alert_bubbles()


func get_pump_nodes() -> Array[Pump]:
	var out: Array[Pump] = []
	for child: Node in pumps_container.get_children():
		if child is Pump:
			out.append(child as Pump)
	return out


func get_rival_station_view() -> RivalStationView:
	return _rival_station_view


func get_truck_park_traffic() -> TruckParkTraffic:
	return _truck_park_traffic


func get_store_expansion_plot() -> StoreExpansionPlot:
	return _store_expansion_plot


func get_b2b_convoy_view() -> B2BConvoyView:
	return _b2b_convoy


func get_tycoon_trophy_view() -> TycoonTrophyView:
	return _tycoon_trophy


func apply_branch_theme(branch_id: String) -> void:
	var bd: Dictionary = EconomyManager.get_branch_def(branch_id)
	if bd.is_empty():
		bd = EconomyManager.get_branch_def("branch_village")
	if bd.is_empty():
		return

	var plaza_path: String = str(bd.get("plaza_sprite", "res://assets/sprites/buildings/bg_topdown_plaza_01.png"))
	if ResourceLoader.exists(plaza_path):
		plaza_bg.texture = load(plaza_path) as Texture2D

	var roof_path: String = str(bd.get("roof_sprite", "res://assets/sprites/buildings/bld_roof_branch_village_01.png"))
	_active_branch_roof_path = roof_path
	_update_canopy_visual(GameState.get_upgrade_level("canopy"), false)

	top_forest_fill.color = WorldBackgroundBuilder.get_branch_sky_top_color(branch_id)
	bottom_road_fill.color = WorldBackgroundBuilder.get_branch_bottom_color(branch_id)
	_branch_tint = Color(str(bd.get("district_tint", "#ffffff")))
	if is_instance_valid(_world_builder):
		_world_builder.apply_branch_style(branch_id)
	if is_instance_valid(_ambient_trees):
		_ambient_trees.apply_branch_style(branch_id)
	_update_ev_station_visual()


func _build_lights() -> void:
	var glow_tex: Texture2D = load("res://assets/sprites/fx/fx_glow_warm_01.png") as Texture2D
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var light_pts: Array[Vector2] = [
		Vector2(152, 136), # Tire & Oil Garage awning glow
		Vector2(236, 152), # Price totem LED glow
		Vector2(276, 134), # Convenience store storefront glow
		Vector2(318, 178), # Pump bay left glow
		Vector2(372, 178), # Pump bay right glow
		Vector2(416, 134), # Car wash bay glow
		Vector2(508, 110), # EV Supercharger solar glow
		Vector2(154, 42),  # Top gate lamp glow
	]
	for lp: Vector2 in light_pts:
		var gl: Sprite2D = Sprite2D.new()
		gl.texture = glow_tex
		gl.material = add_mat
		gl.position = lp
		gl.scale = Vector2(1.45, 1.45)
		lighting_overlay.add_child(gl)


func _setup_fx_pools() -> void:
	for i: int in range(28):
		var c: CoinFX = CoinFX.new()
		c.visible = false
		c.set_process(false)
		c.finished.connect(_on_coin_finished)
		fx_container.add_child(c)
		_coin_pool.append(c)

	for i: int in range(22):
		var ft: FloatingText = FloatingText.new()
		ft.visible = false
		ft.set_process(false)
		ft.finished.connect(_on_text_finished)
		fx_container.add_child(ft)
		_text_pool.append(ft)

	for i: int in range(6):
		var sb: SpeechBubble = SpeechBubble.new()
		sb.visible = false
		sb.set_process(false)
		sb.finished.connect(_on_bubble_finished)
		fx_container.add_child(sb)
		_bubble_pool.append(sb)


func refresh_all_visual_upgrades() -> void:
	_unlocking_buildings.clear()
	_update_store_visual(GameState.get_upgrade_level("convenience_store"))
	_update_garage_visual(GameState.get_upgrade_level("tire_garage"))
	_update_ev_station_visual()
	_update_canopy_visual(GameState.get_upgrade_level("canopy"), false)
	_update_ground_visual()
	if is_instance_valid(_price_totem_display):
		_price_totem_display.refresh_all()
	if is_instance_valid(_rival_station_view):
		_rival_station_view.refresh_visual()
	if is_instance_valid(_store_expansion_plot):
		_store_expansion_plot.refresh_visual()
	for mp: Variant in _map_land_plots.values():
		if is_instance_valid(mp) and mp is MapLandPlotView:
			(mp as MapLandPlotView).refresh_visual()
	if is_instance_valid(_truck_park_traffic):
		_truck_park_traffic.refresh_bays()
	if is_instance_valid(_tycoon_trophy):
		_tycoon_trophy.refresh_visual()
	for p: Pump in get_pump_nodes():
		p._load_tier_textures(false)
	_refresh_lock_overlays()


func _build_visual_progression_layers() -> void:
	# 0. Redesigned 7-Band Vertical World (TileMapLayer terrain + decals + sky/village/street/shadows)
	_world_builder = WorldBackgroundBuilder.new()
	ground_layer.add_child(_world_builder)
	_world_builder.initialize(ground_terrain_layer, ground_decal_layer)

	# 1. Ground surface progression layer (cracks/patches -> crisp lanes -> luxury LEDs)
	_ground_tier_overlay = StationGroundTierOverlay.new()
	ground_layer.add_child(_ground_tier_overlay)
	ground_layer.move_child(_ground_tier_overlay, plaza_bg.get_index() + 1)

	# 2. Tier 3 Canopy chasing LED perimeter strip + night signage bloom + equipped Roof Skin overlay
	_canopy_led_strip = CanopyLedStrip.new()
	canopy_overlay.add_child(_canopy_led_strip)
	_roof_skin_overlay = Node2D.new()
	_roof_skin_overlay.z_index = 2
	_roof_skin_overlay.draw.connect(_on_draw_roof_skin_trim)
	canopy_overlay.add_child(_roof_skin_overlay)

	# 3. Live dynamic LED fuel price & 3-tier sprite controller on PriceTotem
	if is_instance_valid(totem_sprite):
		_price_totem_display = PriceTotemDisplay.new()
		totem_sprite.add_child(_price_totem_display)

	# 4. Opposite-street fictional Rival gas station (visible from Stage 2+)
	_rival_station_view = RivalStationView.new()
	add_child(_rival_station_view)

	# 5. Expandable adjacent land plot for Convenience Store ("Mua Đất Mở Rộng Tạp Hóa")
	_store_expansion_plot = StoreExpansionPlot.new()
	ground_layer.add_child(_store_expansion_plot)

	# 6. Expandable Map Landmarks around 800x960 map (Billboard / Truck Park / Rest Stop)
	_map_land_plots.clear()
	for pid: String in EconomyManager.get_map_plot_ids():
		var plot_v: MapLandPlotView = MapLandPlotView.new()
		ground_layer.add_child(plot_v)
		plot_v.setup(pid)
		_map_land_plots[pid] = plot_v

	# 7. Living Environment: Gentle swaying trees + two-way boulevard traffic + heavy-truck-only park
	_ambient_trees = AmbientSwayTrees.new()
	ground_layer.add_child(_ambient_trees)
	_ambient_traffic = AmbientBoulevardTraffic.new()
	ysort_world.add_child(_ambient_traffic)
	_truck_park_traffic = TruckParkTraffic.new()
	ysort_world.add_child(_truck_park_traffic)
	_b2b_convoy = B2BConvoyView.new()
	ysort_world.add_child(_b2b_convoy)
	_tycoon_trophy = TycoonTrophyView.new()
	ysort_world.add_child(_tycoon_trophy)
	_weather_overlay = WeatherOverlayView.new()
	fx_container.add_child(_weather_overlay)
	_weather_overlay.attach_puddle_layer(ground_layer, plaza_bg.get_index() + 2)
	_on_weather_changed(GameState.current_weather if GameState != null else "sunny", 0.0)
	EventBus.rival_bought_out.connect(func(_bid: String, _rname: String) -> void:
		if is_instance_valid(_rival_station_view):
			var fx: ConstructionUnlockFX = ConstructionUnlockFX.new()
			fx_container.add_child(fx)
			fx.launch(_rival_station_view.get_world_rect(), func() -> void:
				if is_instance_valid(_rival_station_view):
					_rival_station_view.refresh_visual()
			)
	)


func _update_canopy_visual(canopy_lvl: int, animate_bounce: bool = false) -> void:
	var new_tier: int = EconomyManager.get_visual_tier(canopy_lvl)
	var evolved: bool = animate_bounce and new_tier > _canopy_tier
	_canopy_tier = new_tier

	var roof_path: String = _active_branch_roof_path
	if new_tier == 1:
		roof_path = "res://assets/sprites/buildings/bld_roof_tier1_rustic_01.png"
	elif new_tier >= 3:
		roof_path = "res://assets/sprites/buildings/bld_roof_tier3_luxury_01.png"

	if ResourceLoader.exists(roof_path):
		canopy_sprite.texture = load(roof_path) as Texture2D

	var skin_id: String = GameState.equipped_roof_skin if GameState != null else "roof_default"
	var skin_def: Dictionary = EconomyManager.get_cosmetic_def(skin_id) if EconomyManager != null else {}
	canopy_sprite.modulate = Color(str(skin_def.get("tint", "#ffffff")))
	if is_instance_valid(_roof_skin_overlay):
		_roof_skin_overlay.visible = (skin_id != "roof_default" and not skin_def.is_empty())
		_roof_skin_overlay.queue_redraw()

	if is_instance_valid(_canopy_led_strip):
		_canopy_led_strip.set_tier(new_tier)

	if evolved:
		_bounce_node(canopy_sprite, Vector2(1.06, 0.94))
		EventBus.floating_text_requested.emit(Localization.tr_key("fx_tier_evolved"), Vector2(342.0, 62.0), Color("#ffe066"))
		EventBus.screen_shake_requested.emit(2.0, 0.18)


func _update_ground_visual() -> void:
	if is_instance_valid(_ground_tier_overlay):
		_ground_tier_overlay.set_tier(EconomyManager.get_station_ground_tier())


func _on_draw_roof_skin_trim() -> void:
	if GameState == null or EconomyManager == null:
		return
	var sid: String = GameState.equipped_roof_skin
	if sid == "roof_default":
		return
	var def: Dictionary = EconomyManager.get_cosmetic_def(sid)
	var acc: Color = Color(str(def.get("accent", "#ffd24c")))
	# Crisp prestige trim strips along the player station roof fascia (x=240..446, y=68..156)
	_roof_skin_overlay.draw_rect(Rect2(242.0, 68.0, 202.0, 4.0), acc, true)
	_roof_skin_overlay.draw_rect(Rect2(242.0, 152.0, 202.0, 3.0), acc, true)
	if sid == "roof_golden":
		# Sculpted gold crown emblem centered on roof peak
		_roof_skin_overlay.draw_rect(Rect2(332.0, 60.0, 22.0, 9.0), Color("#ffd24c"), true)
		_roof_skin_overlay.draw_rect(Rect2(332.0, 56.0, 5.0, 4.0), Color("#fff2a6"), true)
		_roof_skin_overlay.draw_rect(Rect2(340.5, 54.0, 5.0, 6.0), Color("#fff2a6"), true)
		_roof_skin_overlay.draw_rect(Rect2(349.0, 56.0, 5.0, 4.0), Color("#fff2a6"), true)
		_roof_skin_overlay.draw_rect(Rect2(332.0, 60.0, 22.0, 9.0), Color("#252130"), false, 1.2)
	elif sid == "roof_cyber_neon":
		# Dual cyberpunk cyan & magenta neon light rails
		_roof_skin_overlay.draw_rect(Rect2(246.0, 74.0, 194.0, 2.5), Color("#54e6ff", 0.92), true)
		_roof_skin_overlay.draw_rect(Rect2(246.0, 148.0, 194.0, 2.5), Color("#ff4de1", 0.92), true)
	elif sid == "roof_eco_solar":
		# Glowing emerald solar cell grid bars across roof
		for sx: int in range(254, 434, 22):
			_roof_skin_overlay.draw_rect(Rect2(float(sx), 76.0, 16.0, 10.0), Color("#216b58", 0.85), true)
			_roof_skin_overlay.draw_rect(Rect2(float(sx), 76.0, 16.0, 10.0), Color("#58f2b2", 0.9), false, 1.0)


func _bounce_node(node: Node2D, squash: Vector2 = Vector2(1.16, 0.84)) -> void:
	if not is_instance_valid(node):
		return
	var tw: Tween = create_tween()
	node.scale = squash
	tw.tween_property(node, "scale", Vector2(2.0 - squash.x, 2.0 - squash.y), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func trigger_building_unlock_fx(bkey: String) -> void:
	var rect_val: Variant = _lock_rects.get(bkey, null)
	if rect_val == null:
		return
	var area: Rect2 = rect_val as Rect2
	_unlocking_buildings[bkey] = true

	var site: ConstructionSiteView = _lock_overlays.get(bkey, null) as ConstructionSiteView
	if is_instance_valid(site):
		# State 3 (BUILDING): Scaffolding + animated hammering builder + hammer SFX + progress bar -> State 4 (COMPLETE) confetti!
		site.start_building_sequence(func() -> void:
			var fx: ConstructionUnlockFX = ConstructionUnlockFX.new()
			fx_container.add_child(fx)
			fx.launch(area, func() -> void:
				_unlocking_buildings.erase(bkey)
				_apply_building_visual_after_unlock(bkey)
				_refresh_lock_overlays()
			)
		)
	else:
		var fx: ConstructionUnlockFX = ConstructionUnlockFX.new()
		fx_container.add_child(fx)
		fx.launch(area, func() -> void:
			_unlocking_buildings.erase(bkey)
			_apply_building_visual_after_unlock(bkey)
			_refresh_lock_overlays()
		)


func _apply_building_visual_after_unlock(bkey: String) -> void:
	match bkey:
		"store":
			_update_store_visual(GameState.get_upgrade_level("convenience_store"))
			_bounce_node(facade_sprite, Vector2(1.06, 0.94))
			_bounce_node(store_counter_sprite, Vector2(1.22, 0.78))
		"garage":
			_update_garage_visual(GameState.get_upgrade_level("tire_garage"))
			_bounce_node(garage_sprite, Vector2(1.14, 0.86))
		"ev":
			_update_ev_station_visual()
			_bounce_node(ev_station_sprite, Vector2(1.12, 0.88))
		"car_wash":
			_bounce_node(facade_sprite, Vector2(1.05, 0.95))
		"parking":
			_update_ground_visual()


func _on_upgrade_purchased_visuals(uid: String, new_level: int, levels_added: int, _cost: float) -> void:
	_refresh_upgrade_alert_bubbles()

	var unlock_map: Dictionary = {
		"convenience_store": "store",
		"parking_lot": "parking",
		"car_wash": "car_wash",
		"tire_garage": "garage",
		"ev_charger": "ev"
	}
	if unlock_map.has(uid) and new_level - levels_added <= 0 and new_level >= 1:
		trigger_building_unlock_fx(str(unlock_map[uid]))
		return

	if uid == "canopy":
		_update_canopy_visual(new_level, true)
		_update_ground_visual()
	elif uid == "pump_speed":
		var prev_t: int = EconomyManager.get_visual_tier(new_level - levels_added)
		var cur_t: int = EconomyManager.get_visual_tier(new_level)
		_update_ground_visual()
		if cur_t > prev_t:
			EventBus.floating_text_requested.emit(Localization.tr_key("fx_tier_evolved"), Vector2(346.0, 146.0), Color("#ffe066"))
			EventBus.screen_shake_requested.emit(1.8, 0.16)
	elif uid == "signage_lights":
		var prev_t: int = EconomyManager.get_visual_tier(new_level - levels_added)
		var cur_t: int = EconomyManager.get_visual_tier(new_level)
		if cur_t > prev_t:
			_bounce_node(totem_sprite, Vector2(1.16, 0.86))
			EventBus.floating_text_requested.emit(Localization.tr_key("fx_tier_evolved"), Vector2(236.0, 128.0), Color("#ffe066"))

	_refresh_lock_overlays()


func _update_store_visual(lvl: int) -> void:
	var tier: int = 2 if lvl >= 1 else 1
	facade_sprite.texture = load("res://assets/sprites/buildings/bld_topdown_facade_lv%d_01.png" % tier) as Texture2D
	if is_instance_valid(store_counter_sprite):
		store_counter_sprite.visible = lvl >= 1
	if is_instance_valid(_store_expansion_plot):
		_store_expansion_plot.refresh_visual()
	_refresh_lock_overlays()


func _on_store_land_expanded(_new_level: int, _cost: float) -> void:
	_refresh_upgrade_alert_bubbles()
	if is_instance_valid(_store_expansion_plot):
		var fx: ConstructionUnlockFX = ConstructionUnlockFX.new()
		fx_container.add_child(fx)
		fx.launch(_store_expansion_plot.get_world_rect(), func() -> void:
			if is_instance_valid(_store_expansion_plot):
				_store_expansion_plot.refresh_visual()
				_bounce_node(_store_expansion_plot, Vector2(1.08, 0.92))
		)


func _on_map_land_upgraded(plot_id: String, _new_level: int, _cost: float) -> void:
	_refresh_upgrade_alert_bubbles()
	var plot_v: MapLandPlotView = _map_land_plots.get(plot_id, null) as MapLandPlotView
	if is_instance_valid(plot_v):
		var fx: ConstructionUnlockFX = ConstructionUnlockFX.new()
		fx_container.add_child(fx)
		fx.launch(plot_v.get_world_rect(), func() -> void:
			if is_instance_valid(plot_v):
				plot_v.refresh_visual()
				_bounce_node(plot_v, Vector2(1.07, 0.93))
		)


func _build_lock_overlays() -> void:
	_lock_rects = {
		"store": Rect2(246.0, 108.0, 56.0, 44.0),
		"parking": Rect2(4.0, 106.0, 112.0, 122.0),
		"garage": Rect2(125.0, 114.0, 54.0, 58.0),
		"car_wash": Rect2(398.0, 114.0, 52.0, 46.0),
		"ev": Rect2(464.0, 62.0, 86.0, 94.0)
	}
	var upg_map: Dictionary = {
		"store": "convenience_store",
		"parking": "parking_lot",
		"garage": "tire_garage",
		"car_wash": "car_wash",
		"ev": "ev_charger"
	}
	for k: Variant in _lock_rects.keys():
		var ks: String = str(k)
		var site: ConstructionSiteView = ConstructionSiteView.new()
		site.setup(ks, str(upg_map[ks]), _lock_rects[k] as Rect2)
		add_child(site)
		_lock_overlays[ks] = site


func _refresh_lock_overlays() -> void:
	if _lock_overlays.is_empty():
		return
	for k: Variant in _lock_overlays.keys():
		var key_s: String = str(k)
		if _unlocking_buildings.has(key_s):
			continue
		var site: ConstructionSiteView = _lock_overlays.get(key_s, null) as ConstructionSiteView
		if is_instance_valid(site):
			site.refresh_state()


func _update_garage_visual(lvl: int) -> void:
	var path: String = "res://assets/sprites/buildings/bld_tire_garage_01.png" if lvl >= 1 else "res://assets/sprites/buildings/bld_tire_garage_locked_01.png"
	garage_sprite.texture = load(path) as Texture2D


func _update_ev_station_visual() -> void:
	var active: bool = EconomyManager.get_ev_bay_count() > 0
	var path: String = "res://assets/sprites/buildings/bld_ev_station_01.png" if active else "res://assets/sprites/buildings/bld_ev_station_locked_01.png"
	ev_station_sprite.texture = load(path) as Texture2D


func _process(delta: float) -> void:
	GameState.time_manager.advance_cycle(delta)
	var tod: float = GameState.time_manager.time_of_day
	var nf: float = GameState.time_manager.get_night_factor()
	EventBus.day_night_updated.emit(tod, GameState.time_manager.is_night())

	lighting_overlay.visible = nf > 0.12
	var tier3_night_boost: float = 1.15 if (_canopy_tier >= 3 or EconomyManager.get_visual_tier(GameState.get_upgrade_level("signage_lights")) >= 3) else 0.85
	lighting_overlay.modulate.a = clampf(nf * tier3_night_boost, 0.0, 1.0)

	var ambient_day: Color = _branch_tint
	var ambient_dusk: Color = Color(0.95, 0.82, 0.72, 1.0)
	var ambient_night: Color = Color(0.60, 0.65, 0.85, 1.0)
	var target_mod: Color = ambient_day.lerp(ambient_dusk, clampf(nf * 2.0, 0.0, 1.0)) if nf < 0.5 else ambient_dusk.lerp(ambient_night, (nf - 0.5) * 2.0)
	if GameState.active_event_id == "rainstorm":
		target_mod = target_mod.lerp(Color(0.72, 0.80, 0.90, 1.0), 0.45)
	elif GameState.active_event_id == "oil_crisis":
		target_mod = target_mod.lerp(Color(1.05, 0.90, 0.80, 1.0), 0.35)
	day_night_modulate.color = target_mod

	if _bubble_cooldown > 0.0:
		_bubble_cooldown = maxf(0.0, _bubble_cooldown - delta)

	# Rush Hour flashing party neon lights!
	var is_rush: bool = GameState.is_rush_hour_active()
	for idx: int in range(_neon_nodes.size()):
		var nl: Sprite2D = _neon_nodes[idx]
		nl.visible = is_rush
		if is_rush:
			var phase: float = float(Time.get_ticks_msec()) * 0.012 + float(idx) * 1.4
			var pulse: float = 0.55 + 0.45 * sin(phase)
			nl.modulate = Color(1.0, 0.4, 0.9, pulse) if (idx % 2 == 0) else Color(0.3, 0.95, 1.0, pulse)
			nl.scale = Vector2(1.4 + 0.35 * pulse, 1.4 + 0.35 * pulse)
	if is_rush:
		day_night_modulate.color = day_night_modulate.color.lerp(Color(1.08, 0.96, 1.06, 1.0), 0.25)

	if _shake_remaining > 0.0:
		_shake_remaining -= delta
		position = _base_pos + Vector2(
			roundf(randf_range(-_shake_intensity, _shake_intensity)),
			roundf(randf_range(-_shake_intensity, _shake_intensity))
		)
	else:
		position = _base_pos


func _on_visual_upgrade_changed(hook: String, new_level: int) -> void:
	match hook:
		"store":
			if not _unlocking_buildings.has("store"):
				_update_store_visual(new_level)
		"tire_garage":
			if not _unlocking_buildings.has("garage"):
				_update_garage_visual(new_level)
		"ev_charger":
			if not _unlocking_buildings.has("ev"):
				_update_ev_station_visual()
		"canopy":
			_update_canopy_visual(new_level, false)
			_update_ground_visual()
		"signage":
			if is_instance_valid(_price_totem_display):
				_price_totem_display.set_visual_tier(EconomyManager.get_visual_tier(new_level))


func _on_prestige_completed(_earned: int, _total: int) -> void:
	apply_branch_theme(GameState.active_branch_id)
	refresh_all_visual_upgrades()


func _on_game_loaded(_ok: bool) -> void:
	apply_branch_theme(GameState.active_branch_id)
	refresh_all_visual_upgrades()


func _on_screen_shake_requested(intensity: float, duration: float) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_remaining = maxf(_shake_remaining, duration)


func _on_floating_text_requested(text: String, world_pos: Vector2, color: Color) -> void:
	if _text_pool.is_empty():
		return
	var ft: FloatingText = _text_pool.pop_back() as FloatingText
	ft.visible = true
	ft.set_process(true)
	ft.launch(text, world_pos, color)
	_active_texts.append(ft)


func _on_coin_burst_requested(world_pos: Vector2, count: int) -> void:
	var n: int = mini(count, _coin_pool.size())
	var target_pos: Vector2 = HUD_MONEY_TARGET
	if is_inside_tree():
		var inv_xform: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
		target_pos = inv_xform * _hud_money_screen_pos
	elif is_instance_valid(camera):
		target_pos = camera.position + Vector2(0.0, -140.0)
	for i: int in range(n):
		var c: CoinFX = _coin_pool.pop_back() as CoinFX
		c.visible = true
		c.set_process(true)
		c.launch(world_pos, target_pos)
		_active_coins.append(c)


func _on_coin_finished(node: CoinFX) -> void:
	node.visible = false
	node.set_process(false)
	var idx: int = _active_coins.find(node)
	if idx >= 0:
		_active_coins.remove_at(idx)
	_coin_pool.append(node)


func _on_text_finished(node: FloatingText) -> void:
	node.visible = false
	node.set_process(false)
	var idx: int = _active_texts.find(node)
	if idx >= 0:
		_active_texts.remove_at(idx)
	_text_pool.append(node)


func _on_speech_bubble_requested(text: String, world_pos: Vector2, accent_color: Color) -> void:
	if text.is_empty() or _bubble_pool.is_empty():
		return
	if _active_bubbles.size() >= 2 or _bubble_cooldown > 0.0:
		return
	_bubble_cooldown = 1.4
	var sb: SpeechBubble = _bubble_pool.pop_back() as SpeechBubble
	sb.visible = true
	sb.set_process(true)
	sb.launch(text, world_pos, accent_color, 2.5)
	_active_bubbles.append(sb)


func _on_bubble_finished(node: SpeechBubble) -> void:
	node.visible = false
	node.set_process(false)
	var idx: int = _active_bubbles.find(node)
	if idx >= 0:
		_active_bubbles.remove_at(idx)
	_bubble_pool.append(node)


func _build_rush_neon_and_drop_zone() -> void:
	var neon_tex: Texture2D = load("res://assets/sprites/fx/fx_neon_glow_01.png") as Texture2D
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var neon_pts: Array[Vector2] = [
		Vector2(246, 76),
		Vector2(342, 76),
		Vector2(436, 76),
		Vector2(310, 186),
		Vector2(382, 186),
		Vector2(508, 96),
	]
	for np: Vector2 in neon_pts:
		var sp: Sprite2D = Sprite2D.new()
		sp.texture = neon_tex
		sp.material = add_mat
		sp.position = np
		sp.z_index = 9
		sp.visible = false
		add_child(sp)
		_neon_nodes.append(sp)

	_garage_drop_highlight = ColorRect.new()
	_garage_drop_highlight.position = Vector2(122.0, 112.0)
	_garage_drop_highlight.size = Vector2(60.0, 74.0)
	_garage_drop_highlight.color = Color(0.28, 0.95, 0.45, 0.36)
	_garage_drop_highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_garage_drop_highlight.z_index = 3
	_garage_drop_highlight.visible = false
	add_child(_garage_drop_highlight)


func _on_broken_car_dragging(is_dragging: bool) -> void:
	if is_instance_valid(_garage_drop_highlight):
		_garage_drop_highlight.visible = is_dragging
	if is_instance_valid(camera):
		camera.set_modal_open(is_dragging)


func _on_event_started(event_id: String, _dur: float) -> void:
	if event_id == "rainstorm":
		rain_particles.emitting = true


func _on_event_ended(event_id: String) -> void:
	if event_id == "rainstorm":
		rain_particles.emitting = GameState != null and GameState.is_raining_weather()


func _on_weather_changed(weather_id: String, _dur: float) -> void:
	var is_rain: bool = weather_id == "rain" or weather_id == "storm"
	if is_instance_valid(rain_particles):
		rain_particles.emitting = is_rain
		rain_particles.amount = 110 if weather_id == "storm" else 65


func _on_active_branch_changed(branch_id: String) -> void:
	apply_branch_theme(branch_id)
	var bd: Dictionary = EconomyManager.get_branch_def(branch_id)
	if bd.is_empty():
		return
	var bname: String = Localization.tr_key(str(bd.get("name_key", branch_id)))
	var fx_pos: Vector2 = (camera.position + Vector2(0.0, -56.0)) if is_instance_valid(camera) else Vector2(310.0, 96.0)
	EventBus.floating_text_requested.emit(bname, fx_pos, Color("#ffe066"))


func _build_upgrade_alert_bubbles() -> void:
	# Corner-mounted low-noise pulse dots (NEVER covering roofs or primary sprites!)
	var defs: Array[Dictionary] = [
		{"key": "pumps", "pos": Vector2(394.0, 154.0), "phase": 0.0, "color": Color("#58cf7a")},
		{"key": "tank", "pos": Vector2(232.0, 94.0), "phase": 1.1, "color": Color("#58cf7a")},
		{"key": "store", "pos": Vector2(304.0, 108.0), "phase": 2.2, "color": Color("#ffba38")},
		{"key": "garage", "pos": Vector2(178.0, 114.0), "phase": 3.3, "color": Color("#54d8f2")},
		{"key": "car_wash", "pos": Vector2(450.0, 114.0), "phase": 4.4, "color": Color("#54d8f2")},
		{"key": "ev", "pos": Vector2(548.0, 64.0), "phase": 5.5, "color": Color("#54d8f2")}
	]
	for item: Dictionary in defs:
		var b: UpgradeAlertBubble = UpgradeAlertBubble.new()
		b.setup(item["pos"] as Vector2, float(item["phase"]), item["color"] as Color)
		add_child(b)
		_alert_bubbles[str(item["key"])] = b


func _refresh_upgrade_alert_bubbles() -> void:
	if _alert_bubbles.is_empty():
		return
	var groups: Dictionary = {
		"pumps": ["pump_count", "pump_speed", "canopy", "signage_lights"],
		"tank": ["tank_capacity", "fuel_supply"],
		"store": ["convenience_store"],
		"garage": ["tire_garage", "parking_lot"],
		"car_wash": ["car_wash"],
		"ev": ["ev_charger"]
	}
	# Score each affordable group by ROI so we show AT MOST 2 corner pulse dots at once!
	var scored: Array[Dictionary] = []
	for k: Variant in groups.keys():
		var key_s: String = str(k)
		var best_roi: float = -1.0
		var is_unlock_priority: bool = false
		for uid_raw: Variant in (groups[k] as Array):
			var uid: String = str(uid_raw)
			var q: Dictionary = EconomyManager.get_upgrade_bulk_quote(uid, 1)
			if not bool(q.get("is_maxed", true)) and bool(q.get("can_afford", false)):
				var cost: float = maxf(1.0, float(q.get("cost", 1.0)))
				var gain: Dictionary = EconomyManager.estimate_upgrade_income_gain(uid)
				var roi: float = float(gain.get("delta_ips", 0.01)) / cost
				if GameState.get_upgrade_level(uid) <= 0:
					roi *= 3.0 # Prioritize unlocking new construction sites with Ghost Blueprint!
					is_unlock_priority = true
				best_roi = maxf(best_roi, roi)
		if key_s == "store" and best_roi < 0.0:
			if EconomyManager.can_expand_store_land() or EconomyManager.can_upgrade_store_seating():
				best_roi = 0.05
			else:
				for sid: String in EconomyManager.get_shelf_ids():
					var sd: Dictionary = EconomyManager.get_shelf_def(sid)
					if GameState.get_shelf_level(sid) < int(sd.get("max_level", 25)) and GameState.money >= EconomyManager.get_shelf_next_cost(sid):
						best_roi = 0.02
						break
		if best_roi >= 0.0:
			scored.append({"key": key_s, "roi": best_roi, "unlock": is_unlock_priority})

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["roi"]) > float(b["roi"])
	)

	var allowed: Dictionary = {}
	for i: int in range(mini(2, scored.size())):
		allowed[str(scored[i]["key"])] = bool(scored[i]["unlock"])

	for k: Variant in _alert_bubbles.keys():
		var key_s: String = str(k)
		var bubble: UpgradeAlertBubble = _alert_bubbles[key_s] as UpgradeAlertBubble
		if bubble != null:
			bubble.visible = allowed.has(key_s)
			if bubble.visible:
				bubble.set_accent(Color("#54d8f2") if bool(allowed[key_s]) else Color("#58cf7a"))


func _on_world_tapped(world_pos: Vector2) -> void:
	# 1. Check staff / chibi heroes first (tap worker -> StaffPanel)
	for child: Node in staff_container.get_children():
		if child is Worker:
			var w: Worker = child as Worker
			var w_center: Vector2 = w.global_position + Vector2(0.0, -14.0)
			if world_pos.distance_to(w_center) <= 22.0:
				AudioManager.play_sfx("click", 0.05)
				UIFeedbackHelper.trigger_haptic(12)
				EventBus.ui_staff_tapped.emit(w.hero_id)
				return

	# 2. Check buildings (tap building -> corresponding panel / filtered BottomSheet)
	if Rect2(186.0, 90.0, 48.0, 44.0).has_point(world_pos):
		AudioManager.play_sfx("click", 0.05)
		UIFeedbackHelper.trigger_haptic(12)
		EventBus.ui_fuel_popup_requested.emit()
		return
	if Rect2(246.0, 82.0, 62.0, 66.0).has_point(world_pos):
		AudioManager.play_sfx("click", 0.05)
		UIFeedbackHelper.trigger_haptic(12)
		EventBus.ui_building_tapped.emit("store")
		return
	if is_instance_valid(_store_expansion_plot) and _store_expansion_plot.visible:
		if _store_expansion_plot.get_world_rect().grow(6.0).has_point(world_pos):
			AudioManager.play_sfx("click", 0.05)
			UIFeedbackHelper.trigger_haptic(12)
			EventBus.ui_building_tapped.emit("store")
			return
	if Rect2(292.0, 146.0, 108.0, 64.0).has_point(world_pos):
		AudioManager.play_sfx("click", 0.05)
		UIFeedbackHelper.trigger_haptic(12)
		EventBus.ui_building_tapped.emit("station")
		return
	if Rect2(4.0, 102.0, 184.0, 128.0).has_point(world_pos):
		AudioManager.play_sfx("click", 0.05)
		UIFeedbackHelper.trigger_haptic(12)
		EventBus.ui_building_tapped.emit("parking")
		return
	if Rect2(394.0, 50.0, 162.0, 140.0).has_point(world_pos):
		AudioManager.play_sfx("click", 0.05)
		UIFeedbackHelper.trigger_haptic(12)
		EventBus.ui_building_tapped.emit("car_wash")
		return

	# 2b. Check opposite-street Rival station (Stage 2+)
	if is_instance_valid(_rival_station_view) and _rival_station_view.visible:
		if _rival_station_view.get_world_rect().grow(8.0).has_point(world_pos):
			AudioManager.play_sfx("click", 0.05)
			UIFeedbackHelper.trigger_haptic(12)
			EventBus.ui_rival_panel_requested.emit()
			return

	# 2c. Check 3 expandable Map Landmarks (Billboard / Truck Park / Driver Rest Stop)
	for pid: Variant in _map_land_plots.keys():
		var plot_v: MapLandPlotView = _map_land_plots[pid] as MapLandPlotView
		if is_instance_valid(plot_v) and plot_v.visible:
			if plot_v.get_world_rect().grow(8.0).has_point(world_pos):
				AudioManager.play_sfx("click", 0.05)
				UIFeedbackHelper.trigger_haptic(12)
				EventBus.ui_finance_report_requested.emit("land")
				return

	# 3. Tap open ground -> collapse BottomSheet or close popups
	EventBus.ui_scene_tapped.emit()
