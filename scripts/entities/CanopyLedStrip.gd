class_name CanopyLedStrip
extends Node2D
## Animated chasing LED perimeter border & night-time radiant signage bloom
## mounted on StationView's CanopyOverlay (active at Canopy Tier 3: Lv.16+).

var active_tier: int = 1
var _time: float = 0.0
var _night_factor: float = 0.0
var _perimeter_pts: Array[Vector2] = []


func _ready() -> void:
	z_index = 2
	_build_t_canopy_perimeter()
	if EventBus != null:
		EventBus.day_night_updated.connect(_on_day_night_updated)


func set_tier(new_tier: int) -> void:
	active_tier = clampi(new_tier, 1, 3)
	visible = active_tier >= 3
	queue_redraw()


func _on_day_night_updated(_tod: float, _is_night: bool) -> void:
	var nf: float = GameState.time_manager.get_night_factor() if GameState != null else 0.0
	if absf(nf - _night_factor) > 0.02:
		_night_factor = nf
		if visible:
			queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()


func _build_t_canopy_perimeter() -> void:
	## Samples evenly spaced LED bulb coordinates around the T-shaped canopy rim
	## matching CanopyOverlay/RoofSprite placed at (232, 34), size 220x132.
	_perimeter_pts.clear()
	var ox: float = 232.0
	var oy: float = 34.0
	var corners: Array[Vector2] = [
		Vector2(ox + 4.0, oy + 6.0),
		Vector2(ox + 214.0, oy + 6.0),
		Vector2(ox + 214.0, oy + 72.0),
		Vector2(ox + 162.0, oy + 72.0),
		Vector2(ox + 162.0, oy + 122.0),
		Vector2(ox + 66.0, oy + 122.0),
		Vector2(ox + 66.0, oy + 72.0),
		Vector2(ox + 4.0, oy + 72.0),
		Vector2(ox + 4.0, oy + 6.0)
	]
	var step: float = 8.0
	for i: int in range(corners.size() - 1):
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[i + 1]
		var dist: float = a.distance_to(b)
		var count: int = maxi(1, int(floorf(dist / step)))
		for k: int in range(count):
			_perimeter_pts.append(a.lerp(b, float(k) / float(count)))


func _draw() -> void:
	if active_tier < 3 or _perimeter_pts.is_empty():
		return

	var n: int = _perimeter_pts.size()
	var head_idx: float = fmod(_time * 18.0, float(n))
	var head_idx_2: float = fmod(head_idx + float(n) * 0.5, float(n))
	var night_glow: float = 0.35 + _night_factor * 0.65

	# Subtle continuous neon contour line along the front canopy edge
	var rim_col: Color = Color(0.28, 0.94, 0.98, 0.40 + 0.35 * _night_factor)
	draw_line(Vector2(298.0, 156.0), Vector2(394.0, 156.0), rim_col, 2.0)

	# Chasing LED nodes orbiting the entire T-shaped roof!
	for i: int in range(n):
		var pt: Vector2 = _perimeter_pts[i]
		var d1: float = minf(absf(float(i) - head_idx), float(n) - absf(float(i) - head_idx))
		var d2: float = minf(absf(float(i) - head_idx_2), float(n) - absf(float(i) - head_idx_2))
		var boost: float = maxf(clampf(1.0 - d1 / 7.0, 0.0, 1.0), clampf(1.0 - d2 / 7.0, 0.0, 1.0))

		var base_col: Color = Color("#48f2f5") if (i % 2 == 0) else Color("#ffe169")
		var bulb_col: Color = base_col.lerp(Color.WHITE, boost * 0.72)
		bulb_col.a = lerpf(0.45, 1.0, boost) * (0.78 + 0.22 * _night_factor)

		if boost > 0.25 or _night_factor > 0.15:
			var halo_r: float = lerpf(2.8, 5.2, boost) * (0.85 + 0.4 * _night_factor)
			draw_circle(pt, halo_r, Color(base_col.r, base_col.g, base_col.b, (0.16 + 0.24 * boost) * night_glow))
		draw_circle(pt, 1.4 + boost * 0.9, bulb_col)

	# Radiant center signage bloom at night!
	if _night_factor > 0.12:
		var pulse: float = 0.65 + 0.35 * sin(_time * 4.2)
		var sign_rect: Rect2 = Rect2(300.0, 50.0, 84.0, 38.0)
		draw_rect(sign_rect, Color(1.0, 0.86, 0.38, 0.16 * _night_factor * pulse), true)
		draw_rect(sign_rect, Color(0.32, 0.96, 1.0, 0.42 * _night_factor * pulse), false, 1.5)
