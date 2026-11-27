class_name Tank
extends Node2D
## Cutaway fuel storage tank showing real-time fuel level and low/empty warnings.

const MAX_LIQUID_HEIGHT: float = 14.0

var _is_low: bool = false
var _is_empty: bool = false
var _blink_time: float = 0.0

@onready var frame_sprite: Sprite2D = $FrameSprite
@onready var liquid_rect: ColorRect = $LiquidRect
@onready var level_label: Label = $LevelLabel
@onready var warning_icon: Sprite2D = $WarningIcon


func _ready() -> void:
	frame_sprite.texture = load("res://assets/sprites/buildings/bld_tank_cutaway_01.png") as Texture2D
	warning_icon.texture = load("res://assets/sprites/ui/ui_icon_event_empty_0.png") as Texture2D
	warning_icon.visible = false
	# Fuel liters are shown exclusively once in the HUD thin fuel bar (avoid duplicate clutter)
	level_label.visible = false
	EventBus.fuel_changed.connect(_on_fuel_changed)
	_refresh_visual(GameState.fuel_liters, EconomyManager.get_tank_capacity())


func _process(delta: float) -> void:
	if _is_empty or _is_low:
		_blink_time += delta * (8.0 if _is_empty else 4.0)
		warning_icon.visible = sin(_blink_time) > 0.0
	else:
		warning_icon.visible = false


func _on_fuel_changed(current_liters: float, max_liters: float) -> void:
	_refresh_visual(current_liters, max_liters)


func _refresh_visual(current_liters: float, max_liters: float) -> void:
	var ratio: float = clampf(current_liters / maxf(1.0, max_liters), 0.0, 1.0)
	var h: float = roundf(MAX_LIQUID_HEIGHT * ratio)
	liquid_rect.size.y = h
	liquid_rect.position.y = 7.0 - h # Anchored to bottom of cutaway window
	_is_empty = current_liters <= 0.01
	_is_low = ratio < 0.25

	if _is_empty:
		liquid_rect.color = Color("#c93a3a")
	elif _is_low:
		liquid_rect.color = Color("#e86a73")
	else:
		liquid_rect.color = Color("#d99a2b")

	level_label.text = "%d/%dL" % [int(roundf(current_liters)), int(roundf(max_liters))]
