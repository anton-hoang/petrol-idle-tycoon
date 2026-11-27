class_name CoinFX
extends Node2D
## Pooled pixel coin that pops upward then magnetizes toward the HUD money counter.

signal finished(node: CoinFX)

var _elapsed: float = 0.0
var _duration: float = 0.65
var _start_pos: Vector2 = Vector2.ZERO
var _peak_pos: Vector2 = Vector2.ZERO
var _target_pos: Vector2 = Vector2(36.0, 10.0)
var _frames: Array[Texture2D] = []
var _sprite: Sprite2D = null


func _ready() -> void:
	_sprite = Sprite2D.new()
	add_child(_sprite)
	for i: int in range(2):
		var t: Texture2D = load("res://assets/sprites/fx/fx_coin_%d.png" % i) as Texture2D
		if t != null:
			_frames.append(t)
	if not _frames.is_empty():
		_sprite.texture = _frames[0]


func launch(from_pos: Vector2, to_pos: Vector2) -> void:
	_start_pos = from_pos
	_target_pos = to_pos
	_peak_pos = from_pos + Vector2(randf_range(-16.0, 16.0), randf_range(-20.0, -10.0))
	global_position = from_pos
	_elapsed = 0.0


func _process(delta: float) -> void:
	_elapsed += delta
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	if t < 0.35:
		var k: float = t / 0.35
		global_position = _start_pos.lerp(_peak_pos, 1.0 - pow(1.0 - k, 2.0))
	else:
		var k: float = (t - 0.35) / 0.65
		global_position = _peak_pos.lerp(_target_pos, k * k)

	if _frames.size() >= 2 and _sprite != null:
		var fi: int = int(floorf(_elapsed * 14.0)) % _frames.size()
		_sprite.texture = _frames[fi]

	if _elapsed >= _duration:
		finished.emit(self)
