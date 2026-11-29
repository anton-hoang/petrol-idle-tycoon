class_name StationCamera
extends Camera2D
## Expanded 2D Portrait Camera for Gas Empire (800x960 explorable neighborhood):
## - Free 2D drag panning (up, down, left, right) with smooth inertial glide
## - Smooth 2-finger pinch-to-zoom, trackpad magnify, mouse wheel & +/- zoom (0.62x .. 2.25x)
## - Clean clamping inside expanded world bounds (-120..680, -260..700) so no black void ever shows
## - Distinguishes crisp taps (<10px movement) from drags and emits `world_tapped(world_pos)`.

signal world_tapped(world_pos: Vector2)

const WORLD_MIN_X: float = -120.0
const WORLD_MAX_X: float = 680.0
const WORLD_MIN_Y: float = -260.0
const WORLD_MAX_Y: float = 700.0
const STATION_ANCHOR_X: float = 336.0
const STATION_ANCHOR_Y: float = 228.0
const TARGET_VISIBLE_WORLD_W: float = 408.0
const DEFAULT_ZOOM: float = 0.88
const MIN_ZOOM: float = 0.62
const MAX_ZOOM: float = 2.25
const TAP_SLOP_PX: float = 10.0

const ZONE_POS: Dictionary = {
	"parking": Vector2(140.0, 200.0),
	"station": Vector2(336.0, 228.0),
	"car_wash": Vector2(445.0, 200.0),
	"rival": Vector2(336.0, 388.0)
}

var is_overview_zoom: bool = false
var _target_pos: Vector2 = Vector2(336.0, 228.0)
var _target_zoom: float = DEFAULT_ZOOM
var _modal_blocking: bool = false

var _hud_top_px: float = 86.0
var _bottom_occupied_px: float = 58.0

var _is_dragging: bool = false
var _press_screen_pos: Vector2 = Vector2.ZERO
var _last_drag_pos: Vector2 = Vector2.ZERO
var _drag_total_dist: float = 0.0
var _pan_velocity: Vector2 = Vector2.ZERO
var _touches: Dictionary = {} # touch_index -> Vector2 screen pos
var _pinch_prev_dist: float = 0.0


func _ready() -> void:
	enabled = true
	_target_zoom = _get_responsive_default_zoom()
	zoom = Vector2(_target_zoom, _target_zoom)
	_target_pos = Vector2(STATION_ANCHOR_X, _compute_centered_world_y())
	_clamp_camera_target()
	position = _target_pos

	EventBus.ui_bottom_sheet_height_changed.connect(_on_bottom_sheet_height_changed)
	get_viewport().size_changed.connect(_on_viewport_resized)


func _get_responsive_default_zoom() -> float:
	## Keeps Player Station (~224px) AND Rival Station (~224px) 100% unclipped horizontally
	## across every portrait aspect ratio from 9:16 (360x640) to 9:20 (360x800).
	var vp_w: float = maxf(320.0, get_viewport_rect().size.x)
	return clampf(vp_w / TARGET_VISIBLE_WORLD_W, maxf(MIN_ZOOM, 0.78), 1.05)


func set_modal_open(open: bool) -> void:
	_modal_blocking = open
	if open:
		_is_dragging = false
		_pan_velocity = Vector2.ZERO
		_touches.clear()
		_pinch_prev_dist = 0.0


func focus_zone(zone_id: String) -> void:
	if ZONE_POS.has(zone_id):
		var zp: Vector2 = ZONE_POS[zone_id] as Vector2
		is_overview_zoom = false
		_pan_velocity = Vector2.ZERO
		_target_zoom = maxf(DEFAULT_ZOOM, _target_zoom)
		_target_pos.x = zp.x
		_target_pos.y = zp.y if zone_id == "rival" else _compute_centered_world_y()
		_clamp_camera_target()


func set_camera_view(world_center: Vector2, zoom_level: float, instant: bool = false) -> void:
	_pan_velocity = Vector2.ZERO
	_apply_zoom(zoom_level)
	_target_pos = world_center
	_clamp_camera_target()
	if instant:
		zoom = Vector2(_target_zoom, _target_zoom)
		position = _target_pos


func toggle_overview_zoom() -> bool:
	is_overview_zoom = not is_overview_zoom
	_pan_velocity = Vector2.ZERO
	if is_overview_zoom:
		var safe_min: float = _get_safe_min_zoom()
		_target_zoom = safe_min
		_target_pos = Vector2((WORLD_MIN_X + WORLD_MAX_X) * 0.5, 220.0)
	else:
		_target_zoom = _get_responsive_default_zoom()
		_target_pos = Vector2(STATION_ANCHOR_X, _compute_centered_world_y())
	_clamp_camera_target()
	return is_overview_zoom


func _on_bottom_sheet_height_changed(sheet_h: float, _expanded: bool) -> void:
	_bottom_occupied_px = 58.0 + sheet_h
	_target_pos.y = _compute_centered_world_y()
	_clamp_camera_target()


func _on_viewport_resized() -> void:
	_apply_zoom(_target_zoom)
	_clamp_camera_target()


func _compute_centered_world_y() -> float:
	var vp_h: float = maxf(480.0, get_viewport_rect().size.y)
	var visible_top: float = _hud_top_px
	var visible_bottom: float = maxf(visible_top + 120.0, vp_h - _bottom_occupied_px)
	var band_mid_y: float = (visible_top + visible_bottom) * 0.5
	var vp_mid_y: float = vp_h * 0.5
	var offset_world_y: float = (vp_mid_y - band_mid_y) / maxf(0.5, _target_zoom)
	return STATION_ANCHOR_Y + offset_world_y


func _get_safe_min_zoom() -> float:
	var vp_size: Vector2 = get_viewport_rect().size
	var world_w: float = WORLD_MAX_X - WORLD_MIN_X
	var world_h: float = WORLD_MAX_Y - WORLD_MIN_Y
	var min_z_x: float = vp_size.x / maxf(1.0, world_w)
	var min_z_y: float = vp_size.y / maxf(1.0, world_h)
	return maxf(MIN_ZOOM, maxf(min_z_x, min_z_y))


func _unhandled_input(event: InputEvent) -> void:
	if _modal_blocking:
		return

	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			_touches[touch.index] = touch.position
			_pan_velocity = Vector2.ZERO
			if _touches.size() == 1:
				_is_dragging = true
				_press_screen_pos = touch.position
				_last_drag_pos = touch.position
				_drag_total_dist = 0.0
			elif _touches.size() == 2:
				_is_dragging = false
				var pts: Array = _touches.values()
				_pinch_prev_dist = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
		else:
			var was_single_tap: bool = (_touches.size() == 1 and _drag_total_dist < TAP_SLOP_PX and _pinch_prev_dist <= 0.01)
			_touches.erase(touch.index)
			if _touches.size() < 2:
				_pinch_prev_dist = 0.0
			if _touches.is_empty():
				_is_dragging = false
				if was_single_tap:
					_pan_velocity = Vector2.ZERO
					_emit_tap_at_screen(touch.position)

	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		_touches[drag.index] = drag.position
		if _touches.size() >= 2:
			var pts: Array = _touches.values()
			var cur_dist: float = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
			if _pinch_prev_dist > 10.0 and cur_dist > 10.0:
				var ratio: float = cur_dist / _pinch_prev_dist
				_apply_zoom(_target_zoom * ratio)
			_pinch_prev_dist = cur_dist
			_drag_total_dist = TAP_SLOP_PX * 2.0
		elif drag.index == 0 and _is_dragging:
			_drag_total_dist += drag.relative.length()
			var world_delta: Vector2 = -drag.relative / maxf(0.4, zoom.x)
			_target_pos += world_delta
			_pan_velocity = world_delta * 18.0
			_clamp_camera_target()

	elif event is InputEventMagnifyGesture:
		var mg: InputEventMagnifyGesture = event as InputEventMagnifyGesture
		_apply_zoom(_target_zoom * mg.factor)

	elif event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_EQUAL or ke.keycode == KEY_KP_ADD:
				_apply_zoom(_target_zoom * 1.15)
			elif ke.keycode == KEY_MINUS or ke.keycode == KEY_KP_SUBTRACT:
				_apply_zoom(_target_zoom / 1.15)

	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_apply_zoom(_target_zoom * 1.12)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_apply_zoom(_target_zoom / 1.12)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_is_dragging = true
				_pan_velocity = Vector2.ZERO
				_press_screen_pos = mb.position
				_last_drag_pos = mb.position
				_drag_total_dist = 0.0
			else:
				var was_tap: bool = _is_dragging and _drag_total_dist < TAP_SLOP_PX
				_is_dragging = false
				if was_tap:
					_pan_velocity = Vector2.ZERO
					_emit_tap_at_screen(mb.position)

	elif event is InputEventMouseMotion and _is_dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var delta_v: Vector2 = mm.position - _last_drag_pos
		_last_drag_pos = mm.position
		_drag_total_dist += delta_v.length()
		var world_delta: Vector2 = -delta_v / maxf(0.4, zoom.x)
		_target_pos += world_delta
		_pan_velocity = world_delta * 16.0
		_clamp_camera_target()


func _apply_zoom(new_zoom: float) -> void:
	var safe_min: float = _get_safe_min_zoom()
	_target_zoom = clampf(new_zoom, safe_min, MAX_ZOOM)
	is_overview_zoom = _target_zoom <= safe_min + 0.05
	_clamp_camera_target()


func _emit_tap_at_screen(screen_pos: Vector2) -> void:
	var inv_xform: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	var world_pt: Vector2 = inv_xform * screen_pos
	world_tapped.emit(world_pt)


func _process(delta: float) -> void:
	# Smooth inertial pan glide after finger/mouse release
	if not _is_dragging and _pan_velocity.length_squared() > 4.0:
		_target_pos += _pan_velocity * delta
		_pan_velocity = _pan_velocity.lerp(Vector2.ZERO, clampf(delta * 7.5, 0.0, 1.0))
		_clamp_camera_target()
	elif not _is_dragging:
		_pan_velocity = Vector2.ZERO

	var z_val: float = lerpf(zoom.x, _target_zoom, clampf(delta * 10.0, 0.0, 1.0))
	zoom = Vector2(z_val, z_val)
	_clamp_camera_target()
	position = position.lerp(_target_pos, clampf(delta * 12.0, 0.0, 1.0))


func _clamp_camera_target() -> void:
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x < 10.0 or vp_size.y < 10.0:
		return
	var z: float = maxf(0.45, _target_zoom)
	var half_w: float = (vp_size.x / z) * 0.5
	var half_h: float = (vp_size.y / z) * 0.5

	var world_w: float = WORLD_MAX_X - WORLD_MIN_X
	var world_h: float = WORLD_MAX_Y - WORLD_MIN_Y

	if half_w >= world_w * 0.5:
		_target_pos.x = (WORLD_MIN_X + WORLD_MAX_X) * 0.5
	else:
		_target_pos.x = clampf(_target_pos.x, WORLD_MIN_X + half_w, WORLD_MAX_X - half_w)

	if half_h >= world_h * 0.5:
		_target_pos.y = (WORLD_MIN_Y + WORLD_MAX_Y) * 0.5
	else:
		_target_pos.y = clampf(_target_pos.y, WORLD_MIN_Y + half_h, WORLD_MAX_Y - half_h)
