class_name RevenueChartWidget
extends Control
## Custom procedural Donut Chart + Stacked Share Bar for Finance Report analytics.

var slices: Array[Dictionary] = [] # [{color: Color, share: float, label: String}]
var total_ips_text: String = "+$0/s"
var top_source_text: String = ""
var _font_bold: Font = null
var _font_reg: Font = null


func _ready() -> void:
	custom_minimum_size = Vector2(0, 128)
	_font_bold = load("res://assets/fonts/pixel_vi_bold.fnt") as Font
	_font_reg = load("res://assets/fonts/pixel_vi.fnt") as Font


func set_chart_data(new_slices: Array[Dictionary], ips_txt: String, top_txt: String) -> void:
	slices = new_slices
	total_ips_text = ips_txt
	top_source_text = top_txt
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 20.0 or h <= 20.0:
		return

	# Subtle dark card frame
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.14, 0.06, 0.09, 0.85), true)
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.45, 0.24, 0.28, 0.90), false, 1.5)

	# 1. Left-side Donut Chart
	var radius_out: float = minf(42.0, h * 0.34)
	var radius_in: float = radius_out * 0.56
	var center: Vector2 = Vector2(radius_out + 18.0, h * 0.44)
	draw_circle(center, radius_out + 2.0, Color(0.08, 0.04, 0.06, 1.0))

	var angle: float = -PI * 0.5
	var drew_any: bool = false
	for s: Dictionary in slices:
		var sh: float = float(s.get("share", 0.0))
		if sh <= 0.004:
			continue
		drew_any = true
		var sweep: float = sh * TAU
		var col: Color = s.get("color", Color("#f2ba3d")) as Color
		_draw_donut_wedge(center, radius_in, radius_out, angle, angle + sweep, col)
		angle += sweep

	if not drew_any:
		_draw_donut_wedge(center, radius_in, radius_out, 0.0, TAU, Color(0.32, 0.22, 0.26, 1.0))

	# Hollow inner ring + crisp ring outline
	draw_circle(center, radius_in, Color(0.14, 0.06, 0.09, 1.0))
	draw_arc(center, radius_in, 0.0, TAU, 32, Color(0.36, 0.18, 0.24, 1.0), 1.5)

	# 2. Right-side Summary Readout (Total $/s + Top Earner callout)
	var text_x: float = center.x + radius_out + 16.0
	var text_w: float = maxf(60.0, w - text_x - 10.0)
	if _font_bold != null:
		draw_string(_font_bold, Vector2(text_x, 34.0), total_ips_text, HORIZONTAL_ALIGNMENT_LEFT, text_w, 18, Color("#7bf28d"))
	if _font_reg != null and not top_source_text.is_empty():
		draw_string(_font_reg, Vector2(text_x, 56.0), top_source_text, HORIZONTAL_ALIGNMENT_LEFT, text_w, 12, Color("#ffe066"))

	# Top 3 inline legend dots right of donut
	var leg_y: float = 74.0
	var shown: int = 0
	for s: Dictionary in slices:
		var sh: float = float(s.get("share", 0.0))
		if sh <= 0.005 or shown >= 2:
			continue
		var col: Color = s.get("color", Color.WHITE) as Color
		draw_rect(Rect2(text_x, leg_y - 8.0, 8.0, 8.0), col, true)
		if _font_reg != null:
			var ltxt: String = "%s (%d%%)" % [str(s.get("label", "")), int(roundf(sh * 100.0))]
			draw_string(_font_reg, Vector2(text_x + 12.0, leg_y), ltxt, HORIZONTAL_ALIGNMENT_LEFT, text_w - 14.0, 11, Color("#f2e6d8"))
		leg_y += 15.0
		shown += 1

	# 3. Bottom Horizontal Stacked Share Bar across full width
	var bar_rect: Rect2 = Rect2(12.0, h - 18.0, w - 24.0, 10.0)
	draw_rect(bar_rect, Color(0.08, 0.04, 0.06, 1.0), true)
	var cur_x: float = bar_rect.position.x
	for s: Dictionary in slices:
		var sh: float = float(s.get("share", 0.0))
		if sh <= 0.002:
			continue
		var seg_w: float = bar_rect.size.x * sh
		var col: Color = s.get("color", Color.WHITE) as Color
		draw_rect(Rect2(cur_x, bar_rect.position.y + 1.0, maxf(2.0, seg_w - 1.0), bar_rect.size.y - 2.0), col, true)
		cur_x += seg_w
	draw_rect(bar_rect, Color(0.45, 0.24, 0.28, 0.9), false, 1.0)


func _draw_donut_wedge(center: Vector2, r_in: float, r_out: float, a0: float, a1: float, col: Color) -> void:
	var segs: int = maxi(4, int(ceilf(absf(a1 - a0) / (TAU / 40.0))))
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(segs + 1):
		var a: float = lerpf(a0, a1, float(i) / float(segs))
		pts.append(center + Vector2(cos(a), sin(a)) * r_out)
	for i: int in range(segs, -1, -1):
		var a: float = lerpf(a0, a1, float(i) / float(segs))
		pts.append(center + Vector2(cos(a), sin(a)) * r_in)
	draw_colored_polygon(pts, col)
