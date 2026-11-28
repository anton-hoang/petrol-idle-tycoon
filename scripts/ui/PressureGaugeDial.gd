class_name PressureGaugeDial
extends Control
## Interactive analog petrol pressure dial for ManualPumpMinigame:
## - Sweeping 200-degree gauge arc with warm-up (amber), pulsing sweet-spot (emerald),
##   and overpressure (red) segments
## - Rotating pressure needle with high-pressure micro-vibration
## - Live petrol spray jet droplets bursting from nozzle spout while holding
## - Celebration burst ring on perfect release & steam puff on miss

const ANGLE_START: float = deg_to_rad(-190.0)
const ANGLE_END: float = deg_to_rad(10.0)

var pressure: float = 0.0
var green_min: float = 0.65
var green_max: float = 0.85
var is_pumping: bool = false
var status_text: String = "Sẵn sàng"

var _time: float = 0.0
var _spray_accum: float = 0.0
var _burst_flash: float = 0.0
var _burst_color: Color = Color("#72f08a")
var _shake_timer: float = 0.0
var _droplets: Array[Dictionary] = []
var _steam_puffs: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_zone(g_min: float, g_max: float) -> void:
	green_min = clampf(g_min, 0.1, 0.9)
	green_max = clampf(g_max, green_min + 0.05, 0.98)
	queue_redraw()


func set_state(val: float, pumping: bool, status_lbl: String) -> void:
	pressure = clampf(val, 0.0, 1.0)
	is_pumping = pumping
	status_text = status_lbl
	queue_redraw()


func trigger_perfect_burst() -> void:
	_burst_flash = 1.0
	_burst_color = Color("#78f590")
	var origin: Vector2 = get_dial_center()
	for i: int in range(18):
		var ang: float = _rng.randf_range(-PI, 0.0)
		var spd: float = _rng.randf_range(75.0, 165.0)
		_droplets.append({
			"pos": origin + Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-10.0, 6.0)),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 35.0),
			"life": _rng.randf_range(0.35, 0.68),
			"max_life": 0.68,
			"size": _rng.randf_range(2.6, 4.6),
			"color": Color("#ffe56b") if (i % 2 == 0) else Color("#78f590")
		})
	queue_redraw()


func trigger_miss_puff() -> void:
	_burst_flash = 0.85
	_burst_color = Color("#ff5b54")
	_shake_timer = 0.24
	var origin: Vector2 = get_dial_center()
	for i: int in range(10):
		var ang: float = _rng.randf_range(-PI * 0.9, -PI * 0.1)
		var spd: float = _rng.randf_range(28.0, 72.0)
		_steam_puffs.append({
			"pos": origin + Vector2(_rng.randf_range(-16.0, 16.0), -10.0),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 16.0),
			"life": _rng.randf_range(0.32, 0.56),
			"max_life": 0.56,
			"radius": _rng.randf_range(4.0, 8.5)
		})
	queue_redraw()


func get_dial_center() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.54)


func get_global_dial_center() -> Vector2:
	return global_position + get_dial_center()


func _process(delta: float) -> void:
	_time += delta
	var needs_redraw: bool = false

	if _burst_flash > 0.0:
		_burst_flash = maxf(0.0, _burst_flash - delta * 2.2)
		needs_redraw = true

	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		needs_redraw = true

	# Emit fuel spray droplets while holding pump trigger
	if is_pumping:
		needs_redraw = true
		var rate: float = lerpf(22.0, 56.0, pressure)
		_spray_accum += delta * rate
		var center: Vector2 = get_dial_center()
		var radius: float = _get_dial_radius()
		# Nozzle tip sits at the bottom-left edge pointing up-right into the dial
		var nozzle_tip: Vector2 = center + Vector2(-radius - 14.0, 10.0)
		while _spray_accum >= 1.0:
			_spray_accum -= 1.0
			var in_sweet: bool = pressure >= green_min and pressure <= green_max
			var ang: float = deg_to_rad(_rng.randf_range(-78.0, -34.0))
			var spd: float = lerpf(78.0, 172.0, pressure) * _rng.randf_range(0.85, 1.15)
			var col: Color = Color("#ffd54f")
			if in_sweet:
				col = Color("#88ff9c") if _rng.randf() < 0.45 else Color("#ffe873")
			elif pressure > green_max:
				col = Color("#ff6e52") if _rng.randf() < 0.6 else Color("#ffb84d")
			elif _rng.randf() < 0.35:
				col = Color("#ffab2e")
			_droplets.append({
				"pos": nozzle_tip + Vector2(_rng.randf_range(-2.0, 2.0), _rng.randf_range(-2.0, 2.0)),
				"vel": Vector2(cos(ang) * spd, sin(ang) * spd),
				"life": _rng.randf_range(0.28, 0.52),
				"max_life": 0.52,
				"size": _rng.randf_range(2.2, 4.0),
				"color": col
			})
	else:
		_spray_accum = 0.0

	# Update fuel spray droplets
	if not _droplets.is_empty():
		needs_redraw = true
		for i: int in range(_droplets.size() - 1, -1, -1):
			var d: Dictionary = _droplets[i]
			var life: float = float(d["life"]) - delta
			if life <= 0.0:
				_droplets.remove_at(i)
				continue
			var vel: Vector2 = d["vel"] as Vector2
			vel.y += 280.0 * delta
			d["vel"] = vel
			d["pos"] = (d["pos"] as Vector2) + vel * delta
			d["life"] = life

	# Update miss steam puffs
	if not _steam_puffs.is_empty():
		needs_redraw = true
		for i: int in range(_steam_puffs.size() - 1, -1, -1):
			var p: Dictionary = _steam_puffs[i]
			var life: float = float(p["life"]) - delta
			if life <= 0.0:
				_steam_puffs.remove_at(i)
				continue
			p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
			p["radius"] = float(p["radius"]) + 10.0 * delta
			p["life"] = life

	# Gentle sweet-spot idle pulse
	if is_visible_in_tree():
		needs_redraw = true

	if needs_redraw:
		queue_redraw()


func _get_dial_radius() -> float:
	return clampf(minf(size.x * 0.28, size.y * 0.40), 38.0, 66.0)


func _draw() -> void:
	if size.x < 40.0 or size.y < 40.0:
		return

	var shake_off: Vector2 = Vector2.ZERO
	if _shake_timer > 0.0:
		shake_off = Vector2(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-2.0, 2.0))
	elif is_pumping and pressure > 0.60:
		var amp: float = lerpf(0.4, 2.0, (pressure - 0.60) / 0.40)
		shake_off = Vector2(_rng.randf_range(-amp, amp), _rng.randf_range(-amp, amp))

	var center: Vector2 = get_dial_center() + shake_off
	var r: float = _get_dial_radius()
	var in_green: bool = pressure >= green_min and pressure <= green_max
	var in_red: bool = pressure > green_max

	# 1. Outer metallic housing & dark charcoal dial face
	draw_circle(center, r + 9.0, Color("#1f0c11"))
	draw_arc(center, r + 8.5, 0.0, TAU, 40, Color("#85474b"), 2.0, true)
	draw_circle(center, r + 5.0, Color("#2c1319"))
	draw_circle(center, r + 2.0, Color("#170a0e"))

	# Subtle burst glow ring on perfect/miss
	if _burst_flash > 0.01:
		var glow_col: Color = _burst_color
		glow_col.a = _burst_flash * 0.65
		draw_arc(center, r + 10.0 + (1.0 - _burst_flash) * 14.0, 0.0, TAU, 36, glow_col, 4.0, true)

	# 2. Base recessed gauge track
	var arc_r: float = r - 7.0
	draw_arc(center, arc_r, ANGLE_START, ANGLE_END, 40, Color("#3a1e24"), 10.0, true)

	# 3. Colored pressure zones along the arc
	var ang_g_min: float = lerpf(ANGLE_START, ANGLE_END, green_min)
	var ang_g_max: float = lerpf(ANGLE_START, ANGLE_END, green_max)
	# Amber warm-up arc
	draw_arc(center, arc_r, ANGLE_START, ang_g_min, 22, Color("#9e6224", 0.72), 8.0, true)
	# Pulsing emerald green sweet-spot arc
	var pulse: float = 0.5 + 0.5 * sin(_time * (9.5 if in_green else 4.2))
	var green_col: Color = Color("#48c760").lerp(Color("#9bff9e"), pulse * (0.55 if in_green else 0.25))
	draw_arc(center, arc_r, ang_g_min, ang_g_max, 18, green_col, 12.0 if in_green else 10.0, true)
	if in_green:
		draw_arc(center, arc_r, ang_g_min, ang_g_max, 18, Color("#b8ffba", 0.45), 18.0, true)
	# Red overpressure arc
	draw_arc(center, arc_r, ang_g_max, ANGLE_END, 14, Color("#d93b3b", 0.85), 8.5, true)

	# 4. Active live pressure fill trail behind the needle
	if pressure > 0.005:
		var cur_ang: float = lerpf(ANGLE_START, ANGLE_END, pressure)
		var fill_col: Color = Color("#ffd04c")
		if in_green:
			fill_col = Color("#8dff94")
		elif in_red:
			fill_col = Color("#ff5b54")
		draw_arc(center, arc_r - 7.5, ANGLE_START, cur_ang, 28, fill_col, 3.5, true)

	# 5. Crisp dial tick marks (0%..100%)
	for i: int in range(11):
		var t: float = float(i) / 10.0
		var a: float = lerpf(ANGLE_START, ANGLE_END, t)
		var dir: Vector2 = Vector2(cos(a), sin(a))
		var is_major: bool = (i % 2 == 0)
		var inner_len: float = (r - 17.0) if is_major else (r - 14.0)
		var outer_len: float = r - 11.0
		var t_col: Color = Color("#f5dfb8") if is_major else Color("#9e7874")
		if t >= green_min and t <= green_max:
			t_col = Color("#baffbc")
		draw_line(center + dir * inner_len, center + dir * outer_len, t_col, 2.0 if is_major else 1.2, true)

	# 6. Decorative petrol nozzle spout on the left side (sprays fuel while holding!)
	var noz_base: Vector2 = center + Vector2(-r - 22.0, 22.0)
	var noz_tip: Vector2 = center + Vector2(-r - 13.0, 10.0)
	draw_line(noz_base, noz_tip, Color("#6b7b8c"), 6.0, true)
	draw_line(noz_base + Vector2(-2.0, 2.0), noz_tip + Vector2(-1.0, 1.0), Color("#b4c6d9"), 2.0, true)
	draw_circle(noz_tip, 3.2, Color("#ffd54f") if is_pumping else Color("#4a5562"))

	# 7. Rotating pressure needle + brass pivot cap
	var needle_jitter: float = 0.0
	if is_pumping and pressure > 0.55:
		needle_jitter = _rng.randf_range(-0.04, 0.04) * ((pressure - 0.55) / 0.45)
	var needle_ang: float = lerpf(ANGLE_START, ANGLE_END, pressure) + needle_jitter
	var ndir: Vector2 = Vector2(cos(needle_ang), sin(needle_ang))
	var nperp: Vector2 = Vector2(-ndir.y, ndir.x)
	var tip: Vector2 = center + ndir * (arc_r + 3.0)
	var tail: Vector2 = center - ndir * 12.0
	var needle_col: Color = Color("#fff3d6")
	if in_green:
		needle_col = Color("#8cff9b")
	elif in_red:
		needle_col = Color("#ff5b54")
	var needle_pts: PackedVector2Array = PackedVector2Array([
		tip,
		center + nperp * 3.5,
		tail,
		center - nperp * 3.5
	])
	draw_colored_polygon(needle_pts, needle_col)
	draw_circle(center, 7.5, Color("#f2ba3d"))
	draw_circle(center, 4.0, Color("#542228"))

	# 8. Center digital pressure % + status pill
	var font: Font = get_theme_font("font")
	if font != null:
		var pct_str: String = "%d%%" % int(roundf(pressure * 100.0))
		var pct_size: int = 16
		var pct_w: float = font.get_string_size(pct_str, HORIZONTAL_ALIGNMENT_CENTER, -1, pct_size).x
		var pct_col: Color = Color("#fff3d6")
		if in_green:
			pct_col = Color("#8cff9b")
		elif in_red:
			pct_col = Color("#ff766b")
		draw_string(font, center + Vector2(-pct_w * 0.5, -14.0), pct_str, HORIZONTAL_ALIGNMENT_LEFT, -1, pct_size, pct_col)

		var st_size: int = 12
		var st_w: float = font.get_string_size(status_text, HORIZONTAL_ALIGNMENT_CENTER, -1, st_size).x
		var st_col: Color = Color("#d4b6a4")
		if in_green:
			st_col = Color("#8cff9b")
		elif in_red:
			st_col = Color("#ff857a")
		elif is_pumping:
			st_col = Color("#ffd54f")
		draw_string(font, center + Vector2(-st_w * 0.5, 25.0), status_text, HORIZONTAL_ALIGNMENT_LEFT, -1, st_size, st_col)

	# 9. Petrol spray droplets (drawn on top for maximum punch)
	for d: Dictionary in _droplets:
		var pos: Vector2 = d["pos"] as Vector2
		var vel: Vector2 = d["vel"] as Vector2
		var alpha: float = clampf(float(d["life"]) / float(d["max_life"]), 0.0, 1.0)
		var col: Color = d["color"] as Color
		col.a = alpha
		var sz: float = float(d["size"])
		draw_circle(pos, sz, col)
		# Crisp velocity streak behind fast droplets
		var streak_tail: Vector2 = pos - vel.normalized() * (sz * 2.2)
		draw_line(pos, streak_tail, Color(col.r, col.g, col.b, alpha * 0.55), sz * 0.9, true)

	# 10. Steam puffs on overpressure/miss
	for p: Dictionary in _steam_puffs:
		var pos: Vector2 = p["pos"] as Vector2
		var alpha: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0) * 0.55
		draw_circle(pos, float(p["radius"]), Color(0.92, 0.86, 0.84, alpha))
