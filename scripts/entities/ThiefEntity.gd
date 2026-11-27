class_name ThiefEntity
extends Node2D
## Sneaky burglar who tries to raid Tạp Hóa or the Parking Lot!
## Tap the thief to catch him for a reward, OR hire Chú Tư Bảo Vệ to auto-bust him!

signal thief_caught(reward_amount: float)
signal thief_escaped(stolen_amount: float)

var target_pos: Vector2 = Vector2(268.0, 152.0)
var walk_speed: float = 20.0
var _frames: Array[Texture2D] = []
var _anim_timer: float = 0.0
var _frame_idx: int = 0
var _guard_auto_timer: float = 2.2
var _resolved: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var alert_icon: Sprite2D = $AlertIcon
@onready var catch_button: Button = $CatchButton


func _ready() -> void:
	for i: int in range(1, 5):
		var p: String = "res://assets/sprites/characters/char_thief_walk_0%d.png" % i
		if ResourceLoader.exists(p):
			_frames.append(load(p) as Texture2D)
	if not _frames.is_empty():
		sprite.texture = _frames[0]
	alert_icon.texture = load("res://assets/sprites/fx/fx_alert_red_01.png") as Texture2D
	catch_button.pressed.connect(_on_catch_pressed)


func setup(start_pos: Vector2, dest_pos: Vector2) -> void:
	position = start_pos
	target_pos = dest_pos
	_resolved = false
	_guard_auto_timer = 2.2
	var bark: String = EconomyManager.get_random_bark("thief_sneak")
	if not bark.is_empty():
		EventBus.speech_bubble_requested.emit(bark, global_position + Vector2(0.0, -34.0), Color("#ff7878"))


func _process(delta: float) -> void:
	if _resolved:
		return
	alert_icon.position.y = -38.0 + sin(float(Time.get_ticks_msec()) * 0.014) * 2.5

	# Chú Tư Bảo Vệ automatically busts thieves so players with security never lose money!
	if GameState.get_hero_level("staff_chu_tu") >= 1:
		_guard_auto_timer -= delta
		if _guard_auto_timer <= 0.0:
			_catch_thief(true)
			return

	var dir: Vector2 = (target_pos - position).normalized()
	sprite.flip_h = dir.x < 0.0
	position = position.move_toward(target_pos, walk_speed * delta)

	_anim_timer += delta
	if _anim_timer >= 0.14:
		_anim_timer = 0.0
		_frame_idx += 1
		if not _frames.is_empty():
			sprite.texture = _frames[_frame_idx % _frames.size()]

	if position.distance_to(target_pos) <= 4.0:
		_escape_with_loot()


func _on_catch_pressed() -> void:
	if not _resolved:
		_catch_thief(false)


func _catch_thief(by_guard: bool) -> void:
	if _resolved:
		return
	_resolved = true
	var base_b: float = float(EconomyManager.interactive_events_config.get("thief_catch_bonus_base", 85.0))
	var reward: float = base_b * EconomyManager.get_global_income_multiplier()
	GameState.add_money(reward, global_position, "thief_caught", true)
	EventBus.coin_burst_requested.emit(global_position + Vector2(0.0, -20.0), 6)
	EventBus.floating_text_requested.emit(
		Localization.tr_key("evt_thief_caught", {"val": NumberFormatter.format_currency(reward)}),
		global_position + Vector2(0.0, -32.0),
		Color("#7ae4ff")
	)
	var bkey: String = "guard_bust" if by_guard else "thief_caught"
	var bark: String = EconomyManager.get_random_bark(bkey)
	if not bark.is_empty():
		EventBus.speech_bubble_requested.emit(bark, global_position + Vector2(0.0, -40.0), Color("#ffe068"))
	AudioManager.play_sfx("coin", 0.08)
	thief_caught.emit(reward)
	queue_free()


func _escape_with_loot() -> void:
	if _resolved:
		return
	_resolved = true
	var ratio: float = float(EconomyManager.interactive_events_config.get("thief_steal_ratio", 0.08))
	var cap: float = float(EconomyManager.interactive_events_config.get("thief_steal_cap", 600.0))
	var loss: float = minf(cap, GameState.money * ratio)
	if loss >= 1.0:
		GameState.spend_money(loss)
		EventBus.floating_text_requested.emit(
			Localization.tr_key("evt_thief_escaped", {"val": NumberFormatter.format_currency(loss)}),
			global_position + Vector2(0.0, -30.0),
			Color("#ff6666")
		)
	AudioManager.play_sfx("angry", 0.08)
	thief_escaped.emit(loss)
	queue_free()
