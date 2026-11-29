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

const STORE_DOOR_OUT: Vector2 = Vector2(268.0, 170.0)
const STORE_DOOR_IN: Vector2 = Vector2(268.0, 148.0)
const STORE_CHECKOUT_POS: Vector2 = Vector2(278.0, 142.0)
const STORE_FORBIDDEN_RECT: Rect2 = Rect2(234.0, 72.0, 82.0, 90.0)
const STORE_SIDEWALK_Y: float = 172.0
const STORE_WEST_CORRIDOR_X: float = 222.0
const STORE_EAST_CORRIDOR_X: float = 322.0
const STORE_SHELF_SPOTS: Array[Vector2] = [
	Vector2(254.0, 96.0),
	Vector2(254.0, 118.0),
	Vector2(264.0, 88.0),
]
const STORE_ANNEX_PATIO_SPOTS: Array[Vector2] = [
	Vector2(252.0, 24.0),
	Vector2(292.0, 24.0),
	Vector2(332.0, 24.0),
]

var guest_index: int = 1 # 1..12
var walk_speed: float = 24.0
var mode: Mode = Mode.ROAMING
var target_pos: Vector2 = Vector2.ZERO
var _waypoints: Array[Vector2] = []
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
	# Never spawn inside a locked Convenience Store footprint!
	if not is_store_unlocked() and STORE_FORBIDDEN_RECT.has_point(start_pos):
		start_pos = Vector2(204.0, STORE_SIDEWALK_Y)
	position = start_pos
	target_pos = start_pos
	_waypoints.clear()
	walk_speed = randf_range(18.0, 28.0)
	_pause_timer = randf_range(0.4, 2.0)
	mode = Mode.ROAMING
	_has_bag = false
	_load_textures()
	emote_sprite.visible = false
	bag_sprite.visible = false
	_pick_next_destination()


func is_store_unlocked() -> bool:
	return GameState != null and GameState.get_upgrade_level("convenience_store") >= 1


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

	# Strict lock guard: if store is locked, pedestrians cannot stay in store modes or inside the footprint
	if not is_store_unlocked():
		if mode != Mode.ROAMING:
			mode = Mode.ROAMING
			_pause_timer = 0.0
			_set_exterior_destination(Vector2(204.0, STORE_SIDEWALK_Y))
		elif STORE_FORBIDDEN_RECT.has_point(position):
			position = Vector2(204.0, STORE_SIDEWALK_Y)
			_pick_next_destination()

	var is_walking: bool = false
	if _pause_timer > 0.0:
		_pause_timer -= delta
		if _pause_timer <= 0.0:
			_on_pause_finished()
	else:
		var next_pt: Vector2 = _waypoints[0] if not _waypoints.is_empty() else target_pos
		var dist: float = position.distance_to(next_pt)
		if dist > 1.5:
			is_walking = true
			var dir: Vector2 = (next_pt - position).normalized()
			position += dir * walk_speed * delta
			sprite.flip_h = dir.x < 0.0
			bag_sprite.position.x = -6.0 if sprite.flip_h else 6.0
		else:
			position = next_pt
			if not _waypoints.is_empty():
				_waypoints.remove_at(0)
			if _waypoints.is_empty():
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
			if not is_store_unlocked():
				mode = Mode.ROAMING
				_pick_next_destination()
				return
			mode = Mode.BROWSING_SHELF
			var shelf_pt: Vector2 = STORE_SHELF_SPOTS[randi() % STORE_SHELF_SPOTS.size()]
			_waypoints = [STORE_DOOR_IN, shelf_pt]
			target_pos = shelf_pt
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
			var store_unlocked: bool = is_store_unlocked()
			var shop_chance: float = EconomyManager.get_store_shop_chance() if store_unlocked else 0.0
			if store_unlocked and randf() < shop_chance:
				mode = Mode.ENTERING_STORE
				_set_exterior_destination(STORE_DOOR_OUT)
			else:
				_pick_next_destination()
		Mode.BROWSING_SHELF:
			if not is_store_unlocked():
				mode = Mode.ROAMING
				_set_exterior_destination(Vector2(204.0, STORE_SIDEWALK_Y))
				return
			mode = Mode.WALKING_TO_CHECKOUT
			target_pos = STORE_CHECKOUT_POS + Vector2(randf_range(-4.0, 3.0), randf_range(-2.0, 2.0))
			_waypoints = [target_pos]
		Mode.PAYING_AT_COUNTER:
			if is_store_unlocked():
				_complete_store_purchase()
			mode = Mode.EXITING_STORE
			target_pos = STORE_DOOR_OUT
			_waypoints = [STORE_DOOR_IN, STORE_DOOR_OUT]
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
		Vector2(198.0, 98.0),   # Center plaza near tank
		Vector2(202.0, 168.0),  # Plaza near price totem
		Vector2(442.0, 174.0),  # Right side beside Rửa Xe
	]
	if is_store_unlocked():
		spots.append(Vector2(268.0, 170.0)) # Front of Tạp Hóa doorway
		if GameState != null and GameState.store_land_level >= 1:
			for patio_pt: Vector2 in STORE_ANNEX_PATIO_SPOTS:
				spots.append(patio_pt)
	var chosen: Vector2 = spots[randi() % spots.size()]
	var dest: Vector2 = chosen + Vector2(randf_range(-6.0, 6.0), randf_range(-3.0, 3.0))
	if STORE_FORBIDDEN_RECT.has_point(dest):
		dest = Vector2(204.0, STORE_SIDEWALK_Y)
	_set_exterior_destination(dest)


func _set_exterior_destination(dest: Vector2) -> void:
	target_pos = dest
	_waypoints.clear()
	# Route around the store building via exterior sidewalks instead of clipping diagonally through walls!
	var starts_north: bool = position.y < 64.0
	var ends_north: bool = dest.y < 64.0
	if starts_north and not ends_north:
		_waypoints.append(Vector2(STORE_WEST_CORRIDOR_X, 26.0))
		_waypoints.append(Vector2(STORE_WEST_CORRIDOR_X, minf(dest.y, STORE_SIDEWALK_Y)))
		if dest.x > STORE_FORBIDDEN_RECT.position.x and dest.y >= 158.0:
			_waypoints.append(Vector2(STORE_WEST_CORRIDOR_X, STORE_SIDEWALK_Y))
	elif not starts_north and ends_north:
		if position.x > STORE_FORBIDDEN_RECT.position.x:
			_waypoints.append(Vector2(STORE_WEST_CORRIDOR_X, STORE_SIDEWALK_Y))
		_waypoints.append(Vector2(STORE_WEST_CORRIDOR_X, 26.0))
	elif _segment_hits_store(position, dest):
		var start_left: bool = position.x < STORE_FORBIDDEN_RECT.get_center().x
		var first_x: float = STORE_WEST_CORRIDOR_X if start_left else STORE_EAST_CORRIDOR_X
		var second_x: float = STORE_EAST_CORRIDOR_X if dest.x > STORE_FORBIDDEN_RECT.get_center().x else STORE_WEST_CORRIDOR_X
		_waypoints.append(Vector2(first_x, STORE_SIDEWALK_Y))
		if absf(first_x - second_x) > 8.0:
			_waypoints.append(Vector2(second_x, STORE_SIDEWALK_Y))
	_waypoints.append(dest)


func _segment_hits_store(a: Vector2, b: Vector2) -> bool:
	# Sample 6 points along the segment to detect crossing STORE_FORBIDDEN_RECT
	for step_i: int in range(1, 7):
		var t: float = float(step_i) / 7.0
		if STORE_FORBIDDEN_RECT.has_point(a.lerp(b, t)):
			return true
	return false
