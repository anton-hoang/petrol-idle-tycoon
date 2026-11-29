class_name TankerTruck
extends Node2D
## Automatic & emergency fuel delivery tanker truck that refills the underground tank.

enum State {
	IDLE,
	DRIVING_IN,
	UNLOADING,
	DRIVING_OUT
}

var state: State = State.IDLE
var park_x: float = 204.0
var spawn_x: float = -176.0
var exit_x: float = 744.0
var speed_px: float = 84.0

var _liters_to_deliver: float = 0.0
var _delivery_duration: float = 4.0
var _delivery_elapsed: float = 0.0
var _delivery_cost: float = 0.0
var _frames: Array[Texture2D] = []
var _anim_timer: float = 0.0
var _frame_idx: int = 0

@onready var sprite: Sprite2D = $Sprite2D
@onready var progress_bg: ColorRect = $ProgressBg
@onready var progress_fill: ColorRect = $ProgressBg/ProgressFill


func _ready() -> void:
	for i: int in range(1, 5):
		var t: Texture2D = load("res://assets/sprites/vehicles/vehicle_tanker_run_0%d.png" % i) as Texture2D
		if t != null:
			_frames.append(t)
	if not _frames.is_empty():
		sprite.texture = _frames[0]
	visible = false
	progress_bg.visible = false


func is_busy() -> bool:
	return state != State.IDLE


func dispatch_delivery(liters: float, cost: float, duration: float) -> void:
	if is_busy():
		return
	_liters_to_deliver = maxf(1.0, liters)
	_delivery_cost = maxf(0.0, cost)
	_delivery_duration = maxf(0.8, duration)
	_delivery_elapsed = 0.0
	position.x = spawn_x
	visible = true
	progress_bg.visible = false
	state = State.DRIVING_IN
	AudioManager.play_sfx("horn", 0.12)


func _process(delta: float) -> void:
	match state:
		State.IDLE:
			return
		State.DRIVING_IN:
			_animate(delta)
			position.x = minf(park_x, position.x + speed_px * delta)
			if absf(position.x - park_x) <= 0.5:
				state = State.UNLOADING
				progress_bg.visible = true
				progress_fill.size.x = 0.0
		State.UNLOADING:
			var step: float = minf(delta, _delivery_duration - _delivery_elapsed)
			_delivery_elapsed += step
			var ratio: float = clampf(_delivery_elapsed / _delivery_duration, 0.0, 1.0)
			progress_fill.size.x = progress_bg.size.x * ratio
			var add_l: float = _liters_to_deliver * (step / _delivery_duration)
			GameState.add_fuel(add_l, 0.0)
			if _delivery_elapsed >= _delivery_duration:
				EventBus.floating_text_requested.emit(
					"+%dL" % int(roundf(_liters_to_deliver)),
					global_position + Vector2(0.0, -18.0),
					Color("#63d4a3")
				)
				if _delivery_cost > 0.0:
					EventBus.floating_text_requested.emit(
						"-" + NumberFormatter.format_currency(_delivery_cost),
						global_position + Vector2(0.0, -28.0),
						Color("#e86a73")
					)
				progress_bg.visible = false
				state = State.DRIVING_OUT
		State.DRIVING_OUT:
			_animate(delta)
			position.x += speed_px * 1.2 * delta
			if position.x >= exit_x:
				state = State.IDLE
				visible = false


func _animate(delta: float) -> void:
	if _frames.size() <= 1:
		return
	_anim_timer += delta
	if _anim_timer >= 0.14:
		_anim_timer = 0.0
		_frame_idx = (_frame_idx + 1) % _frames.size()
		sprite.texture = _frames[_frame_idx]
