class_name StationCamera
extends Camera2D
## Mobile-first 2D camera for Portrait (270x480) and tall phone screens.
## Supports smooth 1-finger touch/mouse drag panning across the 480px station plaza,
## quick-jump zone focus (Parking / Station / Car Wash), and 1x / Overview zoom toggle.

const WORLD_WIDTH: float = 560.0
const WORLD_CENTER_Y: float = 140.0
const ZONE_X: Dictionary = {
	"parking": 135.0,
	"station": 310.0,
	"car_wash": 425.0
}

var is_overview_zoom: bool = false
var _target_x: float = 310.0
var _target_zoom: float = 1.0
var _is_dragging: bool = false
var _last_drag_x: float = 0.0
var _modal_blocking: bool = false


func _ready() -> void:
	enabled = true
	position = Vector2(_target_x, WORLD_CENTER_Y)
	zoom = Vector2.ONE
	get_viewport().size_changed.connect(_clamp_camera_target)
	_clamp_camera_target()


func set_modal_open(open: bool) -> void:
	_modal_blocking = open
	if open:
		_is_dragging = false


func focus_zone(zone_id: String) -> void:
	if ZONE_X.has(zone_id):
		if is_overview_zoom:
			is_overview_zoom = false
			_target_zoom = 1.0
		_target_x = float(ZONE_X[zone_id])
		_clamp_camera_target()


func toggle_overview_zoom() -> bool:
	is_overview_zoom = not is_overview_zoom
	if is_overview_zoom:
		var vp_w: float = maxf(200.0, get_viewport_rect().size.x)
		_target_zoom = clampf(vp_w / WORLD_WIDTH, 0.45, 1.0)
		_target_x = WORLD_WIDTH * 0.5
	else:
		_target_zoom = 1.0
		_target_x = float(ZONE_X["station"])
	_clamp_camera_target()
	return is_overview_zoom


func _unhandled_input(event: InputEvent) -> void:
	if _modal_blocking:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.index == 0:
			_is_dragging = touch.pressed
			_last_drag_x = touch.position.x
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == 0 and not is_overview_zoom:
			_target_x -= drag.relative.x / maxf(0.4, zoom.x)
			_clamp_camera_target()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_is_dragging = mb.pressed
			_last_drag_x = mb.position.x
	elif event is InputEventMouseMotion and _is_dragging and not is_overview_zoom:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var dx: float = mm.position.x - _last_drag_x
		_last_drag_x = mm.position.x
		_target_x -= dx / maxf(0.4, zoom.x)
		_clamp_camera_target()


func _process(delta: float) -> void:
	var z_val: float = lerpf(zoom.x, _target_zoom, clampf(delta * 10.0, 0.0, 1.0))
	zoom = Vector2(z_val, z_val)
	_clamp_camera_target()
	position.x = lerpf(position.x, _target_x, clampf(delta * 12.0, 0.0, 1.0))
	position.y = WORLD_CENTER_Y


func _clamp_camera_target() -> void:
	var vp_w: float = maxf(100.0, get_viewport_rect().size.x)
	var half_visible_w: float = (vp_w / maxf(0.4, _target_zoom)) * 0.5
	if half_visible_w >= WORLD_WIDTH * 0.5:
		_target_x = WORLD_WIDTH * 0.5
	else:
		_target_x = clampf(_target_x, half_visible_w, WORLD_WIDTH - half_visible_w)
