class_name StationView
extends Node2D
## 320x180 side-view cutaway diorama of the gas station.
## Handles 3-layer parallax scenery, visual upgrade hooks, day/night lighting,
## screen shake, weather VFX, and pooled coin/text juice.

const HUD_MONEY_TARGET: Vector2 = Vector2(40.0, 10.0)

var _shake_intensity: float = 0.0
var _shake_remaining: float = 0.0
var _parallax_time: float = 0.0
var _base_pos: Vector2 = Vector2.ZERO

var _coin_pool: Array[CoinFX] = []
var _text_pool: Array[FloatingText] = []
var _active_coins: Array[CoinFX] = []
var _active_texts: Array[FloatingText] = []

@onready var sky_rect: ColorRect = $FarLayer/SkyRect
@onready var sun_moon: ColorRect = $FarLayer/SunMoon
@onready var mountains: Node2D = $FarLayer/Mountains
@onready var paddies: Node2D = $FarLayer/Paddies
@onready var canopy_sprite: Sprite2D = $MidLayer/CanopySprite
@onready var sign_sprite: Sprite2D = $MidLayer/SignSprite
@onready var store_sprite: Sprite2D = $MidLayer/StoreSprite
@onready var tank_node: Tank = $MidLayer/Tank
@onready var pumps_container: Node2D = $MidLayer/Pumps
@onready var staff_container: Node2D = $MidLayer/Staff
@onready var vehicles_container: Node2D = $FrontLayer/Vehicles
@onready var tanker_node: TankerTruck = $FrontLayer/TankerTruck
@onready var fx_container: Node2D = $FxLayer
@onready var rain_particles: CPUParticles2D = $FxLayer/RainParticles
@onready var day_night_modulate: CanvasModulate = $DayNightModulate


func _ready() -> void:
	_base_pos = position
	_setup_scenery_textures()
	_setup_fx_pools()

	EventBus.visual_upgrade_changed.connect(_on_visual_upgrade_changed)
	EventBus.prestige_completed.connect(_on_prestige_completed)
	EventBus.game_loaded.connect(_on_game_loaded)
	EventBus.screen_shake_requested.connect(_on_screen_shake_requested)
	EventBus.floating_text_requested.connect(_on_floating_text_requested)
	EventBus.coin_burst_requested.connect(_on_coin_burst_requested)
	EventBus.event_started.connect(_on_event_started)
	EventBus.event_ended.connect(_on_event_ended)

	refresh_all_visual_upgrades()


func get_pump_nodes() -> Array[Pump]:
	var out: Array[Pump] = []
	for child: Node in pumps_container.get_children():
		if child is Pump:
			out.append(child as Pump)
	return out


func _setup_scenery_textures() -> void:
	var mtn_tex: Texture2D = load("res://assets/sprites/buildings/bld_mountain_0.png") as Texture2D
	for i: int in range(3):
		var sp: Sprite2D = Sprite2D.new()
		sp.texture = mtn_tex
		sp.centered = false
		sp.position = Vector2(float(i * 160), 38.0)
		mountains.add_child(sp)

	var paddy_tex: Texture2D = load("res://assets/sprites/buildings/bld_paddy_strip_0.png") as Texture2D
	for i: int in range(3):
		var sp: Sprite2D = Sprite2D.new()
		sp.texture = paddy_tex
		sp.centered = false
		sp.position = Vector2(float(i * 160), 76.0)
		paddies.add_child(sp)

	var palm_tex: Texture2D = load("res://assets/sprites/buildings/bld_tree_coconut_0.png") as Texture2D
	for px: float in [14.0, 90.0, 250.0, 304.0]:
		var tree: Sprite2D = Sprite2D.new()
		tree.texture = palm_tex
		tree.position = Vector2(px, 76.0)
		paddies.add_child(tree)

	var road_tex: Texture2D = load("res://assets/sprites/buildings/bld_tile_road_0.png") as Texture2D
	var road_holder: Node2D = $FrontLayer/RoadTiles
	for rx: int in range(0, 336, 16):
		var r1: Sprite2D = Sprite2D.new()
		r1.texture = road_tex
		r1.centered = false
		r1.position = Vector2(float(rx), 122.0)
		road_holder.add_child(r1)
		var r2: Sprite2D = Sprite2D.new()
		r2.texture = road_tex
		r2.centered = false
		r2.position = Vector2(float(rx), 138.0)
		road_holder.add_child(r2)

	rain_particles.texture = load("res://assets/sprites/fx/fx_rain_0.png") as Texture2D
	rain_particles.emitting = false


func _setup_fx_pools() -> void:
	for i: int in range(20):
		var c: CoinFX = CoinFX.new()
		c.visible = false
		c.set_process(false)
		c.finished.connect(_on_coin_finished)
		fx_container.add_child(c)
		_coin_pool.append(c)

	for i: int in range(16):
		var ft: FloatingText = FloatingText.new()
		ft.visible = false
		ft.set_process(false)
		ft.finished.connect(_on_text_finished)
		fx_container.add_child(ft)
		_text_pool.append(ft)


func refresh_all_visual_upgrades() -> void:
	_update_canopy_visual(GameState.get_upgrade_level("canopy"))
	_update_sign_visual(GameState.get_upgrade_level("signage_lights"))
	_update_store_visual(GameState.get_upgrade_level("convenience_store"))


func _update_canopy_visual(lvl: int) -> void:
	if lvl <= 0:
		canopy_sprite.visible = false
		return
	canopy_sprite.visible = true
	var tier: int = 0
	if lvl >= 10:
		tier = 2
	elif lvl >= 4:
		tier = 1
	canopy_sprite.texture = load("res://assets/sprites/buildings/bld_canopy_%d.png" % tier) as Texture2D


func _update_sign_visual(lvl: int) -> void:
	var tier: int = 0
	if lvl >= 10:
		tier = 2
	elif lvl >= 3:
		tier = 1
	sign_sprite.texture = load("res://assets/sprites/buildings/bld_sign_%d.png" % tier) as Texture2D


func _update_store_visual(lvl: int) -> void:
	if lvl <= 0:
		store_sprite.visible = false
		return
	store_sprite.visible = true
	var tier: int = 1 if lvl >= 10 else 0
	store_sprite.texture = load("res://assets/sprites/buildings/bld_store_%d.png" % tier) as Texture2D


func _process(delta: float) -> void:
	# Subtle gentle breeze/parallax drift on far mountains & clouds
	_parallax_time += delta
	mountains.position.x = roundf(sin(_parallax_time * 0.15) * 4.0) - 8.0
	paddies.position.x = roundf(sin(_parallax_time * 0.25) * 1.5) - 4.0

	# Day / Night cycle update
	GameState.time_manager.advance_cycle(delta)
	var tod: float = GameState.time_manager.time_of_day
	var nf: float = GameState.time_manager.get_night_factor()
	EventBus.day_night_updated.emit(tod, GameState.time_manager.is_night())

	var day_sky: Color = Color("#5b9bd5")
	var dusk_sky: Color = Color("#d98b54")
	var night_sky: Color = Color("#161d33")
	if nf < 0.5:
		sky_rect.color = day_sky.lerp(dusk_sky, nf * 2.0)
	else:
		sky_rect.color = dusk_sky.lerp(night_sky, (nf - 0.5) * 2.0)

	# Sun/moon arc across sky
	var angle: float = tod * TAU
	sun_moon.position = Vector2(160.0 + cos(angle) * 120.0, 56.0 - sin(angle) * 32.0)
	sun_moon.color = Color("#f5f0dc") if nf > 0.5 else Color("#ffeb85")

	# Smooth ambient tint
	var ambient_day: Color = Color(1.0, 1.0, 1.0, 1.0)
	var ambient_night: Color = Color(0.58, 0.65, 0.85, 1.0)
	if GameState.active_event_id == "oil_crisis":
		ambient_day = Color(1.05, 0.92, 0.84, 1.0)
	elif GameState.active_event_id == "rainstorm":
		ambient_day = Color(0.76, 0.82, 0.90, 1.0)
	day_night_modulate.color = ambient_day.lerp(ambient_night, nf)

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
		"canopy":
			_update_canopy_visual(new_level)
		"signage":
			_update_sign_visual(new_level)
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
