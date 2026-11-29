class_name RivalStationView
extends Node2D
## Full-size Pixel-Art Rival Gas Station situated on the south commercial lot
## across the main boulevard (visible from Stage 2+):
## - Real 60-degree top-down pixel-art facade, overhanging T-canopy roof (5 brand skins),
##   2 working fuel pump sprites, freestanding price pylon, and walking chibi attendant!
## - Ambient rival traffic cruising onto the rival forecourt to fuel up
## - Bay reservation API so player customers who wait too long or see high prices
##   physically cross the avenue into the rival's pumps!

const STATION_RECT: Rect2 = Rect2(226.0, 326.0, 224.0, 158.0)
const BAY_LOCAL_X: Array[float] = [82.0, 132.0]
const BAY_PUMP_LOCAL_Y: float = 36.0
const BAY_CAR_LOCAL_Y: float = 14.0
const ATTENDANT_HOME_POS: Vector2 = Vector2(107.0, 34.0)

const RIVAL_CAR_TEX_PATHS: Array[String] = [
	"res://assets/sprites/vehicles/vehicle_motorbike_run_01.png",
	"res://assets/sprites/vehicles/vehicle_taxi_run_01.png",
	"res://assets/sprites/vehicles/vehicle_threewheeler_run_01.png",
	"res://assets/sprites/vehicles/vehicle_truck_run_01.png"
]
const RIVAL_CAR_VEHICLE_IDS: Array[String] = [
	"motorbike",
	"taxi",
	"three_wheeler",
	"small_truck"
]

const ROOF_BY_RIVAL_ID: Dictionary = {
	"rival_tan_phat": "res://assets/sprites/buildings/bld_rival_roof_tanphat_01.png",
	"rival_tan_phat_town": "res://assets/sprites/buildings/bld_rival_roof_tanphat_01.png",
	"rival_quoc_lo": "res://assets/sprites/buildings/bld_rival_roof_quoclo_01.png",
	"rival_hoang_gia": "res://assets/sprites/buildings/bld_rival_roof_hoanggia_01.png",
	"rival_novagreen": "res://assets/sprites/buildings/bld_rival_roof_novagreen_01.png"
}
const ROOF_ACQUIRED_PATH: String = "res://assets/sprites/buildings/bld_rival_roof_acquired_01.png"

var _snapshot: Dictionary = {}
var _pulse: float = 0.0
var _time: float = 0.0
var _spawn_timer: float = 1.6
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _bays: Array[Dictionary] = []
var _ambient_cars: Array[Dictionary] = []
var _car_textures: Array[Texture2D] = []
var _popups: Array[Dictionary] = []

var _tex_pump_idle: Texture2D = null
var _tex_pump_active: Texture2D = null
var _tex_att_idle: Texture2D = null
var _tex_att_walk1: Texture2D = null
var _tex_att_walk2: Texture2D = null

var _facade_sprite: Sprite2D = null
var _totem_sprite: Sprite2D = null
var _roof_sprite: Sprite2D = null
var _attendant_sprite: Sprite2D = null
var _pump_sprites: Array[Sprite2D] = []
var _cars_layer: Node2D = null
var _overlay_draw: Node2D = null

var _attendant_pos: Vector2 = ATTENDANT_HOME_POS
var _attendant_walking: bool = false
var _attendant_pumping: bool = false

var _brand_label: Label = null
var _price_label: Label = null
var _share_label: Label = null
var _warn_label: Label = null


func _ready() -> void:
	_rng.randomize()
	position = STATION_RECT.position
	z_index = 2
	_init_bays()
	_load_textures()
	_build_station_sprites()
	_build_labels()
	if EventBus != null:
		EventBus.rival_state_changed.connect(func(_b: String, _s: float) -> void: refresh_visual())
		EventBus.rival_bought_out.connect(func(_b: String, _n: String) -> void: refresh_visual())
		EventBus.active_branch_changed.connect(func(_b: String) -> void:
			_clear_ambient_traffic()
			refresh_visual()
		)
		EventBus.market_price_changed.connect(func(_m: float, _p: float) -> void: refresh_visual())
		EventBus.reputation_changed.connect(func(_s: int, _t: int, _up: bool) -> void: refresh_visual())
		EventBus.language_changed.connect(func(_l: String) -> void: refresh_visual())
	refresh_visual()


func _init_bays() -> void:
	_bays.clear()
	for _i: int in range(BAY_LOCAL_X.size()):
		_bays.append({
			"occupied": false,
			"is_defector": false,
			"is_pumping": false,
			"progress": 0.0,
			"duration": 2.8,
			"defector_ref": null
		})


func _load_textures() -> void:
	_tex_pump_idle = load("res://assets/sprites/buildings/bld_rival_pump_idle_01.png") as Texture2D
	_tex_pump_active = load("res://assets/sprites/buildings/bld_rival_pump_active_01.png") as Texture2D
	_tex_att_idle = load("res://assets/sprites/characters/char_rival_attendant_idle_01.png") as Texture2D
	_tex_att_walk1 = load("res://assets/sprites/characters/char_rival_attendant_walk_01.png") as Texture2D
	_tex_att_walk2 = load("res://assets/sprites/characters/char_rival_attendant_walk_02.png") as Texture2D
	_car_textures.clear()
	for p: String in RIVAL_CAR_TEX_PATHS:
		if ResourceLoader.exists(p):
			var tex: Texture2D = load(p) as Texture2D
			if tex != null:
				_car_textures.append(tex)


func _build_station_sprites() -> void:
	# 1. Rival Storefront Building Facade (ground layer)
	_facade_sprite = Sprite2D.new()
	_facade_sprite.texture = load("res://assets/sprites/buildings/bld_rival_facade_01.png") as Texture2D
	_facade_sprite.centered = false
	_facade_sprite.position = Vector2(14.0, 74.0)
	_facade_sprite.z_index = 0
	add_child(_facade_sprite)

	# 2. Freestanding Rival Price Totem Pylon on left forecourt corner
	_totem_sprite = Sprite2D.new()
	_totem_sprite.texture = load("res://assets/sprites/props/prop_rival_totem_01.png") as Texture2D
	_totem_sprite.centered = false
	_totem_sprite.position = Vector2(-28.0, 34.0)
	_totem_sprite.z_index = 4
	add_child(_totem_sprite)

	# 3. Two Real Pixel-Art Rival Fuel Pumps on the concrete pump island (fully visible in front of canopy!)
	_pump_sprites.clear()
	for i: int in range(BAY_LOCAL_X.size()):
		var ps: Sprite2D = Sprite2D.new()
		ps.texture = _tex_pump_idle
		ps.position = Vector2(BAY_LOCAL_X[i], BAY_PUMP_LOCAL_Y)
		ps.z_index = 4
		add_child(ps)
		_pump_sprites.append(ps)

	# 4. Real Chibi Pixel-Art Rival Attendant walking between the 2 pumps
	_attendant_sprite = Sprite2D.new()
	_attendant_sprite.texture = _tex_att_idle
	_attendant_sprite.position = _attendant_pos
	_attendant_sprite.z_index = 5
	add_child(_attendant_sprite)

	# 5. Layer for ambient rival customer vehicles
	_cars_layer = Node2D.new()
	_cars_layer.z_index = 3
	add_child(_cars_layer)

	# 6. Full-size Overhanging Pixel-Art T-Canopy Roof behind the pumps
	_roof_sprite = Sprite2D.new()
	_roof_sprite.texture = load(ROOF_BY_RIVAL_ID["rival_tan_phat"]) as Texture2D
	_roof_sprite.centered = false
	_roof_sprite.position = Vector2(10.0, 44.0)
	_roof_sprite.z_index = 2
	add_child(_roof_sprite)

	# 7. Crisp UI/FX overlay drawn on top of roof (progress bars, share bar, alert pulse)
	_overlay_draw = Node2D.new()
	_overlay_draw.z_index = 6
	_overlay_draw.draw.connect(_on_overlay_draw)
	add_child(_overlay_draw)


func _build_labels() -> void:
	var font_bold: Font = load("res://assets/fonts/pixel_vi_bold.fnt") as Font
	var font_reg: Font = load("res://assets/fonts/pixel_vi.fnt") as Font

	# Brand name seated cleanly inside the roof signboard plaque!
	_brand_label = Label.new()
	_brand_label.position = Vector2(78.0, 104.0)
	_brand_label.size = Vector2(80.0, 22.0)
	_brand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_brand_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_brand_label.add_theme_font_override("font", font_bold)
	_brand_label.add_theme_font_size_override("font_size", 10)
	_brand_label.add_theme_color_override("font_color", Color("#fff6dc"))
	_brand_label.add_theme_color_override("font_shadow_color", Color("#1b0f14"))
	_brand_label.add_theme_constant_override("shadow_offset_x", 1)
	_brand_label.add_theme_constant_override("shadow_offset_y", 1)
	_brand_label.clip_text = true
	_brand_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_draw.add_child(_brand_label)

	# Live fuel price seated inside the rival PriceTotem's dark LED screen!
	_price_label = Label.new()
	_price_label.position = Vector2(-15.0, 70.0)
	_price_label.size = Vector2(24.0, 16.0)
	_price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_price_label.add_theme_font_override("font", font_reg)
	_price_label.add_theme_font_size_override("font_size", 9)
	_price_label.add_theme_color_override("font_color", Color("#ffe066"))
	_price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_draw.add_child(_price_label)

	# Compact Market Share badge under the roof plaque
	_share_label = Label.new()
	_share_label.position = Vector2(44.0, 140.0)
	_share_label.size = Vector2(128.0, 14.0)
	_share_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_share_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_share_label.add_theme_font_override("font", font_reg)
	_share_label.add_theme_font_size_override("font_size", 10)
	_share_label.add_theme_color_override("font_color", Color("#fff5db"))
	_share_label.add_theme_color_override("font_shadow_color", Color("#1a0e12"))
	_share_label.add_theme_constant_override("shadow_offset_x", 1)
	_share_label.add_theme_constant_override("shadow_offset_y", 1)
	_share_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_draw.add_child(_share_label)

	# Telegraph 15s alert label floating neatly above rival canopy (clear of pumps & cars!)
	_warn_label = Label.new()
	_warn_label.position = Vector2(36.0, 56.0)
	_warn_label.size = Vector2(144.0, 14.0)
	_warn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warn_label.add_theme_font_override("font", font_bold)
	_warn_label.add_theme_font_size_override("font_size", 10)
	_warn_label.add_theme_color_override("font_color", Color("#fff2b2"))
	_warn_label.add_theme_color_override("font_shadow_color", Color("#7a1616"))
	_warn_label.add_theme_constant_override("shadow_offset_x", 1)
	_warn_label.add_theme_constant_override("shadow_offset_y", 1)
	_warn_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warn_label.visible = false
	_overlay_draw.add_child(_warn_label)


func get_world_rect() -> Rect2:
	return STATION_RECT


func has_free_rival_bay() -> bool:
	if not visible or _bays.is_empty():
		return false
	if bool(_snapshot.get("is_bought_out", false)):
		return false
	for b: Dictionary in _bays:
		if not bool(b["occupied"]):
			return true
	return false


func reserve_rival_bay_for_defector(veh: Node) -> Dictionary:
	if not has_free_rival_bay():
		return {"ok": false}
	for i: int in range(_bays.size()):
		var b: Dictionary = _bays[i]
		if not bool(b["occupied"]):
			b["occupied"] = true
			b["is_defector"] = true
			b["is_pumping"] = false
			b["progress"] = 0.0
			b["duration"] = 2.6
			b["defector_ref"] = veh
			var world_stop: Vector2 = global_position + Vector2(BAY_LOCAL_X[i], BAY_CAR_LOCAL_Y)
			return {"ok": true, "bay_idx": i, "world_pos": world_stop}
	return {"ok": false}


func notify_defector_arrived(bay_idx: int, duration: float) -> void:
	if bay_idx < 0 or bay_idx >= _bays.size():
		return
	var b: Dictionary = _bays[bay_idx]
	b["is_pumping"] = true
	b["progress"] = 0.0
	b["duration"] = maxf(1.2, duration)


func update_defector_progress(bay_idx: int, ratio: float) -> void:
	if bay_idx < 0 or bay_idx >= _bays.size():
		return
	_bays[bay_idx]["progress"] = clampf(ratio, 0.0, 1.0)


func notify_defector_finished(bay_idx: int) -> void:
	if bay_idx < 0 or bay_idx >= _bays.size():
		return
	var b: Dictionary = _bays[bay_idx]
	b["occupied"] = false
	b["is_defector"] = false
	b["is_pumping"] = false
	b["progress"] = 0.0
	b["defector_ref"] = null
	_spawn_rival_cash_popup(Vector2(BAY_LOCAL_X[bay_idx], 4.0))


func release_defector_bay(bay_idx: int) -> void:
	if bay_idx < 0 or bay_idx >= _bays.size():
		return
	var b: Dictionary = _bays[bay_idx]
	if bool(b["is_defector"]):
		b["occupied"] = false
		b["is_defector"] = false
		b["is_pumping"] = false
		b["progress"] = 0.0
		b["defector_ref"] = null


func spawn_ambient_rival_customer(snap_to_pump: bool = false) -> bool:
	if not visible or _car_textures.is_empty():
		return false
	var free_idx: int = -1
	for i: int in range(_bays.size()):
		if not bool(_bays[i]["occupied"]):
			free_idx = i
			break
	if free_idx < 0:
		return false

	var b: Dictionary = _bays[free_idx]
	b["occupied"] = true
	b["is_defector"] = false
	b["is_pumping"] = snap_to_pump
	b["progress"] = 0.52 if snap_to_pump else 0.0
	b["duration"] = _rng.randf_range(2.4, 3.6)

	var tex_idx: int = _rng.randi() % _car_textures.size()
	var tex: Texture2D = _car_textures[tex_idx]
	var vid: String = RIVAL_CAR_VEHICLE_IDS[tex_idx % RIVAL_CAR_VEHICLE_IDS.size()]
	var car_sp: Sprite2D = Sprite2D.new()
	car_sp.texture = tex
	var start_x: float = BAY_LOCAL_X[free_idx] if snap_to_pump else -394.0
	car_sp.position = Vector2(start_x, BAY_CAR_LOCAL_Y)
	_cars_layer.add_child(car_sp)

	_ambient_cars.append({
		"bay_idx": free_idx,
		"sprite": car_sp,
		"vehicle_id": vid,
		"checked_poach": snap_to_pump,
		"state": "pumping" if snap_to_pump else "approaching",
		"speed": _rng.randf_range(64.0, 84.0)
	})
	if snap_to_pump:
		_attendant_pos = Vector2(BAY_LOCAL_X[free_idx] + 14.0, 36.0)
		_attendant_sprite.position = _attendant_pos
		_attendant_pumping = true
	return true


func consume_car_for_poach() -> Dictionary:
	## Releases an ambient rival car so it can physically U-turn across the boulevard
	## into the player's station! Falls back to the rival forecourt center if none queued.
	for i: int in range(_ambient_cars.size() - 1, -1, -1):
		var c: Dictionary = _ambient_cars[i]
		var sp: Sprite2D = c.get("sprite", null) as Sprite2D
		if is_instance_valid(sp):
			var wpos: Vector2 = sp.global_position
			var vid: String = str(c.get("vehicle_id", "taxi"))
			var bidx: int = int(c.get("bay_idx", -1))
			if bidx >= 0 and bidx < _bays.size() and not bool(_bays[bidx]["is_defector"]):
				_bays[bidx]["occupied"] = false
				_bays[bidx]["is_pumping"] = false
				_bays[bidx]["progress"] = 0.0
			sp.queue_free()
			_ambient_cars.remove_at(i)
			return {"world_pos": wpos, "vehicle_id": vid}
	return {"world_pos": global_position + Vector2(106.0, BAY_CAR_LOCAL_Y), "vehicle_id": "taxi"}


func _clear_ambient_traffic() -> void:
	for c: Dictionary in _ambient_cars:
		var sp: Sprite2D = c.get("sprite", null) as Sprite2D
		if is_instance_valid(sp):
			sp.queue_free()
	_ambient_cars.clear()
	_popups.clear()
	for b: Dictionary in _bays:
		if not bool(b["is_defector"]):
			b["occupied"] = false
			b["is_pumping"] = false
			b["progress"] = 0.0


func refresh_visual() -> void:
	if EconomyManager == null:
		visible = false
		return
	_snapshot = EconomyManager.get_competition_snapshot()
	var unlocked: bool = bool(_snapshot.get("is_unlocked", false))
	visible = unlocked
	if not unlocked:
		_clear_ambient_traffic()
		return

	var rdef: Dictionary = _snapshot.get("rival_def", {}) as Dictionary
	var bought_out: bool = bool(_snapshot.get("is_bought_out", false))
	var st: Dictionary = _snapshot.get("rival_state", {}) as Dictionary
	var rid: String = str(rdef.get("id", "rival_tan_phat"))

	# Switch full pixel-art roof sprite to match active rival brand (or conquered Xăng Đại Gia!)
	var roof_path: String = ROOF_ACQUIRED_PATH if bought_out else str(ROOF_BY_RIVAL_ID.get(rid, ROOF_BY_RIVAL_ID["rival_tan_phat"]))
	if ResourceLoader.exists(roof_path):
		_roof_sprite.texture = load(roof_path) as Texture2D

	if bought_out:
		_brand_label.text = "XĂNG ĐẠI GIA"
		_price_label.visible = false
		_share_label.text = (Localization.tr_key("rival_buyout_banner_tag") if Localization != null else "ĐÃ THÂU TÓM") + " • +15%"
		_warn_label.visible = false
	else:
		_brand_label.text = str(rdef.get("short_tag", rdef.get("name", "TÂN PHÁT"))).to_upper()
		_price_label.visible = true
		_price_label.text = "$%.1f" % float(_snapshot.get("rival_price", 5.0))
		var you_pct: int = int(roundf(float(_snapshot.get("player_share", 0.5)) * 100.0))
		_share_label.text = Localization.tr_key("rival_world_share_tag", {"pct": you_pct}) if Localization != null else ("Thị phần: %d%%" % you_pct)
		var pending: String = str(st.get("pending_action", ""))
		_warn_label.visible = not pending.is_empty()
		if _warn_label.visible:
			var sec_i: int = maxi(1, int(ceilf(float(st.get("telegraph_remaining", 15.0)))))
			_warn_label.text = "! %s (%ds)" % [Localization.tr_key("rival_world_warn_tag") if Localization != null else "SẮP HÀNH ĐỘNG!", sec_i]

	if is_instance_valid(_overlay_draw):
		_overlay_draw.queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta

	# 1. Telegraph pulse
	var st: Dictionary = _snapshot.get("rival_state", {}) as Dictionary
	if not str(st.get("pending_action", "")).is_empty():
		_pulse += delta * 7.5
		if _warn_label != null:
			_warn_label.position.y = 56.0 + sin(_pulse) * 1.6

	# 2. Spawn regular rival customers scaled by rival market share
	var rival_share: float = float(_snapshot.get("rival_share", 0.45))
	var bought_out: bool = bool(_snapshot.get("is_bought_out", false))
	var active_rate_mult: float = 0.75 if bought_out else clampf(0.55 + rival_share * 1.45, 0.5, 1.8)
	_spawn_timer -= delta * active_rate_mult
	if _spawn_timer <= 0.0:
		_spawn_timer = _rng.randf_range(3.5, 6.0)
		spawn_ambient_rival_customer(false)

	# 3. Update ambient rival vehicles
	for i: int in range(_ambient_cars.size() - 1, -1, -1):
		var c: Dictionary = _ambient_cars[i]
		var sp: Sprite2D = c.get("sprite", null) as Sprite2D
		if not is_instance_valid(sp):
			_ambient_cars.remove_at(i)
			continue
		var bay_idx: int = int(c["bay_idx"])
		var b: Dictionary = _bays[bay_idx]
		var st_car: String = str(c["state"])
		var spd: float = float(c["speed"])

		if st_car == "approaching":
			var target_x: float = BAY_LOCAL_X[bay_idx]
			sp.position.x = move_toward(sp.position.x, target_x, spd * delta)
			# Symmetrical poaching check: when player undercuts rival or runs a promo,
			# approaching rival cars U-turn across the street into our station!
			if not bool(c.get("checked_poach", false)) and sp.position.x >= -24.0 and not bought_out:
				c["checked_poach"] = true
				var p_price: float = float(_snapshot.get("player_price", 5.0))
				var r_price: float = float(_snapshot.get("rival_price", 5.0))
				var m_price: float = float(_snapshot.get("market_price", 5.0))
				var promo_d: float = GameState.active_promo_discount if (GameState != null and GameState.active_promo_remaining_sec > 0.05) else 0.0
				var poach_ch: float = EconomyManager.compute_rival_poach_chance(p_price, r_price, m_price, promo_d)
				if poach_ch > 0.0 and _rng.randf() < poach_ch:
					var reason: String = "promo" if promo_d > 0.01 else "lower_price"
					if EventBus != null:
						EventBus.rival_promo_poach_requested.emit(reason)
					continue
			if absf(sp.position.x - target_x) <= 1.2:
				c["state"] = "pumping"
				b["is_pumping"] = true
				b["progress"] = 0.0
		elif st_car == "pumping":
			var dur: float = maxf(1.2, float(b["duration"]))
			b["progress"] = minf(1.0, float(b["progress"]) + delta / dur)
			if float(b["progress"]) >= 1.0:
				b["occupied"] = false
				b["is_pumping"] = false
				b["progress"] = 0.0
				c["state"] = "leaving"
				_spawn_rival_cash_popup(Vector2(BAY_LOCAL_X[bay_idx], 4.0))
		elif st_car == "leaving":
			sp.position.x += spd * 1.25 * delta
			if sp.position.x > 516.0:
				sp.queue_free()
				_ambient_cars.remove_at(i)

	# 4. Sync rival pump sprites (idle vs active LED)
	for i: int in range(mini(_pump_sprites.size(), _bays.size())):
		var active: bool = bool(_bays[i]["is_pumping"])
		_pump_sprites[i].texture = _tex_pump_active if active else _tex_pump_idle

	# 5. Move & animate chibi rival attendant sprite between pumps
	var target_att: Vector2 = ATTENDANT_HOME_POS
	_attendant_pumping = false
	for i: int in range(_bays.size()):
		if bool(_bays[i]["is_pumping"]):
			target_att = Vector2(BAY_LOCAL_X[i] + 15.0, 36.0)
			_attendant_pumping = true
			break
	var dx_att: float = target_att.x - _attendant_pos.x
	if absf(dx_att) > 1.2:
		_attendant_walking = true
		_attendant_sprite.flip_h = dx_att < 0.0
		_attendant_pos = _attendant_pos.move_toward(target_att, 46.0 * delta)
	else:
		_attendant_walking = false

	_attendant_sprite.position = _attendant_pos + Vector2(0.0, -absf(sin(_time * 10.0)) * (1.8 if _attendant_pumping else 0.0))
	if _attendant_walking:
		_attendant_sprite.texture = _tex_att_walk1 if int(floorf(_time * 7.0)) % 2 == 0 else _tex_att_walk2
	else:
		_attendant_sprite.texture = _tex_att_idle

	# 6. Update floating "+$" popups
	for i: int in range(_popups.size() - 1, -1, -1):
		var pp: Dictionary = _popups[i]
		var life: float = float(pp["life"]) - delta
		if life <= 0.0:
			_popups.remove_at(i)
			continue
		pp["pos"] = (pp["pos"] as Vector2) + Vector2(0.0, -18.0 * delta)
		pp["life"] = life

	if is_instance_valid(_overlay_draw):
		_overlay_draw.queue_redraw()


func _spawn_rival_cash_popup(local_pos: Vector2) -> void:
	_popups.append({
		"pos": local_pos,
		"life": 0.9,
		"max_life": 0.9
	})


func _on_overlay_draw() -> void:
	if _snapshot.is_empty():
		return
	var rdef: Dictionary = _snapshot.get("rival_def", {}) as Dictionary
	var bought_out: bool = bool(_snapshot.get("is_bought_out", false))
	var st: Dictionary = _snapshot.get("rival_state", {}) as Dictionary
	var has_warn: bool = not bought_out and not str(st.get("pending_action", "")).is_empty()
	var primary: Color = Color("#2058c4") if bought_out else Color(str(rdef.get("primary_color", "#d93b3b")))
	var accent: Color = Color("#f5c23b") if bought_out else Color(str(rdef.get("accent_color", "#f5c23b")))
	var outline: Color = Color("#1e1a24")

	# 1. Live green fueling progress bars over active rival pumps
	for i: int in range(_bays.size()):
		if bool(_bays[i]["is_pumping"]):
			var prog: float = clampf(float(_bays[i]["progress"]), 0.0, 1.0)
			var bar_pos: Vector2 = Vector2(BAY_LOCAL_X[i] - 12.0, -4.0)
			_overlay_draw.draw_rect(Rect2(bar_pos, Vector2(24.0, 4.0)), Color(0.08, 0.06, 0.08, 0.9), true)
			_overlay_draw.draw_rect(Rect2(bar_pos + Vector2(1.0, 1.0), Vector2(22.0 * prog, 2.0)), Color("#62f27a"), true)

	# 2. Compact live Market-Share split bar along bottom canopy fascia
	var bar_rect: Rect2 = Rect2(44.0, 142.0, 128.0, 10.0)
	_overlay_draw.draw_rect(bar_rect, Color("#1c1419"), true)
	var share: float = clampf(float(_snapshot.get("player_share", 1.0)), 0.0, 1.0)
	var you_w: float = bar_rect.size.x * share
	_overlay_draw.draw_rect(Rect2(bar_rect.position, Vector2(you_w, bar_rect.size.y)), Color("#4ec968"), true)
	if not bought_out and you_w < bar_rect.size.x:
		_overlay_draw.draw_rect(Rect2(bar_rect.position + Vector2(you_w, 0.0), Vector2(bar_rect.size.x - you_w, bar_rect.size.y)), primary.lightened(0.10), true)
	_overlay_draw.draw_rect(bar_rect, outline, false, 1.2)

	# 3. Pulsing red/gold alert banner during 15s telegraph countdown (seated cleanly on canopy roof, never covering pumps!)
	if has_warn:
		var a: float = 0.45 + 0.45 * sin(_pulse)
		_overlay_draw.draw_rect(Rect2(12.0, 46.0, 192.0, 104.0), Color(1.0, 0.85, 0.25, a), false, 2.2)
		_overlay_draw.draw_rect(Rect2(38.0, 55.0, 140.0, 14.0), Color(0.84, 0.18, 0.18, 0.94), true)
		_overlay_draw.draw_rect(Rect2(38.0, 55.0, 140.0, 14.0), Color("#ffe066"), false, 1.2)

	# 4. Floating "+$" rival revenue sparks
	var font: Font = load("res://assets/fonts/pixel_vi_bold.fnt") as Font
	if font != null:
		for pp: Dictionary in _popups:
			var alpha: float = clampf(float(pp["life"]) / float(pp["max_life"]), 0.0, 1.0)
			var p_pos: Vector2 = pp["pos"] as Vector2
			var col: Color = Color("#ffe066", alpha) if bought_out else Color(accent.r, accent.g, accent.b, alpha)
			_overlay_draw.draw_string(font, p_pos - Vector2(6.0, 0.0), "+$", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
