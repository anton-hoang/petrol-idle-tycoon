class_name Worker
extends Node2D
## 16x32 chibi staff character supporting both generic station roles (Attendant, Cashier,
## Manager, Guard) AND the 5 Named Vietnamese Heroes (Bác Ba, Chị Lan, Anh Tùng, Bé Na, Chú Tư)
## with real-time Stamina bar, tappable Iced Tea bubble, and golden 200% Fever Mode aura!

enum AnimState {
	IDLE,
	WALK,
	PUMP,
	CASH,
	CELEBRATE
}

var role: String = "attendant" # attendant | cashier | manager | guard | hero
var hero_id: String = ""
var hero_sprite_key: String = ""
var uniform_tier: int = 1
var assigned_pump: Pump = null
var home_pos: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO
var patrol_min_x: float = 0.0
var patrol_max_x: float = 0.0
var walk_speed: float = 34.0
var anim_state: AnimState = AnimState.IDLE

var _roster_system: StaffRosterSystem = null
var _celebrate_timer: float = 0.0
var _cash_timer: float = 0.0
var _patrol_timer: float = 2.0
var _anim_timer: float = 0.0
var _frame_idx: int = 0
var _textures: Dictionary = {}

@onready var fever_aura: Sprite2D = $FeverAura
@onready var sprite: Sprite2D = $Sprite2D
@onready var stamina_bg: ColorRect = $StaminaBg
@onready var stamina_fill: ColorRect = $StaminaBg/StaminaFill
@onready var tea_button: TextureButton = $TeaButton


func _ready() -> void:
	fever_aura.texture = load("res://assets/sprites/fx/fx_fever_aura_01.png") as Texture2D
	fever_aura.visible = false
	tea_button.texture_normal = load("res://assets/sprites/fx/fx_tea_bubble_01.png") as Texture2D
	tea_button.visible = false
	tea_button.pressed.connect(_on_tea_button_pressed)
	stamina_bg.visible = false
	if EventBus != null:
		EventBus.cosmetic_updated.connect(func(_cat: String, _sid: String) -> void: _apply_uniform_skin())
	_apply_uniform_skin()


func _apply_uniform_skin() -> void:
	if sprite == null or GameState == null or EconomyManager == null:
		return
	var sid: String = GameState.equipped_uniform_skin
	var def: Dictionary = EconomyManager.get_cosmetic_def(sid)
	sprite.modulate = Color(str(def.get("tint", "#ffffff")))


func setup(worker_role: String, start_pos: Vector2, pump: Pump = null, tier: int = 1) -> void:
	role = worker_role
	hero_id = ""
	hero_sprite_key = ""
	uniform_tier = clampi(tier, 1, 3)
	home_pos = start_pos
	target_pos = start_pos
	position = start_pos
	assigned_pump = pump
	_load_role_textures()
	_apply_texture()


func setup_hero(h_id: String, hero_def: Dictionary, roster_sys: StaffRosterSystem, pump: Pump = null) -> void:
	role = "hero"
	hero_id = h_id
	hero_sprite_key = str(hero_def.get("sprite_key", "bac_ba"))
	_roster_system = roster_sys
	assigned_pump = pump
	var pos_arr: Array = hero_def.get("station_pos", [300, 196]) as Array
	home_pos = Vector2(float(pos_arr[0]), float(pos_arr[1])) if pos_arr.size() >= 2 else Vector2(300, 196)
	patrol_min_x = float(hero_def.get("patrol_min_x", home_pos.x - 16.0))
	patrol_max_x = float(hero_def.get("patrol_max_x", home_pos.x + 16.0))
	target_pos = home_pos
	position = home_pos
	_load_hero_textures()
	_apply_texture()


func trigger_celebrate(duration: float = 0.9) -> void:
	_celebrate_timer = duration
	anim_state = AnimState.CELEBRATE


func trigger_cash_anim(duration: float = 0.7) -> void:
	_cash_timer = duration
	anim_state = AnimState.CASH


func _load_hero_textures() -> void:
	_textures.clear()
	var idle_arr: Array[Texture2D] = _load_frames("char_hero_%s_idle" % hero_sprite_key, 4)
	var walk_arr: Array[Texture2D] = _load_frames("char_hero_%s_walk" % hero_sprite_key, 4)
	_textures["idle"] = idle_arr
	_textures["walk"] = walk_arr if not walk_arr.is_empty() else idle_arr
	_textures["pump"] = idle_arr
	_textures["cash"] = walk_arr if not walk_arr.is_empty() else idle_arr
	_textures["celebrate"] = walk_arr if not walk_arr.is_empty() else idle_arr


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
	var spd_mult: float = 1.0
	if role == "hero" and not hero_id.is_empty():
		spd_mult = _update_hero_stamina_and_fever(delta)

	if _celebrate_timer > 0.0:
		_celebrate_timer -= delta
		anim_state = AnimState.CELEBRATE
		_step_animation(delta * spd_mult, 0.14)
		return
	if _cash_timer > 0.0:
		_cash_timer -= delta
		anim_state = AnimState.CASH
		_step_animation(delta * spd_mult, 0.16)
		return

	match role:
		"attendant":
			_update_attendant(delta, 1.0)
		"hero":
			if hero_id == "staff_bac_ba" and assigned_pump != null:
				_update_attendant(delta, spd_mult)
			elif hero_id == "staff_chi_lan":
				anim_state = AnimState.IDLE
			else:
				_update_patrol(delta * spd_mult, patrol_min_x, patrol_max_x)
		"manager":
			_update_patrol(delta, 198.0, 286.0)
		"guard":
			_update_patrol(delta, 134.0, 182.0)
		_:
			anim_state = AnimState.IDLE

	_step_animation(delta * spd_mult, 0.16)


func _update_hero_stamina_and_fever(_delta: float) -> float:
	var in_fever: bool = GameState.is_hero_in_fever(hero_id)
	var is_thirsty: bool = GameState.is_hero_thirsty(hero_id)
	var stam: float = GameState.get_hero_stamina(hero_id)

	fever_aura.visible = in_fever
	if in_fever:
		var pulse: float = 1.0 + sin(float(Time.get_ticks_msec()) * 0.012) * 0.12
		fever_aura.scale = Vector2(pulse, pulse)
		sprite.modulate = Color(1.08, 1.04, 0.92, 1.0)
	else:
		sprite.modulate = Color.WHITE

	tea_button.visible = is_thirsty
	if is_thirsty:
		tea_button.position.y = -54.0 + sin(float(Time.get_ticks_msec()) * 0.009) * 2.5

	stamina_bg.visible = in_fever or stam < 85.0
	if stamina_bg.visible:
		if in_fever:
			var max_f: float = maxf(1.0, EconomyManager.get_fever_duration_sec())
			stamina_fill.size.x = stamina_bg.size.x * clampf(GameState.get_hero_fever_sec(hero_id) / max_f, 0.0, 1.0)
			stamina_fill.color = Color("#ffe052")
		else:
			stamina_fill.size.x = stamina_bg.size.x * clampf(stam / 100.0, 0.0, 1.0)
			stamina_fill.color = Color("#ff7847") if is_thirsty else Color("#5be082")

	return 1.8 if in_fever else 1.0


func _on_tea_button_pressed() -> void:
	if _roster_system != null and not hero_id.is_empty():
		_roster_system.serve_tea(hero_id, false)
		trigger_celebrate(1.0)


func _update_attendant(delta: float, spd_mult: float) -> void:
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
		position += dir * walk_speed * spd_mult * delta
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
