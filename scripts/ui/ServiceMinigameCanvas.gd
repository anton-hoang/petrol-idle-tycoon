class_name ServiceMinigameCanvas
extends Control
## Custom crisp pixel-art interactive canvas for two secondary service mini-games:
## 1) "tire_torque": 4-lug-nut wheel torque rhythm game (Garage x3 Tip)
## 2) "ev_balance": High-voltage kW stability balance game (EV Supercharger x3 Tip)

var mode: String = "tire_torque" # "tire_torque" or "ev_balance"
var status_text: String = ""

# Tire Torque state
var bolt_index: int = 0 # 0..3
var bolt_results: Array[int] = [0, 0, 0, 0] # 0=pending, 1=good, 2=perfect, -1=miss
var torque_pos: float = 0.0 # 0..1 oscillating needle
var torque_sweet_min: float = 0.36
var torque_sweet_max: float = 0.64
var wrench_angle: float = 0.0

# EV Balance state
var ev_voltage: float = 0.25 # 0..1 current kW voltage
var ev_charge: float = 0.0 # 0..1 completion progress
var ev_sweet_min: float = 0.38
var ev_sweet_max: float = 0.68
var ev_holding: bool = false

# Shared FX particles
var _sparks: Array[Dictionary] = []
var _time: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func get_global_center() -> Vector2:
	return global_position + size * 0.5


func set_tire_state(idx: int, results: Array[int], needle: float, sweet_min: float, sweet_max: float, status: String) -> void:
	mode = "tire_torque"
	bolt_index = idx
	bolt_results = results.duplicate()
	torque_pos = clampf(needle, 0.0, 1.0)
	torque_sweet_min = sweet_min
	torque_sweet_max = sweet_max
	status_text = status
	queue_redraw()


func set_ev_state(voltage: float, charge: float, sweet_min: float, sweet_max: float, holding: bool, status: String) -> void:
	mode = "ev_balance"
	ev_voltage = clampf(voltage, 0.0, 1.0)
	ev_charge = clampf(charge, 0.0, 1.0)
	ev_sweet_min = sweet_min
	ev_sweet_max = sweet_max
	ev_holding = holding
	status_text = status
	queue_redraw()


func trigger_spark_burst(col: Color, count: int = 12) -> void:
	var c: Vector2 = size * 0.5
	for _i: int in range(count):
		var ang: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(38.0, 108.0)
		_sparks.append({
			"pos": c + Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-10.0, 10.0)),
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"life": 0.48,
			"max_life": 0.48,
			"col": col,
		})
	wrench_angle = 0.65
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if wrench_angle > 0.01:
		wrench_angle = maxf(0.0, wrench_angle - delta * 3.8)
	var i: int = _sparks.size() - 1
	while i >= 0:
		var sp: Dictionary = _sparks[i]
		sp["life"] = float(sp["life"]) - delta
		if float(sp["life"]) <= 0.0:
			_sparks.remove_at(i)
		else:
			var vel: Vector2 = sp["vel"] as Vector2
			vel.y += 140.0 * delta
			sp["vel"] = vel
			sp["pos"] = (sp["pos"] as Vector2) + vel * delta
		i -= 1
	if visible:
		queue_redraw()


func _draw() -> void:
	if size.x < 20.0 or size.y < 20.0:
		return
	if mode == "tire_torque":
		_draw_tire_torque()
	else:
		_draw_ev_balance()

	# Draw active sparks on top
	for sp: Dictionary in _sparks:
		var ratio: float = clampf(float(sp["life"]) / maxf(0.01, float(sp["max_life"])), 0.0, 1.0)
		var col: Color = sp["col"] as Color
		col.a = ratio
		var p: Vector2 = sp["pos"] as Vector2
		draw_rect(Rect2(p.x - 2.0, p.y - 2.0, 4.0, 4.0), col)


func _draw_tire_torque() -> void:
	var c: Vector2 = Vector2(size.x * 0.5, size.y * 0.46)
	var tire_r: float = minf(size.x, size.y) * 0.36
	var rim_r: float = tire_r * 0.62

	# Outer rubber tire + subtle tread blocks
	draw_circle(c, tire_r + 2.0, Color("#17151f"))
	draw_circle(c, tire_r, Color("#2c2a36"))
	for t_i: int in range(12):
		var ta: float = TAU * float(t_i) / 12.0 + wrench_angle * 0.3
		var tp: Vector2 = c + Vector2(cos(ta), sin(ta)) * (tire_r - 3.0)
		draw_rect(Rect2(tp.x - 2.5, tp.y - 2.5, 5.0, 5.0), Color("#3d3a4b"))

	# Metallic alloy rim
	draw_circle(c, rim_r + 1.5, Color("#505a6e"))
	draw_circle(c, rim_r, Color("#8d99ae"))
	draw_circle(c, rim_r * 0.38, Color("#4a5366"))

	# 4 Lug Nuts (Top, Right, Bottom, Left)
	var nut_dirs: Array[Vector2] = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
	var nut_dist: float = rim_r * 0.66
	for n_i: int in range(4):
		var np: Vector2 = c + nut_dirs[n_i] * nut_dist
		var st: int = bolt_results[n_i] if n_i < bolt_results.size() else 0
		var col: Color = Color("#cfd6e2")
		if st == 2:
			col = Color("#58cf7a")
		elif st == 1:
			col = Color("#f2ba3d")
		elif st == -1:
			col = Color("#e85d56")
		elif n_i == bolt_index:
			var pulse: float = 0.5 + 0.5 * sin(_time * 10.0)
			col = Color("#ffe066").lerp(Color.WHITE, pulse * 0.5)
			draw_arc(np, 8.5 + pulse * 2.0, 0.0, TAU, 18, Color("#ffe066"), 1.8)
		draw_circle(np, 5.8, Color("#1d202b"))
		draw_circle(np, 4.4, col)

	# Horizontal Torque Rhythm Bar at bottom of canvas
	var bar_w: float = minf(size.x - 28.0, 224.0)
	var bar_h: float = 16.0
	var bar_x: float = (size.x - bar_w) * 0.5
	var bar_y: float = size.y - 26.0
	draw_rect(Rect2(bar_x - 2.0, bar_y - 2.0, bar_w + 4.0, bar_h + 4.0), Color("#17151f"))
	draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color("#3b2833"))

	# Good zone (amber) & Sweet Spot (bright green)
	var good_x0: float = bar_x + bar_w * maxf(0.0, torque_sweet_min - 0.12)
	var good_x1: float = bar_x + bar_w * minf(1.0, torque_sweet_max + 0.12)
	draw_rect(Rect2(good_x0, bar_y + 1.0, good_x1 - good_x0, bar_h - 2.0), Color("#d99a2e"))

	var sw_x0: float = bar_x + bar_w * torque_sweet_min
	var sw_x1: float = bar_x + bar_w * torque_sweet_max
	draw_rect(Rect2(sw_x0, bar_y + 1.0, sw_x1 - sw_x0, bar_h - 2.0), Color("#58cf7a"))

	# Moving needle cursor
	var nx: float = bar_x + bar_w * torque_pos
	var in_sweet: bool = torque_pos >= torque_sweet_min and torque_pos <= torque_sweet_max
	var n_col: Color = Color("#fff3a1") if in_sweet else Color.WHITE
	draw_rect(Rect2(nx - 3.0, bar_y - 4.0, 6.0, bar_h + 8.0), Color("#17151f"))
	draw_rect(Rect2(nx - 2.0, bar_y - 3.0, 4.0, bar_h + 6.0), n_col)

	_draw_status_badge(Vector2(size.x * 0.5, 13.0), Color("#58cf7a") if in_sweet else Color("#ffe066"))


func _draw_ev_balance() -> void:
	var bar_w: float = minf(size.x - 32.0, 224.0)
	var bar_x: float = (size.x - bar_w) * 0.5

	# Top: EV Battery Charge Progress Meter (0% -> 100%)
	var bat_y: float = 28.0
	var bat_h: float = 34.0
	draw_rect(Rect2(bar_x - 3.0, bat_y - 3.0, bar_w + 6.0, bat_h + 6.0), Color("#17151f"))
	draw_rect(Rect2(bar_x, bat_y, bar_w, bat_h), Color("#1f2b3a"))
	# Battery terminal nub on right
	draw_rect(Rect2(bar_x + bar_w + 3.0, bat_y + 9.0, 6.0, bat_h - 18.0), Color("#8ecae6"))
	var fill_w: float = maxf(0.0, (bar_w - 4.0) * ev_charge)
	if fill_w > 1.0:
		draw_rect(Rect2(bar_x + 2.0, bat_y + 2.0, fill_w, bat_h - 4.0), Color("#46e0a8"))
		draw_rect(Rect2(bar_x + 2.0, bat_y + 3.0, fill_w, 5.0), Color(0.85, 1.0, 0.94, 0.45))

	# Segment dividers inside battery
	for seg: int in range(1, 5):
		var sx: float = bar_x + bar_w * (float(seg) / 5.0)
		draw_line(Vector2(sx, bat_y + 2.0), Vector2(sx, bat_y + bat_h - 2.0), Color(0.09, 0.14, 0.22, 0.65), 1.5)

	# Middle: Live electric arc when voltage is in optimal zone
	var in_sweet: bool = ev_voltage >= ev_sweet_min and ev_voltage <= ev_sweet_max
	if in_sweet:
		var arc_y: float = bat_y + bat_h + 15.0
		var pts: PackedVector2Array = PackedVector2Array()
		for k: int in range(9):
			var tx: float = lerpf(bar_x + 12.0, bar_x + bar_w - 12.0, float(k) / 8.0)
			var jitter: float = sin(_time * 28.0 + float(k) * 1.9) * 4.5
			pts.append(Vector2(tx, arc_y + jitter))
		draw_polyline(pts, Color("#6bf5ff"), 2.2)

	# Bottom: High-Voltage kW Balance Track
	var v_y: float = size.y - 34.0
	var v_h: float = 20.0
	draw_rect(Rect2(bar_x - 2.0, v_y - 2.0, bar_w + 4.0, v_h + 4.0), Color("#17151f"))
	draw_rect(Rect2(bar_x, v_y, bar_w, v_h), Color("#2f2336"))
	# Danger edges (red)
	draw_rect(Rect2(bar_x, v_y + 1.0, bar_w * 0.20, v_h - 2.0), Color("#b8434a"))
	draw_rect(Rect2(bar_x + bar_w * 0.84, v_y + 1.0, bar_w * 0.16, v_h - 2.0), Color("#b8434a"))
	# Optimal Emerald Band
	var sw_x0: float = bar_x + bar_w * ev_sweet_min
	var sw_x1: float = bar_x + bar_w * ev_sweet_max
	draw_rect(Rect2(sw_x0, v_y + 1.0, sw_x1 - sw_x0, v_h - 2.0), Color("#42d689") if in_sweet else Color("#2f9e66"))

	# Voltage Needle
	var vx: float = bar_x + bar_w * ev_voltage
	var cur_col: Color = Color("#6bf5ff") if in_sweet else (Color("#ff8a7a") if (ev_voltage < 0.20 or ev_voltage > 0.84) else Color("#ffe066"))
	draw_rect(Rect2(vx - 3.5, v_y - 4.0, 7.0, v_h + 8.0), Color("#17151f"))
	draw_rect(Rect2(vx - 2.5, v_y - 3.0, 5.0, v_h + 6.0), cur_col)

	_draw_status_badge(Vector2(size.x * 0.5, 13.0), Color("#6bf5ff") if in_sweet else Color("#ffe066"))


func _draw_status_badge(center: Vector2, col: Color) -> void:
	if status_text.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	if theme != null and theme.default_font != null:
		font = theme.default_font
	var fsize: int = 12
	var str_size: Vector2 = font.get_string_size(status_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
	draw_string(font, Vector2(center.x - str_size.x * 0.5, center.y + 4.0), status_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)
