class_name Worker
extends Node2D
## Pixel-art 16x24 staff character with idle, walk, pump, and celebrate animations.

enum AnimState {
	IDLE,
	WALK,
	PUMP,
	CELEBRATE
}

var role: String = "attendant" # attendant | cashier | manager
var assigned_pump: Pump = null
var home_pos: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO
var walk_speed: float = 28.0
var anim_state: AnimState = AnimState.IDLE

var _celebrate_timer: float = 0.0
var _patrol_timer: float = 2.0
var _anim_timer: float = 0.0
var _frame_idx: int = 0
var _textures: Dictionary = {} # state_name -> Array[Texture2D]

@onready var sprite: Sprite2D = $Sprite2D


func setup(worker_role: String, start_pos: Vector2, pump: Pump = null) -> void:
	role = worker_role
	home_pos = start_pos
	target_pos = start_pos
	position = start_pos
	assigned_pump = pump
	_load_role_textures()
	_apply_texture()


func trigger_celebrate(duration: float = 0.9) -> void:
	_celebrate_timer = duration
	anim_state = AnimState.CELEBRATE


func _load_role_textures() -> void:
	_textures.clear()
	match role:
		"attendant":
			_textures["idle"] = _load_frames("char_attendant_idle", 1)
			_textures["walk"] = _load_frames("char_attendant_walk", 2)
			_textures["pump"] = _load_frames("char_attendant_pump", 2)
			_textures["celebrate"] = _load_frames("char_attendant_celebrate", 2)
		"cashier":
			_textures["idle"] = _load_frames("char_cashier_idle", 1)
			_textures["walk"] = _load_frames("char_cashier_idle", 1)
			_textures["pump"] = _load_frames("char_cashier_idle", 1)
			_textures["celebrate"] = _load_frames("char_cashier_celebrate", 1)
		"manager":
			_textures["idle"] = _load_frames("char_manager_idle", 1)
			_textures["walk"] = _load_frames("char_manager_walk", 2)
			_textures["pump"] = _load_frames("char_manager_idle", 1)
			_textures["celebrate"] = _load_frames("char_manager_idle", 1)


func _load_frames(prefix: String, count: int) -> Array[Texture2D]:
	var arr: Array[Texture2D] = []
	for i: int in range(count):
		var t: Texture2D = load("res://assets/sprites/characters/%s_%d.png" % [prefix, i]) as Texture2D
		if t != null:
			arr.append(t)
	return arr


func _process(delta: float) -> void:
	if _celebrate_timer > 0.0:
		_celebrate_timer -= delta
		anim_state = AnimState.CELEBRATE
		_step_animation(delta, 0.18)
		return

	match role:
		"attendant":
			_update_attendant(delta)
		"manager":
			_update_manager(delta)
		_:
			anim_state = AnimState.IDLE

	_step_animation(delta, 0.20)


func _update_attendant(delta: float) -> void:
	if assigned_pump == null or not assigned_pump.is_unlocked:
		anim_state = AnimState.IDLE
		return
	if assigned_pump.is_pumping:
		target_pos = Vector2(assigned_pump.position.x - 10.0, assigned_pump.position.y + 4.0)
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


func _update_manager(delta: float) -> void:
	var dist: float = position.distance_to(target_pos)
	if dist > 1.5:
		var dir: Vector2 = (target_pos - position).normalized()
		position += dir * (walk_speed * 0.75) * delta
		sprite.flip_h = dir.x < 0.0
		anim_state = AnimState.WALK
	else:
		anim_state = AnimState.IDLE
		_patrol_timer -= delta
		if _patrol_timer <= 0.0:
			_patrol_timer = randf_range(2.2, 4.5)
			target_pos = Vector2(randf_range(160.0, 320.0), home_pos.y)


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
		AnimState.CELEBRATE:
			key = "celebrate"
	var frames: Array = _textures.get(key, []) as Array
	if frames.is_empty():
		return
	var tex: Texture2D = frames[_frame_idx % frames.size()] as Texture2D
	if sprite != null and tex != null:
		sprite.texture = tex
