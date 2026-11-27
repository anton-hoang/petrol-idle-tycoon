class_name OfflinePopup
extends PanelContainer
## Mobile-portrait "Welcome Back" offline earnings modal with red-ribbon header,
## prominent x2 Mock Ad button, and normal Collect button.

signal claim_normal()
signal claim_double_ad()

var _away_sec: float = 0.0
var _earnings: float = 0.0

@onready var header_ribbon: PanelContainer = $VBox/HeaderRibbon
@onready var title_label: Label = $VBox/HeaderRibbon/TitleLabel
@onready var away_label: Label = $VBox/AwayLabel
@onready var earned_title: Label = $VBox/EarnedTitle
@onready var amount_label: Label = $VBox/AmountLabel
@onready var btn_claim: Button = $VBox/Buttons/BtnClaim
@onready var btn_double: Button = $VBox/Buttons/BtnDouble


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIThemeHelper.style_ribbon_header(header_ribbon)
	UIThemeHelper.style_button_variant(btn_claim, "green")
	UIThemeHelper.style_button_variant(btn_double, "gold")

	btn_claim.pressed.connect(func() -> void:
		AudioManager.play_sfx("coin", 0.05)
		claim_normal.emit()
		visible = false
	)
	btn_double.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		claim_double_ad.emit()
		visible = false
	)
	EventBus.language_changed.connect(func(_l: String) -> void: _refresh_text())


func show_offline(away_seconds: float, base_earnings: float) -> void:
	_away_sec = away_seconds
	_earnings = base_earnings
	_refresh_text()
	visible = true


func _refresh_text() -> void:
	title_label.text = Localization.tr_key("offline_title")
	away_label.text = Localization.tr_key("offline_away", {"time": NumberFormatter.format_duration(_away_sec)})
	earned_title.text = Localization.tr_key("offline_earned")
	amount_label.text = NumberFormatter.format_currency(_earnings)
	btn_claim.text = Localization.tr_key("offline_claim")
	btn_double.text = Localization.tr_key("offline_double_ad")
