class_name CircularProgressIcon
extends Node2D
## Compact circular progress ring + centered pixel icon for world entities
## (replaces cluttered text like "3h/3h" on parked/garage/EV cars).

var progress: float = 0.0:
	set(value):
		var c: float = clampf(value, 0.0, 1.0)
		if absf(c - progress) > 0.005:
			progress = c
			queue_redraw()

var radius: float = 9.0
var ring_width: float = 2.6
var ring_color: Color = Color("#60c99a"):
	set(value):
		ring_color = value
		queue_redraw()
var track_color: Color = Color(0.22, 0.16, 0.20, 0.92)
var bg_color: Color = Color(0.141, 0.090, 0.114, 0.90)
var icon_texture: Texture2D = null:
	set(value):
		icon_texture = value
		queue_redraw()


func setup(tex: Texture2D, col: Color, rad: float = 9.0) -> void:
	icon_texture = tex
	ring_color = col
	radius = rad
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius + 1.2, bg_color)
	draw_arc(Vector2.ZERO, radius - 0.5, 0.0, TAU, 24, track_color, ring_width, false)
	if progress > 0.01:
		var start_a: float = -PI * 0.5
		var end_a: float = start_a + TAU * progress
		draw_arc(Vector2.ZERO, radius - 0.5, start_a, end_a, 24, ring_color, ring_width, false)
	if icon_texture != null:
		var half: float = radius * 0.58
		draw_texture_rect(icon_texture, Rect2(-half, -half, half * 2.0, half * 2.0), false)
