class_name AmbientSwayTrees
extends Node2D
## Crisp pixel-art swaying trees placed strictly on open grass lawns around the
## 800x960 map (zero overlap with painted hedges, roads, buildings, or land plots).
## Each tree sprite pivots smoothly from its trunk base in the wind.

const TREE_SPOTS: Array[Dictionary] = [
	# Open North-West grass lawn (above village houses, left of town block)
	{"pos": Vector2(-86.0, -76.0), "variant": 0, "phase": 0.0, "scale": 1.05},
	{"pos": Vector2(-42.0, -54.0), "variant": 1, "phase": 1.3, "scale": 1.00},
	{"pos": Vector2(-84.0, -18.0), "variant": 0, "phase": 2.4, "scale": 0.96},
	# Open North-East grass lawn (right of Driver Rest Stop)
	{"pos": Vector2(616.0, -76.0), "variant": 1, "phase": 0.9, "scale": 1.04},
	{"pos": Vector2(636.0, -16.0), "variant": 0, "phase": 2.1, "scale": 0.98}
]

var _trees: Array[Dictionary] = []
var _time: float = 0.0
var _wind_rad: float = 0.04


func _ready() -> void:
	z_index = 2
	var tex1: Texture2D = load("res://assets/sprites/props/prop_sway_tree_01.png") as Texture2D
	var tex2: Texture2D = load("res://assets/sprites/props/prop_sway_tree_02.png") as Texture2D
	if tex1 == null:
		return

	for item: Dictionary in TREE_SPOTS:
		var sp: Sprite2D = Sprite2D.new()
		var v: int = int(item["variant"])
		sp.texture = tex2 if (v == 1 and tex2 != null) else tex1
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Pivot at trunk base so the trunk stays planted while the leafy crown sways!
		sp.offset = Vector2(0.0, -15.0)
		sp.position = item["pos"] as Vector2
		var sc: float = float(item.get("scale", 1.0))
		sp.scale = Vector2(sc, sc)
		add_child(sp)
		_trees.append({
			"sprite": sp,
			"phase": float(item["phase"])
		})


func apply_branch_style(branch_id: String) -> void:
	## Show lush rural perimeter trees on Village & Town maps; hide on Highway / Downtown / EcoPort
	## so they never overlap expressways, urban towers, or open harbor water!
	visible = branch_id in ["branch_village", "branch_town"]


func _process(delta: float) -> void:
	var is_rain: bool = GameState != null and GameState.active_event_id == "rainstorm"
	var target_rad: float = 0.095 if is_rain else 0.036
	_wind_rad = lerpf(_wind_rad, target_rad, minf(1.0, delta * 2.5))
	_time += delta * (3.0 if is_rain else 1.55)

	for t: Dictionary in _trees:
		var sp: Sprite2D = t["sprite"] as Sprite2D
		if is_instance_valid(sp):
			var ph: float = float(t["phase"])
			sp.rotation = sin(_time + ph) * _wind_rad
