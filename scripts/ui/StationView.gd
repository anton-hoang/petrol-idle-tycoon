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
var _hud_money_screen_pos: Vector2 = Vector2(180.0, 28.0)

@onready var camera: StationCamera = $StationCamera
@onready var top_forest_fill: ColorRect = $GroundLayer/TopForestFill
@onready var bottom_road_fill: ColorRect = $GroundLayer/BottomRoadFill
@onready var plaza_bg: Sprite2D = $GroundLayer/PlazaBg
@onready var facade_sprite: Sprite2D = $GroundLayer/StationFacade
@onready var garage_sprite: Sprite2D = $GroundLayer/GarageBuilding
@onready var ev_station_sprite: Sprite2D = $GroundLayer/EVStationBuilding
@onready var ysort_world: Node2D = $YSortWorld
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
	EventBus.active_branch_changed.connect(_on_active_branch_changed)
	EventBus.broken_car_dragging.connect(_on_broken_car_dragging)
	EventBus.money_changed.connect(func(_n: float, _d: float) -> void: _refresh_upgrade_alert_bubbles())
	EventBus.upgrade_purchased.connect(func(_id: String, _l: int, _a: int, _c: float) -> void: _refresh_upgrade_alert_bubbles())
	EventBus.store_shelf_updated.connect(func(_s: String, _l: int) -> void: _refresh_upgrade_alert_bubbles())
	EventBus.ui_money_target_updated.connect(func(sp: Vector2) -> void: _hud_money_screen_pos = sp)
	if is_instance_valid(camera):
		camera.world_tapped.connect(_on_world_tapped)

	_build_rush_neon_and_drop_zone()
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
	if ResourceLoader.exists(roof_path):
		canopy_sprite.texture = load(roof_path) as Texture2D

	top_forest_fill.color = Color(str(bd.get("top_fill_color", "#265c36")))
	bottom_road_fill.color = Color(str(bd.get("bottom_fill_color", "#444652")))
	_branch_tint = Color(str(bd.get("district_tint", "#ffffff")))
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
	_update_store_visual(GameState.get_upgrade_level("convenience_store"))
	_update_garage_visual(GameState.get_upgrade_level("tire_garage"))
	_update_ev_station_visual()


func _update_store_visual(lvl: int) -> void:
	var tier: int = 2 if lvl >= 1 else 1
	facade_sprite.texture = load("res://assets/sprites/buildings/bld_topdown_facade_lv%d_01.png" % tier) as Texture2D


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
	lighting_overlay.modulate.a = clampf(nf * 0.85, 0.0, 0.85)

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
			_update_store_visual(new_level)
		"tire_garage":
			_update_garage_visual(new_level)
		"ev_charger":
			_update_ev_station_visual()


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
		rain_particles.emitting = false


func _on_active_branch_changed(branch_id: String) -> void:
	apply_branch_theme(branch_id)
	var bd: Dictionary = EconomyManager.get_branch_def(branch_id)
	if bd.is_empty():
		return
	var bname: String = Localization.tr_key(str(bd.get("name_key", branch_id)))
	var fx_pos: Vector2 = (camera.position + Vector2(0.0, -56.0)) if is_instance_valid(camera) else Vector2(310.0, 96.0)
	EventBus.floating_text_requested.emit(bname, fx_pos, Color("#ffe066"))


func _build_upgrade_alert_bubbles() -> void:
	var defs: Array[Dictionary] = [
		{"key": "pumps", "pos": Vector2(346.0, 128.0), "phase": 0.0},
		{"key": "tank", "pos": Vector2(210.0, 88.0), "phase": 1.1},
		{"key": "store", "pos": Vector2(276.0, 92.0), "phase": 2.2},
		{"key": "garage", "pos": Vector2(152.0, 98.0), "phase": 3.3},
		{"key": "car_wash", "pos": Vector2(416.0, 94.0), "phase": 4.4},
		{"key": "ev", "pos": Vector2(506.0, 52.0), "phase": 5.5}
	]
	for item: Dictionary in defs:
		var b: UpgradeAlertBubble = UpgradeAlertBubble.new()
		b.setup(item["pos"] as Vector2, float(item["phase"]))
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
	for k: Variant in groups.keys():
		var key_s: String = str(k)
		var bubble: UpgradeAlertBubble = _alert_bubbles.get(key_s, null) as UpgradeAlertBubble
		if bubble == null:
			continue
		var can_upg: bool = false
		for uid_raw: Variant in (groups[k] as Array):
			var q: Dictionary = EconomyManager.get_upgrade_bulk_quote(str(uid_raw), 1)
			if not bool(q.get("is_maxed", true)) and bool(q.get("can_afford", false)):
				can_upg = true
				break
		if key_s == "store" and not can_upg:
			for sid: String in EconomyManager.get_shelf_ids():
				var sd: Dictionary = EconomyManager.get_shelf_def(sid)
				var lvl: int = GameState.get_shelf_level(sid)
				if lvl < int(sd.get("max_level", 25)) and GameState.money >= EconomyManager.get_shelf_next_cost(sid):
					can_upg = true
					break
		bubble.visible = can_upg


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
	if Rect2(292.0, 146.0, 108.0, 64.0).has_point(world_pos):
		AudioManager.play_sfx("click", 0.05)
		UIFeedbackHelper.trigger_haptic(12)
		EventBus.ui_building_tapped.emit("station")
		return
	if Rect2(20.0, 94.0, 172.0, 114.0).has_point(world_pos):
		AudioManager.play_sfx("click", 0.05)
		UIFeedbackHelper.trigger_haptic(12)
		EventBus.ui_building_tapped.emit("parking")
		return
	if Rect2(394.0, 50.0, 162.0, 140.0).has_point(world_pos):
		AudioManager.play_sfx("click", 0.05)
		UIFeedbackHelper.trigger_haptic(12)
		EventBus.ui_building_tapped.emit("car_wash")
		return

	# 3. Tap open ground -> collapse BottomSheet or close popups
	EventBus.ui_scene_tapped.emit()
