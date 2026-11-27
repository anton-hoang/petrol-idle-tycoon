class_name SettingsPanel
extends PanelContainer
## Mobile-portrait Settings modal: SFX/Music volume & mute, language switcher (vi/en),
## manual save, mock IAP starter pack, and reset save.

signal close_requested()
signal mock_iap_requested(sku: String)
signal reset_save_requested()

@onready var header_ribbon: PanelContainer = $VBox/HeaderRibbon
@onready var title_label: Label = $VBox/HeaderRibbon/Header/TitleLabel
@onready var btn_close: Button = $VBox/HeaderRibbon/Header/BtnClose
@onready var sfx_label: Label = $VBox/SfxRow/SfxLabel
@onready var sfx_slider: HSlider = $VBox/SfxRow/SfxSlider
@onready var sfx_mute_btn: Button = $VBox/SfxRow/SfxMuteBtn
@onready var music_label: Label = $VBox/MusicRow/MusicLabel
@onready var music_slider: HSlider = $VBox/MusicRow/MusicSlider
@onready var music_mute_btn: Button = $VBox/MusicRow/MusicMuteBtn
@onready var lang_label: Label = $VBox/LangRow/LangLabel
@onready var btn_vi: Button = $VBox/LangRow/BtnVi
@onready var btn_en: Button = $VBox/LangRow/BtnEn
@onready var btn_iap: Button = $VBox/BtnIap
@onready var btn_save: Button = $VBox/ActionsRow/BtnSave
@onready var btn_reset: Button = $VBox/ActionsRow/BtnReset
@onready var status_label: Label = $VBox/StatusLabel


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIThemeHelper.style_ribbon_header(header_ribbon)
	UIThemeHelper.style_button_variant(btn_close, "red")
	UIThemeHelper.style_button_variant(btn_iap, "gold")
	UIThemeHelper.style_button_variant(btn_save, "green")
	UIThemeHelper.style_button_variant(btn_reset, "red")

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
	UIThemeHelper.style_button_variant(sfx_mute_btn, "dark" if GameState.sfx_muted else "green")
	UIThemeHelper.style_button_variant(music_mute_btn, "dark" if GameState.music_muted else "green")

	UIThemeHelper.style_button_variant(btn_vi, "gold" if Localization.current_language == "vi" else "dark")
	UIThemeHelper.style_button_variant(btn_en, "gold" if Localization.current_language == "en" else "dark")
