class_name FloatingText
extends Node2D
## Pooled floating bitmap text (e.g. "+$25") that rises and fades out.

signal finished(node: FloatingText)

var _elapsed: float = 0.0
var _duration: float = 0.85
var _velocity_y: float = -22.0
var _label: Label = null


func _ready() -> void:
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position = Vector2(-28.0, -6.0)
	_label.size = Vector2(56.0, 12.0)
	var font: FontFile = load("res://assets/fonts/pixel_vi.fnt") as FontFile
	if font != null:
		_label.add_theme_font_override("font", font)
		_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_shadow_color", Color(0.08, 0.06, 0.08, 1.0))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_label)


func launch(text: String, start_pos: Vector2, color: Color) -> void:
	global_position = start_pos
	_elapsed = 0.0
	if _label != null:
		_label.text = text
		_label.add_theme_color_override("font_color", color)
	modulate = Color(1.0, 1.0, 1.0, 1.0)


func _process(delta: float) -> void:
	_elapsed += delta
	position.y += _velocity_y * delta
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	modulate.a = 1.0 - maxf(0.0, (t - 0.45) / 0.55)
	if _elapsed >= _duration:
		finished.emit(self)
