class_name SceneQuickActions
extends Control
## Strictly at most 2 compact floating buttons anchored to the right edge of the scene:
## 1. x2 QC (Gold-Orange exclusively for rewarded ad boost, shows live timer when active)
## 2. Bản đồ (Blue navigation button opening City Map)

@onready var btn_ad_2x: Button = $FabVBox/BtnAd2x
@onready var btn_map: Button = $FabVBox/BtnMap


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIFeedbackHelper.wire_tactile_button(btn_ad_2x, 12)
	UIFeedbackHelper.wire_tactile_button(btn_map, 12)

	btn_ad_2x.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		EventBus.ui_ad_boost_requested.emit()
	)
	btn_map.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		EventBus.ui_city_map_requested.emit()
	)

	EventBus.ad_boost_changed.connect(_on_ad_boost_changed)
	EventBus.language_changed.connect(func(_l: String) -> void: refresh_labels())
	get_viewport().size_changed.connect(_apply_safe_margin)

	_apply_safe_margin()
	refresh_labels()
	_on_ad_boost_changed(GameState.ad_boost_remaining_sec)


func refresh_labels() -> void:
	btn_map.text = Localization.tr_key("scene_btn_map")
	if GameState.ad_boost_remaining_sec <= 0.5:
		btn_ad_2x.text = Localization.tr_key("scene_btn_ad2x")


func _on_ad_boost_changed(remaining_sec: float) -> void:
	if remaining_sec > 0.5:
		var mins: int = int(ceilf(remaining_sec / 60.0))
		btn_ad_2x.text = ("%dm" % mins) if remaining_sec >= 60.0 else ("%ds" % maxi(1, int(ceilf(remaining_sec))))
	else:
		btn_ad_2x.text = Localization.tr_key("scene_btn_ad2x")


var _banner_offset_y: float = 0.0
var _slide_tween: Tween = null


func set_banner_visible(shown: bool) -> void:
	var target_off: float = 42.0 if shown else 0.0
	if absf(target_off - _banner_offset_y) < 0.5:
		return
	_banner_offset_y = target_off
	var insets: Dictionary = UIThemeHelper.get_safe_area_insets(get_viewport())
	var t_pad: float = float(int(insets.get("top", 4)))
	var target_top: float = 92.0 + t_pad + _banner_offset_y
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	_slide_tween = create_tween().set_parallel(true)
	_slide_tween.tween_property(self, "offset_top", target_top, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide_tween.tween_property(self, "offset_bottom", target_top + 102.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _apply_safe_margin() -> void:
	var insets: Dictionary = UIThemeHelper.get_safe_area_insets(get_viewport())
	var r_pad: float = float(maxi(8, int(insets.get("right", 0)) + 8))
	var t_pad: float = float(int(insets.get("top", 4)))
	offset_right = -r_pad
	offset_left = -(r_pad + 64.0)
	offset_top = 92.0 + t_pad + _banner_offset_y
	offset_bottom = offset_top + 102.0
