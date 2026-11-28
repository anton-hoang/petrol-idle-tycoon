class_name Pedestrian
extends Node2D
## Ambient 16x32 chibi guest who strolls the top-down plaza AND walks INSIDE the
## cutaway Tạp Hóa convenience store to browse shelves, pay the Cashier at the
## checkout counter, and leave carrying a shopping bag!

enum Mode {
	ROAMING,
	ENTERING_STORE,
	BROWSING_SHELF,
	WALKING_TO_CHECKOUT,
	PAYING_AT_COUNTER,
	EXITING_STORE
}

const STORE_DOOR_OUT: Vector2 = Vector2(268.0, 166.0)
const STORE_DOOR_IN: Vector2 = Vector2(268.0, 148.0)
const STORE_CHECKOUT_POS: Vector2 = Vector2(278.0, 142.0)
const STORE_SHELF_SPOTS: Array[Vector2] = [
	Vector2(254.0, 96.0),
	Vector2(254.0, 118.0),
	Vector2(264.0, 88.0),
]

var guest_index: int = 1 # 1..12
var walk_speed: float = 24.0
var mode: Mode = Mode.ROAMING
var target_pos: Vector2 = Vector2.ZERO
var _pause_timer: float = 0.0
var _emote_timer: float = 0.0
var _anim_timer: float = 0.0
var _frame_idx: int = 0
var _has_bag: bool = false

var _idle_frames: Array[Texture2D] = []
var _walk_frames: Array[Texture2D] = []
var _tex_happy: Texture2D = null
var _tex_heart: Texture2D = null
var _tex_money: Texture2D = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var emote_sprite: Sprite2D = $EmoteSprite
@onready var bag_sprite: Sprite2D = $BagSprite


func setup(idx: int, start_pos: Vector2) -> void:
	guest_index = clampi(idx, 1, 12)
	position = start_pos
	target_pos = start_pos
	walk_speed = randf_range(18.0, 28.0)
	_pause_timer = randf_range(0.4, 2.0)
	mode = Mode.ROAMING
	_has_bag = false
	_load_textures()
	emote_sprite.visible = false
	bag_sprite.visible = false
	_pick_next_destination()


func _load_textures() -> void:
	_idle_frames.clear()
	_walk_frames.clear()
	var gid: String = "%02d" % guest_index
	for i: int in range(1, 3):
		var p: String = "res://assets/sprites/characters/char_guest_%s_idle_0%d.png" % [gid, i]
		if ResourceLoader.exists(p):
			_idle_frames.append(load(p) as Texture2D)
	for i: int in range(1, 5):
		var p: String = "res://assets/sprites/characters/char_guest_%s_walk_0%d.png" % [gid, i]
		if ResourceLoader.exists(p):
			_walk_frames.append(load(p) as Texture2D)
	_tex_happy = load("res://assets/sprites/fx/fx_emote_happy_01.png") as Texture2D
	_tex_heart = load("res://assets/sprites/fx/fx_emote_heart_01.png") as Texture2D
	_tex_money = load("res://assets/sprites/fx/fx_emote_money_01.png") as Texture2D
	bag_sprite.texture = load("res://assets/sprites/fx/fx_shopping_bag_01.png") as Texture2D
	if not _idle_frames.is_empty():
		sprite.texture = _idle_frames[0]


func _process(delta: float) -> void:
	if _emote_timer > 0.0:
		_emote_timer -= delta
		if _emote_timer <= 0.0:
			emote_sprite.visible = false

	var is_walking: bool = false
	if _pause_timer > 0.0:
		_pause_timer -= delta
		if _pause_timer <= 0.0:
			_on_pause_finished()
	else:
		var dist: float = position.distance_to(target_pos)
		if dist > 1.5:
			is_walking = true
			var dir: Vector2 = (target_pos - position).normalized()
			position += dir * walk_speed * delta
			sprite.flip_h = dir.x < 0.0
			bag_sprite.position.x = -6.0 if sprite.flip_h else 6.0
		else:
			_on_reached_target()

	_anim_timer += delta
	var interval: float = 0.15 if is_walking else 0.42
	if _anim_timer >= interval:
		_anim_timer = 0.0
		_frame_idx += 1
		var arr: Array[Texture2D] = _walk_frames if is_walking else _idle_frames
		if not arr.is_empty():
			sprite.texture = arr[_frame_idx % arr.size()]


func _on_reached_target() -> void:
	match mode:
		Mode.ROAMING:
			_has_bag = false
			bag_sprite.visible = false
			_pause_timer = randf_range(1.6, 3.8)
			if randf() < 0.35:
				_show_emote(_tex_happy, 1.4)
		Mode.ENTERING_STORE:
			mode = Mode.BROWSING_SHELF
			target_pos = STORE_SHELF_SPOTS[randi() % STORE_SHELF_SPOTS.size()]
		Mode.BROWSING_SHELF:
			_pause_timer = randf_range(1.4, 2.6)
			_show_emote(_tex_happy, 1.4)
		Mode.WALKING_TO_CHECKOUT:
			mode = Mode.PAYING_AT_COUNTER
			_pause_timer = 1.1
			_show_emote(_tex_money, 1.1)
		Mode.EXITING_STORE:
			mode = Mode.ROAMING
			_pick_next_destination()


func _on_pause_finished() -> void:
	match mode:
		Mode.ROAMING:
			var store_unlocked: bool = GameState.get_upgrade_level("convenience_store") >= 1
			var shop_chance: float = EconomyManager.get_store_shop_chance() if store_unlocked else 0.0
			if store_unlocked and randf() < shop_chance:
				mode = Mode.ENTERING_STORE
				target_pos = STORE_DOOR_OUT
			else:
				_pick_next_destination()
		Mode.BROWSING_SHELF:
			mode = Mode.WALKING_TO_CHECKOUT
			target_pos = STORE_CHECKOUT_POS + Vector2(randf_range(-4.0, 3.0), randf_range(-2.0, 2.0))
		Mode.PAYING_AT_COUNTER:
			_complete_store_purchase()
			mode = Mode.EXITING_STORE
			target_pos = STORE_DOOR_OUT
		_:
			_pick_next_destination()


func _complete_store_purchase() -> void:
	var amount: float = EconomyManager.get_store_customer_basket_value()
	var fx_pos: Vector2 = global_position + Vector2(0.0, -24.0)
	GameState.add_money(amount, fx_pos, "convenience_store", true)
	EventBus.store_sale_completed.emit(amount, fx_pos)
	EventBus.coin_burst_requested.emit(fx_pos, 2)
	EventBus.floating_text_requested.emit(
		"+" + NumberFormatter.format_currency(amount),
		fx_pos,
		Color("#ffe066")
	)
	AudioManager.play_sfx("coin", 0.12)
	_has_bag = true
	bag_sprite.visible = true
	_show_emote(_tex_heart, 1.8)
	if randf() < 0.55:
		var bark: String = EconomyManager.pick_store_purchase_bark()
		if not bark.is_empty():
			EventBus.speech_bubble_requested.emit(bark, global_position + Vector2(0.0, -34.0), Color("#ffd6a8"))


func _show_emote(tex: Texture2D, dur: float) -> void:
	if tex == null:
		return
	emote_sprite.texture = tex
	emote_sprite.visible = true
	_emote_timer = dur


func _pick_next_destination() -> void:
	var spots: Array[Vector2] = [
		Vector2(36.0, 102.0),   # Bus shelter sidewalk
		Vector2(88.0, 98.0),    # Parking kiosks
		Vector2(154.0, 76.0),   # Top village trail gate
		Vector2(154.0, 98.0),   # Zebra crosswalk
		Vector2(198.0, 98.0),   # Center plaza near dumpsters
		Vector2(202.0, 162.0),  # Plaza near price totem
		Vector2(268.0, 168.0),  # Front of Tạp Hóa doorway
		Vector2(442.0, 174.0),  # Right side beside Rửa Xe
	]
	var chosen: Vector2 = spots[randi() % spots.size()]
	target_pos = chosen + Vector2(randf_range(-8.0, 8.0), randf_range(-4.0, 4.0))
