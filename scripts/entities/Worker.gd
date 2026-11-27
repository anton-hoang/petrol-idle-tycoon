class_name Worker
extends Node2D
## 16x32 chibi staff character (Attendant with 3 uniform tiers, Cashier, Manager, Security Guard)
## with 4-frame idle/walk/pump/cash/celebrate animations and ground pivot for Y-Sort.

enum AnimState {
	IDLE,
	WALK,
	PUMP,
	CASH,
	CELEBRATE
}

var role: String = "attendant" # attendant | cashier | manager | guard
var uniform_tier: int = 1      # 1..3 for attendants
var assigned_pump: Pump = null
var home_pos: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO
var walk_speed: float = 34.0
var anim_state: AnimState = AnimState.IDLE

var _celebrate_timer: float = 0.0
var _cash_timer: float = 0.0
var _patrol_timer: float = 2.0
var _anim_timer: float = 0.0
var _frame_idx: int = 0
var _textures: Dictionary = {}

@onready var sprite: Sprite2D = $Sprite2D


func setup(worker_role: String, start_pos: Vector2, pump: Pump = null, tier: int = 1) -> void:
	role = worker_role
	uniform_tier = clampi(tier, 1, 3)
	home_pos = start_pos
	target_pos = start_pos
	position = start_pos
	assigned_pump = pump
	_load_role_textures()
	_apply_texture()


func trigger_celebrate(duration: float = 0.9) -> void:
	_celebrate_timer = duration
	anim_state = AnimState.CELEBRATE


func trigger_cash_anim(duration: float = 0.7) -> void:
	_cash_timer = duration
	anim_state = AnimState.CASH


func _load_role_textures() -> void:
	_textures.clear()
	match role:
		"attendant":
			var t_str: String = "lv%d" % uniform_tier
			_textures["idle"] = _load_frames("char_attendant_%s_idle" % t_str, 4)
			_textures["walk"] = _load_frames("char_attendant_%s_walk" % t_str, 4)
			_textures["pump"] = _load_frames("char_attendant_%s_pump" % t_str, 4)
			_textures["cash"] = _load_frames("char_attendant_%s_cash" % t_str, 4)
			_textures["celebrate"] = _load_frames("char_attendant_%s_celebrate" % t_str, 4)
		"cashier":
			_textures["idle"] = _load_frames("char_cashier_idle", 4)
			_textures["walk"] = _load_frames("char_cashier_idle", 4)
			_textures["pump"] = _load_frames("char_cashier_idle", 4)
			_textures["cash"] = _load_frames("char_cashier_celebrate", 4)
			_textures["celebrate"] = _load_frames("char_cashier_celebrate", 4)
		"manager":
			_textures["idle"] = _load_frames("char_manager_idle", 4)
			_textures["walk"] = _load_frames("char_manager_walk", 4)
			_textures["pump"] = _load_frames("char_manager_idle", 4)
			_textures["cash"] = _load_frames("char_manager_idle", 4)
			_textures["celebrate"] = _load_frames("char_manager_idle", 4)
		"guard":
			_textures["idle"] = _load_frames("char_guard_idle", 4)
			_textures["walk"] = _load_frames("char_guard_walk", 4)
			_textures["pump"] = _load_frames("char_guard_idle", 4)
			_textures["cash"] = _load_frames("char_guard_idle", 4)
			_textures["celebrate"] = _load_frames("char_guard_idle", 4)


func _load_frames(prefix: String, count: int) -> Array[Texture2D]:
	var arr: Array[Texture2D] = []
	for i: int in range(1, count + 1):
		var path: String = "res://assets/sprites/characters/%s_0%d.png" % [prefix, i]
		if ResourceLoader.exists(path):
			arr.append(load(path) as Texture2D)
	return arr


func _process(delta: float) -> void:
	if _celebrate_timer > 0.0:
		_celebrate_timer -= delta
		anim_state = AnimState.CELEBRATE
		_step_animation(delta, 0.14)
		return
	if _cash_timer > 0.0:
		_cash_timer -= delta
		anim_state = AnimState.CASH
		_step_animation(delta, 0.16)
		return

	match role:
		"attendant":
			_update_attendant(delta)
		"manager":
			_update_patrol(delta, 198.0, 286.0)
		"guard":
			_update_patrol(delta, 134.0, 182.0)
		_:
			anim_state = AnimState.IDLE

	_step_animation(delta, 0.16)


func _update_attendant(delta: float) -> void:
	if assigned_pump == null or not assigned_pump.is_unlocked:
		anim_state = AnimState.IDLE
		return
	if assigned_pump.is_pumping:
		target_pos = Vector2(assigned_pump.position.x - 13.0, assigned_pump.position.y + 4.0)
	else:
		target_pos = home_pos

	var dist: float = position.distance_to(target_pos)
	if dist > 1.5:
		var dir: Vector2 = (target_pos - position).normalized()
		position += dir * walk_speed * delta
		sprite.flip_h = dir.x < 0.0
		anim_state = AnimState.WALK
	else:
		position = target_pos
		sprite.flip_h = false
		anim_state = AnimState.PUMP if assigned_pump.is_pumping else AnimState.IDLE


func _update_patrol(delta: float, min_x: float, max_x: float) -> void:
	var dist: float = position.distance_to(target_pos)
	if dist > 1.5:
		var dir: Vector2 = (target_pos - position).normalized()
		position += dir * (walk_speed * 0.72) * delta
		sprite.flip_h = dir.x < 0.0
		anim_state = AnimState.WALK
	else:
		anim_state = AnimState.IDLE
		_patrol_timer -= delta
		if _patrol_timer <= 0.0:
			_patrol_timer = randf_range(2.2, 4.8)
			target_pos = Vector2(randf_range(min_x, max_x), home_pos.y)


func _step_animation(delta: float, interval: float) -> void:
	_anim_timer += delta
	if _anim_timer >= interval:
		_anim_timer = 0.0
		_frame_idx += 1
	_apply_texture()


func _apply_texture() -> void:
	var key: String = "idle"
	match anim_state:
		AnimState.WALK:
			key = "walk"
		AnimState.PUMP:
			key = "pump"
		AnimState.CASH:
			key = "cash"
		AnimState.CELEBRATE:
			key = "celebrate"
	var frames: Array = _textures.get(key, []) as Array
	if frames.is_empty():
		return
	var tex: Texture2D = frames[_frame_idx % frames.size()] as Texture2D
	if sprite != null and tex != null:
		sprite.texture = tex
