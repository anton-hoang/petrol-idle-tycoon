class_name ConstructionSiteView
extends Node2D
## Data-driven 4-State Construction Site replacing flat dark "LOCKED" rectangles:
##   1. LOCKED:     Cleared dirt/gravel lot, temporary striped barrier fence, weeds,
##                  traffic cones, and small wooden "ĐẤT TRỐNG" + price signboard.
##   2. AFFORDABLE: Adds pulsing light-blue Ghost Blueprint wireframe previewing the
##                  upcoming structure + subtle corner beacon.
##   3. BUILDING:   Scaffolding, animated pixel builder hammering (+ hammer SFX),
##                  dust puffs, and slim construction progress bar.
##   4. COMPLETE:   Hides site cleanly after pixel confetti burst reveals finished building.

enum SiteState {
	LOCKED,
	AFFORDABLE,
	BUILDING,
	COMPLETE
}

const BUILD_DURATION_SEC: float = 1.25

var building_key: String = ""
var upgrade_id: String = ""
var area_size: Vector2 = Vector2(56.0, 48.0)
var site_state: SiteState = SiteState.LOCKED

var _time: float = 0.0
var _build_elapsed: float = 0.0
var _hammer_timer: float = 0.0
var _on_build_done: Callable = Callable()
var _sign_label: Label = null
var _price_label: Label = null
var _cost_cached: float = 0.0


func setup(bkey: String, upg_id: String, rect: Rect2) -> void:
	building_key = bkey
	upgrade_id = upg_id
	position = rect.position
	area_size = rect.size
	z_index = 6

	var font_b: Font = load("res://assets/fonts/pixel_vi_bold.fnt") as Font
	var font_r: Font = load("res://assets/fonts/pixel_vi.fnt") as Font

	_sign_label = Label.new()
	_sign_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sign_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sign_label.size = Vector2(maxf(52.0, area_size.x), 11.0)
	_sign_label.position = Vector2((area_size.x - _sign_label.size.x) * 0.5, area_size.y * 0.5 - 10.0)
	if font_b != null:
		_sign_label.add_theme_font_override("font", font_b)
	_sign_label.add_theme_font_size_override("font_size", 9)
	_sign_label.add_theme_color_override("font_color", Color("#fff8e8"))
	_sign_label.add_theme_color_override("font_shadow_color", Color("#252130"))
	_sign_label.add_theme_constant_override("shadow_offset_x", 1)
	_sign_label.add_theme_constant_override("shadow_offset_y", 1)
	_sign_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sign_label)

	_price_label = Label.new()
	_price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_price_label.size = Vector2(maxf(52.0, area_size.x), 11.0)
	_price_label.position = Vector2((area_size.x - _price_label.size.x) * 0.5, area_size.y * 0.5 + 1.0)
	if font_r != null:
		_price_label.add_theme_font_override("font", font_r)
	_price_label.add_theme_font_size_override("font_size", 10)
	_price_label.add_theme_color_override("font_color", Color("#ffe484"))
	_price_label.add_theme_color_override("font_shadow_color", Color("#252130"))
	_price_label.add_theme_constant_override("shadow_offset_x", 1)
	_price_label.add_theme_constant_override("shadow_offset_y", 1)
	_price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_price_label)

	refresh_state()


func refresh_text() -> void:
	refresh_state()


func refresh_state() -> void:
	if site_state == SiteState.BUILDING:
		return
	if GameState == null or EconomyManager == null:
		return
	var is_unlocked: bool = false
	if upgrade_id == "ev_charger":
		is_unlocked = EconomyManager.get_ev_bay_count() > 0
	else:
		is_unlocked = GameState.get_upgrade_level(upgrade_id) >= 1

	if is_unlocked:
		site_state = SiteState.COMPLETE
		visible = false
		return

	visible = true
	var q: Dictionary = EconomyManager.get_upgrade_bulk_quote(upgrade_id, 1)
	_cost_cached = float(q.get("cost", 100.0))
	var can_buy: bool = bool(q.get("can_afford", false))
	site_state = SiteState.AFFORDABLE if can_buy else SiteState.LOCKED

	if _sign_label != null:
		_sign_label.visible = true
		_sign_label.text = Localization.tr_key("construction_vacant_tag") if Localization != null else "ĐẤT TRỐNG"
		_sign_label.add_theme_color_override("font_color", Color("#8cf2ff") if can_buy else Color("#fff8e8"))
	if _price_label != null:
		_price_label.visible = true
		_price_label.text = NumberFormatter.format_currency(_cost_cached)
		_price_label.add_theme_color_override("font_color", Color("#58cf7a") if can_buy else Color("#ffe484"))
	queue_redraw()


func start_building_sequence(on_done: Callable) -> void:
	site_state = SiteState.BUILDING
	_build_elapsed = 0.0
	_hammer_timer = 0.0
	_on_build_done = on_done
	visible = true
	if _sign_label != null:
		_sign_label.visible = false
	if _price_label != null:
		_price_label.visible = false
	if AudioManager != null:
		AudioManager.play_sfx("hammer", 0.08)
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if site_state == SiteState.AFFORDABLE:
		queue_redraw()
	elif site_state == SiteState.BUILDING:
		_build_elapsed += delta
		_hammer_timer += delta
		if _hammer_timer >= 0.34:
			_hammer_timer = 0.0
			if AudioManager != null:
				AudioManager.play_sfx("hammer", 0.10)
		queue_redraw()
		if _build_elapsed >= BUILD_DURATION_SEC:
			site_state = SiteState.COMPLETE
			visible = false
			if _on_build_done.is_valid():
				_on_build_done.call()


func _draw() -> void:
	var w: float = area_size.x
	var h: float = area_size.y
	var outline: Color = Color("#252130")

	if site_state == SiteState.LOCKED or site_state == SiteState.AFFORDABLE:
		# 1. Cleared warm dirt/gravel construction lot (replaces flat dark rectangle!)
		draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), Color("#91704d", 0.90), true)
		draw_rect(Rect2(4.0, 4.0, w - 8.0, h - 8.0), Color("#b08d63", 0.92), true)

		# Small weeds & gravel specks inside lot
		for ix: int in range(8, int(w) - 10, 14):
			for iy: int in range(8, int(h) - 10, 14):
				if ((ix + iy) % 3) == 0:
					draw_rect(Rect2(float(ix), float(iy), 3.0, 2.0), Color("#669c4e"), true)
				else:
					draw_rect(Rect2(float(ix + 3), float(iy + 2), 2.0, 1.0), Color("#cba97e"), true)

		# Temporary striped wooden/hazard barrier fence around perimeter
		for x: int in range(3, int(w) - 5, 8):
			var stripe_c: Color = Color("#ffba38") if ((x / 8) % 2 == 0) else Color("#353947")
			draw_rect(Rect2(float(x), 2.0, 6.0, 3.0), stripe_c, true)
			draw_rect(Rect2(float(x), h - 5.0, 6.0, 3.0), stripe_c, true)
		for corner: Vector2 in [Vector2(2.0, 2.0), Vector2(w - 6.0, 2.0), Vector2(2.0, h - 6.0), Vector2(w - 6.0, h - 6.0)]:
			draw_rect(Rect2(corner, Vector2(4.0, 4.0)), Color("#9c663e"), true)
			draw_rect(Rect2(corner, Vector2(4.0, 4.0)), outline, false, 1.0)

		# Orange traffic cones at front corners
		for cone_p: Vector2 in [Vector2(8.0, h - 12.0), Vector2(w - 14.0, h - 12.0)]:
			draw_rect(Rect2(cone_p + Vector2(0.0, 4.0), Vector2(6.0, 2.0)), Color("#f27a24"), true)
			draw_rect(Rect2(cone_p + Vector2(1.0, 1.0), Vector2(4.0, 3.0)), Color("#f27a24"), true)
			draw_rect(Rect2(cone_p + Vector2(1.5, 2.0), Vector2(3.0, 1.0)), Color("#fff8e8"), true)

		# 2. AFFORDABLE state: Pulsing Ghost Blueprint wireframe simulating upcoming structure!
		if site_state == SiteState.AFFORDABLE:
			var pulse: float = 0.55 + 0.45 * sin(_time * 4.8)
			var bp_fill: Color = Color(0.33, 0.85, 0.95, 0.22 * pulse)
			var bp_line: Color = Color(0.55, 0.95, 1.0, 0.85 * pulse)
			draw_rect(Rect2(5.0, 5.0, w - 10.0, h - 10.0), bp_fill, true)
			_draw_blueprint_silhouette(bp_line)

		# Compact wooden signboard behind the centered label
		var sw: float = minf(w - 8.0, 54.0)
		var sx: float = (w - sw) * 0.5
		var sy: float = h * 0.5 - 12.0
		draw_rect(Rect2(sx + 6.0, sy + 20.0, 3.0, 6.0), Color("#78492c"), true)
		draw_rect(Rect2(sx + sw - 9.0, sy + 20.0, 3.0, 6.0), Color("#78492c"), true)
		var board_bg: Color = Color("#1d4558", 0.94) if site_state == SiteState.AFFORDABLE else Color("#523426", 0.94)
		var board_bd: Color = Color("#54d8f2") if site_state == SiteState.AFFORDABLE else Color("#cba97e")
		draw_rect(Rect2(sx, sy, sw, 23.0), board_bg, true)
		draw_rect(Rect2(sx, sy, sw, 23.0), board_bd, false, 1.2)

	elif site_state == SiteState.BUILDING:
		# 3. BUILDING state: Scaffolding + animated hammering builder + dust + slim progress bar!
		var ratio: float = clampf(_build_elapsed / maxf(0.1, BUILD_DURATION_SEC), 0.0, 1.0)
		draw_rect(Rect2(3.0, 3.0, w - 6.0, h - 6.0), Color("#c2b49f", 0.85), true)
		# Metallic scaffolding bars & cross-braces
		var sc_col: Color = Color("#7d7670")
		draw_rect(Rect2(4.0, 4.0, w - 8.0, h - 12.0), sc_col, false, 2.0)
		draw_line(Vector2(6.0, 6.0), Vector2(w - 6.0, h - 10.0), Color("#a19688"), 1.2)
		draw_line(Vector2(w - 6.0, 6.0), Vector2(6.0, h - 10.0), Color("#a19688"), 1.2)
		# Mini pixel construction worker with hard hat swinging hammer
		var cx: float = w * 0.5 + sin(_time * 8.0) * 4.0
		var cy: float = h * 0.5
		draw_rect(Rect2(cx - 4.0, cy - 2.0, 8.0, 9.0), Color("#f27a24"), true) # safety vest
		draw_rect(Rect2(cx - 4.0, cy - 7.0, 8.0, 5.0), Color("#ffba38"), true) # yellow hard hat
		var swing: float = sin(_time * 18.0)
		draw_line(Vector2(cx + 4.0, cy), Vector2(cx + 10.0, cy - 6.0 + swing * 7.0), Color("#9c663e"), 2.0)
		draw_rect(Rect2(cx + 9.0, cy - 8.0 + swing * 7.0, 4.0, 3.0), Color("#525766"), true)
		# Slim construction progress bar at bottom
		var bar_r: Rect2 = Rect2(6.0, h - 9.0, w - 12.0, 5.0)
		draw_rect(bar_r, Color("#252130"), true)
		draw_rect(Rect2(bar_r.position + Vector2(1.0, 1.0), Vector2((bar_r.size.x - 2.0) * ratio, 3.0)), Color("#58cf7a"), true)


func _draw_blueprint_silhouette(col: Color) -> void:
	var w: float = area_size.x
	var h: float = area_size.y
	# Outer dashed blueprint wireframe
	draw_rect(Rect2(5.0, 5.0, w - 10.0, h - 10.0), col, false, 1.5)
	match building_key:
		"parking":
			for i: int in range(1, 3):
				var lx: float = lerpf(8.0, w - 8.0, float(i) / 3.0)
				draw_line(Vector2(lx, 8.0), Vector2(lx, h * 0.42), col, 1.0)
				draw_line(Vector2(lx, h * 0.58), Vector2(lx, h - 8.0), col, 1.0)
		"garage", "car_wash":
			draw_rect(Rect2(10.0, 8.0, w - 20.0, h * 0.35), col, false, 1.2)
			draw_line(Vector2(w * 0.5, h * 0.48), Vector2(w * 0.5, h - 10.0), col, 1.2)
		"ev":
			draw_rect(Rect2(14.0, 10.0, 16.0, 24.0), col, false, 1.2)
			draw_rect(Rect2(w - 30.0, 10.0, 16.0, 24.0), col, false, 1.2)
		_:
			draw_rect(Rect2(10.0, 8.0, w - 20.0, h - 18.0), col, false, 1.2)
