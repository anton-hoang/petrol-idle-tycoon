class_name TutorialOverlay
extends Control
## Reference Image 2 cozy character dialogue box anchored above the bottom dock:
## Chibi attendant portrait perched on top-left, blue speaker nameplate,
## warm cream dialogue box, and tap-anywhere-to-continue interaction!

signal next_pressed()

var _step: int = 0

@onready var dialogue_box: PanelContainer = $DialogueBox
@onready var name_plate: PanelContainer = $NamePlate
@onready var speaker_label: Label = $NamePlate/SpeakerLabel
@onready var tip_label: Label = $DialogueBox/VBox/TipLabel
@onready var continue_label: Label = $DialogueBox/VBox/ContinueLabel
@onready var next_btn: Button = $NextBtn


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIThemeHelper.style_dialogue_box(dialogue_box)
	UIThemeHelper.style_nameplate_blue(name_plate)
	next_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		next_pressed.emit()
	)
	EventBus.language_changed.connect(func(_l: String) -> void: show_step(_step))
	show_step(_step)


func show_step(step_idx: int) -> void:
	_step = step_idx
	speaker_label.text = Localization.tr_key("speaker_manager")
	var key: String = "tut_step_%d" % (step_idx + 1)
	tip_label.text = Localization.tr_key(key)
	continue_label.text = Localization.tr_key("tut_done") + " >>" if step_idx >= 3 else Localization.tr_key("tap_to_continue")
