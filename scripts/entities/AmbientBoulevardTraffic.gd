class_name AmbientBoulevardTraffic
extends Node2D
## Two-way ambient passing traffic cruising along the main boulevard
## (Eastbound y=262, Westbound y=294) without stopping at the station,
## complete with warm additive headlight cones and red taillights at dusk/night!

const EAST_LANE_Y: float = 264.0
const WEST_LANE_Y: float = 296.0
const LEFT_BOUND_X: float = -174.0
const RIGHT_BOUND_X: float = 742.0
const MAX_PASSING_CARS: int = 4

const CAR_SPRITE_DEFS: Array[Dictionary] = [
	{"prefix": "vehicle_citybus", "h": 36.0, "w": 86.0, "spd": 64.0, "frames": 2},
	{"prefix": "vehicle_bicycle", "h": 20.0, "w": 30.0, "spd": 42.0, "frames": 2},
	{"prefix": "vehicle_taxi", "h": 28.0, "w": 54.0, "spd": 88.0, "frames": 4},
	{"prefix": "vehicle_motorbike", "h": 22.0, "w": 32.0, "spd": 96.0, "frames": 4},
	{"prefix": "vehicle_truck", "h": 36.0, "w": 80.0, "spd": 72.0, "frames": 4},
	{"prefix": "vehicle_threewheeler", "h": 26.0, "w": 44.0, "spd": 78.0, "frames": 4}
]

var _cars: Array[Dictionary] = []
var _spawn_timer: float = 0.8
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _add_mat: CanvasItemMaterial = null


func _ready() -> void:
	_rng.randomize()
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	z_index = 1
	# Seed 1 westbound + 1 eastbound passing vehicle immediately so boulevard feels alive
	call_deferred("_seed_initial_traffic")


func _seed_initial_traffic() -> void:
	spawn_passing_car(-1, 470.0)
	spawn_passing_car(1, 210.0)


func spawn_passing_car(dir_override: int = 0, start_x_override: float = NAN) -> bool:
	if _cars.size() >= MAX_PASSING_CARS:
		return false
	var dir: int = dir_override if dir_override != 0 else (-1 if _rng.randf() < 0.62 else 1)
	var lane_y: float = EAST_LANE_Y if dir > 0 else WEST_LANE_Y
	var start_x: float = start_x_override if not is_nan(start_x_override) else (LEFT_BOUND_X if dir > 0 else RIGHT_BOUND_X)

	# Keep safe spacing from existing passing cars in the same lane
	for c: Dictionary in _cars:
		if int(c["dir"]) == dir:
			var n_exist: Node2D = c["root"] as Node2D
			if is_instance_valid(n_exist) and absf(n_exist.position.x - start_x) < 150.0:
				return false

	var cdef: Dictionary = CAR_SPRITE_DEFS[_rng.randi() % CAR_SPRITE_DEFS.size()]
	var prefix: String = str(cdef["prefix"])
	var frames: Array[Texture2D] = []
	for i: int in range(1, 5):
		var p: String = "res://assets/sprites/vehicles/%s_run_0%d.png" % [prefix, i]
		if ResourceLoader.exists(p):
			frames.append(load(p) as Texture2D)
	if frames.is_empty():
		return false

	var car_root: Node2D = Node2D.new()
	car_root.position = Vector2(start_x, lane_y + _rng.randf_range(-2.0, 2.0))
	add_child(car_root)

	var sp: Sprite2D = Sprite2D.new()
	sp.texture = frames[0]
	var h_px: float = float(cdef["h"])
	var w_px: float = float(cdef["w"])
	sp.position = Vector2(0.0, -h_px * 0.5 + 2.0)
	sp.flip_h = dir < 0
	car_root.add_child(sp)

	# Warm golden night headlight cone + red taillight glow (additive)
	var beam: Polygon2D = Polygon2D.new()
	beam.material = _add_mat
	beam.color = Color(1.0, 0.90, 0.55, 0.0)
	var nose_x: float = (w_px * 0.44) * float(dir)
	var tip_x: float = nose_x + 56.0 * float(dir)
	var cy: float = -h_px * 0.25
	beam.polygon = PackedVector2Array([
		Vector2(nose_x, cy - 4.0),
		Vector2(tip_x, cy - 16.0),
		Vector2(tip_x, cy + 14.0),
		Vector2(nose_x, cy + 4.0)
	])
	beam.z_index = 2
	car_root.add_child(beam)

	var tail: Polygon2D = Polygon2D.new()
	tail.material = _add_mat
	tail.color = Color(1.0, 0.22, 0.18, 0.0)
	var back_x: float = -(w_px * 0.44) * float(dir)
	tail.polygon = PackedVector2Array([
		Vector2(back_x, cy - 3.0),
		Vector2(back_x - 10.0 * float(dir), cy - 6.0),
		Vector2(back_x - 10.0 * float(dir), cy + 6.0),
		Vector2(back_x, cy + 3.0)
	])
	tail.z_index = 2
	car_root.add_child(tail)

	_cars.append({
		"root": car_root,
		"sprite": sp,
		"beam": beam,
		"tail": tail,
		"frames": frames,
		"dir": dir,
		"speed": float(cdef["spd"]) * _rng.randf_range(0.90, 1.16),
		"anim_t": 0.0,
		"frame_idx": 0
	})
	return true


func _process(delta: float) -> void:
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = _rng.randf_range(2.4, 4.6)
		spawn_passing_car()

	var nf: float = GameState.time_manager.get_night_factor() if GameState != null else 0.0
	var light_alpha: float = clampf((nf - 0.16) / 0.55, 0.0, 1.0)

	for i: int in range(_cars.size() - 1, -1, -1):
		var c: Dictionary = _cars[i]
		var car_root: Node2D = c["root"] as Node2D
		if not is_instance_valid(car_root):
			_cars.remove_at(i)
			continue
		var dir: int = int(c["dir"])
		var spd: float = float(c["speed"])
		car_root.position.x += float(dir) * spd * delta

		# Animate wheels
		var at: float = float(c["anim_t"]) + delta
		var frames: Array = c["frames"] as Array
		if at >= 0.10 and frames.size() > 1:
			at = 0.0
			var fidx: int = (int(c["frame_idx"]) + 1) % frames.size()
			c["frame_idx"] = fidx
			(c["sprite"] as Sprite2D).texture = frames[fidx] as Texture2D
		c["anim_t"] = at

		# Smooth dusk/night headlights & taillights
		var beam: Polygon2D = c["beam"] as Polygon2D
		var tail: Polygon2D = c["tail"] as Polygon2D
		beam.visible = light_alpha > 0.02
		tail.visible = light_alpha > 0.02
		if beam.visible:
			beam.color.a = light_alpha * 0.42
			tail.color.a = light_alpha * 0.48

		if (dir > 0 and car_root.position.x > RIGHT_BOUND_X + 24.0) or (dir < 0 and car_root.position.x < LEFT_BOUND_X - 24.0):
			car_root.queue_free()
			_cars.remove_at(i)
