class_name LockedBuildingOverlay
extends Node2D
## Dimmed lock overlay + pixel padlock badge rendered over locked station zones
## (Mini-Mart, Parking Lot, Car Wash, Tire Garage, EV Charger) until unlocked.

var area_size: Vector2 = Vector2(54.0, 54.0)
var _lock_tex: Texture2D = null
var _label_node: Label = null


func setup(rect: Rect2) -> void:
	position = rect.position
	area_size = rect.size
	z_index = 6
	_lock_tex = load("res://assets/sprites/ui/ui_icon_lock_0.png") as Texture2D

	_label_node = Label.new()
	_label_node.text = Localization.tr_key("building_locked_tag") if Localization != null else "KHÓA"
	_label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label_node.size = Vector2(area_size.x, 14.0)
	_label_node.position = Vector2(0.0, area_size.y * 0.5 + 4.0)
	_label_node.add_theme_color_override("font_color", Color("#f7e7c6"))
	_label_node.add_theme_color_override("font_shadow_color", Color("#24171d"))
	_label_node.add_theme_constant_override("shadow_offset_x", 1)
	_label_node.add_theme_constant_override("shadow_offset_y", 1)
	_label_node.add_theme_font_size_override("font_size", 11)
	_label_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label_node)
	queue_redraw()


func refresh_text() -> void:
	if _label_node != null and Localization != null:
		_label_node.text = Localization.tr_key("building_locked_tag")


func _draw() -> void:
	# Subtle dark shade over locked area
	draw_rect(Rect2(Vector2.ZERO, area_size), Color(0.09, 0.06, 0.10, 0.44), true)
	draw_rect(Rect2(Vector2.ZERO, area_size), Color(0.141, 0.090, 0.114, 0.78), false, 1.5)
	# Center padlock medallion
	var center: Vector2 = area_size * 0.5 - Vector2(0.0, 4.0)
	draw_circle(center, 10.5, Color("#24171d"))
	draw_circle(center, 8.8, Color("#522228"))
	if _lock_tex != null:
		draw_texture_rect(_lock_tex, Rect2(center - Vector2(6.0, 6.0), Vector2(12.0, 12.0)), false)
