class_name EventBanner
extends Control
## Pill-shaped animated Event Banner sliding smoothly in/out below HUD.
## Handles Rush Hour (x3), VIP Visits, Convoys, Broken Car, Thief, Inspector,
## Rainstorm, Oil Crisis, and Out of Fuel via EventBus.

signal visibility_changed_banner(shown: bool)

var _current_action: String = ""
var _base_top_y: float = 88.0
var _slide_tween: Tween = null
var _is_shown: bool = false
var _external_event_active: bool = false

@onready var pill_panel: PanelContainer = $BannerMargin/PillPanel
@onready var event_icon: TextureRect = $BannerMargin/PillPanel/PillHBox/EventIcon
@onready var event_label: Label = $BannerMargin/PillPanel/PillHBox/EventLabel
@onready var action_btn: Button = $BannerMargin/PillPanel/PillHBox/ActionBtn


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIFeedbackHelper.wire_tactile_button(action_btn, 12)
	visible = false
	modulate.a = 0.0

	action_btn.pressed.connect(func() -> void:
		if not _current_action.is_empty():
			AudioManager.play_sfx("click", 0.06)
			EventBus.ui_event_banner_action_pressed.emit(_current_action)
	)

	EventBus.ui_event_banner_requested.connect(_on_banner_requested)
	EventBus.ui_event_banner_hidden.connect(_on_banner_hidden)
	EventBus.rush_combo_changed.connect(_on_rush_combo_changed)
	EventBus.rush_hour_ended.connect(_on_rush_hour_ended)
	get_viewport().size_changed.connect(_apply_safe_offset)
	_apply_safe_offset()


func is_banner_shown() -> bool:
	return _is_shown


func _on_banner_requested(icon_name: String, text: String, action_text: String, action_type: String, is_urgent: bool) -> void:
	_external_event_active = true
	_show_pill(icon_name, text, action_text, action_type, is_urgent)


func _on_banner_hidden() -> void:
	_external_event_active = false
	if GameState.is_rush_hour_active():
		_show_pill(
			"ui_icon_rush_0",
			Localization.tr_key("rush_active_label", {"sec": maxi(1, int(ceilf(GameState.rush_hour_remaining_sec)))}),
			"",
			"",
			false
		)
	else:
		_hide_pill()


func _on_rush_combo_changed(_combo: int, _target: int, rush_rem: float, _rush_dur: float) -> void:
	if _external_event_active:
		return
	if rush_rem > 0.05:
		_show_pill(
			"ui_icon_rush_0",
			Localization.tr_key("rush_active_label", {"sec": maxi(1, int(ceilf(rush_rem)))}),
			"",
			"",
			false
		)


func _on_rush_hour_ended() -> void:
	if not _external_event_active:
		_hide_pill()


func _show_pill(icon_name: String, text: String, action_text: String, action_type: String, is_urgent: bool) -> void:
	pill_panel.theme_type_variation = &"PillEventRed" if is_urgent else &"PillEventPurple"
	if not icon_name.is_empty():
		var p: String = "res://assets/sprites/ui/%s.png" % icon_name
		if ResourceLoader.exists(p):
			event_icon.texture = load(p) as Texture2D
	event_label.text = text
	_current_action = action_type
	action_btn.visible = not action_text.is_empty()
	action_btn.text = action_text

	if _is_shown:
		return
	_is_shown = true
	visible = true
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	offset_top = _base_top_y - 26.0
	offset_bottom = offset_top + 44.0
	modulate.a = 0.0
	_slide_tween = create_tween().set_parallel(true)
	_slide_tween.tween_property(self, "offset_top", _base_top_y, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_slide_tween.tween_property(self, "offset_bottom", _base_top_y + 44.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_slide_tween.tween_property(self, "modulate:a", 1.0, 0.18)
	visibility_changed_banner.emit(true)


func _hide_pill() -> void:
	_current_action = ""
	if not _is_shown:
		visible = false
		return
	_is_shown = false
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	_slide_tween = create_tween().set_parallel(true)
	_slide_tween.tween_property(self, "offset_top", _base_top_y - 22.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_slide_tween.tween_property(self, "offset_bottom", _base_top_y + 22.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_slide_tween.tween_property(self, "modulate:a", 0.0, 0.16)
	_slide_tween.chain().tween_callback(func() -> void:
		if not _is_shown:
			visible = false
	)
	visibility_changed_banner.emit(false)


func _apply_safe_offset() -> void:
	var insets: Dictionary = UIThemeHelper.get_safe_area_insets(get_viewport())
	_base_top_y = 84.0 + float(int(insets.get("top", 4)))
	if _is_shown:
		offset_top = _base_top_y
		offset_bottom = _base_top_y + 44.0
