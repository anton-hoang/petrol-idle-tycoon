class_name StationView
extends Node2D
## 480x270 High-Angle ~60-Degree Top-Down RPG Gas Station Plaza ("XĂNG ĐẠI GIA").
## Full playable top-down plaza with forest border, parking lot, zebra crosswalk,
## T-shaped station complex (Store + 4-Pump Canopy + Wash/Repair Bay),
## freestanding LED price totem, Y-Sort world, 4-stage day/dusk/night lighting & pooled FX.

const HUD_MONEY_TARGET: Vector2 = Vector2(56.0, 12.0)

var _shake_intensity: float = 0.0
var _shake_remaining: float = 0.0
var _base_pos: Vector2 = Vector2.ZERO

var _coin_pool: Array[CoinFX] = []
var _text_pool: Array[FloatingText] = []
var _active_coins: Array[CoinFX] = []
var _active_texts: Array[FloatingText] = []

@onready var plaza_bg: Sprite2D = $GroundLayer/PlazaBg
@onready var facade_sprite: Sprite2D = $GroundLayer/StationFacade
@onready var ysort_world: Node2D = $YSortWorld
@onready var totem_sprite: Sprite2D = $YSortWorld/PriceTotem
@onready var tank_node: Tank = $YSortWorld/Tank
@onready var pumps_container: Node2D = $YSortWorld/Pumps
@onready var staff_container: Node2D = $YSortWorld/Staff
@onready var pedestrians_container: Node2D = $YSortWorld/Pedestrians
@onready var parking_cars_container: Node2D = $YSortWorld/ParkingCars
@onready var car_wash_container: Node2D = $YSortWorld/CarWashCars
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
	EventBus.coin_burst_requested.connect(_on_coin_burst_requested)
	EventBus.event_started.connect(_on_event_started)
	EventBus.event_ended.connect(_on_event_ended)
	EventBus.active_branch_changed.connect(_on_active_branch_changed)

	refresh_all_visual_upgrades()


func get_pump_nodes() -> Array[Pump]:
	var out: Array[Pump] = []
	for child: Node in pumps_container.get_children():
		if child is Pump:
			out.append(child as Pump)
	return out


func _build_lights() -> void:
	var glow_tex: Texture2D = load("res://assets/sprites/fx/fx_glow_warm_01.png") as Texture2D
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var light_pts: Array[Vector2] = [
		Vector2(236, 152), # Price totem LED glow
		Vector2(276, 134), # Convenience store storefront glow
		Vector2(318, 178), # Pump bay left glow
		Vector2(372, 178), # Pump bay right glow
		Vector2(416, 134), # Car wash bay glow
		Vector2(154, 42),  # Top wooden arch lamp glow
	]
	for lp: Vector2 in light_pts:
		var gl: Sprite2D = Sprite2D.new()
		gl.texture = glow_tex
		gl.material = add_mat
		gl.position = lp
		gl.scale = Vector2(1.45, 1.45)
		lighting_overlay.add_child(gl)


func _setup_fx_pools() -> void:
	for i: int in range(24):
		var c: CoinFX = CoinFX.new()
		c.visible = false
		c.set_process(false)
		c.finished.connect(_on_coin_finished)
		fx_container.add_child(c)
		_coin_pool.append(c)

	for i: int in range(18):
		var ft: FloatingText = FloatingText.new()
		ft.visible = false
		ft.set_process(false)
		ft.finished.connect(_on_text_finished)
		fx_container.add_child(ft)
		_text_pool.append(ft)


func refresh_all_visual_upgrades() -> void:
	_update_roof_visual(maxi(GameState.get_upgrade_level("canopy"), GameState.get_upgrade_level("signage_lights")))
	_update_store_visual(GameState.get_upgrade_level("convenience_store"))


func _update_roof_visual(lvl: int) -> void:
	var tier: int = 3 if lvl >= 6 else (2 if lvl >= 1 else 2)
	canopy_sprite.texture = load("res://assets/sprites/buildings/bld_topdown_roof_lv%d_01.png" % tier) as Texture2D


func _update_store_visual(lvl: int) -> void:
	var tier: int = 2 if lvl >= 1 else 1
	facade_sprite.texture = load("res://assets/sprites/buildings/bld_topdown_facade_lv%d_01.png" % tier) as Texture2D


func _process(delta: float) -> void:
	# 4-stage Day / Noon / Dusk / Night cycle
	GameState.time_manager.advance_cycle(delta)
	var tod: float = GameState.time_manager.time_of_day
	var nf: float = GameState.time_manager.get_night_factor()
	EventBus.day_night_updated.emit(tod, GameState.time_manager.is_night())

	lighting_overlay.visible = nf > 0.12
	lighting_overlay.modulate.a = clampf(nf * 0.85, 0.0, 0.85)

	var ambient_day: Color = Color(1.0, 1.0, 1.0, 1.0)
	var ambient_dusk: Color = Color(0.95, 0.82, 0.72, 1.0)
	var ambient_night: Color = Color(0.60, 0.65, 0.85, 1.0)
	var target_mod: Color = ambient_day.lerp(ambient_dusk, clampf(nf * 2.0, 0.0, 1.0)) if nf < 0.5 else ambient_dusk.lerp(ambient_night, (nf - 0.5) * 2.0)
	if GameState.active_event_id == "rainstorm":
		target_mod = target_mod.lerp(Color(0.72, 0.80, 0.90, 1.0), 0.45)
	elif GameState.active_event_id == "oil_crisis":
		target_mod = target_mod.lerp(Color(1.05, 0.90, 0.80, 1.0), 0.35)
	day_night_modulate.color = target_mod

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
		"canopy", "signage":
			_update_roof_visual(maxi(GameState.get_upgrade_level("canopy"), GameState.get_upgrade_level("signage_lights")))
		"store":
			_update_store_visual(new_level)


func _on_prestige_completed(_earned: int, _total: int) -> void:
	refresh_all_visual_upgrades()


func _on_game_loaded(_ok: bool) -> void:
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
	for i: int in range(n):
		var c: CoinFX = _coin_pool.pop_back() as CoinFX
		c.visible = true
		c.set_process(true)
		c.launch(world_pos, HUD_MONEY_TARGET)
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


func _on_event_started(event_id: String, _dur: float) -> void:
	if event_id == "rainstorm":
		rain_particles.emitting = true


func _on_event_ended(event_id: String) -> void:
	if event_id == "rainstorm":
		rain_particles.emitting = false


func _on_active_branch_changed(branch_id: String) -> void:
	var bd: Dictionary = EconomyManager.get_branch_def(branch_id)
	if bd.is_empty():
		return
	var bname: String = Localization.tr_key(str(bd.get("name_key", branch_id)))
	EventBus.floating_text_requested.emit(bname, Vector2(240.0, 96.0), Color("#ffe066"))
