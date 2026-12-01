class_name TycoonTrophyView
extends Node2D
## Endgame Prestige Showcase: Golden Fuel-Crown Tycoon Monument placed directly on the
## front-center station plaza (Vector2(204, 162)) once unlocked with Gold Badges!

const TROPHY_WORLD_POS: Vector2 = Vector2(204.0, 162.0)

var _time: float = 0.0
var _body_node: Node2D = null
var _glow_node: Node2D = null


func _ready() -> void:
	position = TROPHY_WORLD_POS
	z_index = 2

	_body_node = Node2D.new()
	_body_node.draw.connect(_on_draw_trophy)
	add_child(_body_node)

	_glow_node = Node2D.new()
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_node.material = add_mat
	_glow_node.z_index = 1
	_glow_node.draw.connect(_on_draw_glow)
	add_child(_glow_node)

	if EventBus != null:
		EventBus.cosmetic_updated.connect(func(_c: String, _id: String) -> void: refresh_visual())
		EventBus.game_loaded.connect(func(_ok: bool) -> void: refresh_visual())

	refresh_visual()


func refresh_visual() -> void:
	var shown: bool = GameState != null and GameState.trophy_placed and GameState.has_skin("trophy_tycoon_gold")
	visible = shown
	if shown:
		if is_instance_valid(_body_node):
			_body_node.queue_redraw()
		if is_instance_valid(_glow_node):
			_glow_node.queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if is_instance_valid(_body_node):
		_body_node.queue_redraw()
	if is_instance_valid(_glow_node):
		_glow_node.queue_redraw()


func _on_draw_trophy() -> void:
	var ink: Color = Color("#252130")
	# 1. Ground shadow + Red Velvet Carpet Border
	_body_node.draw_rect(Rect2(-15.0, -3.0, 32.0, 9.0), Color("#1c1a29", 0.34), true)
	_body_node.draw_rect(Rect2(-14.0, -4.0, 28.0, 8.0), Color("#9e2632"), true)
	_body_node.draw_rect(Rect2(-14.0, -4.0, 28.0, 8.0), Color("#ffba38"), false, 1.0)

	# 2. Tiered Cream Marble Plinth Pedestal
	_body_node.draw_rect(Rect2(-11.0, -10.0, 22.0, 8.0), Color("#d6cfc2"), true)
	_body_node.draw_rect(Rect2(-11.0, -10.0, 22.0, 8.0), ink, false, 1.2)
	_body_node.draw_rect(Rect2(-8.0, -18.0, 16.0, 9.0), Color("#ece6d8"), true)
	_body_node.draw_rect(Rect2(-5.0, -15.0, 10.0, 4.0), Color("#c99224"), true) # Gold nameplate plaque
	_body_node.draw_rect(Rect2(-8.0, -18.0, 16.0, 9.0), ink, false, 1.2)

	# 3. Sculpted Golden Tycoon Cup & Crowned Fuel Emblem
	var shimmer_y: float = sin(_time * 2.6) * 0.5
	# Cup stem & base
	_body_node.draw_rect(Rect2(-4.0, -21.0, 8.0, 3.0), Color("#d99a26"), true)
	_body_node.draw_rect(Rect2(-2.0, -25.0, 4.0, 5.0), Color("#f2ba3d"), true)
	# Cup chalice body + twin golden handles
	_body_node.draw_rect(Rect2(-7.0, -35.0 + shimmer_y, 14.0, 11.0), Color("#ffd24c"), true)
	_body_node.draw_rect(Rect2(-5.0, -34.0 + shimmer_y, 4.0, 9.0), Color("#fff5b8"), true) # Specular highlight
	_body_node.draw_rect(Rect2(-10.0, -33.0 + shimmer_y, 3.0, 6.0), Color("#e5a93c"), false, 1.5)
	_body_node.draw_rect(Rect2(7.0, -33.0 + shimmer_y, 3.0, 6.0), Color("#e5a93c"), false, 1.5)
	_body_node.draw_rect(Rect2(-7.0, -35.0 + shimmer_y, 14.0, 11.0), ink, false, 1.2)
	# Crown tips atop the Golden Cup
	_body_node.draw_rect(Rect2(-6.0, -38.0 + shimmer_y, 3.0, 3.0), Color("#ffe484"), true)
	_body_node.draw_rect(Rect2(-1.5, -40.0 + shimmer_y, 3.0, 5.0), Color("#fff5b8"), true)
	_body_node.draw_rect(Rect2(3.0, -38.0 + shimmer_y, 3.0, 3.0), Color("#ffe484"), true)

	# 4. Orbiting pixel gold sparkles
	for i: int in range(3):
		var ang: float = _time * 2.2 + float(i) * (TAU / 3.0)
		var sx: float = cos(ang) * 12.0
		var sy: float = -28.0 + sin(ang) * 7.0
		_body_node.draw_rect(Rect2(sx - 1.0, sy - 1.0, 2.5, 2.5), Color("#fff8c8", 0.85), true)


func _on_draw_glow() -> void:
	var pulse: float = 0.72 + 0.28 * sin(_time * 3.0)
	_glow_node.draw_circle(Vector2(0.0, -26.0), 16.0, Color(1.0, 0.86, 0.36, 0.28 * pulse))
	_glow_node.draw_circle(Vector2(0.0, -26.0), 8.0, Color(1.0, 0.96, 0.72, 0.34 * pulse))
