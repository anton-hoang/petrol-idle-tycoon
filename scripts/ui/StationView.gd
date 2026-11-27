class_name StationView
extends Node2D
## 480x270 3/4 Top-Down Cutaway Diorama ("XĂNG ĐẠI GIA") with Y-Sort depth ordering,
## modular tiled forecourt & road, 4-stage day/dusk/night lighting, and pooled FX.

const HUD_MONEY_TARGET: Vector2 = Vector2(56.0, 12.0)

var _shake_intensity: float = 0.0
var _shake_remaining: float = 0.0
var _parallax_time: float = 0.0
var _base_pos: Vector2 = Vector2.ZERO

var _coin_pool: Array[CoinFX] = []
var _text_pool: Array[FloatingText] = []
var _active_coins: Array[CoinFX] = []
var _active_texts: Array[FloatingText] = []
var _twinkle_stars: Array[ColorRect] = []

@onready var sky_day: Sprite2D = $SkyLayer/SkyDay
@onready var sky_dusk: Sprite2D = $SkyLayer/SkyDusk
@onready var stars_container: Node2D = $SkyLayer/Stars
@onready var hills_sprite: Sprite2D = $BackgroundLayer/HillsSprite
@onready var village_sprite: Sprite2D = $BackgroundLayer/VillageSprite
@onready var pole_sprite: Sprite2D = $BackgroundLayer/PoleSprite
@onready var ground_tiles: Node2D = $GroundLayer/GroundTiles

@onready var ysort_world: Node2D = $YSortWorld
@onready var kiosk_sprite: Sprite2D = $YSortWorld/KioskLeft
@onready var shop_sprite: Sprite2D = $YSortWorld/ShopRight
@onready var office_sprite: Sprite2D = $YSortWorld/OfficeBack
@onready var tank_node: Tank = $YSortWorld/Tank
@onready var pumps_container: Node2D = $YSortWorld/Pumps
@onready var staff_container: Node2D = $YSortWorld/Staff
@onready var vehicles_container: Node2D = $YSortWorld/Vehicles
@onready var tanker_node: TankerTruck = $YSortWorld/TankerTruck

@onready var canopy_sprite: Sprite2D = $CanopyOverlay/CanopySprite
@onready var lighting_overlay: Node2D = $LightingOverlay
@onready var fx_container: Node2D = $FxLayer
@onready var rain_particles: CPUParticles2D = $FxLayer/RainParticles
@onready var day_night_modulate: CanvasModulate = $DayNightModulate


func _ready() -> void:
	_base_pos = position
	_build_tiled_ground_and_scenery()
	_build_stars_and_lights()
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


func _build_tiled_ground_and_scenery() -> void:
	var conc_tiles: Array[Texture2D] = []
	for i: int in range(1, 5):
		conc_tiles.append(load("res://assets/sprites/tiles/tile_concrete_clean_0%d.png" % i) as Texture2D)
	var road_plain: Texture2D = load("res://assets/sprites/tiles/tile_asphalt_road_01.png") as Texture2D
	var road_dash: Texture2D = load("res://assets/sprites/tiles/tile_asphalt_road_02.png") as Texture2D
	var stone_1: Texture2D = load("res://assets/sprites/tiles/tile_stone_wall_01.png") as Texture2D
	var stone_2: Texture2D = load("res://assets/sprites/tiles/tile_stone_wall_02.png") as Texture2D

	# Clean concrete forecourt (y = 134..216)
	for gy: int in range(134, 218, 16):
		for gx: int in range(0, 480, 16):
			var idx: int = 1 if (gy == 182 or gy == 198) else ((gx / 16 + gy / 16 * 5) % 4)
			var sp: Sprite2D = Sprite2D.new()
			sp.texture = conc_tiles[idx]
			sp.centered = false
			sp.position = Vector2(float(gx), float(gy))
			ground_tiles.add_child(sp)

	# Full-bleed asphalt road (y = 216..272) + mossy stone retaining wall segments
	for gx: int in range(0, 480, 16):
		for row_idx: int in range(4):
			var r_sp: Sprite2D = Sprite2D.new()
			r_sp.texture = road_dash if (row_idx == 1 and (gx / 16) % 2 == 0) else road_plain
			r_sp.centered = false
			r_sp.position = Vector2(float(gx), float(216 + row_idx * 16))
			ground_tiles.add_child(r_sp)

		if gx < 170 or gx > 320:
			var w_sp: Sprite2D = Sprite2D.new()
			w_sp.texture = stone_1 if (gx / 16) % 2 == 0 else stone_2
			w_sp.centered = false
			w_sp.position = Vector2(float(gx), 122.0)
			ground_tiles.add_child(w_sp)

	rain_particles.texture = load("res://assets/sprites/fx/fx_rain_0.png") as Texture2D
	rain_particles.emitting = false


func _build_stars_and_lights() -> void:
	# Twinkling 3px pixel cross stars in upper sky (visible at dusk & night)
	var star_positions: Array[Vector2] = [
		Vector2(28, 10), Vector2(74, 18), Vector2(146, 8), Vector2(212, 16),
		Vector2(284, 10), Vector2(342, 18), Vector2(416, 12), Vector2(458, 22)
	]
	for pos: Vector2 in star_positions:
		var st: ColorRect = ColorRect.new()
		st.size = Vector2(2.0, 2.0)
		st.position = pos
		st.color = Color("#fff6bd")
		stars_container.add_child(st)
		_twinkle_stars.append(st)

	# Additive warm amber glows around canopy lights & street lamps
	var glow_tex: Texture2D = load("res://assets/sprites/fx/fx_glow_warm_01.png") as Texture2D
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var light_pts: Array[Vector2] = [
		Vector2(178, 104), Vector2(228, 104), Vector2(278, 104),
		Vector2(304, 104), Vector2(240, 68), Vector2(390, 126)
	]
	for lp: Vector2 in light_pts:
		var gl: Sprite2D = Sprite2D.new()
		gl.texture = glow_tex
		gl.material = add_mat
		gl.position = lp
		gl.scale = Vector2(1.4, 1.4)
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
	_update_canopy_visual(GameState.get_upgrade_level("canopy"))
	_update_store_visual(GameState.get_upgrade_level("convenience_store"))


func _update_canopy_visual(lvl: int) -> void:
	var tier: int = 2
	if lvl <= 0:
		tier = 2 # Show signature "XĂNG ĐẠI GIA" canopy right away, upgrades to LED tier 3!
	elif lvl >= 6:
		tier = 3
	canopy_sprite.visible = true
	canopy_sprite.texture = load("res://assets/sprites/buildings/bld_canopy_lv%d_01.png" % tier) as Texture2D


func _update_store_visual(lvl: int) -> void:
	var tier: int = 2 if lvl >= 6 else 1
	shop_sprite.visible = true
	shop_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0) if lvl >= 1 else Color(0.88, 0.90, 0.94, 0.92)
	shop_sprite.texture = load("res://assets/sprites/buildings/bld_shop_right_lv%d_01.png" % tier) as Texture2D


func _process(delta: float) -> void:
	_parallax_time += delta
	hills_sprite.position.x = roundf(sin(_parallax_time * 0.12) * 3.0)

	# 4-stage Day / Noon / Dusk / Night cycle
	GameState.time_manager.advance_cycle(delta)
	var tod: float = GameState.time_manager.time_of_day
	var nf: float = GameState.time_manager.get_night_factor()
	EventBus.day_night_updated.emit(tod, GameState.time_manager.is_night())

	# Crossfade bright overcast daytime sky -> Bayer-dithered twilight/night sky
	sky_dusk.modulate.a = clampf(nf * 1.15, 0.0, 1.0)
	stars_container.visible = nf > 0.25
	if stars_container.visible:
		for idx: int in range(_twinkle_stars.size()):
			var s: ColorRect = _twinkle_stars[idx]
			s.modulate.a = nf * (0.45 + 0.55 * absf(sin(_parallax_time * 2.2 + float(idx) * 1.3)))

	# Warm lighting overlay ramps smoothly into dusk/night
	lighting_overlay.visible = nf > 0.12
	lighting_overlay.modulate.a = clampf(nf * 0.85, 0.0, 0.85)

	# Ambient CanvasModulate tint
	var ambient_day: Color = Color(1.0, 1.0, 1.0, 1.0)
	var ambient_dusk: Color = Color(0.95, 0.82, 0.74, 1.0)
	var ambient_night: Color = Color(0.62, 0.66, 0.86, 1.0)
	var target_mod: Color = ambient_day.lerp(ambient_dusk, clampf(nf * 2.0, 0.0, 1.0)) if nf < 0.5 else ambient_dusk.lerp(ambient_night, (nf - 0.5) * 2.0)
	if GameState.active_event_id == "rainstorm":
		target_mod = target_mod.lerp(Color(0.72, 0.80, 0.90, 1.0), 0.45)
	elif GameState.active_event_id == "oil_crisis":
		target_mod = target_mod.lerp(Color(1.05, 0.90, 0.80, 1.0), 0.35)
	day_night_modulate.color = target_mod

	# Screen shake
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
			_update_canopy_visual(maxi(GameState.get_upgrade_level("canopy"), GameState.get_upgrade_level("signage_lights")))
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
