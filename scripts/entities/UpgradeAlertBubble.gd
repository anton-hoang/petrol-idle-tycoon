class_name UpgradeAlertBubble
extends Node2D
## Bouncing pixel "!" indicator floating above a station building whenever
## at least one upgrade belonging to that building is currently affordable.

var base_position: Vector2 = Vector2.ZERO
var _phase: float = 0.0


func setup(world_pos: Vector2, phase_offset: float = 0.0) -> void:
	base_position = world_pos
	position = world_pos
	_phase = phase_offset
	z_index = 11
	visible = false
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_phase += delta * 5.8
	position.y = base_position.y + sin(_phase) * 2.6


func _draw() -> void:
	# Speech-pin triangle
	var tri: PackedVector2Array = PackedVector2Array([
		Vector2(-3.0, 5.0),
		Vector2(3.0, 5.0),
		Vector2(0.0, 10.0)
	])
	draw_colored_polygon(tri, Color("#24171d"))
	# Outer border circle + red fill + warm highlight
	draw_circle(Vector2.ZERO, 8.2, Color("#24171d"))
	draw_circle(Vector2.ZERO, 6.6, Color("#e04842"))
	draw_arc(Vector2.ZERO, 5.6, -PI * 0.85, -PI * 0.15, 10, Color("#ff8a75"), 1.3, false)
	# Crisp pixel "!" mark
	draw_rect(Rect2(-1.2, -4.4, 2.4, 5.2), Color("#fff8e6"))
	draw_rect(Rect2(-1.2, 2.0, 2.4, 2.2), Color("#fff8e6"))
