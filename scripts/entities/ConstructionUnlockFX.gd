class_name ConstructionUnlockFX
extends Node2D
## Celebratory building-unlock construction sequence:
## - Billowing construction dust clouds over the building footprint
## - Animated swinging pixel-art carpenter hammer (3 rhythmic knocks + impact sparks)
## - Mid-sequence building reveal callback + colorful fluttering confetti burst + audio/haptic fanfare

signal revealed()
signal finished()

const HAMMER_TEX_PATH: String = "res://assets/sprites/fx/fx_hammer_01.png"
const CONFETTI_COLORS: Array[Color] = [
	Color("#ffe066"),
	Color("#63e685"),
	Color("#54b6ff"),
	Color("#ff6e8a"),
	Color("#ffaa42"),
	Color("#ffffff")
]

var _area: Rect2 = Rect2(0.0, 0.0, 60.0, 54.0)
var _elapsed: float = 0.0
var _revealed: bool = false
var _knock_idx: int = 0
var _on_reveal: Callable = Callable()
var _hammer_sprite: Sprite2D = null
var _dust_puffs: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _confetti: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func launch(area_rect: Rect2, on_reveal_cb: Callable = Callable()) -> void:
	_rng.randomize()
	_area = area_rect
	_on_reveal = on_reveal_cb
	position = area_rect.position
	z_index = 14

	# Animated swinging pixel hammer positioned over center of the build site
	_hammer_sprite = Sprite2D.new()
	_hammer_sprite.texture = load(HAMMER_TEX_PATH) as Texture2D
	_hammer_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hammer_sprite.position = area_rect.size * 0.5 + Vector2(6.0, -10.0)
	_hammer_sprite.scale = Vector2(1.45, 1.45)
	_hammer_sprite.centered = true
	add_child(_hammer_sprite)

	_spawn_dust_wave(14)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta

	# Phase 1 (0.0 .. 0.54s): Rhythmic 3-knock hammer swinging & dust clouds
	if not _revealed:
		var phase_t: float = fmod(_elapsed, 0.18) / 0.18
		if is_instance_valid(_hammer_sprite):
			# Wind-up back (+0.55 rad) -> snappy strike down (-0.85 rad)
			var swing_ang: float = lerpf(0.65, -0.92, pow(phase_t, 2.0)) if phase_t < 0.55 else lerpf(-0.92, 0.65, (phase_t - 0.55) / 0.45)
			_hammer_sprite.rotation = swing_ang
			_hammer_sprite.position.y = _area.size.y * 0.5 - 10.0 + sin(phase_t * PI) * 5.0

		var expected_knock: int = int(floorf((_elapsed + 0.08) / 0.18))
		if expected_knock > _knock_idx and _knock_idx < 3:
			_knock_idx = expected_knock
			_spawn_impact_sparks()
			_spawn_dust_wave(6)
			if AudioManager != null:
				AudioManager.play_sfx("click", 0.08)
			UIFeedbackHelper.trigger_haptic(10)

		if _elapsed >= 0.54:
			_trigger_reveal()

	# Update dust puffs
	for i: int in range(_dust_puffs.size() - 1, -1, -1):
		var d: Dictionary = _dust_puffs[i]
		var life: float = float(d["life"]) - delta
		if life <= 0.0:
			_dust_puffs.remove_at(i)
			continue
		d["pos"] = (d["pos"] as Vector2) + (d["vel"] as Vector2) * delta
		d["vel"] = (d["vel"] as Vector2) * (1.0 - minf(1.0, delta * 2.4))
		d["radius"] = float(d["radius"]) + 10.0 * delta
		d["life"] = life

	# Update impact sparks
	for i: int in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[i]
		var life: float = float(sp["life"]) - delta
		if life <= 0.0:
			_sparks.remove_at(i)
			continue
		var v: Vector2 = sp["vel"] as Vector2
		v.y += 160.0 * delta
		sp["vel"] = v
		sp["pos"] = (sp["pos"] as Vector2) + v * delta
		sp["life"] = life

	# Update fluttering confetti pieces
	for i: int in range(_confetti.size() - 1, -1, -1):
		var cf: Dictionary = _confetti[i]
		var life: float = float(cf["life"]) - delta
		if life <= 0.0:
			_confetti.remove_at(i)
			continue
		var v: Vector2 = cf["vel"] as Vector2
		v.y += 105.0 * delta
		v.x *= (1.0 - minf(1.0, delta * 1.4))
		cf["vel"] = v
		var wobble_x: float = sin(_elapsed * 11.0 + float(cf["phase"])) * 18.0 * delta
		cf["pos"] = (cf["pos"] as Vector2) + v * delta + Vector2(wobble_x, 0.0)
		cf["life"] = life

	queue_redraw()

	if _revealed and _dust_puffs.is_empty() and _sparks.is_empty() and _confetti.is_empty() and _elapsed >= 1.25:
		finished.emit()
		queue_free()


func _trigger_reveal() -> void:
	_revealed = true
	if is_instance_valid(_hammer_sprite):
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(_hammer_sprite, "scale", Vector2(2.0, 2.0), 0.14)
		tw.tween_property(_hammer_sprite, "modulate:a", 0.0, 0.14)
		tw.chain().tween_callback(func() -> void:
			if is_instance_valid(_hammer_sprite):
				_hammer_sprite.queue_free()
		)

	if _on_reveal.is_valid():
		_on_reveal.call()
	revealed.emit()

	_spawn_dust_wave(10)
	_spawn_confetti_burst(28)
	if AudioManager != null:
		AudioManager.play_sfx("upgrade", 0.04)
	UIFeedbackHelper.trigger_haptic(24)
	if EventBus != null:
		EventBus.screen_shake_requested.emit(2.4, 0.22)
		var tag: String = Localization.tr_key("fx_building_unlocked") if Localization != null else "ĐÃ MỞ KHÓA!"
		EventBus.floating_text_requested.emit(tag, _area.position + Vector2(_area.size.x * 0.5, 4.0), Color("#ffe066"))


func _spawn_dust_wave(count: int) -> void:
	var center: Vector2 = _area.size * 0.5
	for _i: int in range(count):
		var ang: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(16.0, 48.0)
		_dust_puffs.append({
			"pos": center + Vector2(_rng.randf_range(-_area.size.x * 0.35, _area.size.x * 0.35), _rng.randf_range(-_area.size.y * 0.25, _area.size.y * 0.3)),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 14.0),
			"radius": _rng.randf_range(5.0, 10.5),
			"life": _rng.randf_range(0.38, 0.68),
			"max_life": 0.68,
			"col": Color("#efe3cc") if _rng.randf() < 0.55 else Color("#d4c0a3")
		})


func _spawn_impact_sparks() -> void:
	var origin: Vector2 = _area.size * 0.5 + Vector2(-2.0, -4.0)
	for _i: int in range(8):
		var ang: float = _rng.randf_range(-PI * 0.95, -PI * 0.05)
		var spd: float = _rng.randf_range(40.0, 96.0)
		_sparks.append({
			"pos": origin,
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd),
			"life": _rng.randf_range(0.18, 0.34),
			"max_life": 0.34,
			"col": Color("#fff3a8") if _rng.randf() < 0.5 else Color("#ffa642")
		})


func _spawn_confetti_burst(count: int) -> void:
	var origin: Vector2 = _area.size * 0.5
	for i: int in range(count):
		var ang: float = _rng.randf_range(-PI * 0.92, -PI * 0.08)
		var spd: float = _rng.randf_range(52.0, 138.0)
		_confetti.append({
			"pos": origin + Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-8.0, 4.0)),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 22.0),
			"life": _rng.randf_range(0.62, 1.05),
			"max_life": 1.05,
			"phase": _rng.randf_range(0.0, TAU),
			"w": _rng.randf_range(2.4, 4.2),
			"h": _rng.randf_range(2.0, 3.2),
			"col": CONFETTI_COLORS[i % CONFETTI_COLORS.size()]
		})


func _draw() -> void:
	# Soft warm construction dust clouds
	for d: Dictionary in _dust_puffs:
		var a: float = clampf(float(d["life"]) / float(d["max_life"]), 0.0, 1.0) * 0.78
		var c: Color = d["col"] as Color
		c.a = a
		draw_circle(d["pos"] as Vector2, float(d["radius"]), c)

	# Crisp hammer impact sparks
	for sp: Dictionary in _sparks:
		var a: float = clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
		var c: Color = sp["col"] as Color
		c.a = a
		draw_rect(Rect2((sp["pos"] as Vector2) - Vector2(1.2, 1.2), Vector2(2.4, 2.4)), c, true)

	# Colorful celebration confetti strips
	for cf: Dictionary in _confetti:
		var a: float = clampf(float(cf["life"]) / float(cf["max_life"]) * 1.4, 0.0, 1.0)
		var c: Color = cf["col"] as Color
		c.a = a
		var p: Vector2 = cf["pos"] as Vector2
		var cw: float = float(cf["w"])
		var ch: float = float(cf["h"]) * (0.45 + 0.55 * absf(sin(_elapsed * 14.0 + float(cf["phase"]))))
		draw_rect(Rect2(p - Vector2(cw * 0.5, ch * 0.5), Vector2(cw, ch)), c, true)
