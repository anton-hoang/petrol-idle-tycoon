class_name SplashOverlay
extends Control
## Reference Image 3 cozy illustrated vertical Splash / Loading screen.
## Plays a smooth 1.4s mascot-guided progress bar with localized gameplay tips,
## fades out cleanly, and supports tap-anywhere to enter immediately.

const LOAD_DURATION_SEC: float = 1.4

var _elapsed: float = 0.0
var _dismissed: bool = false

@onready var title_label: Label = $TitleLabel
@onready var bar_bg: ColorRect = $BottomVBox/ProgressFrame/BarBg
@onready var bar_fill: ColorRect = $BottomVBox/ProgressFrame/BarBg/BarFill
@onready var mascot_icon: TextureRect = $BottomVBox/ProgressFrame/MascotIcon
@onready var tip_label: Label = $BottomVBox/TipLabel
@onready var skip_btn: Button = $SkipBtn


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	title_label.text = Localization.tr_key("game_title").to_upper()
	var tip_idx: int = randi_range(1, 3)
	tip_label.text = Localization.tr_key("splash_tip_%d" % tip_idx)
	skip_btn.pressed.connect(_dismiss)
	visible = true


func _process(delta: float) -> void:
	if _dismissed or not visible:
		return
	_elapsed += delta
	var ratio: float = clampf(_elapsed / LOAD_DURATION_SEC, 0.0, 1.0)
	var track_w: float = maxf(20.0, bar_bg.size.x - 2.0)
	bar_fill.size.x = track_w * ratio
	mascot_icon.position.x = track_w * ratio - 6.0
	if _elapsed >= LOAD_DURATION_SEC + 0.15:
		_dismiss()


func _dismiss() -> void:
	if _dismissed:
		return
	_dismissed = true
	visible = false
