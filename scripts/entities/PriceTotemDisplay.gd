class_name PriceTotemDisplay
extends Node2D
## Live pixel-LED fuel price display mounted on StationView's PriceTotem Sprite2D.
## - Draws crisp 3x5 LED digits ("$5.0", "$7.5", ...) directly inside the totem's LED screen
## - Automatically colors Green when market price rises / is above base, Red when it drops
## - Switches PriceTotem sprite across 3 visual tiers (Lv.1-5 / Lv.6-15 / Lv.16+)
## - Emits radiant neon night glow at Tier 3 (Lv.16+)

const PIXEL_GLYPHS: Dictionary = {
	"0": ["###", "#.#", "#.#", "#.#", "###"],
	"1": [".#.", "##.", ".#.", ".#.", "###"],
	"2": ["###", "..#", "###", "#..", "###"],
	"3": ["###", "..#", "###", "..#", "###"],
	"4": ["#.#", "#.#", "###", "..#", "..#"],
	"5": ["###", "#..", "###", "..#", "###"],
	"6": ["###", "#..", "###", "#.#", "###"],
	"7": ["###", "..#", "..#", "..#", "..#"],
	"8": ["###", "#.#", "###", "#.#", "###"],
	"9": ["###", "#.#", "###", "..#", "###"],
	"$": [".#.", "###", ".#.", "###", ".#."],
	".": [".", ".", ".", ".", "#"],
	"+": ["...", ".#.", "###", ".#.", "..."],
	"-": ["...", "...", "###", "...", "..."],
	"%": ["#.#", "..#", ".#.", "#..", "#.#"],
	"X": ["#.#", "#.#", ".#.", "#.#", "#.#"],
	"K": ["#.#", "#.#", "##.", "#.#", "#.#"],
	"U": ["#.#", "#.#", "#.#", "#.#", "###"],
	"P": ["##.", "#.#", "##.", "#..", "#.."],
	"D": ["##.", "#.#", "#.#", "#.#", "##."],
	"N": ["#.#", "###", "###", "#.#", "#.#"],
	" ": ["..", "..", "..", "..", ".."]
}

const COLOR_UP: Color = Color("#5ff57a")
const COLOR_DOWN: Color = Color("#ff5b54")
const COLOR_NEUTRAL: Color = Color("#ffe066")

var current_price: float = 5.0
var market_mult: float = 1.0
var last_price: float = 5.0
var trend_dir: int = 0 # +1 up (green), -1 down (red), 0 neutral
var visual_tier: int = 1

var _flash_timer: float = 0.0
var _night_factor: float = 0.0
var _pulse_time: float = 0.0
var _tex_tiers: Array[Texture2D] = []


func _ready() -> void:
	z_index = 2
	_tex_tiers = [
		load("res://assets/sprites/props/prop_price_totem_lv1_01.png") as Texture2D,
		load("res://assets/sprites/props/prop_price_totem_lv2_01.png") as Texture2D,
		load("res://assets/sprites/props/prop_price_totem_lv3_01.png") as Texture2D
	]
	if EventBus != null:
		EventBus.market_price_changed.connect(_on_market_price_changed)
		EventBus.day_night_updated.connect(_on_day_night_updated)
		EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
		EventBus.game_loaded.connect(func(_ok: bool) -> void: refresh_all())
		EventBus.prestige_completed.connect(func(_e: int, _t: int) -> void: refresh_all())
	refresh_all()


func refresh_all() -> void:
	var sign_lvl: int = GameState.get_upgrade_level("signage_lights") if GameState != null else 0
	set_visual_tier(EconomyManager.get_visual_tier(sign_lvl))
	if EconomyManager != null:
		current_price = EconomyManager.get_effective_fuel_price()
	if GameState != null:
		market_mult = GameState.market_multiplier * GameState.event_fuel_price_mult
	last_price = current_price
	_update_trend_dir()
	queue_redraw()


func set_visual_tier(tier: int) -> void:
	visual_tier = clampi(tier, 1, 3)
	var parent_sp: Sprite2D = get_parent() as Sprite2D
	if parent_sp != null and visual_tier - 1 < _tex_tiers.size():
		var t: Texture2D = _tex_tiers[visual_tier - 1]
		if t != null:
			parent_sp.texture = t
	queue_redraw()


func _on_upgrade_purchased(uid: String, new_level: int, _added: int, _cost: float) -> void:
	if uid == "signage_lights":
		var new_tier: int = EconomyManager.get_visual_tier(new_level)
		if new_tier != visual_tier:
			set_visual_tier(new_tier)
			_flash_timer = 0.8


func _on_market_price_changed(mult: float, effective_price: float) -> void:
	var prev: float = current_price
	market_mult = mult
	current_price = effective_price
	if effective_price > prev + 0.05:
		trend_dir = 1
	elif effective_price < prev - 0.05:
		trend_dir = -1
	else:
		_update_trend_dir()
	last_price = effective_price
	_flash_timer = 0.65
	queue_redraw()


func _update_trend_dir() -> void:
	if market_mult > 1.03:
		trend_dir = 1
	elif market_mult < 0.97:
		trend_dir = -1
	else:
		trend_dir = 0


func _on_day_night_updated(_tod: float, _is_night: bool) -> void:
	var nf: float = GameState.time_manager.get_night_factor() if GameState != null else 0.0
	if absf(nf - _night_factor) > 0.02:
		_night_factor = nf
		queue_redraw()


func _process(delta: float) -> void:
	var dirty: bool = false
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		dirty = true
	if visual_tier >= 3 or _night_factor > 0.12:
		_pulse_time += delta * 3.8
		dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	# PriceTotem Sprite2D is 44x86 centered with offset=(0, -37),
	# so texture (0,0) maps to local (-22, -80).
	# Dark LED box inside texture is x=18..40 (local -4..+18, width=22),
	# Top row y=45..53 (local -35..-27), Bottom row y=55..64 (local -25..-16).
	var led_col: Color = COLOR_NEUTRAL
	if trend_dir > 0:
		led_col = COLOR_UP
	elif trend_dir < 0:
		led_col = COLOR_DOWN

	if _flash_timer > 0.0:
		led_col = led_col.lerp(Color.WHITE, clampf(_flash_timer * 0.9, 0.0, 0.65))

	# Tier 3 radiant neon glow around the sign & crown (extra strong at night!)
	if visual_tier >= 3:
		var pulse: float = 0.55 + 0.45 * sin(_pulse_time)
		var night_boost: float = 0.22 + _night_factor * 0.65
		# Crown beacon glow
		draw_circle(Vector2(-12.0, -76.0), 7.0 + pulse * 2.5, Color(1.0, 0.88, 0.36, 0.30 * night_boost))
		# Signage halo
		draw_rect(Rect2(-6.0, -68.0, 27.0, 56.0), Color(0.28, 0.92, 0.98, 0.16 * night_boost), false, 1.5)
		draw_rect(Rect2(-5.0, -36.0, 25.0, 22.0), Color(led_col.r, led_col.g, led_col.b, 0.18 * night_boost), true)
	elif _night_factor > 0.15:
		# Subtle LED screen glow at night for Tier 1 & 2
		draw_rect(Rect2(-4.0, -35.0, 23.0, 20.0), Color(led_col.r, led_col.g, led_col.b, 0.12 * _night_factor), true)

	# Row 1: Live Fuel Price ("$5.0", "$7.5", "$12")
	var price_str: String = _format_compact_price(current_price)
	var pw: int = _measure_pixel_text(price_str)
	var px_start: int = -4 + maxi(0, (22 - pw) / 2)
	_draw_pixel_text(price_str, Vector2(float(px_start), -33.0), led_col)

	# Row 2: Trend Arrow + Market % delta (e.g. ▲+20%, ▼-15%, or 1.0X)
	var pct_delta: int = int(roundf((market_mult - 1.0) * 100.0))
	if trend_dir > 0:
		_draw_arrow_up(Vector2(-2.0, -23.0), COLOR_UP)
		var tag_up: String = "+%d%%" % maxi(1, abs(pct_delta)) if pct_delta != 0 else "UP"
		_draw_pixel_text(tag_up, Vector2(3.0, -23.0), COLOR_UP)
	elif trend_dir < 0:
		_draw_arrow_down(Vector2(-2.0, -23.0), COLOR_DOWN)
		var tag_dn: String = "-%d%%" % maxi(1, abs(pct_delta)) if pct_delta != 0 else "DN"
		_draw_pixel_text(tag_dn, Vector2(3.0, -23.0), COLOR_DOWN)
	else:
		var mult_str: String = "%.1fX" % market_mult
		var mw: int = _measure_pixel_text(mult_str)
		var mx_start: int = -4 + maxi(0, (22 - mw) / 2)
		_draw_pixel_text(mult_str, Vector2(float(mx_start), -23.0), COLOR_NEUTRAL)


func _format_compact_price(val: float) -> String:
	if val >= 100.0:
		return "$%d" % int(roundf(val))
	if val >= 10.0:
		return "$%.0f" % val
	return "$%.1f" % val


func _measure_pixel_text(text: String) -> int:
	var w: int = 0
	for i: int in range(text.length()):
		var ch: String = text[i]
		var rows: Array = PIXEL_GLYPHS.get(ch, PIXEL_GLYPHS[" "]) as Array
		w += (rows[0] as String).length()
		if i < text.length() - 1:
			w += 1
	return w


func _draw_pixel_text(text: String, origin: Vector2, col: Color) -> void:
	var cx: float = origin.x
	for i: int in range(text.length()):
		var ch: String = text[i]
		var rows: Array = PIXEL_GLYPHS.get(ch, PIXEL_GLYPHS[" "]) as Array
		var gw: int = (rows[0] as String).length()
		for ry: int in range(rows.size()):
			var row_s: String = rows[ry] as String
			for rx: int in range(gw):
				if row_s[rx] == "#":
					draw_rect(Rect2(cx + float(rx), origin.y + float(ry), 1.0, 1.0), col, true)
		cx += float(gw + 1)


func _draw_arrow_up(origin: Vector2, col: Color) -> void:
	draw_rect(Rect2(origin.x + 1.0, origin.y, 1.0, 1.0), col, true)
	draw_rect(Rect2(origin.x, origin.y + 1.0, 3.0, 1.0), col, true)
	draw_rect(Rect2(origin.x + 1.0, origin.y + 2.0, 1.0, 2.0), col, true)


func _draw_arrow_down(origin: Vector2, col: Color) -> void:
	draw_rect(Rect2(origin.x + 1.0, origin.y, 1.0, 2.0), col, true)
	draw_rect(Rect2(origin.x, origin.y + 2.0, 3.0, 1.0), col, true)
	draw_rect(Rect2(origin.x + 1.0, origin.y + 3.0, 1.0, 1.0), col, true)
