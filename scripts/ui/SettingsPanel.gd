class_name SettingsPanel
extends PanelContainer
## Unified Art Bible Settings slide-up sheet:
## SFX/Music volume & mute, Blue/Dark language switcher (vi/en), manual save,
## mock starter pack, reset save, >=44px touch targets, swipe-down & tap-scene dismiss.

signal close_requested()
signal mock_iap_requested(sku: String)
signal reset_save_requested()

@onready var handle_area: Control = $VBox/HandleArea
@onready var title_label: Label = $VBox/HeaderRow/TitleLabel
@onready var btn_close: Button = $VBox/HeaderRow/BtnClose
@onready var sfx_label: Label = $VBox/Scroll/ContentVBox/AudioCard/AudioVBox/SfxRow/SfxLabel
@onready var sfx_slider: HSlider = $VBox/Scroll/ContentVBox/AudioCard/AudioVBox/SfxRow/SfxSlider
@onready var sfx_mute_btn: Button = $VBox/Scroll/ContentVBox/AudioCard/AudioVBox/SfxRow/SfxMuteBtn
@onready var music_label: Label = $VBox/Scroll/ContentVBox/AudioCard/AudioVBox/MusicRow/MusicLabel
@onready var music_slider: HSlider = $VBox/Scroll/ContentVBox/AudioCard/AudioVBox/MusicRow/MusicSlider
@onready var music_mute_btn: Button = $VBox/Scroll/ContentVBox/AudioCard/AudioVBox/MusicRow/MusicMuteBtn
@onready var lang_label: Label = $VBox/Scroll/ContentVBox/LangCard/LangRow/LangLabel
@onready var btn_vi: Button = $VBox/Scroll/ContentVBox/LangCard/LangRow/BtnVi
@onready var btn_en: Button = $VBox/Scroll/ContentVBox/LangCard/LangRow/BtnEn
@onready var btn_iap: Button = $VBox/Scroll/ContentVBox/BtnIap
@onready var btn_save: Button = $VBox/Scroll/ContentVBox/ActionsRow/BtnSave
@onready var btn_reset: Button = $VBox/Scroll/ContentVBox/ActionsRow/BtnReset
@onready var status_label: Label = $VBox/Scroll/ContentVBox/StatusLabel


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	for b: Button in [btn_close, sfx_mute_btn, music_mute_btn, btn_vi, btn_en, btn_iap, btn_save, btn_reset]:
		UIFeedbackHelper.wire_tactile_button(b, 12)
	UIFeedbackHelper.wire_swipe_to_close(handle_area, self, func() -> void: close_requested.emit())

	btn_close.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		close_requested.emit()
	)
	sfx_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_sfx_volume(v)
	)
	music_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_music_volume(v)
	)
	sfx_mute_btn.pressed.connect(func() -> void:
		AudioManager.set_sfx_muted(not GameState.sfx_muted)
		refresh_ui()
	)
	music_mute_btn.pressed.connect(func() -> void:
		AudioManager.set_music_muted(not GameState.music_muted)
		refresh_ui()
	)
	btn_vi.pressed.connect(func() -> void:
		GameState.language_override = "vi"
		Localization.set_language("vi")
		SaveManager.save_game()
		refresh_ui()
	)
	btn_en.pressed.connect(func() -> void:
		GameState.language_override = "en"
		Localization.set_language("en")
		SaveManager.save_game()
		refresh_ui()
	)
	btn_save.pressed.connect(func() -> void:
		SaveManager.save_game()
		AudioManager.play_sfx("coin", 0.05)
		status_label.text = Localization.tr_key("settings_saved")
	)
	btn_iap.pressed.connect(func() -> void:
		mock_iap_requested.emit("starter_pack")
	)
	btn_reset.pressed.connect(func() -> void:
		reset_save_requested.emit()
	)

	EventBus.language_changed.connect(func(_l: String) -> void: refresh_ui())
	refresh_ui()


func refresh_ui() -> void:
	title_label.text = Localization.tr_key("settings_title")
	sfx_label.text = Localization.tr_key("settings_sfx")
	music_label.text = Localization.tr_key("settings_music")
	lang_label.text = Localization.tr_key("settings_lang")
	btn_save.text = Localization.tr_key("settings_save_now")
	btn_iap.text = Localization.tr_key("settings_iap_pack")
	btn_reset.text = Localization.tr_key("settings_reset")

	sfx_slider.set_value_no_signal(GameState.sfx_volume)
	music_slider.set_value_no_signal(GameState.music_volume)
	sfx_mute_btn.text = "OFF" if GameState.sfx_muted else "ON"
	music_mute_btn.text = "OFF" if GameState.music_muted else "ON"
	sfx_mute_btn.theme_type_variation = &"BtnBuyGray" if GameState.sfx_muted else &"BtnBuyGreen"
	music_mute_btn.theme_type_variation = &"BtnBuyGray" if GameState.music_muted else &"BtnBuyGreen"

	btn_vi.theme_type_variation = &"BtnChipActive" if Localization.current_language == "vi" else &"BtnChipInactive"
	btn_en.theme_type_variation = &"BtnChipActive" if Localization.current_language == "en" else &"BtnChipInactive"
