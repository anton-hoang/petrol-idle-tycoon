class_name TutorialOverlay
extends PanelContainer
## Compact non-blocking 4-step tutorial tip bar positioned near the top of the diorama.

signal next_pressed()

var _step: int = 0

@onready var tip_label: Label = $HBox/TipLabel
@onready var next_btn: Button = $HBox/NextBtn


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIThemeHelper.style_button_variant(next_btn, "gold")
	next_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		next_pressed.emit()
	)
	EventBus.language_changed.connect(func(_l: String) -> void: show_step(_step))


func show_step(step_idx: int) -> void:
	_step = step_idx
	var key: String = "tut_step_%d" % (step_idx + 1)
	tip_label.text = Localization.tr_key(key)
	next_btn.text = Localization.tr_key("tut_done" if step_idx >= 3 else "tut_next")
