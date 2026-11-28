class_name Pump
extends Node2D
## Individual fuel pump bay on the station diorama.
## Supports automated attendant fueling, manual tap-to-speed-up, digital liter readout,
## night lighting, fuel drop particles, and uncollected cash bag when Cashier == 0.

@export var pump_index: int = 0

var is_unlocked: bool = false
var assigned_vehicle: Node = null
var has_attendant: bool = false
var is_pumping: bool = false
var pump_progress: float = 0.0
var pump_duration: float = 1.5
var target_liters: float = 0.0
var current_liters_dispensed: float = 0.0

var pending_cash_amount: float = 0.0
var pending_cash_timer: float = 0.0

var _tex_idle: Texture2D = null
var _tex_active: Texture2D = null
var _tex_lamp: Texture2D = null
var _tex_cash_bag: Texture2D = null
var _tex_drop: Texture2D = null
var _current_tier: int = 1

@onready var sprite: Sprite2D = $Sprite2D
@onready var lamp_glow: Sprite2D = $LampGlow
@onready var meter_label: Label = $MeterLabel
@onready var progress_bg: ColorRect = $ProgressBg
@onready var progress_fill: ColorRect = $ProgressBg/ProgressFill
@onready var cash_button: TextureButton = $CashButton
@onready var tap_button: Button = $TapButton
@onready var fuel_particles: CPUParticles2D = $FuelParticles


func _ready() -> void:
	_load_tier_textures()
	_tex_lamp = load("res://assets/sprites/fx/fx_glow_warm_01.png") as Texture2D
	_tex_cash_bag = load("res://assets/sprites/fx/fx_cash_bag_0.png") as Texture2D
	_tex_drop = load("res://assets/sprites/fx/fx_drop_0.png") as Texture2D

	sprite.texture = _tex_idle
	lamp_glow.texture = _tex_lamp
	lamp_glow.visible = false
	cash_button.texture_normal = _tex_cash_bag
	cash_button.visible = false
	cash_button.pressed.connect(_on_cash_button_pressed)
	tap_button.pressed.connect(_on_tap_pump_pressed)

	fuel_particles.texture = _tex_drop
	fuel_particles.emitting = false
	progress_bg.visible = false
	meter_label.text = ""

	EventBus.day_night_updated.connect(_on_day_night_updated)
	EventBus.upgrade_purchased.connect(_on_upgrade_changed)
	EventBus.game_loaded.connect(func(_ok: bool) -> void: _load_tier_textures(false))
	EventBus.prestige_completed.connect(func(_e: int, _t: int) -> void: _load_tier_textures(false))


func _load_tier_textures(animate_bounce: bool = false) -> void:
	var spd_lvl: int = GameState.get_upgrade_level("pump_speed") if GameState != null else 0
	var tier: int = EconomyManager.get_visual_tier(spd_lvl) if EconomyManager != null else (3 if spd_lvl >= 16 else (2 if spd_lvl >= 6 else 1))
	var evolved: bool = animate_bounce and tier > _current_tier and is_unlocked
	_current_tier = tier
	_tex_idle = load("res://assets/sprites/buildings/bld_td_pump_lv%d_idle_01.png" % tier) as Texture2D
	_tex_active = load("res://assets/sprites/buildings/bld_td_pump_lv%d_active_01.png" % tier) as Texture2D
	if sprite != null:
		sprite.texture = _tex_active if is_pumping else _tex_idle
		if evolved:
			var tw: Tween = create_tween()
			sprite.scale = Vector2(1.25, 0.78)
			tw.tween_property(sprite, "scale", Vector2(0.92, 1.15), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(sprite, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _on_upgrade_changed(uid: String, _lvl: int, _added: int, _cost: float) -> void:
	if uid == "pump_speed":
		_load_tier_textures(true)


func set_unlocked(unlocked: bool) -> void:
	is_unlocked = unlocked
	visible = unlocked


func is_free() -> bool:
	return is_unlocked and assigned_vehicle == null


func reserve_for_vehicle(vehicle: Node) -> void:
	assigned_vehicle = vehicle


func start_pumping(vehicle: Node, liters: float, duration: float) -> void:
	assigned_vehicle = vehicle
	target_liters = liters
	pump_duration = maxf(0.25, duration)
	pump_progress = 0.0
	current_liters_dispensed = 0.0
	is_pumping = true
	sprite.texture = _tex_active
	progress_bg.visible = true
	fuel_particles.emitting = true
	AudioManager.play_sfx("pump", 0.1)


func cancel_pumping() -> void:
	is_pumping = false
	assigned_vehicle = null
	sprite.texture = _tex_idle
	progress_bg.visible = false
	fuel_particles.emitting = false
	meter_label.text = ""


func _process(delta: float) -> void:
	if not is_unlocked:
		return

	# Handle pending uncollected cash (when Cashier == 0)
	if pending_cash_amount > 0.0:
		if GameState.has_cashier():
			_collect_pending_cash(1.0)
		else:
			pending_cash_timer -= delta
			cash_button.position.y = -24.0 + sin(float(Time.get_ticks_msec()) * 0.008) * 2.0
			if pending_cash_timer <= 0.0:
				var auto_ratio: float = float(EconomyManager.economy_config.get("uncollected_cash_auto_ratio", 0.75))
				_collect_pending_cash(auto_ratio)

	if not is_pumping:
		return

	if not is_instance_valid(assigned_vehicle):
		cancel_pumping()
		return

	# Check fuel availability
	if GameState.fuel_liters <= 0.001:
		fuel_particles.emitting = false
		return
	fuel_particles.emitting = true

	var step_ratio: float = delta / pump_duration
	var liters_step: float = target_liters * minf(step_ratio, 1.0 - pump_progress)
	if not GameState.consume_fuel(liters_step):
		fuel_particles.emitting = false
		return

	pump_progress = minf(1.0, pump_progress + step_ratio)
	current_liters_dispensed = target_liters * pump_progress
	progress_fill.size.x = progress_bg.size.x * pump_progress
	meter_label.text = "%.1fL" % current_liters_dispensed

	if pump_progress >= 1.0:
		_finish_pumping()


func _finish_pumping() -> void:
	var finished_veh: Node = assigned_vehicle
	is_pumping = false
	assigned_vehicle = null
	sprite.texture = _tex_idle
	progress_bg.visible = false
	fuel_particles.emitting = false
	meter_label.text = ""

	if is_instance_valid(finished_veh) and finished_veh.has_method("on_fueling_complete"):
		var earnings: float = float(finished_veh.call("on_fueling_complete"))
		if GameState.has_cashier():
			_grant_cash(earnings)
		else:
			pending_cash_amount += earnings
			pending_cash_timer = float(EconomyManager.economy_config.get("uncollected_cash_auto_timeout_sec", 10.0))
			cash_button.visible = true
			EventBus.cash_ready_to_collect.emit(pump_index, pending_cash_amount, global_position)


func _on_tap_pump_pressed() -> void:
	if is_pumping and GameState.fuel_liters > 0.001:
		var boost: float = float(EconomyManager.economy_config.get("manual_tap_pump_boost", 0.35))
		var liters_step: float = target_liters * minf(boost, 1.0 - pump_progress)
		if GameState.consume_fuel(liters_step):
			pump_progress = minf(1.0, pump_progress + boost)
			current_liters_dispensed = target_liters * pump_progress
			progress_fill.size.x = progress_bg.size.x * pump_progress
			meter_label.text = "%.1fL" % current_liters_dispensed
			AudioManager.play_sfx("click", 0.12)
			if pump_progress >= 1.0:
				_finish_pumping()
	elif pending_cash_amount > 0.0:
		_collect_pending_cash(1.0)


func _on_cash_button_pressed() -> void:
	if pending_cash_amount > 0.0:
		_collect_pending_cash(1.0)


func _collect_pending_cash(ratio: float) -> void:
	var amount: float = pending_cash_amount * ratio
	pending_cash_amount = 0.0
	pending_cash_timer = 0.0
	cash_button.visible = false
	_grant_cash(amount)


func _grant_cash(amount: float) -> void:
	if amount <= 0.0:
		return
	var pos: Vector2 = global_position + Vector2(0.0, -14.0)
	GameState.add_money(amount, pos, "fuel", true)
	EventBus.cash_collected.emit(amount, pos)
	EventBus.coin_burst_requested.emit(pos, 3)
	EventBus.floating_text_requested.emit("+" + NumberFormatter.format_currency(amount), pos, Color(1.0, 0.92, 0.35))
	AudioManager.play_sfx("coin", 0.08)


func _on_day_night_updated(_time_of_day: float, _is_night: bool) -> void:
	if not is_unlocked:
		return
	var nf: float = GameState.time_manager.get_night_factor()
	lamp_glow.visible = nf > 0.15
	var tier_boost: float = 1.18 if _current_tier >= 3 else 0.90
	lamp_glow.modulate.a = clampf(nf * tier_boost, 0.0, 1.0)
