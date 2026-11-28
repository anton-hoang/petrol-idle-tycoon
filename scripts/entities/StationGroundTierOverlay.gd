class_name StationGroundTierOverlay
extends Node2D
## Dynamic ground-surface progression layer placed on StationView's GroundLayer:
## - Tier 1 (Lv.1-5 Startup):  Concrete cracks, weathered asphalt patch repairs, and subtle oil spots
## - Tier 2 (Lv.6-15 Mid-tier): Clean newly painted crisp white/yellow lane guides & pump bay markings
## - Tier 3 (Lv.16+ Tycoon):   Luxury stone-bordered pump forecourt + glowing recessed night guide LEDs

var tier: int = 1
var _night_factor: float = 0.0
var _pulse: float = 0.0


func _ready() -> void:
	z_index = 1
	if EventBus != null:
		EventBus.day_night_updated.connect(_on_day_night_updated)


func set_tier(new_tier: int) -> void:
	var clamped: int = clampi(new_tier, 1, 3)
	if clamped != tier:
		tier = clamped
		queue_redraw()
	else:
		queue_redraw()


func _on_day_night_updated(_tod: float, _is_night: bool) -> void:
	var nf: float = GameState.time_manager.get_night_factor() if GameState != null else 0.0
	if absf(nf - _night_factor) > 0.02:
		_night_factor = nf
		queue_redraw()


func _process(delta: float) -> void:
	if tier >= 3 and _night_factor > 0.12:
		_pulse += delta * 4.0
		queue_redraw()


func _draw() -> void:
	match tier:
		1:
			_draw_tier1_startup_patches()
		2:
			_draw_tier2_crisp_markings()
		3:
			_draw_tier3_tycoon_forecourt()


func _draw_tier1_startup_patches() -> void:
	## Startup cement patches, hairline cracks, and dark tar repair blotches on the forecourt.
	var patch_dark: Color = Color(0.24, 0.25, 0.30, 0.62)
	var patch_cement: Color = Color(0.68, 0.65, 0.59, 0.55)
	var crack_col: Color = Color(0.16, 0.17, 0.22, 0.72)
	var oil_col: Color = Color(0.12, 0.13, 0.18, 0.45)

	# Asphalt tar patch repairs in forecourt & pump lane
	var tar_patches: Array[Rect2] = [
		Rect2(256.0, 198.0, 22.0, 11.0),
		Rect2(328.0, 214.0, 26.0, 12.0),
		Rect2(394.0, 194.0, 18.0, 10.0),
		Rect2(204.0, 226.0, 20.0, 9.0),
		Rect2(138.0, 192.0, 18.0, 10.0),
	]
	for r: Rect2 in tar_patches:
		draw_rect(r, patch_dark, true)
		draw_rect(Rect2(r.position + Vector2(2.0, 2.0), r.size - Vector2(4.0, 4.0)), Color(0.32, 0.33, 0.38, 0.42), true)

	# Concrete sidewalk patches on the station pad & center plaza
	var cement_patches: Array[Rect2] = [
		Rect2(292.0, 166.0, 18.0, 9.0),
		Rect2(346.0, 170.0, 22.0, 8.0),
		Rect2(204.0, 154.0, 16.0, 10.0),
		Rect2(254.0, 148.0, 14.0, 8.0),
	]
	for cr: Rect2 in cement_patches:
		draw_rect(cr, patch_cement, true)
		draw_rect(cr, crack_col, false, 1.0)

	# Jagged hairline cracks across cement & asphalt
	draw_polyline(PackedVector2Array([
		Vector2(286.0, 202.0), Vector2(295.0, 207.0), Vector2(302.0, 205.0), Vector2(311.0, 211.0)
	]), crack_col, 1.2)
	draw_polyline(PackedVector2Array([
		Vector2(364.0, 204.0), Vector2(371.0, 212.0), Vector2(368.0, 219.0)
	]), crack_col, 1.2)
	draw_polyline(PackedVector2Array([
		Vector2(228.0, 172.0), Vector2(236.0, 178.0), Vector2(244.0, 176.0)
	]), crack_col, 1.0)

	# Subtle oil drip spots right near the starter pump bay
	draw_circle(Vector2(310.0, 206.0), 4.5, oil_col)
	draw_circle(Vector2(315.0, 209.0), 2.5, oil_col)
	draw_circle(Vector2(342.0, 203.0), 3.5, oil_col)


func _draw_tier2_crisp_markings() -> void:
	## Clean mid-tier forecourt: crisp newly painted white/yellow pump bay boxes & guide arrows!
	var paint_w: Color = Color(0.95, 0.97, 1.0, 0.88)
	var paint_y: Color = Color(0.98, 0.82, 0.24, 0.88)

	# Clean bright pump bay stop lines for all 4 pumps (x=310, 334, 358, 382)
	for px_c: float in [310.0, 334.0, 358.0, 382.0]:
		draw_rect(Rect2(px_c - 10.0, 198.0, 20.0, 2.0), paint_w, true)
		draw_rect(Rect2(px_c - 10.0, 224.0, 20.0, 2.0), paint_w, true)
		draw_line(Vector2(px_c - 10.0, 198.0), Vector2(px_c - 10.0, 204.0), paint_w, 1.2)
		draw_line(Vector2(px_c + 10.0, 198.0), Vector2(px_c + 10.0, 204.0), paint_w, 1.2)

	# Crisp yellow safety stripe along the pump island front edge
	draw_line(Vector2(286.0, 192.0), Vector2(402.0, 192.0), paint_y, 2.0)

	# Fresh painted directional lane arrows guiding vehicles smoothly across the forecourt
	for ax: float in [264.0, 346.0, 424.0]:
		var ay: float = 234.0
		draw_rect(Rect2(ax - 7.0, ay - 1.0, 10.0, 2.0), paint_w, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(ax + 7.0, ay),
			Vector2(ax + 2.0, ay - 4.0),
			Vector2(ax + 2.0, ay + 4.0)
		]), paint_w)


func _draw_tier3_tycoon_forecourt() -> void:
	## Luxury Tycoon forecourt: crisp markings + ornamental stone island trim + glowing LED guide studs!
	_draw_tier2_crisp_markings()

	var gold_trim: Color = Color(0.96, 0.78, 0.28, 0.85)
	var cyan_led: Color = Color(0.32, 0.94, 0.98, 0.72 + _night_factor * 0.28)

	# Luxury gold-accented border framing the entire fueling forecourt
	draw_rect(Rect2(284.0, 194.0, 120.0, 34.0), gold_trim, false, 1.5)

	# Recessed runway LED guide dots guiding cars into the luxury pumps
	var dot_alpha: float = 0.55 + 0.45 * sin(_pulse) if _night_factor > 0.12 else 0.78
	for idx: int in range(9):
		var dx: float = 288.0 + float(idx) * 14.0
		var phase_a: float = clampf(0.45 + 0.55 * sin(_pulse - float(idx) * 0.6), 0.35, 1.0)
		var col: Color = Color(cyan_led.r, cyan_led.g, cyan_led.b, phase_a * dot_alpha)
		draw_circle(Vector2(dx, 194.0), 1.6, col)
		draw_circle(Vector2(dx, 228.0), 1.6, col)
		if _night_factor > 0.15:
			draw_circle(Vector2(dx, 194.0), 4.2, Color(0.32, 0.94, 0.98, 0.22 * _night_factor * phase_a))
			draw_circle(Vector2(dx, 228.0), 4.2, Color(0.32, 0.94, 0.98, 0.22 * _night_factor * phase_a))
