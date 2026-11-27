class_name SpriteVisualData
extends Resource
## Data-driven visual tuning for sprites & animated entities (.tres).
## Artists can adjust scale, offset, Y-sort ground pivot, and ellipse shadow without touching GDScript.

@export var asset_id: String = ""
@export var sprite_scale: Vector2 = Vector2.ONE
@export var sprite_offset: Vector2 = Vector2.ZERO
@export var pivot_y_offset: float = 0.0
@export var shadow_radius: Vector2 = Vector2(12.0, 4.0)
@export var shadow_offset: Vector2 = Vector2(2.0, 1.0)
@export var shadow_alpha: float = 0.36
@export var anim_fps: float = 6.0
@export var spritesheet_json_path: String = ""
