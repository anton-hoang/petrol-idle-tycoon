class_name SpeechBubble
extends Node2D
## Pooled cozy pixel-art speech bubble that pops above vehicles, customers,
## and named staff with fun Vietnamese/English barks!

signal finished(bubble: SpeechBubble)

var _elapsed: float = 0.0
var _duration: float = 2.4
var _start_pos: Vector2 = Vector2.ZERO
var _panel: PanelContainer = null
var _label: Label = null


func _ready() -> void:
	z_index = 14
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxTexture = UIThemeHelper.make_9slice("res://assets/sprites/ui/ui_speech_bubble_01.png", 6, 5, 6, 6)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 3.0
	_panel.add_theme_stylebox_override("panel", sb)

	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.theme = UIThemeHelper.get_pixel_theme()
	_label.add_theme_color_override("font_color", Color("#2a1c18"))
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(_label)
	add_child(_panel)


func launch(text: String, world_pos: Vector2, accent_color: Color = Color.WHITE, duration: float = 2.4) -> void:
	_elapsed = 0.0
	_duration = maxf(1.2, duration)
	_start_pos = world_pos
	position = world_pos
	modulate = Color(1, 1, 1, 1)
	scale = Vector2(0.5, 0.5)
	if _label != null:
		_label.text = text
		_panel.modulate = Color.WHITE.lerp(accent_color, 0.14)
		_panel.reset_size()
		# Center bubble cleanly above speaker
		var est_w: float = maxf(48.0, float(text.length()) * 5.6 + 14.0)
		_panel.position = Vector2(-est_w * 0.5, -18.0)


func _process(delta: float) -> void:
	_elapsed += delta
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	# Snappy pop-in during first 12%
	if t < 0.12:
		var s: float = lerpf(0.55, 1.06, t / 0.12)
		scale = Vector2(s, s)
	elif t < 0.20:
		var s: float = lerpf(1.06, 1.0, (t - 0.12) / 0.08)
		scale = Vector2(s, s)
	else:
		scale = Vector2.ONE

	position = _start_pos + Vector2(0.0, -8.0 * t)
	if t > 0.78:
		modulate.a = clampf(1.0 - (t - 0.78) / 0.22, 0.0, 1.0)
	if _elapsed >= _duration:
		finished.emit(self)
