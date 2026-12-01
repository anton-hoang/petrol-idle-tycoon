class_name Pedestrian
extends Node2D
## Ambient 16x32 chibi guest who strolls the top-down plaza AND actively visits:
## 1) Main Tạp Hóa convenience store cutaway interior (browse shelves -> checkout -> shopping bag),
## 2) Relocated North-West Mini-Mart 24/7 Annex (automatic sliding glass door entry -> shop -> exit),
## 3) Upgradeable Mini-Mart Outdoor Tables & Chairs (walk to reserved chair -> animated sit & sip coffee -> tip!),
## 4) East Driver Rest Stop lounge (walk along connected walkway -> rest with tea bark -> leave).

enum Mode {
	ROAMING,
	ENTERING_STORE,
	BROWSING_SHELF,
	WALKING_TO_CHECKOUT,
	PAYING_AT_COUNTER,
	EXITING_STORE,
	ENTERING_MINIMART,
	SHOPPING_MINIMART,
	EXITING_MINIMART,
	ENTERING_REST_STOP,
	RESTING_AT_STOP,
	EXITING_REST_STOP,
	WALKING_TO_SEAT,
	SITTING_AT_MINIMART
}

const STORE_DOOR_OUT: Vector2 = Vector2(268.0, 170.0)
const STORE_DOOR_IN: Vector2 = Vector2(268.0, 148.0)
const STORE_CHECKOUT_POS: Vector2 = Vector2(278.0, 142.0)
const STORE_FORBIDDEN_RECT: Rect2 = Rect2(234.0, 72.0, 82.0, 90.0)
const STORE_SIDEWALK_Y: float = 172.0
const STORE_WEST_CORRIDOR_X: float = 208.0
const STORE_EAST_CORRIDOR_X: float = 322.0
const STORE_SHELF_SPOTS: Array[Vector2] = [
	Vector2(254.0, 96.0),
	Vector2(254.0, 118.0),
	Vector2(264.0, 88.0),
]

# North-West Mini-Mart 24/7 Annex entrance, sliding door interior & Lv.1 patio spots
const MINIMART_DOOR_OUT: Vector2 = Vector2(98.0, 82.0)
const MINIMART_DOOR_INSIDE: Vector2 = Vector2(98.0, 70.0)
const MINIMART_SIDEWALK_EXIT: Vector2 = Vector2(98.0, 96.0)
const MINIMART_INTERIOR_SPOTS: Array[Vector2] = [
	Vector2(78.0, 78.0),
	Vector2(98.0, 76.0),
	Vector2(118.0, 78.0)
]

# East Driver Rest Stop ("Khu Nghỉ Tài Xế") walkway & outdoor courtyard spots
const REST_STOP_APPROACH: Vector2 = Vector2(446.0, 52.0)
const REST_STOP_DOOR_OUT: Vector2 = Vector2(522.0, 52.0)
const REST_STOP_LOUNGE_SPOTS: Array[Vector2] = [
	Vector2(496.0, 44.0),
	Vector2(522.0, 46.0),
	Vector2(548.0, 44.0)
]

const SPRITE_STAND_POS: Vector2 = Vector2(0.0, -15.0)
const SPRITE_SIT_POS: Vector2 = Vector2(0.0, -11.5)
const SPRITE_SIT_SCALE: Vector2 = Vector2(1.08, 0.82)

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
var _door_triggered_for_entry: bool = false

# Seated guest state & animation
var _reserved_seat_idx: int = -1
var _reserved_seat_pos: Vector2 = Vector2.ZERO
var _reserved_face_left: bool = false
var _sit_anim_t: float = 0.0
var _sit_fx_node: Node2D = null

var _idle_frames: Array[Texture2D] = []
var _walk_frames: Array[Texture2D] = []
var _tex_happy: Texture2D = null
var _tex_heart: Texture2D = null
var _tex_money: Texture2D = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var emote_sprite: Sprite2D = $EmoteSprite
@onready var bag_sprite: Sprite2D = $BagSprite


func _ready() -> void:
	_ensure_sit_fx_node()


func _exit_tree() -> void:
	_release_reserved_seat()


func _ensure_sit_fx_node() -> void:
	if _sit_fx_node != null and is_instance_valid(_sit_fx_node):
		return
	_sit_fx_node = Node2D.new()
	_sit_fx_node.z_index = 2
	_sit_fx_node.visible = false
	_sit_fx_node.draw.connect(_on_draw_sit_fx)
	add_child(_sit_fx_node)


func setup(idx: int, start_pos: Vector2) -> void:
	_ensure_sit_fx_node()
	_stand_up_from_seat()
	guest_index = clampi(idx, 1, 12)
	# Never spawn inside a locked Convenience Store footprint!
	if not is_store_unlocked() and STORE_FORBIDDEN_RECT.has_point(start_pos):
		start_pos = Vector2(204.0, STORE_SIDEWALK_Y)
	position = start_pos
	target_pos = start_pos
	_waypoints.clear()
	walk_speed = randf_range(20.0, 30.0)
	_pause_timer = randf_range(0.3, 1.4)
	mode = Mode.ROAMING
	_has_bag = false
	_door_triggered_for_entry = false
	_load_textures()
	sprite.modulate.a = 1.0
	bag_sprite.modulate.a = 1.0
	emote_sprite.visible = false
	bag_sprite.visible = false
	_pick_next_destination()


func is_store_unlocked() -> bool:
	return GameState != null and GameState.get_upgrade_level("convenience_store") >= 1


func is_minimart_annex_open() -> bool:
	return is_store_unlocked() and GameState != null and GameState.store_land_level >= 1


func has_minimart_sliding_doors() -> bool:
	return is_store_unlocked() and GameState != null and GameState.store_land_level >= 2


func is_minimart_seating_open() -> bool:
	return is_minimart_annex_open() and GameState != null and GameState.store_seating_level >= 1


func is_rest_stop_open() -> bool:
	return GameState != null and GameState.get_map_land_level("land_rest_stop") >= 1


func is_sitting() -> bool:
	return mode == Mode.SITTING_AT_MINIMART


func _is_main_store_mode(m: Mode) -> bool:
	return m in [
		Mode.ENTERING_STORE,
		Mode.BROWSING_SHELF,
		Mode.WALKING_TO_CHECKOUT,
		Mode.PAYING_AT_COUNTER,
		Mode.EXITING_STORE
	]


func _is_minimart_mode(m: Mode) -> bool:
	return m in [
		Mode.ENTERING_MINIMART,
		Mode.SHOPPING_MINIMART,
		Mode.EXITING_MINIMART
	]


func _is_seating_mode(m: Mode) -> bool:
	return m in [
		Mode.WALKING_TO_SEAT,
		Mode.SITTING_AT_MINIMART
	]


func _is_rest_stop_mode(m: Mode) -> bool:
	return m in [
		Mode.ENTERING_REST_STOP,
		Mode.RESTING_AT_STOP,
		Mode.EXITING_REST_STOP
	]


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
		if _emote_timer <= 0.0 and emote_sprite != null:
			emote_sprite.visible = false

	# Strict lock guards per facility so guests never enter locked areas
	if not is_store_unlocked():
		if _is_main_store_mode(mode) or _is_minimart_mode(mode) or _is_seating_mode(mode):
			_stand_up_from_seat()
			mode = Mode.ROAMING
			_pause_timer = 0.0
			_set_exterior_destination(Vector2(204.0, STORE_SIDEWALK_Y))
		elif STORE_FORBIDDEN_RECT.has_point(position):
			position = Vector2(204.0, STORE_SIDEWALK_Y)
			_pick_next_destination()
	elif _is_minimart_mode(mode) and not is_minimart_annex_open():
		mode = Mode.ROAMING
		_pause_timer = 0.0
		_set_exterior_destination(MINIMART_SIDEWALK_EXIT)
	elif _is_seating_mode(mode) and not is_minimart_seating_open():
		_stand_up_from_seat()
		mode = Mode.ROAMING
		_pause_timer = 0.0
		_set_exterior_destination(MINIMART_SIDEWALK_EXIT)

	if _is_rest_stop_mode(mode) and not is_rest_stop_open():
		mode = Mode.ROAMING
		_pause_timer = 0.0
		_set_exterior_destination(REST_STOP_APPROACH)

	var is_walking: bool = false
	if _pause_timer > 0.0:
		_pause_timer -= delta
		if mode == Mode.SITTING_AT_MINIMART:
			_update_sitting_animation(delta)
		if _pause_timer <= 0.0:
			_on_pause_finished()
	else:
		var next_pt: Vector2 = _waypoints[0] if not _waypoints.is_empty() else target_pos
		var dist: float = position.distance_to(next_pt)
		if dist > 1.5:
			is_walking = true
			var dir: Vector2 = (next_pt - position).normalized()
			position += dir * walk_speed * delta
			if sprite != null:
				sprite.flip_h = dir.x < 0.0
			if bag_sprite != null:
				bag_sprite.position.x = -6.0 if (sprite != null and sprite.flip_h) else 6.0
		else:
			position = next_pt
			if not _waypoints.is_empty():
				_waypoints.remove_at(0)
			if _waypoints.is_empty():
				_on_reached_target()

	# Trigger Lv.2 Mini-Mart automatic motion sensor as shopper approaches doorway
	if mode == Mode.ENTERING_MINIMART and has_minimart_sliding_doors() and not _door_triggered_for_entry:
		if position.distance_to(MINIMART_DOOR_OUT) <= 15.0:
			_door_triggered_for_entry = true
			if EventBus != null:
				EventBus.minimart_door_triggered.emit(1.35)

	_update_minimart_doorway_fade()

	if mode != Mode.SITTING_AT_MINIMART:
		_anim_timer += delta
		var interval: float = 0.15 if is_walking else 0.42
		if _anim_timer >= interval:
			_anim_timer = 0.0
			_frame_idx += 1
			var arr: Array[Texture2D] = _walk_frames if is_walking else _idle_frames
			if not arr.is_empty() and sprite != null:
				sprite.texture = arr[_frame_idx % arr.size()]


func _update_sitting_animation(delta: float) -> void:
	_sit_anim_t += delta
	if sprite == null:
		return
	# Compact seated silhouette + gentle rhythmic breathing & periodic iced-coffee sip lean!
	var bob: float = sin(_sit_anim_t * 3.0) * 0.65
	var sip_phase: float = fmod(_sit_anim_t, 2.5)
	var sip_curve: float = 0.0
	if sip_phase >= 1.3 and sip_phase <= 1.9:
		sip_curve = sin(((sip_phase - 1.3) / 0.6) * PI)
	var dir_sign: float = -1.0 if _reserved_face_left else 1.0
	sprite.flip_h = _reserved_face_left
	sprite.position = SPRITE_SIT_POS + Vector2(dir_sign * sip_curve * 1.1, bob)
	sprite.scale = Vector2(SPRITE_SIT_SCALE.x + sip_curve * 0.03, SPRITE_SIT_SCALE.y - sip_curve * 0.03)
	sprite.rotation = dir_sign * sip_curve * 0.10
	if is_instance_valid(_sit_fx_node):
		_sit_fx_node.visible = true
		_sit_fx_node.queue_redraw()


func _on_draw_sit_fx() -> void:
	if mode != Mode.SITTING_AT_MINIMART:
		return
	var dir_sign: float = -1.0 if _reserved_face_left else 1.0
	var sip_phase: float = fmod(_sit_anim_t, 2.5)
	var sip_curve: float = 0.0
	if sip_phase >= 1.3 and sip_phase <= 1.9:
		sip_curve = sin(((sip_phase - 1.3) / 0.6) * PI)

	# Pixel iced-coffee cup lifted toward guest while sipping
	var cx: float = dir_sign * (6.0 - sip_curve * 1.5)
	var cy: float = -7.5 - sip_curve * 3.8
	_sit_fx_node.draw_rect(Rect2(cx - 2.0, cy - 2.0, 4.0, 4.5), Color("#6b3e26"), true)
	_sit_fx_node.draw_rect(Rect2(cx - 1.5, cy - 2.5, 3.0, 1.5), Color("#eefcff"), true)
	_sit_fx_node.draw_rect(Rect2(cx - 2.0, cy - 2.0, 4.0, 4.5), Color("#252130"), false, 0.8)
	# Straw sticking up from iced coffee glass
	_sit_fx_node.draw_line(Vector2(cx + 0.5, cy - 2.5), Vector2(cx + 1.5 * dir_sign, cy - 5.0), Color("#58cf7a"), 1.0)

	# Two tiny animated chill/aroma sparkles floating above cup
	var puff_a: float = fmod(_sit_anim_t * 1.4, 1.0)
	var puff_b: float = fmod(_sit_anim_t * 1.4 + 0.5, 1.0)
	_sit_fx_node.draw_rect(Rect2(cx - 1.0 + sin(_sit_anim_t * 4.0) * 1.0, cy - 5.0 - puff_a * 6.0, 1.5, 1.5), Color(1.0, 1.0, 1.0, 0.75 * (1.0 - puff_a)), true)
	_sit_fx_node.draw_rect(Rect2(cx + 1.0 - sin(_sit_anim_t * 3.5) * 1.0, cy - 5.0 - puff_b * 6.0, 1.5, 1.5), Color(1.0, 0.96, 0.82, 0.70 * (1.0 - puff_b)), true)


func _enter_seated_pose() -> void:
	mode = Mode.SITTING_AT_MINIMART
	position = _reserved_seat_pos
	_sit_anim_t = randf_range(0.0, 1.2)
	_pause_timer = randf_range(4.2, 6.8)
	if sprite != null:
		sprite.flip_h = _reserved_face_left
		sprite.position = SPRITE_SIT_POS
		sprite.scale = SPRITE_SIT_SCALE
		sprite.rotation = 0.0
		if not _idle_frames.is_empty():
			sprite.texture = _idle_frames[0]
	if bag_sprite != null:
		bag_sprite.visible = false
	if is_instance_valid(_sit_fx_node):
		_sit_fx_node.visible = true
		_sit_fx_node.queue_redraw()
	_show_emote(_tex_heart if randf() < 0.5 else _tex_happy, 2.2)
	if randf() < 0.45 and EventBus != null and Localization != null:
		var bkeys: Array[String] = ["sit_bark_1", "sit_bark_2", "sit_bark_3"]
		var chosen_k: String = "weather_rain_sit_bark" if (GameState != null and GameState.is_raining_weather() and randf() < 0.65) else bkeys[randi() % bkeys.size()]
		EventBus.speech_bubble_requested.emit(
			Localization.tr_key(chosen_k),
			global_position + Vector2(0.0, -32.0),
			Color("#88e0f8") if chosen_k == "weather_rain_sit_bark" else Color("#ffe066")
		)


func _stand_up_from_seat() -> void:
	_release_reserved_seat()
	if sprite != null:
		sprite.position = SPRITE_STAND_POS
		sprite.scale = Vector2.ONE
		sprite.rotation = 0.0
	if is_instance_valid(_sit_fx_node):
		_sit_fx_node.visible = false


func _release_reserved_seat() -> void:
	if _reserved_seat_idx >= 0:
		var plot: StoreExpansionPlot = StoreExpansionPlot.get_active()
		if plot != null:
			plot.release_seat(_reserved_seat_idx, get_instance_id())
		_reserved_seat_idx = -1


func _try_go_sit_at_minimart() -> bool:
	if not is_minimart_seating_open():
		return false
	var plot: StoreExpansionPlot = StoreExpansionPlot.get_active()
	if plot == null:
		return false
	var seat: Dictionary = plot.reserve_seat(get_instance_id())
	if seat.is_empty():
		return false
	_reserved_seat_idx = int(seat["seat_idx"])
	_reserved_seat_pos = seat["world_pos"] as Vector2
	_reserved_face_left = bool(seat["face_left"])
	mode = Mode.WALKING_TO_SEAT
	_set_exterior_destination(_reserved_seat_pos)
	return true


func _update_minimart_doorway_fade() -> void:
	if sprite == null:
		return
	var in_doorway: bool = has_minimart_sliding_doors() and (mode == Mode.SHOPPING_MINIMART or mode == Mode.EXITING_MINIMART)
	var target_a: float = 1.0
	if in_doorway:
		target_a = clampf((position.y - MINIMART_DOOR_INSIDE.y) / 10.0, 0.0, 1.0)
	sprite.modulate.a = target_a
	if bag_sprite != null:
		bag_sprite.modulate.a = target_a


func _on_reached_target() -> void:
	match mode:
		Mode.ROAMING:
			_has_bag = false
			if bag_sprite != null:
				bag_sprite.visible = false
			_pause_timer = randf_range(1.2, 3.0)
			if randf() < 0.35:
				_show_emote(_tex_happy, 1.4)
		Mode.ENTERING_STORE:
			if not is_store_unlocked():
				mode = Mode.ROAMING
				_pick_next_destination()
				return
			mode = Mode.BROWSING_SHELF
			AudioManager.play_sfx_throttled("door_chime", 2.0, 0.04)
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
		Mode.ENTERING_MINIMART:
			if not is_minimart_annex_open():
				mode = Mode.ROAMING
				_pick_next_destination()
				return
			mode = Mode.SHOPPING_MINIMART
			_door_triggered_for_entry = false
			AudioManager.play_sfx_throttled("door_chime", 2.0, 0.04)
			if has_minimart_sliding_doors():
				if EventBus != null:
					EventBus.minimart_door_triggered.emit(1.15)
				_waypoints = [MINIMART_DOOR_INSIDE]
				target_pos = MINIMART_DOOR_INSIDE
			else:
				var spot: Vector2 = MINIMART_INTERIOR_SPOTS[randi() % MINIMART_INTERIOR_SPOTS.size()]
				_waypoints = [spot]
				target_pos = spot
		Mode.SHOPPING_MINIMART:
			_pause_timer = randf_range(1.5, 2.5)
			if not has_minimart_sliding_doors():
				_show_emote(_tex_happy, 1.5)
		Mode.EXITING_MINIMART:
			# After buying snacks/coffee at Mini-Mart, guests love sitting at the outdoor tables!
			if is_minimart_seating_open() and randf() < 0.70 and _try_go_sit_at_minimart():
				return
			mode = Mode.ROAMING
			_pick_next_destination()
		Mode.WALKING_TO_SEAT:
			if not is_minimart_seating_open() or _reserved_seat_idx < 0:
				_stand_up_from_seat()
				mode = Mode.ROAMING
				_pick_next_destination()
				return
			_enter_seated_pose()
		Mode.ENTERING_REST_STOP:
			if not is_rest_stop_open():
				mode = Mode.ROAMING
				_pick_next_destination()
				return
			mode = Mode.RESTING_AT_STOP
			AudioManager.play_sfx_throttled("door_chime", 2.6, 0.03)
			var lounge_pt: Vector2 = REST_STOP_LOUNGE_SPOTS[randi() % REST_STOP_LOUNGE_SPOTS.size()]
			_waypoints = [lounge_pt]
			target_pos = lounge_pt
		Mode.RESTING_AT_STOP:
			_pause_timer = randf_range(2.2, 4.0)
			_show_emote(_tex_heart if randf() < 0.5 else _tex_happy, 2.0)
			if randf() < 0.50 and EventBus != null and Localization != null:
				var bark_key: String = "rest_stop_bark_1" if randf() < 0.5 else "rest_stop_bark_2"
				EventBus.speech_bubble_requested.emit(
					Localization.tr_key(bark_key),
					global_position + Vector2(0.0, -32.0),
					Color("#7bf2d8")
				)
		Mode.EXITING_REST_STOP:
			mode = Mode.ROAMING
			_pick_next_destination()


func _on_pause_finished() -> void:
	match mode:
		Mode.ROAMING:
			var store_unlocked: bool = is_store_unlocked()
			var minimart_open: bool = is_minimart_annex_open()
			var seating_open: bool = is_minimart_seating_open()
			var rest_open: bool = is_rest_stop_open()
			var shop_chance: float = EconomyManager.get_store_shop_chance() if store_unlocked else 0.0
			var is_raining: bool = GameState != null and GameState.is_raining_weather()
			if minimart_open:
				shop_chance = clampf(shop_chance + 0.14, 0.0, 0.80)
			if is_raining and store_unlocked:
				shop_chance = clampf(shop_chance + 0.28, 0.0, 0.94)
			var sit_chance: float = 0.62 if is_raining else 0.36
			if store_unlocked and randf() < shop_chance:
				if minimart_open and randf() < 0.55:
					mode = Mode.ENTERING_MINIMART
					_door_triggered_for_entry = false
					_set_exterior_destination(MINIMART_DOOR_OUT)
				else:
					mode = Mode.ENTERING_STORE
					_set_exterior_destination(STORE_DOOR_OUT)
			elif seating_open and randf() < sit_chance and _try_go_sit_at_minimart():
				return
			elif rest_open and randf() < 0.44:
				mode = Mode.ENTERING_REST_STOP
				_route_to_rest_stop()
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
				_complete_store_purchase(false)
			mode = Mode.EXITING_STORE
			target_pos = STORE_DOOR_OUT
			_waypoints = [STORE_DOOR_IN, STORE_DOOR_OUT]
		Mode.SHOPPING_MINIMART:
			if is_minimart_annex_open():
				if has_minimart_sliding_doors() and EventBus != null:
					EventBus.minimart_door_triggered.emit(1.45)
				_complete_store_purchase(true)
			mode = Mode.EXITING_MINIMART
			target_pos = MINIMART_SIDEWALK_EXIT
			_waypoints = [MINIMART_DOOR_OUT, MINIMART_SIDEWALK_EXIT]
		Mode.SITTING_AT_MINIMART:
			if is_minimart_seating_open():
				_complete_seating_tip()
			_stand_up_from_seat()
			mode = Mode.ROAMING
			_pick_next_destination()
		Mode.RESTING_AT_STOP:
			if is_rest_stop_open():
				_complete_rest_stop_visit()
			mode = Mode.EXITING_REST_STOP
			target_pos = REST_STOP_APPROACH
			_waypoints = [REST_STOP_DOOR_OUT, REST_STOP_APPROACH]
		_:
			_pick_next_destination()


func _complete_store_purchase(from_minimart: bool = false) -> void:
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
	if bag_sprite != null:
		bag_sprite.visible = true
	_show_emote(_tex_heart, 1.8)
	if randf() < 0.55:
		var bark: String = ""
		if from_minimart and Localization != null and randf() < 0.6:
			bark = Localization.tr_key("minimart_shop_bark")
		else:
			bark = EconomyManager.pick_store_purchase_bark()
		if not bark.is_empty():
			EventBus.speech_bubble_requested.emit(bark, global_position + Vector2(0.0, -34.0), Color("#ffd6a8"))


func _complete_seating_tip() -> void:
	if GameState == null or EconomyManager == null:
		return
	var tip: float = EconomyManager.get_store_seating_sit_tip()
	if tip <= 0.0:
		return
	var fx_pos: Vector2 = global_position + Vector2(0.0, -24.0)
	GameState.add_money(tip, fx_pos, "convenience_store", true)
	EventBus.coin_burst_requested.emit(fx_pos, 1)
	EventBus.floating_text_requested.emit(
		"+" + NumberFormatter.format_currency(tip),
		fx_pos,
		Color("#ffe066")
	)
	AudioManager.play_sfx_throttled("coin", 1.8, 0.08)
	_show_emote(_tex_money, 1.2)


func _complete_rest_stop_visit() -> void:
	if GameState == null or EconomyManager == null:
		return
	var lvl: int = maxi(1, GameState.get_map_land_level("land_rest_stop"))
	var base_ips: float = EconomyManager.get_map_plot_income_per_sec("land_rest_stop")
	var tip: float = maxf(6.0 * float(lvl), base_ips * 0.65)
	var fx_pos: Vector2 = global_position + Vector2(0.0, -24.0)
	GameState.add_money(tip, fx_pos, "map_land", true)
	EventBus.coin_burst_requested.emit(fx_pos, 1)
	EventBus.floating_text_requested.emit(
		"+" + NumberFormatter.format_currency(tip),
		fx_pos,
		Color("#7bf2d8")
	)
	AudioManager.play_sfx_throttled("coin", 1.8, 0.08)
	_show_emote(_tex_money, 1.2)


func _show_emote(tex: Texture2D, dur: float) -> void:
	if tex == null or emote_sprite == null:
		return
	emote_sprite.texture = tex
	emote_sprite.visible = true
	_emote_timer = dur


func _route_to_rest_stop() -> void:
	target_pos = REST_STOP_DOOR_OUT
	_waypoints.clear()
	if position.y <= 64.0 and position.x >= 172.0:
		_waypoints.append(REST_STOP_APPROACH)
	elif position.x < STORE_FORBIDDEN_RECT.position.x:
		_waypoints.append(Vector2(STORE_WEST_CORRIDOR_X, minf(position.y, 96.0)))
		_waypoints.append(Vector2(STORE_WEST_CORRIDOR_X, 52.0))
		_waypoints.append(REST_STOP_APPROACH)
	else:
		_waypoints.append(Vector2(REST_STOP_APPROACH.x, STORE_SIDEWALK_Y))
		_waypoints.append(REST_STOP_APPROACH)
	_waypoints.append(REST_STOP_DOOR_OUT)


func _pick_next_destination() -> void:
	var spots: Array[Vector2] = [
		Vector2(44.0, 98.0),    # North-West sidewalk
		Vector2(98.0, 96.0),    # Front of Mini-Mart 24/7 Annex
		Vector2(180.0, 86.0),   # Street cafe sidewalk
		Vector2(204.0, 98.0),   # Center plaza near tank
		Vector2(202.0, 168.0),  # Plaza near price totem
		Vector2(382.0, 56.0),   # North-East street cafe
		Vector2(442.0, 174.0),  # Right side beside Rửa Xe
	]
	if is_store_unlocked():
		spots.append(Vector2(268.0, 170.0)) # Front of Tạp Hóa doorway
	if is_minimart_annex_open():
		spots.append(Vector2(82.0, 92.0))
		spots.append(Vector2(118.0, 92.0))
	if is_rest_stop_open():
		spots.append(REST_STOP_APPROACH)
		spots.append(Vector2(492.0, 52.0))
	var chosen: Vector2 = spots[randi() % spots.size()]
	var dest: Vector2 = chosen + Vector2(randf_range(-5.0, 5.0), randf_range(-2.5, 2.5))
	if STORE_FORBIDDEN_RECT.has_point(dest):
		dest = Vector2(204.0, STORE_SIDEWALK_Y)
	_set_exterior_destination(dest)


func _set_exterior_destination(dest: Vector2) -> void:
	target_pos = dest
	_waypoints.clear()
	var starts_north: bool = position.y < 64.0
	var ends_north: bool = dest.y < 64.0
	if starts_north and not ends_north:
		if position.x >= 420.0 and dest.x >= 320.0:
			_waypoints.append(REST_STOP_APPROACH)
			_waypoints.append(Vector2(REST_STOP_APPROACH.x, STORE_SIDEWALK_Y))
		else:
			_waypoints.append(Vector2(STORE_WEST_CORRIDOR_X, 52.0))
			_waypoints.append(Vector2(STORE_WEST_CORRIDOR_X, minf(dest.y, STORE_SIDEWALK_Y)))
			if dest.x > STORE_FORBIDDEN_RECT.position.x and dest.y >= 158.0:
				_waypoints.append(Vector2(STORE_WEST_CORRIDOR_X, STORE_SIDEWALK_Y))
	elif not starts_north and ends_north:
		if position.x >= 320.0 and dest.x >= 360.0:
			_waypoints.append(Vector2(REST_STOP_APPROACH.x, STORE_SIDEWALK_Y))
			_waypoints.append(REST_STOP_APPROACH)
		else:
			if position.x > STORE_FORBIDDEN_RECT.position.x:
				_waypoints.append(Vector2(STORE_WEST_CORRIDOR_X, STORE_SIDEWALK_Y))
			_waypoints.append(Vector2(STORE_WEST_CORRIDOR_X, 52.0))
	elif _segment_hits_store(position, dest):
		var start_left: bool = position.x < STORE_FORBIDDEN_RECT.get_center().x
		var first_x: float = STORE_WEST_CORRIDOR_X if start_left else STORE_EAST_CORRIDOR_X
		var second_x: float = STORE_EAST_CORRIDOR_X if dest.x > STORE_FORBIDDEN_RECT.get_center().x else STORE_WEST_CORRIDOR_X
		_waypoints.append(Vector2(first_x, STORE_SIDEWALK_Y))
		if absf(first_x - second_x) > 8.0:
			_waypoints.append(Vector2(second_x, STORE_SIDEWALK_Y))
	_waypoints.append(dest)


func _segment_hits_store(a: Vector2, b: Vector2) -> bool:
	for step_i: int in range(1, 7):
		var t: float = float(step_i) / 7.0
		if STORE_FORBIDDEN_RECT.has_point(a.lerp(b, t)):
			return true
	return false
