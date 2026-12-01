class_name WeatherOverlayView
extends Node2D
## Dynamic pixel-art weather visual layer for StationView:
## - Ground puddle patches + expanding raindrop ripples during rain/storm (and drying shimmer after_rain)
## - Crisp slanted pixel rain streaks + storm lightning flashes (with subtle thunder shake)
## - Delicate post-rain rainbow arc & warm sparkle when transitioning into `after_rain`

const PUDDLE_SPOTS: Array[Dictionary] = [
	{"pos": Vector2(126.0, 188.0), "rx": 18.0, "ry": 6.5},
	{"pos": Vector2(228.0, 198.0), "rx": 22.0, "ry": 7.5},
	{"pos": Vector2(314.0, 214.0), "rx": 20.0, "ry": 7.0},
	{"pos": Vector2(404.0, 202.0), "rx": 17.0, "ry": 6.0},
	{"pos": Vector2(476.0, 192.0), "rx": 16.0, "ry": 5.5},
	{"pos": Vector2(182.0, 256.0), "rx": 24.0, "ry": 6.5},
	{"pos": Vector2(368.0, 260.0), "rx": 22.0, "ry": 6.0},
]

var _weather_id: String = "sunny"
var _time: float = 0.0
var _wetness: float = 0.0 # 0..1 smooth puddle intensity
var _lightning_alpha: float = 0.0
var _next_lightning_sec: float = 7.5
var _streaks: Array[Dictionary] = []
var _puddle_node: Node2D = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	z_index = 14
	for _i: int in range(56):
		_streaks.append({
			"x": _rng.randf_range(-40.0, 620.0),
			"y": _rng.randf_range(-40.0, 340.0),
			"len": _rng.randf_range(9.0, 17.0),
			"spd": _rng.randf_range(240.0, 340.0),
		})
	if EventBus != null:
		EventBus.weather_changed.connect(_on_weather_changed)
	if GameState != null:
		_weather_id = GameState.current_weather
		_wetness = 1.0 if _weather_id in ["rain", "storm"] else (0.55 if _weather_id == "after_rain" else 0.0)


func attach_puddle_layer(ground_parent: Node2D, insert_index: int = -1) -> void:
	if is_instance_valid(_puddle_node):
		return
	_puddle_node = Node2D.new()
	_puddle_node.name = "WeatherPuddles"
	_puddle_node.z_index = 1
	_puddle_node.draw.connect(_on_draw_puddles)
	ground_parent.add_child(_puddle_node)
	if insert_index >= 0 and insert_index < ground_parent.get_child_count():
		ground_parent.move_child(_puddle_node, insert_index)


func _on_weather_changed(weather_id: String, _dur: float) -> void:
	_weather_id = weather_id
	if weather_id == "storm":
		_next_lightning_sec = _rng.randf_range(2.5, 6.0)
	queue_redraw()
	if is_instance_valid(_puddle_node):
		_puddle_node.queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	var target_wet: float = 0.0
	if _weather_id == "storm":
		target_wet = 1.0
	elif _weather_id == "rain":
		target_wet = 0.85
	elif _weather_id == "after_rain":
		target_wet = 0.48
	_wetness = move_toward(_wetness, target_wet, delta * 0.28)

	var is_raining: bool = _weather_id == "rain" or _weather_id == "storm"
	if is_raining:
		var wind_x: float = -78.0 if _weather_id == "storm" else -36.0
		var spd_mult: float = 1.38 if _weather_id == "storm" else 1.0
		for st: Dictionary in _streaks:
			st["x"] = float(st["x"]) + wind_x * delta
			st["y"] = float(st["y"]) + float(st["spd"]) * spd_mult * delta
			if float(st["y"]) > 350.0 or float(st["x"]) < -60.0:
				st["x"] = _rng.randf_range(-10.0, 640.0)
				st["y"] = _rng.randf_range(-50.0, -4.0)

	if _weather_id == "storm":
		_next_lightning_sec -= delta
		if _next_lightning_sec <= 0.0:
			_lightning_alpha = 0.68
			_next_lightning_sec = _rng.randf_range(5.5, 11.5)
			if EventBus != null:
				EventBus.screen_shake_requested.emit(1.6, 0.16)
			if AudioManager != null:
				AudioManager.play_sfx_throttled("tanker", 4.0, 0.25)
	if _lightning_alpha > 0.0:
		_lightning_alpha = maxf(0.0, _lightning_alpha - delta * 3.4)

	if is_raining or _weather_id == "after_rain" or _wetness > 0.01 or _lightning_alpha > 0.01:
		queue_redraw()
		if is_instance_valid(_puddle_node):
			_puddle_node.queue_redraw()


func _on_draw_puddles() -> void:
	if _wetness <= 0.02 or not is_instance_valid(_puddle_node):
		return
	var is_raining: bool = _weather_id == "rain" or _weather_id == "storm"
	var puddle_col: Color = Color(0.28, 0.44, 0.62, 0.34 * _wetness)
	var edge_col: Color = Color(0.68, 0.86, 0.98, 0.32 * _wetness)
	for i: int in range(PUDDLE_SPOTS.size()):
		var sp: Dictionary = PUDDLE_SPOTS[i]
		var center: Vector2 = sp["pos"] as Vector2
		var rx: float = float(sp["rx"]) * (0.65 + 0.35 * _wetness)
		var ry: float = float(sp["ry"]) * (0.65 + 0.35 * _wetness)
		_draw_pixel_ellipse(_puddle_node, center, rx, ry, puddle_col)
		# Highlight streak inside puddle
		_puddle_node.draw_rect(Rect2(center.x - rx * 0.45, center.y - ry * 0.25, rx * 0.7, 1.5), edge_col)
		# Animated concentric raindrop ripples while raining
		if is_raining:
			var phase: float = fmod(_time * 1.45 + float(i) * 0.37, 1.0)
			var r_x: float = lerpf(2.0, rx * 0.72, phase)
			var r_y: float = lerpf(1.0, ry * 0.68, phase)
			var r_alpha: float = (1.0 - phase) * 0.52 * _wetness
			_draw_pixel_ellipse_outline(_puddle_node, center + Vector2(sin(float(i) * 2.1) * 4.0, 0.0), r_x, r_y, Color(0.84, 0.95, 1.0, r_alpha))


func _draw() -> void:
	var is_raining: bool = _weather_id == "rain" or _weather_id == "storm"
	if is_raining:
		var count: int = _streaks.size() if _weather_id == "storm" else 34
		var dx: float = -4.5 if _weather_id == "storm" else -2.2
		var rain_col: Color = Color(0.76, 0.90, 1.0, 0.48 if _weather_id == "storm" else 0.36)
		for i: int in range(mini(count, _streaks.size())):
			var st: Dictionary = _streaks[i]
			var p0: Vector2 = Vector2(float(st["x"]), float(st["y"]))
			var p1: Vector2 = p0 + Vector2(dx, float(st["len"]))
			draw_line(p0, p1, rain_col, 1.2)

	# Storm atmospheric tint + occasional lightning flash
	if _weather_id == "storm":
		draw_rect(Rect2(-160.0, -140.0, 920.0, 620.0), Color(0.08, 0.12, 0.24, 0.16))
	elif _weather_id == "rain":
		draw_rect(Rect2(-160.0, -140.0, 920.0, 620.0), Color(0.12, 0.22, 0.36, 0.08))

	if _lightning_alpha > 0.01:
		draw_rect(Rect2(-160.0, -140.0, 920.0, 620.0), Color(0.88, 0.94, 1.0, _lightning_alpha * 0.45))

	# Post-rain delicate rainbow shimmer over the upper skyline
	if _weather_id == "after_rain":
		var shimmer: float = 0.24 + 0.08 * sin(_time * 2.4)
		var arc_center: Vector2 = Vector2(310.0, 92.0)
		var bands: Array[Color] = [
			Color(1.0, 0.42, 0.42, shimmer),
			Color(1.0, 0.78, 0.34, shimmer),
			Color(0.45, 0.92, 0.56, shimmer),
			Color(0.42, 0.78, 1.0, shimmer),
		]
		for b_idx: int in range(bands.size()):
			var rad: float = 132.0 - float(b_idx) * 3.2
			draw_arc(arc_center, rad, PI * 1.12, PI * 1.88, 28, bands[b_idx], 2.4)


func _draw_pixel_ellipse(target: Node2D, center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for s: int in range(14):
		var a: float = TAU * float(s) / 14.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	target.draw_colored_polygon(pts, col)


func _draw_pixel_ellipse_outline(target: Node2D, center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for s: int in range(15):
		var a: float = TAU * float(s) / 14.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	target.draw_polyline(pts, col, 1.1)
