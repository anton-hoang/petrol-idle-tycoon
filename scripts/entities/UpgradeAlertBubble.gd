class_name UpgradeAlertBubble
extends Node2D
## Low-noise corner pulse dot pinned to the upper-right corner of a building
## (replaces loud red "!" balloons covering building roofs).
## StationView enforces MAX 2 dots visible simultaneously, prioritized by highest ROI.

var base_position: Vector2 = Vector2.ZERO
var _phase: float = 0.0
var _accent_color: Color = Color("#58cf7a")


func setup(world_pos: Vector2, phase_offset: float = 0.0, accent: Color = Color("#58cf7a")) -> void:
	base_position = world_pos
	position = world_pos
	_phase = phase_offset
	_accent_color = accent
	z_index = 11
	visible = false
	queue_redraw()


func set_accent(accent: Color) -> void:
	_accent_color = accent
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_phase += delta * 3.4
	queue_redraw()


func _draw() -> void:
	# Soft expanding outer pulse ring (non-intrusive, never overlaps building center)
	var t: float = fmod(_phase, TAU) / TAU
	var ring_r: float = lerpf(4.5, 10.5, t)
	var ring_a: float = (1.0 - t) * 0.72
	draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 18, Color(_accent_color.r, _accent_color.g, _accent_color.b, ring_a), 1.4, false)
	# Compact dark-rimmed pixel corner dot
	draw_circle(Vector2.ZERO, 4.6, Color("#252130"))
	draw_circle(Vector2.ZERO, 3.4, _accent_color)
	draw_rect(Rect2(-1.2, -1.6, 1.5, 1.5), Color("#fff8e8"), true)
